/// Cliente do meulog para Flutter.
///
/// Fino de propósito, como os outros: o trabalho está na API, e isto embala a
/// chamada. Sem dependência de terceiro -- `dart:io` dá conta de um POST, e uma
/// linha a mais no `pubspec.lock` de quem instala custa mais do que vale.
///
/// ```dart
/// void main() {
///   MeuLog.configure(
///     url: 'https://meulog.suaempresa.com',
///     token: const String.fromEnvironment('MEULOG_TOKEN'),
///     ambiente: kReleaseMode ? 'production' : 'development',
///     versao: '2026.9.24',
///   );
///   MeuLog.install(() => runApp(const MeuApp()));
/// }
/// ```
///
/// Ou pelo DSN que o app já tem para o crash (`https://<chave>@host/<conta>/<projeto>`):
///
/// ```dart
/// MeuLog.configure(dsn: const String.fromEnvironment('MEULOG_DSN'));
/// ```
///
/// `install` amarra as **três** portas por onde uma exceção sai do Flutter: o
/// erro de framework (`FlutterError.onError`), o que escapa de um `Future`
/// (`runZonedGuarded`) e o da isolate de plataforma
/// (`PlatformDispatcher.onError`). Amarrar só a primeira -- que é o que um
/// README de dez linhas costuma mostrar -- deixa passar exatamente a classe de
/// erro que ninguém vê acontecer.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' show Random;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show NavigatorObserver, Route;

/// Quadros demais não ajudam a achar o bug e engordam cada evento.
const int limiteDeFrames = 50;

/// Um cliente lento não pode segurar a tela de quem está usando.
const Duration espera = Duration(seconds: 5);

/// As fronteiras de medição são do servidor, e esta cópia existe para o cliente
/// poder contar antes de mandar. O número do esquema viaja no corpo e é o que
/// impede uma cópia velha de somar em silêncio com as contagens de hoje: o
/// servidor recusa alto em vez de reinterpretar.
const int esquemaDeMedicao = 1;
const List<int> fronteiras = <int>[
  10,
  25,
  50,
  100,
  200,
  400,
  800,
  1600,
  3200,
  6400,
  12800,
  25600,
  51200,
  102400,
  204800,
];
// `final` e não `const`: o Dart 3.10 recusa `.length` de lista numa constante.
final int baldes = fronteiras.length + 1;

/// A grade do servidor. Acumular por minuto e mandar de tempos em tempos é o
/// que faz um app falante e um quieto custarem a mesma coisa lá dentro.
const Duration janela = Duration(seconds: 60);

/// Um lote de uso é o teto da porta; o acumulado tem teto para um laço não
/// comer memória no celular que ficou uma semana sem rede.
const int loteDeUso = 500;
const int limiteDeUso = 10000;

/// O que uma janela de medição acumula antes de virar corpo de requisição.
class JanelaDeMedicao {
  final List<int> contagem = List<int>.filled(baldes, 0);
  int soma = 0;
  int? maximo;
  int? minimo;
  int erros = 0;
}

/// O cliente.
///
/// Tudo estático: um app tem um meulog, e um singleton com `instance` seria a
/// mesma coisa com uma palavra a mais em toda chamada.
class MeuLog {
  static String? url;
  static String? token;
  static String? ambiente;
  static String? versao;
  static String? dispositivo;

  /// O `platform` de cada uso. `flutter` por padrão; um app que já gravava o
  /// nome do sistema (`android`) passa o dele no `configure` para não partir o
  /// histórico em dois.
  static String plataforma = 'flutter';

  /// Uma execução do app = uma sessão. Vai em todo `track` que não disser a
  /// sua, e é o que o crash leva em `contexts.visit` para o meulog mostrar o
  /// que a pessoa fez antes do erro.
  static final String sessao = novaSessao();

  /// Quem está usando e de qual cliente, aplicados a todo `track` que não
  /// disser os seus. Ver [identify].
  static String? usuario;
  static String? cliente;

  static String? _ultimaTela;

  /// Uma linha na linha do tempo por tela aberta. Desligado por padrão: quem
  /// não quiser pagar a requisição não paga.
  static bool registrarTelas = false;

