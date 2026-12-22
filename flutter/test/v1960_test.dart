// v1.96.0 (minhasuite/issues#347): o destaque do seletor de abas desliza em todos os casos. No app o SsSegmented e o
// SsNavBar já animavam; aqui a conferência: com Reduzir movimento a pílula nasce na opção nova já no 1º quadro, sem
// animar; sem ele desliza (posições intermediárias) e assenta no alvo; troca no meio continua de onde está, sem
// teleporte; claro, escuro e onDark. Sem mudança em lib/ (a conferência não achou defeito).
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _periodos = [('dia', 'Dia'), ('semana', 'Semana'), ('mes', 'Mês'), ('ano', 'Ano')];

Widget _app(Widget child, {bool reduzir = false, bool escuro = false}) => MaterialApp(
  theme: escuro ? AppTheme.dark : AppTheme.light,
  locale: const Locale('pt', 'BR'),
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduzir),
    child: child!,
  ),
  home: Scaffold(
    body: Center(child: SizedBox(width: 360, child: child)),
  ),
);

Widget _seg(String v, {bool onDark = false}) =>
    SsSegmented<String>(segments: _periodos, value: v, onChanged: (_) {}, onDark: onDark);

/// A pílula: a caixa decorada dentro do SsSlidingIndicator.
Rect _pilula(WidgetTester t) =>
    t.getRect(find.descendant(of: find.byType(SsSlidingIndicator), matching: find.byType(DecoratedBox)).first);

/// O retângulo do segmento [rotulo] (a vaga onde a pílula assenta).
Rect _vaga(WidgetTester t, String rotulo) =>
    t.getRect(find.ancestor(of: find.text(rotulo), matching: find.byType(Expanded)).first);

