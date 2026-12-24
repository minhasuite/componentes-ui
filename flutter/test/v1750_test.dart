// v1.75.0 (minhasuite/issues#253): o bloqueio por biometria/PIN (SsLockGate) e a chave (ssConfirmLockToggle), com
// authenticate falso. Abre trancado; ok destranca; cancelado fica; indisponível (ou erro) destranca; voltar antes do
// tempo não tranca e depois tranca; inactive e o diálogo de biometria não contam; enabled=false nunca tranca; onSecure;
// o app por baixo não é recriado; textos; pubspec sem plugin nativo; temas.
import 'dart:async';
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// O authenticate falso: devolve [resultado] e conta as chamadas.
class _Auth {
  _Auth([this.resultado = SsLockResult.ok]);

  SsLockResult resultado;
  Completer<SsLockResult>? pendente;
  int chamadas = 0;

  Future<SsLockResult> call() {
    chamadas++;
    final p = pendente;
    if (p != null) return p.future;
    return Future.value(resultado);
  }
}

class _Contador extends StatefulWidget {
  const _Contador();

  static int montagens = 0;

  @override
  State<_Contador> createState() => _ContadorState();
}

class _ContadorState extends State<_Contador> {
  @override
  void initState() {
    super.initState();
    _Contador.montagens++;
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('Carteira do vendedor'));
}

Widget _app({
  required bool enabled,
  required _Auth auth,
  void Function(bool)? onSecure,
  ThemeData? theme,
  Locale locale = const Locale('pt', 'BR'),
  Duration grace = const Duration(minutes: 1),
  Key? gateKey,
}) => MaterialApp(
  theme: theme ?? AppTheme.light,
  locale: locale,
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  builder: (context, child) => SsTextScaleClamp(
    child: SsLockGate(
      key: gateKey,
      enabled: enabled,
      authenticate: auth.call,
      onSecure: onSecure,
      grace: grace,
      title: 'Minhas Vendas bloqueado',
      child: child!,
    ),
  ),
  home: const _Contador(),
);

final _gate = GlobalKey<SsLockGateState>();

SsLockGateState _estado(WidgetTester t) => t.state<SsLockGateState>(find.byType(SsLockGate));

void _ciclo(WidgetTester t, AppLifecycleState s) => _estado(t).didChangeAppLifecycleState(s);

