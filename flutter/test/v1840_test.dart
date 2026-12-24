// v1.84.0 · a troca de tema em círculo (minhasuite/issues#334): o SsThemeReveal captura a tela, troca o tema e abre o
// novo num círculo a partir do toque; com "Reduzir movimento" troca direto; um toque no meio recomeça sem deixar a
// captura presa; sem o SsThemeReveal o SsAppearancePanel e o SsMenuView trocam como antes.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

SsAppearanceController _controlador([ThemeMode modo = ThemeMode.light]) => SsAppearanceController(
  brand: SsBrand.violeta,
  read: () async => null,
  write: (_) async {},
  initial: SsAppearance(themeMode: modo),
);

/// O app como os produtos montam: o MaterialApp ouve o controlador e o SsThemeReveal fica no `builder`.
Widget _app(SsAppearanceController c, {bool revelacao = true, bool semMov = false, Widget? corpo}) => ListenableBuilder(
  listenable: c,
  builder: (_, _) => MaterialApp(
    theme: c.theme(Brightness.light),
    darkTheme: c.theme(Brightness.dark),
    themeMode: c.value.themeMode,
    builder: (ctx, child) {
      Widget w = child!;
      if (revelacao) w = SsThemeReveal(child: w);
      if (semMov) w = MediaQuery(data: MediaQuery.of(ctx).copyWith(disableAnimations: true), child: w);
      return w;
    },
    home: Scaffold(
      body: corpo ?? SingleChildScrollView(child: SsAppearancePanel(controller: c)),
    ),
  ),
);

Widget _menu(SsAppearanceController c) => SsMenuView(
  name: 'Ana',
  email: 'ana@exemplo.com',
  sections: const [],
  onLogout: () {},
  themeMode: c.value.themeMode,
  onThemeMode: (m) => c.set(c.value.copyWith(themeMode: m)),
  appearanceOpen: true,
);

Finder get _captura => find.descendant(of: find.byType(SsThemeReveal), matching: find.byType(RawImage));

SsThemeRevealState _estado(WidgetTester t) => t.state<SsThemeRevealState>(find.byType(SsThemeReveal));

