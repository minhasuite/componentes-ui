// v1.116.0 · TV: as linhas do menu (SsMenuSwitch, SsMenuRow) com o anel e o OK pelo D-pad, o SsIconButton que avisa
// o foco (onFocusChange) e o SsKeyWake (a primeira tecla só acorda o quiosque escurecido).
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child) => MaterialApp(
  theme: AppTheme.build(Brightness.light, brand: SsBrand.ambar),
  locale: const Locale('pt'),
  supportedLocales: const [Locale('pt')],
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  builder: (_, c) => SsBackKey(child: c!),
  home: Scaffold(body: child),
);

Finder get _rings =>
    find.byWidgetPredicate((w) => w is CustomPaint && w.foregroundPainter?.runtimeType.toString() == '_RingPainter');

Future<void> _key(WidgetTester t, LogicalKeyboardKey k) async {
  await (k == LogicalKeyboardKey.goBack
      ? t.sendKeyEvent(k, physicalKey: PhysicalKeyboardKey.browserBack, platform: 'web')
      : t.sendKeyEvent(k));
  await t.pump();
}

class _Wake extends StatefulWidget {
  const _Wake({required this.log});
  final List<String> log;
  @override
  State<_Wake> createState() => _WakeState();
}

class _WakeState extends State<_Wake> {
  var asleep = false;
  void sleep(bool v) => setState(() => asleep = v);
  @override
  Widget build(BuildContext context) => SsKeyWake(
    asleep: asleep,
    onKey: () => widget.log.add('uso'),
    onWake: () {
      widget.log.add('acordou');
      setState(() => asleep = false);
    },
    child: Column(
      children: [
        SsButton(label: 'Um', autofocus: true, onPressed: () => widget.log.add('um')),
        SsButton(label: 'Dois', onPressed: () => widget.log.add('dois')),
      ],
    ),
  );
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  tearDown(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic);

