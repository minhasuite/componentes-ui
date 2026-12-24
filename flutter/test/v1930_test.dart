// v1.93.0 (minhasuite/issues#346): o ímã. SsMagnetic puxa o filho de leve para o mouse (até maxOffset em cada eixo)
// e volta ao centro ao sair; parado no toque, com reduzir movimento, com enabled: false e no SsButton(magnetic: true)
// desabilitado ou carregando.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {bool reduzir = false}) => MaterialApp(
  theme: AppTheme.light,
  locale: const Locale('pt', 'BR'),
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduzir),
    child: child!,
  ),
  home: Scaffold(body: Center(child: child)),
);

Widget _caixa() => const SizedBox(width: 160, height: 48, child: ColoredBox(color: AppColors.success));

/// O Transform do ímã: o que não mexe no toque (os do InkWell e do Material são outros).
Finder get _ima => find.descendant(
  of: find.byType(SsMagnetic),
  matching: find.byWidgetPredicate((w) => w is Transform && !w.transformHitTests),
);

/// O deslocamento desenhado pelo ímã (zero se não há Transform do ímã).
Offset _desloc(WidgetTester t) {
  if (_ima.evaluate().isEmpty) return Offset.zero;
  final m = t.widget<Transform>(_ima.first).transform.getTranslation();
  return Offset(m.x, m.y);
}

bool _temIma(WidgetTester t) => _ima.evaluate().isNotEmpty;

Future<TestGesture> _mouse(WidgetTester t, Offset onde) async {
  final g = await t.createGesture(kind: PointerDeviceKind.mouse);
  await g.addPointer(location: Offset.zero);
  addTearDown(g.removePointer);
  await g.moveTo(onde);
  await t.pump();
  return g;
}