Brightness _brilho(WidgetTester t) => Theme.of(t.element(find.byType(Scaffold))).brightness;

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('claro → escuro: a captura do tema antigo fica por cima com o furo e some no fim, no tema novo', (
    t,
  ) async {
    final c = _controlador();
    await t.pumpWidget(_app(c));
    await t.pumpAndSettle();
    expect(_brilho(t), Brightness.light);

    await t.tap(find.text('Escuro'));
    await t.pump();
    expect(c.value.themeMode, ThemeMode.dark, reason: 'a troca roda logo depois da captura');
    expect(_estado(t).revealing, isTrue);
    expect(_captura, findsOneWidget);
    expect(find.descendant(of: find.byType(SsThemeReveal), matching: find.byType(ClipPath)), findsWidgets);
    // A captura não recebe toque (IgnorePointer acima dela).
    expect(
      find.ancestor(of: _captura, matching: find.byWidgetPredicate((w) => w is IgnorePointer && w.ignoring)),
      findsWidgets,
    );

    await t.pump(SsMotion.long ~/ 2);
    expect(_captura, findsOneWidget, reason: 'no meio do círculo a captura continua');

    await t.pumpAndSettle();
    expect(_estado(t).revealing, isFalse);
    expect(_captura, findsNothing);
    expect(_brilho(t), Brightness.dark);
  });

  testWidgets('escuro → claro também revela em círculo', (t) async {
    final c = _controlador(ThemeMode.dark);
    await t.pumpWidget(_app(c));
    await t.pumpAndSettle();
    await t.tap(find.text('Claro'));
    await t.pump();
    expect(_estado(t).revealing, isTrue);
    await t.pumpAndSettle();
    expect(_captura, findsNothing);
    expect(_brilho(t), Brightness.light);
  });

  testWidgets('Reduzir movimento: troca no primeiro quadro, sem captura', (t) async {
    final c = _controlador();
    await t.pumpWidget(_app(c, semMov: true));
    await t.pumpAndSettle();
    await t.tap(find.text('Escuro'));
    await t.pump();
    expect(c.value.themeMode, ThemeMode.dark);
    expect(_estado(t).revealing, isFalse);
    expect(_captura, findsNothing);
    await t.pumpAndSettle();
    expect(_brilho(t), Brightness.dark);
  });

  testWidgets('Sistema com o sistema no mesmo brilho: troca direto, sem círculo', (t) async {
    t.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    final c = _controlador();
    await t.pumpWidget(_app(c));
    await t.pumpAndSettle();
    await t.tap(find.text('Sistema'));
    await t.pump();
    expect(c.value.themeMode, ThemeMode.system);
    expect(_captura, findsNothing);
  });

  testWidgets('OLED não anima (só claro ↔ escuro)', (t) async {
    final c = _controlador(ThemeMode.dark);
    await t.pumpWidget(_app(c));
    await t.pumpAndSettle();
    await t.tap(find.byType(SsSwitchRow));
    await t.pump();
    expect(c.value.oled, isTrue);
    expect(_captura, findsNothing);
  });

  testWidgets('toque no meio da animação: recomeça, termina no último tema e não deixa a captura presa', (t) async {
    final c = _controlador();
    await t.pumpWidget(_app(c));
    await t.pumpAndSettle();
    await t.tap(find.text('Escuro'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(_estado(t).revealing, isTrue);
    // A captura é IgnorePointer: o toque chega ao seletor por baixo.
    await t.tap(find.text('Claro'));
    await t.pump();
    expect(c.value.themeMode, ThemeMode.light);
    expect(_captura, findsOneWidget, reason: 'uma captura só (a anterior foi solta)');
    await t.pump(const Duration(milliseconds: 150));
    expect(_estado(t).revealing, isTrue, reason: 'a 2ª revelação recomeçou do zero');
    await t.pumpAndSettle();
    expect(_estado(t).revealing, isFalse);
    expect(_captura, findsNothing);
    expect(_brilho(t), Brightness.light);
  });

  testWidgets('reveal pela API: origem global, change chamado depois da captura e Future que termina', (t) async {
    var claro = true;
    late StateSetter troca;
    await t.pumpWidget(
      StatefulBuilder(
        builder: (context, set) {
          troca = set;
          return MaterialApp(
            theme: claro ? AppTheme.light : AppTheme.dark,
            builder: (_, child) => SsThemeReveal(child: child!),
            home: const Scaffold(body: SizedBox.expand()),
          );
        },
      ),
    );
    await t.pumpAndSettle();
    final s = _estado(t);
    var revelandoNaTroca = false;
    var terminou = false;
    s
        .reveal(
          origin: const Offset(10, 10),
          change: () {
            revelandoNaTroca = s.revealing;
            troca(() => claro = false);
          },
        )
        .then((_) => terminou = true);
    await t.pump();
    expect(revelandoNaTroca, isTrue, reason: 'a captura vem antes da troca');
    await t.pumpAndSettle();
    expect(terminou, isTrue);
    expect(s.revealing, isFalse);
    expect(_brilho(t), Brightness.dark);
  });

  testWidgets('change que lança erro: a captura sai da tela e o erro chega a quem chamou', (t) async {
    await t.pumpWidget(
      MaterialApp(
        builder: (_, child) => SsThemeReveal(child: child!),
        home: const Scaffold(body: SizedBox.expand()),
      ),
    );
    await t.pumpAndSettle();
    final s = _estado(t);
    Object? erro;
    await s.reveal(origin: const Offset(10, 10), change: () => throw StateError('falhou')).catchError((Object e) {
      erro = e;
    });
    await t.pump();
    expect(erro, isA<StateError>());
    expect(s.revealing, isFalse);
    expect(_captura, findsNothing);
  });

  testWidgets('SsMenuView(onThemeMode:) com o SsThemeReveal: revela; sem ele, troca como antes', (t) async {
    final c = _controlador();
    await t.pumpWidget(
      _app(
        c,
        corpo: ListenableBuilder(listenable: c, builder: (_, _) => _menu(c)),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Escuro'));
    await t.pump();
    expect(c.value.themeMode, ThemeMode.dark);
    expect(_captura, findsOneWidget);
    await t.pumpAndSettle();
    expect(_captura, findsNothing);
    expect(_brilho(t), Brightness.dark);

    final d = _controlador();
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(
      _app(
        d,
        revelacao: false,
        corpo: ListenableBuilder(listenable: d, builder: (_, _) => _menu(d)),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Escuro'));
    await t.pump();
    expect(d.value.themeMode, ThemeMode.dark);
    expect(find.byType(SsThemeReveal), findsNothing);
    expect(find.byType(RawImage), findsNothing);
    await t.pumpAndSettle();
    expect(_brilho(t), Brightness.dark);
  });

  testWidgets('SsAppearancePanel sem o SsThemeReveal: troca na hora, como antes', (t) async {
    final c = _controlador();
    await t.pumpWidget(_app(c, revelacao: false));
    await t.pumpAndSettle();
    await t.tap(find.text('Escuro'));
    await t.pump();
    expect(c.value.themeMode, ThemeMode.dark);
    expect(find.byType(RawImage), findsNothing);
    await t.pumpAndSettle();
    expect(_brilho(t), Brightness.dark);
  });

  test('versão 1.113.0; seção no README, linha em Versões, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.113.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.113.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.84.0: troca de tema em círculo'));
    expect(readme, contains('- `v1.84.0` ('));
    expect(File('../paridade.yml').readAsStringSync(), contains('SsThemeReveal: "js:ss-theme"'));
    expect(File('test/catalogo.dart').readAsStringSync(), contains('comV1840('));
  });
}