void main() {
  for (final escuro in [false, true]) {
    final tema = escuro ? 'escuro' : 'claro';

    testWidgets('SsSegmented ($tema): com disableAnimations a pílula já está na opção nova no 1º pump', (t) async {
      await t.pumpWidget(_app(_seg('dia'), reduzir: true, escuro: escuro));
      await t.pumpAndSettle();
      final dia = _pilula(t);
      await t.pumpWidget(_app(_seg('ano'), reduzir: true, escuro: escuro));
      await t.pump();
      final ano = _vaga(t, 'Ano');
      expect(_pilula(t).center.dx, closeTo(ano.center.dx, 1));
      expect(_pilula(t).width, closeTo(dia.width, 1), reason: 'sem esticar');
      // Nada mais anda: o que segue rodando é só a troca de cor do texto (cross-fade, não movimento).
      final primeiro = _pilula(t);
      await t.pump(SsMotion.indicator ~/ 2);
      expect(_pilula(t), primeiro);
    });

    testWidgets('SsSegmented ($tema): sem reduzir, desliza por posições intermediárias e assenta no alvo', (t) async {
      await t.pumpWidget(_app(_seg('dia'), escuro: escuro));
      await t.pumpAndSettle();
      final de = _pilula(t).center.dx;
      await t.pumpWidget(_app(_seg('ano'), escuro: escuro));
      await t.pump();
      await t.pump(SsMotion.indicator ~/ 4);
      final meio = _pilula(t).center.dx;
      expect(meio, greaterThan(de + 4));
      expect(meio, lessThan(_vaga(t, 'Ano').center.dx - 4));
      expect(t.hasRunningAnimations, isTrue);
      await t.pumpAndSettle();
      expect(_pilula(t).center.dx, closeTo(_vaga(t, 'Ano').center.dx, 1));
    });

    testWidgets('SsSegmented ($tema): troca no meio continua de onde a pílula está (sem teleporte)', (t) async {
      await t.pumpWidget(_app(_seg('dia'), escuro: escuro));
      await t.pumpAndSettle();
      await t.pumpWidget(_app(_seg('ano'), escuro: escuro));
      await t.pump();
      await t.pump(SsMotion.indicator ~/ 3);
      final antes = _pilula(t).center.dx;
      await t.pumpWidget(_app(_seg('semana'), escuro: escuro));
      await t.pump();
      // No 1º quadro da troca nova a pílula ainda está (quase) onde estava, não em Dia nem em Semana.
      expect(_pilula(t).center.dx, closeTo(antes, 6));
      await t.pumpAndSettle();
      expect(_pilula(t).center.dx, closeTo(_vaga(t, 'Semana').center.dx, 1));
    });
  }

  testWidgets('SsSegmented onDark: desliza e, com reduzir, aparece direto', (t) async {
    await t.pumpWidget(_app(_seg('dia', onDark: true)));
    await t.pumpAndSettle();
    final de = _pilula(t).center.dx;
    await t.pumpWidget(_app(_seg('mes', onDark: true)));
    await t.pump();
    await t.pump(SsMotion.indicator ~/ 4);
    expect(_pilula(t).center.dx, greaterThan(de + 4));
    await t.pumpAndSettle();
    expect(_pilula(t).center.dx, closeTo(_vaga(t, 'Mês').center.dx, 1));
    await t.pumpWidget(_app(_seg('ano', onDark: true), reduzir: true));
    await t.pump();
    expect(_pilula(t).center.dx, closeTo(_vaga(t, 'Ano').center.dx, 1));
  });

  group('SsNavBar', () {
    const abas = [
      SsNavItem(Icons.home_outlined, 'Início', activeIcon: Icons.home_rounded),
      SsNavItem(Icons.receipt_long_outlined, 'Pedidos', activeIcon: Icons.receipt_long_rounded),
      SsNavItem(Icons.people_alt_outlined, 'Clientes', activeIcon: Icons.people_alt_rounded),
    ];
    Widget barra(int i, {bool reduzir = false, bool escuro = false}) => MaterialApp(
      theme: escuro ? AppTheme.dark : AppTheme.light,
      localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduzir),
        child: child!,
      ),
      home: Scaffold(
        extendBody: true,
        body: const SizedBox.expand(),
        bottomNavigationBar: SsNavBar(items: abas, currentIndex: i, onTap: (_) {}),
      ),
    );

    // O círculo da aba atual (o Container redondo com anel).
    Rect circulo(WidgetTester t) => t.getRect(
      find
          .descendant(
            of: find.byType(SsNavBar),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Container &&
                  w.decoration is BoxDecoration &&
                  (w.decoration! as BoxDecoration).shape == BoxShape.circle &&
                  (w.decoration! as BoxDecoration).border != null,
            ),
          )
          .first,
    );

    for (final escuro in [false, true]) {
      testWidgets('anima a troca de aba (${escuro ? 'escuro' : 'claro'}) e, com reduzir, não anima', (t) async {
        await t.pumpWidget(barra(0, escuro: escuro));
        await t.pumpAndSettle();
        final inicio = circulo(t).center;
        await t.pumpWidget(barra(2, escuro: escuro));
        await t.pump();
        await t.pump(SsMotion.indicator ~/ 2);
        final meio = circulo(t).center;
        await t.pumpAndSettle();
        final fim = circulo(t).center;
        expect(fim.dx, greaterThan(inicio.dx + 50));
        expect(meio.dx, inExclusiveRange(inicio.dx + 2, fim.dx + 30), reason: 'no meio do pulo');
        expect((meio - fim).distance, greaterThan(2));
        // Reduzir movimento: já no 1º quadro o círculo está na aba nova e não anda mais.
        await t.pumpWidget(barra(1, reduzir: true, escuro: escuro));
        await t.pump();
        final direto = circulo(t);
        await t.pump(SsMotion.indicator ~/ 2);
        expect(circulo(t), direto);
        expect(direto.center.dx, inExclusiveRange(inicio.dx + 10, fim.dx - 10));
        await t.pumpAndSettle();
        expect(circulo(t).center.dx, closeTo(direto.center.dx, .5));
        expect(t.takeException(), isNull);
      });
    }
  });

  test('versão 1.102.0; seção no README, linha em Versões, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.102.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.102.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.96.0: o destaque do seletor de abas desliza'));
    expect(readme, contains('- `v1.96.0` ('));
    expect(readme, contains('ref: v1.102.0'));
    expect(readme, contains('minhasuite/issues#347'));
    final par = File('../paridade.yml').readAsStringSync();
    expect(par, contains('SsSegmented: "Ss::SegmentedComponent"'));
    expect(par, contains('v1.96.0: sem par novo'));
    final cat = File('test/catalogo_v1960.dart').readAsStringSync();
    for (final e in ["'Dia'", "'Semana'", "'Mês'", "'Ano'", 'SsSegmented<String>(', 'SsNavBar(', "'deslizando'"]) {
      expect(cat, contains(e));
    }
    expect(File('test/catalogo.dart').readAsStringSync(), contains('comV1960('));
  });
}