void main() {
  group('SsMagnetic', () {
    testWidgets('mouse sobre o filho: puxa para o cursor, no máximo maxOffset', (t) async {
      await t.pumpWidget(_app(SsMagnetic(child: _caixa())));
      final r = t.getRect(find.byType(SsMagnetic));
      final g = await _mouse(t, r.center + const Offset(40, 12));
      final o = _desloc(t);
      expect(o.dx, greaterThan(0));
      expect(o.dy, greaterThan(0));
      expect(o.dx, lessThanOrEqualTo(6));
      expect(o.dy, lessThanOrEqualTo(6));

      // No canto: o máximo de cada eixo, nunca mais.
      await g.moveTo(r.topLeft + const Offset(1, 1));
      await t.pump();
      final canto = _desloc(t);
      expect(canto.dx, inInclusiveRange(-6, -5));
      expect(canto.dy, inInclusiveRange(-6, -5));

      // Só o desenho anda: o layout fica onde estava e o filho é pintado deslocado.
      expect(t.getRect(find.byType(SsMagnetic)), r);
      expect(t.getRect(find.byType(ColoredBox).last), r.shift(canto));
    });

    testWidgets('maxOffset limita o deslocamento', (t) async {
      await t.pumpWidget(_app(SsMagnetic(maxOffset: 3, child: _caixa())));
      final r = t.getRect(find.byType(SsMagnetic));
      await _mouse(t, r.bottomRight - const Offset(1, 1));
      final o = _desloc(t);
      expect(o.dx, inInclusiveRange(2.5, 3));
      expect(o.dy, inInclusiveRange(2.5, 3));
    });

    testWidgets('o cursor saiu: volta ao centro e assenta', (t) async {
      await t.pumpWidget(_app(SsMagnetic(child: _caixa())));
      final r = t.getRect(find.byType(SsMagnetic));
      final g = await _mouse(t, r.center + const Offset(60, 10));
      expect(_desloc(t), isNot(Offset.zero));
      await g.moveTo(r.bottomRight + const Offset(80, 80));
      await t.pump();
      await t.pumpAndSettle();
      expect(_desloc(t), Offset.zero);
    });

    testWidgets('reduzir movimento: parado, sem MouseRegion nem Transform', (t) async {
      await t.pumpWidget(_app(SsMagnetic(child: _caixa()), reduzir: true));
      final r = t.getRect(find.byType(SsMagnetic));
      await _mouse(t, r.center + const Offset(40, 12));
      expect(_temIma(t), isFalse);
      expect(_desloc(t), Offset.zero);
    });

    testWidgets('enabled: false: parado, sem MouseRegion nem Transform', (t) async {
      await t.pumpWidget(_app(SsMagnetic(enabled: false, child: _caixa())));
      final r = t.getRect(find.byType(SsMagnetic));
      await _mouse(t, r.center + const Offset(40, 12));
      expect(_temIma(t), isFalse);
      expect(_desloc(t), Offset.zero);
    });

    testWidgets('toque não desloca e o onPressed é chamado', (t) async {
      var toques = 0;
      await t.pumpWidget(_app(SsButton(label: 'Começar', expand: false, magnetic: true, onPressed: () => toques++)));
      final r = t.getRect(find.byType(SsMagnetic));
      final g = await t.startGesture(r.center + const Offset(30, 8), kind: PointerDeviceKind.touch);
      await g.moveBy(const Offset(4, 2));
      await t.pump();
      expect(_desloc(t), Offset.zero);
      await g.up();
      await t.pump();
      expect(toques, 1);
      expect(_desloc(t), Offset.zero);
      await t.pumpAndSettle();
    });

    testWidgets('caneta não desloca', (t) async {
      await t.pumpWidget(_app(SsMagnetic(child: _caixa())));
      final r = t.getRect(find.byType(SsMagnetic));
      final g = await t.createGesture(kind: PointerDeviceKind.stylus);
      await g.addPointer(location: Offset.zero);
      addTearDown(g.removePointer);
      await g.moveTo(r.center + const Offset(40, 12));
      await t.pump();
      expect(_desloc(t), Offset.zero);
    });

    testWidgets('com o mouse em cima, o clique chama o onPressed igual', (t) async {
      var toques = 0;
      await t.pumpWidget(_app(SsButton(label: 'Começar', expand: false, magnetic: true, onPressed: () => toques++)));
      final r = t.getRect(find.byType(SsMagnetic));
      final g = await _mouse(t, r.center + const Offset(20, 4));
      expect(_desloc(t), isNot(Offset.zero));
      await g.down(r.center + const Offset(20, 4));
      await g.up();
      await t.pumpAndSettle();
      expect(toques, 1);
    });
  });

  group('SsButton(magnetic:)', () {
    testWidgets('sem magnetic: nada muda (sem SsMagnetic)', (t) async {
      await t.pumpWidget(_app(SsButton(label: 'Salvar', expand: false, onPressed: () {})));
      expect(find.byType(SsMagnetic), findsNothing);
    });

    testWidgets('desabilitado (onPressed nulo): não desloca', (t) async {
      await t.pumpWidget(_app(const SsButton(label: 'Começar', expand: false, magnetic: true)));
      final r = t.getRect(find.byType(SsMagnetic));
      await _mouse(t, r.center + const Offset(30, 8));
      expect(_temIma(t), isFalse);
      expect(_desloc(t), Offset.zero);
    });

    testWidgets('carregando: não desloca', (t) async {
      await t.pumpWidget(
        _app(SsButton(label: 'Começar', expand: false, magnetic: true, loading: true, onPressed: () {})),
      );
      final r = t.getRect(find.byType(SsMagnetic));
      await _mouse(t, r.center + const Offset(30, 8));
      expect(_temIma(t), isFalse);
      expect(_desloc(t), Offset.zero);
    });

    testWidgets('ghost e onGradient também aceitam magnetic', (t) async {
      await t.pumpWidget(
        _app(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SsButton.ghost(label: 'Ver planos', expand: false, magnetic: true, onPressed: () {}),
              SsButton.onGradient(label: 'Começar', expand: false, magnetic: true, onPressed: () {}),
            ],
          ),
        ),
      );
      expect(find.byType(SsMagnetic), findsNWidgets(2));
    });
  });

  test('versão 1.116.0; seção no README, linha em Versões, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.117.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.117.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.93.0: botão ímã'));
    expect(readme, contains('- `v1.93.0` ('));
    expect(readme, contains('ref: v1.117.0'));
    expect(readme, contains('minhasuite/issues#346'));
    expect(File('../paridade.yml').readAsStringSync(), contains('SsMagnetic: "js:ss-magnet"'));
    final cat = File('test/catalogo_v1930.dart').readAsStringSync();
    for (final e in ["'parado'", "'puxado'", 'magnetic: true', "'Começar'"]) {
      expect(cat, contains(e));
    }
    expect(File('test/catalogo.dart').readAsStringSync(), contains('comV1930('));
    expect(File('lib/src/v1930/magnetic.dart').readAsStringSync(), isNot(contains('milliseconds:')));
  });
}
