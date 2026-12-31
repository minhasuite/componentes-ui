// v1.130.0 (minhasuite/issues#445): o botão primário com o acento sólido (texto branco ≥ 4,5:1 também no escuro) e
// o texto do selo ghost em ink2.
import 'dart:io';
import 'dart:math' as math;

import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

double _luz(Color c) {
  double canal(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * canal(c.r) + 0.7152 * canal(c.g) + 0.0722 * canal(c.b);
}

double _contraste(Color a, Color b) {
  final la = _luz(a), lb = _luz(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

Widget _app(Brightness b, Widget child) => MaterialApp(
  theme: b == Brightness.dark ? AppTheme.dark : AppTheme.light,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  test('versão 1.130.0; seção no README e linha em Versões', () {
    expect(ssComponentesUiVersion, '1.133.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.133.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.130.0: contraste do botão primário no escuro'));
    expect(readme, contains('- `v1.130.0` ('));
    expect(readme, contains('ref: v1.133.0'));
    expect(readme.indexOf('## v1.130.0'), lessThan(readme.indexOf('## v1.129.0')));
  });

  for (final b in Brightness.values) {
    testWidgets('SsButton primário: fundo no accentSolid e texto branco ≥ 4,5:1 (${b.name})', (tester) async {
      await tester.pumpWidget(_app(b, SsButton(label: 'Ciente', expand: false, onPressed: () {})));
      final c = SsColors.of(tester.element(find.text('Ciente')));
      final fundo = tester
          .widgetList<Material>(find.ancestor(of: find.text('Ciente'), matching: find.byType(Material)))
          .first
          .color;
      expect(fundo, c.accentSolid);
      expect(_contraste(c.accentSolid, AppColors.onDark), greaterThanOrEqualTo(4.5));
    });

    testWidgets('SsBadge ghost: texto em ink2, ≥ 4,5:1 sobre o ghostSoft (${b.name})', (tester) async {
      await tester.pumpWidget(_app(b, const SsBadge('2 ligados', variant: SsBadgeVariant.ghost)));
      final c = SsColors.of(tester.element(find.text('2 ligados')));
      expect(tester.widget<Text>(find.text('2 ligados')).style?.color, c.ink2);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
}