  /// Por onde a requisição sai. Substituível para teste -- o SDK não deveria
  /// precisar de um servidor de mentira de pé para provar o corpo que monta.
  static Future<bool> Function(String caminho, Map<String, dynamic> corpo)
      transporte = postarPorHttp;

  static final Map<(String, int), JanelaDeMedicao> _janelas =
      <(String, int), JanelaDeMedicao>{};
  static final List<Map<String, dynamic>> _usos = <Map<String, dynamic>>[];
  static Timer? _descarga;

  static bool get configurado =>
      (url?.trim().isNotEmpty ?? false) && (token?.trim().isNotEmpty ?? false);

  /// Liga o cliente por `url` + `token` ou pelo `dsn`.
  ///
  /// O DSN é o mesmo do crash: `https://<chave>@host/<conta>/<projeto>` vira a
  /// base `https://host/<conta>` com `Bearer <chave>`. Uma chave de build, não
  /// duas: DSN e URL que podem discordar é metade da telemetria num lugar e
  /// metade em outro. DSN vazio ou torto deixa o cliente desligado, sem erro.
  static void configure({
    String? url,
    String? token,
    String? dsn,
    String? ambiente,
    String? versao,
    String? dispositivo,
    String plataforma = 'flutter',
    bool registrarTelas = false,
  }) {
    MeuLog.url = dsn != null ? baseDoDsn(dsn)?.toString() : url;
    MeuLog.token = dsn != null ? chaveDoDsn(dsn) : token;
    MeuLog.ambiente = ambiente;
    MeuLog.versao = versao;
    MeuLog.dispositivo = dispositivo;
    MeuLog.plataforma = plataforma;
    MeuLog.registrarTelas = registrarTelas;
  }