  test('versão 1.116.0', () {
    expect(ssComponentesUiVersion, '1.116.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.116.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.116.0'));
    expect(readme, contains('ref: v1.116.0'));
    expect(File('../paridade.yml').readAsStringSync(), contains('SsKeyWake:'));
  });

  testWidgets('SsMenuSwitch e SsMenuRow: o D-pad para na linha (uma parada só), o anel aparece e o OK muda', (t) async {
    final log = <String>[];
    var on = false;
    await t.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, set) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SsButton(label: 'Topo', autofocus: true, onPressed: () {}),
              SsMenuSwitch(label: 'Modo quiosque', value: on, onChanged: (v) => set(() => on = v)),
              SsMenuRow(SsMenuItem(Icons.sensors_rounded, 'Movimento', onTap: () => log.add('linha'))),
              const SsMenuCard(child: Text('Livre')),
            ],
          ),
        ),
      ),
    );
    await t.pump();
    await _key(t, LogicalKeyboardKey.arrowDown);
    expect(_rings, findsOneWidget);
    expect(find.ancestor(of: _rings, matching: find.byType(SsMenuSwitch)), findsOneWidget);
    await _key(t, LogicalKeyboardKey.select);
    expect(on, isTrue);
    await _key(t, LogicalKeyboardKey.select);
    expect(on, isFalse);
    // A chave de dentro não é uma segunda parada: a próxima seta já vai à linha de baixo.
    await _key(t, LogicalKeyboardKey.arrowDown);
    expect(find.ancestor(of: _rings, matching: find.byType(SsMenuRow)), findsOneWidget);
    await _key(t, LogicalKeyboardKey.enter);
    expect(log, ['linha']);
    // Pelo D-pad o foco fica na linha depois do OK (no toque ele solta, como na v0.24).
    expect(find.ancestor(of: _rings, matching: find.byType(SsMenuRow)), findsOneWidget);
    // O cartão sem toque fica sem anel.
    expect(find.descendant(of: find.byType(SsMenuCard).last, matching: _rings), findsNothing);
  });

  testWidgets('SsIconButton(onFocusChange:) avisa quando ganha e perde o foco', (t) async {
    final focos = <bool>[];
    await t.pumpWidget(
      _app(
        Column(
          children: [
            SsButton(label: 'Um', autofocus: true, onPressed: () {}),
            SsIconButton(
              icon: Icons.fullscreen_exit_rounded,
              tooltip: 'Sair',
              onFocusChange: focos.add,
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
    await t.pump();
    await _key(t, LogicalKeyboardKey.arrowDown);
    await _key(t, LogicalKeyboardKey.arrowUp);
    expect(focos, [true, false]);
  });

  testWidgets('SsKeyWake: dormindo, a primeira tecla só acorda; acordado, a tecla segue para o foco', (t) async {
    final log = <String>[];
    await t.pumpWidget(_app(_Wake(log: log)));
    await t.pump();
    await _key(t, LogicalKeyboardKey.arrowDown); // foco no Dois
    expect(log, ['uso']);
    final s = t.state<_WakeState>(find.byType(_Wake));
    s.sleep(true);
    await t.pump();
    log.clear();
    // OK dormindo: acorda, não aciona o Dois.
    await _key(t, LogicalKeyboardKey.select);
    await t.pump();
    expect(log, ['uso', 'acordou']);
    expect(s.asleep, isFalse);
    // O foco voltou ao Dois e o próximo OK o aciona.
    await _key(t, LogicalKeyboardKey.select);
    expect(log.last, 'dois');
    // Seta dormindo não move o foco; Voltar dormindo não volta.
    for (final k in [LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.goBack]) {
      s.sleep(true);
      await t.pump();
      log.clear();
      await _key(t, k);
      await t.pump();
      expect(log.where((e) => e == 'acordou'), hasLength(1));
      await _key(t, LogicalKeyboardKey.select);
      expect(log.last, 'dois', reason: 'o foco não saiu do Dois com $k');
    }
    expect(find.byType(_Wake), findsOneWidget, reason: 'o Voltar dormindo não fechou a tela');
  });

  testWidgets('SsKeyWake: acordado por toque, o foco volta na hora', (t) async {
    final log = <String>[];
    await t.pumpWidget(_app(_Wake(log: log)));
    await t.pump();
    await _key(t, LogicalKeyboardKey.arrowDown);
    final s = t.state<_WakeState>(find.byType(_Wake));
    s.sleep(true);
    await t.pump();
    s.sleep(false);
    await t.pump();
    await t.pump();
    await _key(t, LogicalKeyboardKey.select);
    expect(log.last, 'dois');
  });

  testWidgets(
    'SsFocusEdge: a seta que não acha nada na rota de dentro vai ao alvo de fora (e o campo fica com a seta)',
    (t) async {
      final sair = FocusNode(debugLabel: 'sair');
      addTearDown(sair.dispose);
      final log = <String>[];
      await t.pumpWidget(
        _app(
          Stack(
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 80),
                child: SsFocusEdge(
                  targets: {TraversalDirection.down: sair},
                  // Uma rota de dentro: o escopo dela para a seta na borda (o padrão do Navigator).
                  child: Navigator(
                    onGenerateRoute: (_) => MaterialPageRoute<void>(
                      builder: (_) => Column(
                        children: [
                          SsButton(label: 'Um', autofocus: true, onPressed: () {}),
                          SsButton(label: 'Dois', onPressed: () {}),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 8,
                bottom: 8,
                child: SsIconButton(
                  icon: Icons.fullscreen_exit_rounded,
                  tooltip: 'Sair',
                  focusNode: sair,
                  onPressed: () => log.add('sair'),
                ),
              ),
            ],
          ),
        ),
      );
      await t.pump();
      await _key(t, LogicalKeyboardKey.arrowDown); // Dois
      expect(sair.hasPrimaryFocus, isFalse);
      await _key(t, LogicalKeyboardKey.arrowDown); // nada abaixo na rota: o botão de fora
      await t.pump();
      expect(sair.hasPrimaryFocus, isTrue);
      expect(_rings, findsOneWidget);
      await _key(t, LogicalKeyboardKey.select);
      expect(log, ['sair']);
    },
  );
}
