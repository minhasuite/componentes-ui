// v1.25.0: efeitos dos componentes de painel (minhasuite/issues#87): transição da SsSparkline ao trocar os
// dados, hover do SsStatCard/SsKpiCard com onTap e entrada em cascata do SsMasonry.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {bool reduce = false, bool dark = false}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  themeAnimationDuration: Duration.zero,
  theme: dark ? AppTheme.dark : AppTheme.light,
  locale: const Locale('pt'),
  supportedLocales: const [Locale('pt'), Locale('en'), Locale('es')],
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  builder: (context, c) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
    child: c!,
  ),
  home: Scaffold(
    body: Center(child: SizedBox(width: 360, child: child)),
  ),
);

List<double> _mostra(WidgetTester t) => (t.state(find.byType(SsSparkline)) as SsChartTransition).chartShown.first;

/// Há, dentro de [de], uma caixa pintada com a sombra [sombra]?
bool _temSombra(WidgetTester t, Finder de, List<BoxShadow> sombra) => t
    .widgetList<DecoratedBox>(find.descendant(of: de, matching: find.byType(DecoratedBox)))
    .any((b) => b.decoration is BoxDecoration && listEquals((b.decoration as BoxDecoration).boxShadow, sombra));

Future<TestGesture> _mouseEm(WidgetTester t, Finder alvo) async {
  final g = await t.createGesture(kind: PointerDeviceKind.mouse);
  await g.addPointer(location: Offset.zero);
  addTearDown(g.removePointer);
  await t.pump();
  await g.moveTo(t.getCenter(alvo));
  await t.pumpAndSettle();
  return g;
}

void main() {
  test('versão 1.114.0', () {
    expect(ssComponentesUiVersion, '1.114.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.114.0'));
  });

  group('SsSparkline', () {
    testWidgets('trocar a série no meio do caminho mostra o valor intermediário', (t) async {
      await t.pumpWidget(_app(const SsSparkline([10, 20, 30])));
      await t.pumpAndSettle();
      await t.pumpWidget(_app(const SsSparkline([30, 20, 10])));
      await t.pump(const Duration(milliseconds: 260));
      final m = _mostra(t);
      expect(m[0], inExclusiveRange(10, 30));
      expect(m[1], 20);
      expect(m[2], inExclusiveRange(10, 30));
      await t.pumpAndSettle();
      expect(_mostra(t), [30, 20, 10]);
    });

    testWidgets('com movimento reduzido o valor novo aparece no primeiro frame', (t) async {
      await t.pumpWidget(_app(const SsSparkline([10, 20, 30]), reduce: true));
      await t.pumpAndSettle();
      await t.pumpWidget(_app(const SsSparkline([30, 20, 10]), reduce: true));
      expect(_mostra(t), [30, 20, 10]);
    });

    testWidgets('outro número de pontos troca direto', (t) async {
      await t.pumpWidget(_app(const SsSparkline([10, 20, 30])));
      await t.pumpAndSettle();
      await t.pumpWidget(_app(const SsSparkline([5, 6, 7, 8])));
      await t.pump(const Duration(milliseconds: 100));
      expect(_mostra(t), [5, 6, 7, 8]);
    });
  });

  group('hover dos cards de painel', () {
    for (final dark in [false, true]) {
      final sombra = dark ? AppShadows.hoverDark : AppShadows.hover;
      testWidgets('SsStatCard com onTap: o mouse em cima dá a sombra de hover e sobe (${dark ? 'escuro' : 'claro'})', (
        t,
      ) async {
        await t.pumpWidget(
          _app(
            SsStatCard(label: 'Receitas', value: r'R$ 10,00', onTap: () {}),
            dark: dark,
          ),
        );
        await t.pumpAndSettle();
        final card = find.byType(SsStatCard);
        expect(_temSombra(t, card, sombra), isFalse);
        final antes = t.getTopLeft(find.byType(SsPressable));
        await _mouseEm(t, card);
        expect(_temSombra(t, card, sombra), isTrue);
        expect(t.getTopLeft(find.byType(SsPressable)).dy, closeTo(antes.dy - 2, .01));
      });
    }

    testWidgets('SsStatCard sem onTap: nada muda com o mouse', (t) async {
      await t.pumpWidget(_app(const SsStatCard(label: 'Receitas', value: r'R$ 10,00')));
      await t.pumpAndSettle();
      final card = find.byType(SsStatCard);
      await _mouseEm(t, card);
      expect(_temSombra(t, card, AppShadows.hover), isFalse);
      expect(
        find.descendant(of: card, matching: find.byType(MouseRegion)).evaluate().where((e) {
          return (e.widget as MouseRegion).cursor == SystemMouseCursors.click;
        }),
        isEmpty,
      );
    });

    testWidgets('SsKpiCard com onTap ganha o hover', (t) async {
      await t.pumpWidget(_app(SsKpiCard(label: 'Despesas', value: r'R$ 5,00', onTap: () {})));
      await t.pumpAndSettle();
      await _mouseEm(t, find.byType(SsKpiCard));
      expect(_temSombra(t, find.byType(SsKpiCard), AppShadows.hover), isTrue);
    });

    testWidgets('SsKpiCard sem onTap: nada muda com o mouse', (t) async {
      await t.pumpWidget(_app(const SsKpiCard(label: 'Despesas', value: r'R$ 5,00')));
      await t.pumpAndSettle();
      await _mouseEm(t, find.byType(SsKpiCard));
      expect(_temSombra(t, find.byType(SsKpiCard), AppShadows.hover), isFalse);
    });

    testWidgets('movimento reduzido: só a sombra, sem subir', (t) async {
      await t.pumpWidget(_app(SsStatCard(label: 'Receitas', value: r'R$ 10,00', onTap: () {}), reduce: true));
      await t.pumpAndSettle();
      final antes = t.getTopLeft(find.byType(SsPressable));
      await _mouseEm(t, find.byType(SsStatCard));
      expect(_temSombra(t, find.byType(SsStatCard), AppShadows.hover), isTrue);
      expect(t.getTopLeft(find.byType(SsPressable)), antes);
    });
  });

  group('SsMasonry', () {
    const cards = [Text('a'), Text('b'), Text('c')];

    testWidgets('entra em cascata: cada filho num SsReveal com o índice', (t) async {
      await t.pumpWidget(_app(const SsMasonry(children: cards)));
      final reveals = t.widgetList<SsReveal>(find.byType(SsReveal)).toList();
      expect(reveals.map((r) => r.index), [0, 1, 2]);
      await t.pumpAndSettle();
    });

    testWidgets('stagger: false não tem SsReveal', (t) async {
      await t.pumpWidget(_app(const SsMasonry(stagger: false, children: cards)));
      expect(find.byType(SsReveal), findsNothing);
      expect(find.text('b'), findsOneWidget);
    });
  });
}