  /// A base da API, tirada do DSN. O último segmento do caminho é o projeto; o
  /// que vem antes é a conta.
  ///
  /// `https://<chave>@host/minhasuite/1` → `https://host/minhasuite`
  /// `https://<chave>@host/1`            → `https://host`
  static Uri? baseDoDsn(String dsn) {
    final Uri? uri = Uri.tryParse(dsn.trim());
    if (uri == null || uri.host.isEmpty || uri.pathSegments.isEmpty)
      return null;
    final List<String> conta =
        uri.pathSegments.sublist(0, uri.pathSegments.length - 1);
    return Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
      pathSegments: conta.isEmpty ? null : conta,
    );
  }

  /// A chave pública do DSN, o `userInfo` dele.
  static String? chaveDoDsn(String dsn) {
    final String chave =
        Uri.tryParse(dsn.trim())?.userInfo.split(':').first ?? '';
    return chave.isEmpty ? null : chave;
  }

  /// Quem está usando. Vai em todo `track` daqui em diante; `null` nos dois
  /// (o logout) tira a pessoa dos próximos.
  ///
  /// `cliente` é a mesma dimensão da tag `cliente` do crash: é o que deixa a
  /// tela de Clientes do meulog juntar o uso e o erro do mesmo recorte.
  static void identify({String? usuario, String? cliente}) {
    MeuLog.usuario = usuario;
    MeuLog.cliente = cliente;
  }

  /// Uma tela aberta, para quem navega por um router que não passa pelo
  /// [MeuLogNavigatorObserver] (o `redirect` do go_router, por exemplo).
  ///
  /// Repetição seguida da mesma rota não conta: um `redirect` roda mais de uma
  /// vez por navegação, e sem isto uma tela vira três eventos e o funil mente.
  /// Grava sempre que configurado, sem olhar [registrarTelas]: chamar é pedir.
  static void screen(String rota) {
    if (!configurado || rota.isEmpty || rota == _ultimaTela) return;
    _ultimaTela = rota;
    track(rota, categoria: 'navigation');
  }

  /// As três portas por onde uma exceção sai do Flutter, amarradas de uma vez.
  ///
  /// `runZonedGuarded` precisa envolver o `runApp`, e é por isso que ele recebe
  /// a função em vez de ser chamado depois: uma zona criada em volta de nada
  /// não pega o que roda fora dela.
  static void install(void Function() rodar) {
    final FlutterExceptionHandler? anterior = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails detalhes) {
      anterior?.call(detalhes);
      capture(detalhes.exception, detalhes.stack,
          contexto: <String, dynamic>{'biblioteca': detalhes.library});
    };

    // O erro que sobe da isolate de plataforma. Sem isto, um erro em `await`
    // dentro de um handler de canal some sem passar por lugar nenhum.
    PlatformDispatcher.instance.onError = (Object erro, StackTrace pilha) {
      capture(erro, pilha);
      return true;
    };

    runZonedGuarded(
        rodar, (Object erro, StackTrace pilha) => capture(erro, pilha));
  }

  /// Um erro, à mão, de dentro de um `catch` que você já tem.
  ///
  /// Nunca levanta: reportar erro não pode virar erro. O meulog fora do ar não
  /// derruba quem o chamou.
  static Future<bool> capture(
    Object erro,
    StackTrace? pilha, {
    Map<String, dynamic> contexto = const <String, dynamic>{},
  }) async {
    if (!configurado) return false;

    return transporte('/api/v1/events', <String, dynamic>{
      'event': corpoDoEvento(erro, pilha, contexto),
    });
  }

  /// O corpo que sai daqui, separado do envio.
  ///
  /// Público de propósito: é o contrato com a API, e é o que um teste do lado
  /// do servidor precisa ler para provar que nenhum campo cai na lista branca
  /// sem ninguém ver.
  static Map<String, dynamic> corpoDoEvento(
    Object erro,
    StackTrace? pilha,
    Map<String, dynamic> contexto,
  ) {
    return semVazio(<String, dynamic>{
      'platform': 'flutter',
      'class': erro.runtimeType.toString(),
      'message': erro.toString(),
      'version': versao,
      'environment': ambiente,
      'server': dispositivo,
      'context': contexto,
      'frames': frames(pilha?.toString() ?? ''),
    });
  }

  /// O que a pessoa fez, para ficar ao lado do erro na linha do tempo.
  ///
  /// Acumula e sai a cada minuto: um toque na tela não pode custar uma
  /// requisição, e no celular isso também é bateria.
  static void track(
    String nome, {
    String categoria = 'custom',
    String? usuario,
    String? cliente,
    String? sessao,
    Map<String, dynamic> contexto = const <String, dynamic>{},
  }) {
    if (!configurado) return;

    if (_usos.length >= limiteDeUso) _usos.removeAt(0);
    _usos.add(semVazio(<String, dynamic>{
      'name': nome,
      'category': categoria,
      'occurred_at': DateTime.now().toUtc().toIso8601String(),
      'user': usuario ?? MeuLog.usuario,
      'customer': cliente ?? MeuLog.cliente,
      'session': sessao ?? MeuLog.sessao,
      'platform': plataforma,
      'version': versao,
      'machine': dispositivo,
      'context': contexto,
    }));
    agendarDescarga();
  }

  /// Cronometra o que o bloco faz e devolve o que ele devolveu.
  ///
  /// Nunca engole a exceção do bloco: se o trabalho medido falhou, quem chamou
  /// precisa saber, e a medição entra contada como erro.
  static Future<T> measure<T>(String nome, Future<T> Function() bloco) async {
    final Stopwatch relogio = Stopwatch()..start();
    bool falhou = false;
    try {
      return await bloco();
    } catch (_) {
      falhou = true;
      rethrow;
    } finally {
      relogio.stop();
      recordTime(nome, relogio.elapsedMilliseconds, falhou: falhou);
    }
  }

  /// Para quem já tem o número na mão.
  static void recordTime(String nome, int ms, {bool falhou = false}) {
    if (!configurado) return;

    final int segundos = DateTime.now().millisecondsSinceEpoch ~/ 60000 * 60;
    final JanelaDeMedicao dados =
        _janelas.putIfAbsent((nome, segundos), JanelaDeMedicao.new);
    dados.contagem[baldeDe(ms)] += 1;
    dados.soma += ms;
    dados.maximo =
        dados.maximo == null || ms > dados.maximo! ? ms : dados.maximo;
    dados.minimo =
        dados.minimo == null || ms < dados.minimo! ? ms : dados.minimo;
    if (falhou) dados.erros += 1;
    agendarDescarga();
  }

  /// Diz ao meulog que esta rotina rodou. A primeira chamada cadastra.
  static Future<bool> heartbeat(
    String nome, {
    required int intervaloMinutos,
    int? toleranciaMinutos,
  }) async {
    if (!configurado) return false;

    return transporte(
        '/api/v1/heartbeats',
        semVazio(<String, dynamic>{
          'name': nome,
          'interval_minutes': intervaloMinutos,
          'tolerance_minutes': toleranciaMinutos,
        }));
  }

  /// A versão que subiu. Do pipeline, e não do app -- aqui existe para quem
  /// publica pela própria automação em Dart.
  static Future<bool> deploy(
    String versaoQueSubiu, {
    String? environment,
    String? commit,
    String? autor,
  }) async {
    if (!configurado) return false;

    return transporte(
        '/api/v1/deploys',
        semVazio(<String, dynamic>{
          'version': versaoQueSubiu,
          'environment': environment ?? ambiente,
          'commit': commit,
          'author': autor,
          'deployed_at': DateTime.now().toUtc().toIso8601String(),
        }));
  }

  /// Manda agora o que estiver acumulado.
  ///
  /// Chame no `AppLifecycleState.paused`: no celular, "o processo vai morrer" é
  /// um evento que o sistema avisa, e é a única chance de não perder o último
  /// minuto.
  static Future<bool> flush() async {
    if (!configurado) return false;
    if (_janelas.isEmpty && _usos.isEmpty) return false;

    final Map<(String, int), JanelaDeMedicao> medidas =
        Map<(String, int), JanelaDeMedicao>.from(_janelas);
    final List<Map<String, dynamic>> usos =
        List<Map<String, dynamic>>.from(_usos);
    _janelas.clear();
    _usos.clear();

    if (medidas.isNotEmpty) {
      await transporte('/api/v1/measurements', <String, dynamic>{
        'schema': esquemaDeMedicao,
        'windows': medidas.entries.map(janelaDe).toList(),
      });
    }
    for (int i = 0; i < usos.length; i += loteDeUso) {
      final int fim = i + loteDeUso > usos.length ? usos.length : i + loteDeUso;
      await transporte(
          '/api/v1/usage', <String, dynamic>{'events': usos.sublist(i, fim)});
    }
    return true;
  }

  // -- a pilha ----------------------------------------------------------------

  /// A pilha do Dart, em quadros.
  ///
  /// Duas formas, e as duas acontecem no mesmo app: a nativa
  /// (`#0 Classe.metodo (package:app/tela.dart:12:9)`) e a de web, que vem com
  /// o quadro do JS. Linha que não casa com nenhuma das duas é descartada, e
  /// não vira quadro vazio: quadro sem arquivo nem linha não ajuda ninguém e
  /// ainda estraga o agrupamento, porque entra no cálculo da digital.
  static List<Map<String, dynamic>> frames(String pilha) {
    final List<Map<String, dynamic>> saida = <Map<String, dynamic>>[];
    final RegExp nativa =
        RegExp(r'^#\d+\s+(.+?)\s+\((.+?):(\d+)(?::(\d+))?\)$');
    final RegExp web = RegExp(r'^at\s+(.+?)\s+\((.+?):(\d+):(\d+)\)$');

    for (final String bruta in pilha.split('\n')) {
      final String texto = bruta.trim();
      if (texto.isEmpty) continue;
      if (saida.length >= limiteDeFrames) break;

      final RegExpMatch? achado =
          nativa.firstMatch(texto) ?? web.firstMatch(texto);
      if (achado == null) continue;

      final String? coluna = achado.group(4);
      saida.add(<String, dynamic>{
        'method': achado.group(1),
        'file': achado.group(2),
        'line': int.tryParse(achado.group(3) ?? '') ?? 0,
        if (coluna != null) 'column': int.tryParse(coluna) ?? 0,
      });
    }
    return saida;
  }

  // -- o transporte -----------------------------------------------------------

  /// Um id aleatório no formato de UUID v4, sem o pacote `uuid`.
  static String novaSessao() {
    final Random sorte = Random.secure();
    final List<int> b = List<int>.generate(16, (_) => sorte.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    final String h =
        b.map((int x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
        '${h.substring(16, 20)}-${h.substring(20)}';
  }

  /// Volta ao estado de antes do `configure`. Existe para teste.
  static void reset() {
    shutdown();
    url = null;
    token = null;
    ambiente = null;
    versao = null;
    dispositivo = null;
    plataforma = 'flutter';
    registrarTelas = false;
    usuario = null;
    cliente = null;
    _ultimaTela = null;
    _janelas.clear();
    _usos.clear();
  }

  static int baldeDe(int ms) {
    for (int i = 0; i < fronteiras.length; i++) {
      if (ms <= fronteiras[i]) return i;
    }
    return baldes - 1;
  }

  static Map<String, dynamic> janelaDe(
      MapEntry<(String, int), JanelaDeMedicao> entrada) {
    final (String nome, int segundos) = entrada.key;
    final JanelaDeMedicao dados = entrada.value;
    return semVazio(<String, dynamic>{
      'name': nome,
      'window_at':
          DateTime.fromMillisecondsSinceEpoch(segundos * 1000, isUtc: true)
              .toIso8601String(),
      'buckets': dados.contagem,
      'sum_ms': dados.soma,
      'max_ms': dados.maximo,
      'min_ms': dados.minimo,
      'errors': dados.erros,
      'environment': ambiente,
      'version': versao,
    });
  }

  /// O temporizador não nasce no import: um app que só reporta erro não deveria
  /// ganhar um `Timer` periódico, e um teste que importa o pacote não deveria
  /// ganhar um processo que não termina.
  static void agendarDescarga() {
    _descarga ??= Timer.periodic(janela, (_) => flush());
  }

  /// Para o temporizador. Existe para teste e para quem embute o meulog num
  /// processo de vida curta.
  static void shutdown() {
    _descarga?.cancel();
    _descarga = null;
  }

  static Map<String, dynamic> semVazio(Map<String, dynamic> dados) {
    dados.removeWhere((String _, dynamic valor) =>
        valor == null ||
        (valor is String && valor.trim().isEmpty) ||
        (valor is Map && valor.isEmpty) ||
        (valor is List && valor.isEmpty));
    return dados;
  }

  static Future<bool> postarPorHttp(
      String caminho, Map<String, dynamic> corpo) async {
    HttpClient? cliente;
    try {
      final String base = url!.replaceAll(RegExp(r'/+$'), '');
      cliente = HttpClient()
        ..connectionTimeout = espera
        ..idleTimeout = espera;

      final HttpClientRequest pedido =
          await cliente.postUrl(Uri.parse('$base$caminho'));
      pedido.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      pedido.headers.contentType = ContentType.json;
      pedido.write(jsonEncode(corpo));

      final HttpClientResponse resposta = await pedido.close().timeout(espera);
      await resposta.drain<void>();
      return resposta.statusCode >= 200 && resposta.statusCode < 300;
    } catch (falha) {
      // Reportar erro nunca pode virar erro. No máximo uma linha no log de quem
      // chamou -- e `debugPrint`, porque `print` em release é ruído em produção.
      debugPrint('[meulog] não consegui reportar: $falha');
      return false;
    } finally {
      cliente?.close();
    }
  }
}

/// Uma linha na linha do tempo por tela aberta.
///
/// `NavigatorObserver` e não um `track` em cada `push`: espalhar a chamada por
/// quarenta telas é garantir que a quadragésima primeira não a tenha.
///
/// ```dart
/// MaterialApp(navigatorObservers: [MeuLogNavigatorObserver()])
/// ```
class MeuLogNavigatorObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> rota, Route<dynamic>? anterior) {
    super.didPush(rota, anterior);
    _anotar(rota);
  }

  @override
  void didPop(Route<dynamic> rota, Route<dynamic>? anterior) {
    super.didPop(rota, anterior);
    _anotar(anterior);
  }

  void _anotar(Route<dynamic>? rota) {
    if (!MeuLog.registrarTelas) return;

    final String? nome = rota?.settings.name;
    if (nome == null || nome.isEmpty) return;

    MeuLog.screen(nome);
  }
}
