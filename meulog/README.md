# meulog para Flutter

Pacote sem dependência de terceiro: `dart:io` dá conta de um POST, e uma linha a
mais no `pubspec.lock` de quem instala custa mais do que vale.

Mora no `componentes-ui` (pasta `meulog/`), separado do pacote `componentes_ui`:
o design system continua sem rede, e o repo público deixa a CI dos apps baixar o
cliente sem chave. O servidor e os outros SDKs (Delphi, Ruby, navegador) ficam no
meu-log, cuja visão geral dos SDKs tem a matriz do que cada cliente manda.

```yaml
# pubspec.yaml
dependencies:
  meulog:
    git:
      url: https://github.com/minhasuite/componentes-ui.git
      path: meulog
      ref: v1.121.0   # a tag vX.Y.Z do componentes-ui
```

A tag é a do repo inteiro (`vX.Y.Z`, a mesma do `componentes_ui`). Mudou o
cliente: sobe o `version` deste `pubspec.yaml` e a versão do componentes-ui, e o
app troca o `ref` quando quiser.

## Três linhas

```dart
void main() {
  MeuLog.configure(
    url: 'https://meulog.suaempresa.com',
    token: const String.fromEnvironment('MEULOG_TOKEN'),
    ambiente: kReleaseMode ? 'production' : 'development',
    versao: '2026.9.24',
  );
  MeuLog.install(() => runApp(const MeuApp()));
}
```

`install` amarra as **três** portas por onde uma exceção sai do Flutter:

| | |
|---|---|
| `FlutterError.onError` | o erro de framework — o que um `build` levanta |
| `runZonedGuarded` | o que escapa de um `Future` sem `await` |
| `PlatformDispatcher.onError` | o que sobe da isolate de plataforma |

Amarrar só a primeira, que é o que um README de dez linhas costuma mostrar,
deixa passar exatamente a classe de erro que ninguém vê acontecer.

## Pelo DSN

O app que já manda crash pelo `sentry_flutter` tem um DSN do meulog. Ele serve
aqui também: `https://<chave>@host/<conta>/<projeto>` vira a base
`https://host/<conta>` com `Authorization: Bearer <chave>` (sem conta no caminho,
`https://host`). DSN vazio ou torto deixa o cliente desligado, sem erro.
`configure(url:, token:)` continua valendo.

```dart
MeuLog.configure(
  dsn: Env.meulogDsn,
  ambiente: 'production',
  versao: 'com.minhasuite.meuapp@1.2.0+40', // o mesmo formato da release do crash
  dispositivo: 'Xiaomi 2201117TG',          // vai no `machine` de todo uso
  plataforma: 'android',                    // o `platform` do uso; padrão `flutter`
);
```

Sem `configure` nada sai, e nenhum método levanta exceção.

## Sessão, pessoa e tela

```dart
// um id aleatório por execução do app, em todo track que não disser o seu
MeuLog.sessao;

// quem usa e de qual cliente, em todo track daqui em diante; null nos dois no logout
MeuLog.identify(usuario: conta.id, cliente: conta.plano);
MeuLog.identify(usuario: null, cliente: null);

// uma tela, categoria navigation; a mesma rota em seguida não conta de novo
MeuLog.screen('/treinos');
```

`screen` grava sempre que o cliente está configurado (não depende de
`registrarTelas`), e é o caminho para quem navega pelo `redirect` do go_router.
O `MeuLogNavigatorObserver` usa o mesmo `screen`.

Para o meulog mostrar o que a pessoa fez antes de um crash, o crash leva a sessão
em `contexts.visit`, como texto. Com o `sentry_flutter`, no `beforeSend`:

```dart
o.beforeSend = (event, hint) {
  event.contexts['visit'] = MeuLog.sessao; // não `scope.setContexts`: embrulha em {"value": ...}
  return event;
};
```

E o `cliente` do `identify` é o mesmo valor da tag `cliente` do crash: é o que
deixa a tela de Clientes juntar uso e erro do mesmo recorte.

## O que dá para mandar

```dart
// um erro, de dentro de um catch que você já tem
try { await pedido.enviar(); }
catch (e, s) { MeuLog.capture(e, s, contexto: {'pedido': pedido.id}); rethrow; }

// o que a pessoa fez, para a linha do tempo ao lado do erro
MeuLog.track('emitiu nota', usuario: sessao.login, cliente: empresa.cnpj);

// uma linha por tela, sem espalhar a chamada por quarenta telas
MaterialApp(navigatorObservers: [MeuLogNavigatorObserver()]);
MeuLog.registrarTelas = true;

// quanto demorou, já contado em faixas
final nota = await MeuLog.measure('emissao', () => api.emitir(pedido));

// o sinal de vida de uma rotina de fundo
await MeuLog.heartbeat('sincronizacao', intervaloMinutos: 60);
```

## O último minuto

Uso e medição acumulam e saem a cada minuto: um toque na tela não pode custar
uma requisição, e no celular isso também é bateria. No celular, porém, "o
processo vai morrer" é um evento que o sistema avisa — use-o, ou o último minuto
se perde:

```dart
class _MeuAppState extends State<MeuApp> with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.paused) MeuLog.flush();
  }
}
```

## A pilha em release

O Flutter ofusca a pilha em release (`--split-debug-info`). Mande o mapa no fim
do build, como os outros SDKs do meulog:

```bash
flutter build apk --release --split-debug-info=build/simbolos
curl -sS -X POST https://meulog.suaempresa.com/api/v1/symbols \
  -H "Authorization: Bearer $TOKEN_SERVIDOR" \
  -F "versao=2026.9.24" -F "modulo=app.so" -F "mapa=@build/simbolos/app.android-arm64.symbols"
```

## Os testes do SDK

`test/meulog_test.dart` prova, com o `MeuLog.transporte` trocado, o corpo que
sai para `/api/v1/usage`. Roda no job `meulog` da CI do componentes-ui
(`flutter pub get`, `dart format --set-exit-if-changed lib test`, `flutter analyze`
e `flutter test`). Local, só em container, como o resto do repo:

```bash
podman run --rm -v "$PWD/meulog:/w" -w /w localhost/ms-flutter:3.50.0 \
  bash -c 'flutter pub get && flutter analyze && flutter test'
```

## O que o meulog confere daqui

O Dart não roda na suíte do meulog. O que quebra um SDK quase
nunca é a lógica dele — é o contrato: um campo que ele acha que manda e a API
descarta sem uma linha de log, um caminho que mudou de nome, uma cópia velha das
fronteiras de medição somando em silêncio com as contagens de hoje. Isso o meulog
confere lendo este arquivo, em `test/integration/sdk_flutter_test.rb`, a partir de
um clone raso deste repo (`bin/sdk-flutter-fonte` no meu-log). Por isso
`lib/meulog.dart` fica num arquivo só, com os métodos `static` que aquele teste
procura pelo nome (`track`, `corpoDoEvento`, `frames`, `heartbeat`, `janelaDe`,
`install`, `postarPorHttp`).
