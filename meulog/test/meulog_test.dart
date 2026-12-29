// O corpo que o SDK manda ao /api/v1/usage, provado com o transporte trocado.
//
// Roda na CI do componentes-ui (job `meulog`). O contrato das chaves também é
// conferido do lado do servidor, no `test/integration/sdk_flutter_test.rb` do
// meu-log, que lê este pacote de um clone do componentes-ui.
import 'package:flutter_test/flutter_test.dart';
import 'package:meulog/meulog.dart';

void main() {
  late List<(String, Map<String, dynamic>)> enviados;

  setUp(() {
    MeuLog.reset();
    enviados = <(String, Map<String, dynamic>)>[];
    MeuLog.transporte = (String caminho, Map<String, dynamic> corpo) async {
      enviados.add((caminho, corpo));
      return true;
    };
  });

  tearDown(MeuLog.reset);

  List<Map<String, dynamic>> usos() => enviados
      .where(((String, Map<String, dynamic>) e) => e.$1 == '/api/v1/usage')
      .expand(((String, Map<String, dynamic>) e) =>
          (e.$2['events'] as List<dynamic>).cast<Map<String, dynamic>>())
      .toList();

  void configurar() => MeuLog.configure(
        dsn: 'https://meulog_p_abc@meulog.minhasuite.com/minhasuite/1',
        versao: 'com.minhasuite.meupersonal@0.4.0+236',
        dispositivo: 'Xiaomi 2201117TG',
        plataforma: 'android',
      );

  group('o uso', () {
    test(
        'leva nome, categoria, hora, sessão, pessoa, cliente, plataforma, versão e aparelho',
        () async {
      configurar();
      MeuLog.identify(usuario: '42', cliente: 'pro');
      MeuLog.track('treino_iniciado', contexto: <String, dynamic>{'treino': 7});
      await MeuLog.flush();

      expect(enviados.single.$1, '/api/v1/usage');
      final Map<String, dynamic> uso = usos().single;
      expect(uso['name'], 'treino_iniciado');
      expect(uso['category'], 'custom');
      expect(DateTime.parse(uso['occurred_at'] as String).isUtc, isTrue);
      expect(uso['session'], MeuLog.sessao);
      expect(uso['user'], '42');
      expect(uso['customer'], 'pro');
      expect(uso['platform'], 'android');
      expect(uso['version'], 'com.minhasuite.meupersonal@0.4.0+236');
      expect(uso['machine'], 'Xiaomi 2201117TG');
      expect(uso['context'], <String, dynamic>{'treino': 7});
    });

    test('a sessão é um UUID v4, a mesma a execução inteira', () {
      expect(
          MeuLog.sessao,
          matches(RegExp(
              r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
      expect(MeuLog.sessao, MeuLog.sessao);
      expect(MeuLog.novaSessao(), isNot(MeuLog.novaSessao()));
    });

    test('o que a chamada diz vale mais que o identify', () async {
      configurar();
      MeuLog.identify(usuario: '42', cliente: 'pro');
      MeuLog.track('x', usuario: '7', cliente: 'free', sessao: 's1');
      await MeuLog.flush();

      final Map<String, dynamic> uso = usos().single;
      expect(uso['user'], '7');
      expect(uso['customer'], 'free');
      expect(uso['session'], 's1');
    });

    test('sem plataforma no configure, vai flutter', () async {
      MeuLog.configure(url: 'https://meulog.exemplo.com', token: 't');
      MeuLog.track('x');
      await MeuLog.flush();

      expect(usos().single['platform'], 'flutter');
      expect(usos().single.containsKey('machine'), isFalse);
    });

    test('logout tira user e customer dos próximos', () async {
      configurar();
      MeuLog.identify(usuario: '42', cliente: 'pro');
      MeuLog.track('antes');
      MeuLog.identify(usuario: null, cliente: null);
      MeuLog.track('depois');
      await MeuLog.flush();

      final List<Map<String, dynamic>> lista = usos();
      expect(lista.first['user'], '42');
      expect(lista.last.containsKey('user'), isFalse);
      expect(lista.last.containsKey('customer'), isFalse);
      expect(lista.last['session'], MeuLog.sessao);
    });
  });

  group('a tela', () {
    test('vai como navigation e repetição seguida não duplica', () async {
      configurar();
      MeuLog.screen('/dashboard');
      MeuLog.screen('/dashboard');
      MeuLog.screen('/treino');
      MeuLog.screen('/dashboard');
      await MeuLog.flush();

      expect(usos().map((Map<String, dynamic> u) => u['name']),
          <String>['/dashboard', '/treino', '/dashboard']);
      expect(usos().map((Map<String, dynamic> u) => u['category']).toSet(),
          <String>{'navigation'});
    });

    test('grava sem registrarTelas', () async {
      configurar();
      expect(MeuLog.registrarTelas, isFalse);
      MeuLog.screen('/perfil');
      await MeuLog.flush();

      expect(usos().single['name'], '/perfil');
    });
  });

  group('sem configurar', () {
    test('nada é enviado e nada levanta', () async {
      MeuLog.identify(usuario: '42', cliente: 'pro');
      MeuLog.track('x');
      MeuLog.screen('/dashboard');
      MeuLog.recordTime('y', 12);
      expect(
          await MeuLog.capture(StateError('z'), StackTrace.current), isFalse);
      expect(await MeuLog.heartbeat('h', intervaloMinutos: 5), isFalse);
      expect(await MeuLog.flush(), isFalse);

      expect(enviados, isEmpty);
    });

    test('DSN vazio ou torto deixa desligado', () async {
      for (final String dsn in <String>[
        '',
        'não é uma url',
        'https://meulog_p_abc@meulog.minhasuite.com',
        'https://meulog.minhasuite.com/1',
      ]) {
        MeuLog.configure(dsn: dsn);
        expect(MeuLog.configurado, isFalse, reason: dsn);
        MeuLog.track('x');
      }
      await MeuLog.flush();

      expect(enviados, isEmpty);
    });

    test('a tela que chegou antes do configure não engole a primeira depois',
        () async {
      MeuLog.screen('/dashboard');
      configurar();
      MeuLog.screen('/dashboard');
      await MeuLog.flush();

      expect(usos().single['name'], '/dashboard');
    });
  });

  group('o DSN', () {
    test('com conta no caminho mantém a conta na base', () {
      expect(
          MeuLog.baseDoDsn(
                  'https://meulog_p_abc@meulog.minhasuite.com/minhasuite/1')
              .toString(),
          'https://meulog.minhasuite.com/minhasuite');
    });

    test('sem conta vai para a raiz', () {
      expect(
          MeuLog.baseDoDsn('https://meulog_p_abc@meulog.exemplo.com/7')
              .toString(),
          'https://meulog.exemplo.com');
    });

    test('porta explícita sobrevive (meulog local em docker)', () {
      expect(
          MeuLog.baseDoDsn('http://meulog_p_abc@localhost:8080/2').toString(),
          'http://localhost:8080');
    });

    test('vazio ou torto não vira endereço', () {
      expect(MeuLog.baseDoDsn(''), isNull);
      expect(MeuLog.baseDoDsn('não é uma url'), isNull);
      expect(MeuLog.baseDoDsn('https://meulog_p_abc@meulog.minhasuite.com'),
          isNull,
          reason: 'sem id de projeto não há para onde mandar');
    });

    test('a chave pública sai do userInfo', () {
      expect(
          MeuLog.chaveDoDsn(
              'https://meulog_p_abc@meulog.minhasuite.com/minhasuite/1'),
          'meulog_p_abc');
      expect(MeuLog.chaveDoDsn('https://meulog.minhasuite.com/1'), isNull);
      expect(MeuLog.chaveDoDsn(''), isNull);
    });

    test('configure pelo DSN vira a URL e o Bearer certos', () {
      MeuLog.configure(
          dsn: 'https://meulog_p_abc@meulog.minhasuite.com/minhasuite/1');
      expect(MeuLog.url, 'https://meulog.minhasuite.com/minhasuite');
      expect(MeuLog.token, 'meulog_p_abc');

      MeuLog.configure(dsn: 'https://meulog_p_xyz@meulog.exemplo.com/7');
      expect(MeuLog.url, 'https://meulog.exemplo.com');
      expect(MeuLog.token, 'meulog_p_xyz');
    });

    test('configure(url:, token:) continua valendo', () {
      MeuLog.configure(url: 'https://meulog.exemplo.com', token: 't');
      expect(MeuLog.configurado, isTrue);
      expect(MeuLog.url, 'https://meulog.exemplo.com');
    });
  });
}