void main() {
  setUp(SsLockGate.debugResetColdStart);

  testWidgets('abertura a frio com o bloqueio: abre trancado e pede a biometria; ok destranca', (t) async {
    final auth = _Auth()..pendente = Completer();
    await t.pumpWidget(_app(enabled: true, auth: auth));
    await t.pump();
    expect(find.text('Minhas Vendas bloqueado'), findsOneWidget);
    // Enquanto autentica, o botão mostra o carregando no lugar do rótulo.
    expect(find.byType(SsButton), findsOneWidget);
    expect(find.text('Carteira do vendedor'), findsNothing);
    expect(auth.chamadas, 1);
    auth.pendente!.complete(SsLockResult.ok);
    await t.pumpAndSettle();
    expect(find.text('Minhas Vendas bloqueado'), findsNothing);
    expect(find.text('Carteira do vendedor'), findsOneWidget);
  });

  testWidgets('cancelado continua trancado; o botão pede de novo', (t) async {
    final auth = _Auth(SsLockResult.cancelled);
    await t.pumpWidget(_app(enabled: true, auth: auth));
    await t.pumpAndSettle();
    expect(_estado(t).locked, isTrue);
    expect(find.text('Minhas Vendas bloqueado'), findsOneWidget);
    auth.resultado = SsLockResult.ok;
    await t.tap(find.text('Desbloquear'));
    await t.pumpAndSettle();
    expect(auth.chamadas, 2);
    expect(_estado(t).locked, isFalse);
  });

  testWidgets('indisponível destranca (nunca prende fora do app); authenticate que lança também', (t) async {
    await t.pumpWidget(_app(enabled: true, auth: _Auth(SsLockResult.unavailable)));
    await t.pumpAndSettle();
    expect(_estado(t).locked, isFalse);
    expect(find.text('Carteira do vendedor'), findsOneWidget);

    SsLockGate.debugResetColdStart();
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(
      MaterialApp(
        home: SsLockGate(
          enabled: true,
          authenticate: () => Future.error(StateError('sem plugin')),
          title: 'Bloqueado',
          child: const Text('app'),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(_estado(t).locked, isFalse);
  });

  testWidgets('só a abertura a frio tranca: o gate montado de novo (depois do login) não pede', (t) async {
    final auth = _Auth(SsLockResult.ok);
    await t.pumpWidget(_app(enabled: true, auth: auth));
    await t.pumpAndSettle();
    expect(auth.chamadas, 1);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(_app(enabled: true, auth: auth));
    await t.pumpAndSettle();
    expect(auth.chamadas, 1);
    expect(_estado(t).locked, isFalse);
  });

  testWidgets('voltar antes do tempo de graça não tranca; depois tranca; capa fora do primeiro plano', (t) async {
    final auth = _Auth(SsLockResult.ok);
    await t.pumpWidget(_app(enabled: true, auth: auth, grace: const Duration(milliseconds: 300)));
    await t.pumpAndSettle();
    expect(auth.chamadas, 1);

    _ciclo(t, AppLifecycleState.inactive);
    _ciclo(t, AppLifecycleState.hidden);
    _ciclo(t, AppLifecycleState.paused);
    await t.pump();
    expect(_estado(t).covered, isTrue);
    expect(find.bySemanticsLabel('App bloqueado'), findsOneWidget);
    _ciclo(t, AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(_estado(t).covered, isFalse);
    expect(_estado(t).locked, isFalse);
    expect(auth.chamadas, 1);

    auth.resultado = SsLockResult.cancelled;
    _ciclo(t, AppLifecycleState.paused);
    // Tempo real (DateTime.now) passa do grace.
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    _ciclo(t, AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(auth.chamadas, 2);
    expect(_estado(t).locked, isTrue);
    expect(find.text('Minhas Vendas bloqueado'), findsOneWidget);
  });

  testWidgets('inactive sozinho não marca a saída; o diálogo de biometria não conta como saída', (t) async {
    final auth = _Auth()..pendente = Completer();
    await t.pumpWidget(_app(enabled: true, auth: auth, grace: const Duration(milliseconds: 100)));
    await t.pump();
    // Enquanto autentica, o diálogo pausa a activity: ignorado.
    _ciclo(t, AppLifecycleState.inactive);
    _ciclo(t, AppLifecycleState.paused);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    _ciclo(t, AppLifecycleState.resumed);
    auth.pendente!.complete(SsLockResult.ok);
    auth.pendente = null;
    await t.pumpAndSettle();
    expect(_estado(t).locked, isFalse);
    expect(auth.chamadas, 1);

    _ciclo(t, AppLifecycleState.inactive);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    _ciclo(t, AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(_estado(t).locked, isFalse);
    expect(auth.chamadas, 1);
  });

  testWidgets('enabled=false nunca tranca nem cobre; onSecure com o valor certo; desligar destranca', (t) async {
    final secure = <bool>[];
    final auth = _Auth(SsLockResult.cancelled);
    await t.pumpWidget(_app(enabled: false, auth: auth, onSecure: secure.add, grace: Duration.zero, gateKey: _gate));
    await t.pumpAndSettle();
    expect(_estado(t).locked, isFalse);
    expect(secure, [false]);
    _ciclo(t, AppLifecycleState.paused);
    await t.pump();
    expect(_estado(t).covered, isFalse);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    _ciclo(t, AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(_estado(t).locked, isFalse);
    expect(auth.chamadas, 0);

    // Ligar: avisa, não tranca de cara e não recria o app.
    final antes = _Contador.montagens;
    await t.pumpWidget(_app(enabled: true, auth: auth, onSecure: secure.add, grace: Duration.zero, gateKey: _gate));
    await t.pumpAndSettle();
    expect(secure, [false, true]);
    expect(_estado(t).locked, isFalse);

    // Sai e volta: tranca (cancelado), com o app montado por baixo.
    _ciclo(t, AppLifecycleState.paused);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    _ciclo(t, AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(_estado(t).locked, isTrue);
    expect(find.text('Carteira do vendedor', skipOffstage: false), findsOneWidget);

    // Desligar destranca na hora.
    await t.pumpWidget(_app(enabled: false, auth: auth, onSecure: secure.add, grace: Duration.zero, gateKey: _gate));
    await t.pumpAndSettle();
    expect(secure, [false, true, false]);
    expect(_estado(t).locked, isFalse);
    expect(_Contador.montagens, antes);
  });

  testWidgets('textos em en e es; unlockLabel ganha', (t) async {
    await t.pumpWidget(_app(enabled: true, auth: _Auth(SsLockResult.cancelled), locale: const Locale('en')));
    await t.pumpAndSettle();
    expect(find.text('Unlock'), findsOneWidget);
    expect(SsLockStrings.es.unlock, 'Desbloquear');
    expect(SsLockStrings.pt.unavailable, 'Configure uma biometria ou PIN no aparelho primeiro.');
  });

  testWidgets('claro, escuro e OLED: título e botão na tela, sem estouro', (t) async {
    for (final tema in [AppTheme.light, AppTheme.dark, AppTheme.build(Brightness.dark, oled: true)]) {
      SsLockGate.debugResetColdStart();
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(_app(enabled: true, auth: _Auth(SsLockResult.cancelled), theme: tema));
      await t.pumpAndSettle();
      expect(find.text('Minhas Vendas bloqueado'), findsOneWidget);
      expect(t.takeException(), isNull);
    }
  });

  group('ssConfirmLockToggle', () {
    Future<bool> alterna(WidgetTester t, bool on, _Auth auth) async {
      late BuildContext ctx;
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
          supportedLocales: SsStrings.supportedLocales,
          locale: const Locale('pt', 'BR'),
          home: Builder(
            builder: (c) {
              ctx = c;
              return const Scaffold(body: SizedBox());
            },
          ),
        ),
      );
      final f = ssConfirmLockToggle(ctx, on: on, authenticate: auth.call);
      await t.pump();
      final r = await f;
      await t.pump(const Duration(milliseconds: 300));
      return r;
    }

    const aviso = 'Configure uma biometria ou PIN no aparelho primeiro.';

    testWidgets('ligar com ok devolve true, sem aviso', (t) async {
      final auth = _Auth(SsLockResult.ok);
      expect(await alterna(t, true, auth), isTrue);
      expect(auth.chamadas, 1);
      expect(find.text(aviso), findsNothing);
      await t.pump(const Duration(seconds: 5));
    });

    testWidgets('ligar com indisponível mostra o aviso e devolve false; erro também', (t) async {
      expect(await alterna(t, true, _Auth(SsLockResult.unavailable)), isFalse);
      expect(find.text(aviso), findsOneWidget);
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
    });

    testWidgets('ligar cancelado devolve false sem aviso', (t) async {
      expect(await alterna(t, true, _Auth(SsLockResult.cancelled)), isFalse);
      expect(find.text(aviso), findsNothing);
    });

    testWidgets('desligar devolve true sem autenticar', (t) async {
      final auth = _Auth(SsLockResult.cancelled);
      expect(await alterna(t, false, auth), isTrue);
      expect(auth.chamadas, 0);
    });
  });

  test('o pacote não leva plugin nativo: pubspec sem local_auth', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, isNot(contains('local_auth')));
    final deps = RegExp(r'^dependencies:\n((?:  .*\n|\s*#.*\n|\n)*)', multiLine: true).firstMatch(pubspec)!.group(1)!;
    final nomes = RegExp(r'^  (\w+):', multiLine: true).allMatches(deps).map((m) => m.group(1)).toSet();
    expect(nomes, {'flutter', 'google_fonts', 'flutter_riverpod', 'material_ui', 'cupertino_ui', 'flutter_test'});
  });

  test('versão 1.116.0', () {
    expect(ssComponentesUiVersion, '1.117.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.117.0'));
  });
}
