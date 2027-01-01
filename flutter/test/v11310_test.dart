// v1.131.0 (minhasuite/issues#457): a escala de fontes de 6 degraus, a trava na CI e a seção no README.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('versão atual; seção da v1.131.0 no README acima da anterior e linha em Versões', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.141.0'));
    expect(ssComponentesUiVersion, '1.141.0');
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.131.0: a escala de fontes de 6 degraus'));
    expect(readme, contains('- `v1.131.0` ('));
    expect(readme.indexOf('## v1.131.0'), lessThan(readme.indexOf('## v1.130.0')));
    final secao = RegExp(r'## v1\.131\.0.*?(?=\n## v1\.130\.0)', dotAll: true).firstMatch(readme)!.group(0)!;
    for (final t in [
      'AppType.caption',
      '--ss-text-stat-num',
      'text-screen-title',
      'versão seguinte',
      'flutter analyze',
    ]) {
      expect(secao, contains(t));
    }
  });

  test('a CI roda a trava de fontes e o teste dela', () {
    final ci = File('../.github/workflows/ci.yml').readAsStringSync();
    expect(ci, contains('- run: python3 scripts/test_conferir_fontes.py\n'));
    expect(ci, contains('- run: scripts/conferir-fontes.sh\n'));
  });

  test('o tema usa os degraus: corpo 16, secundário 14, legenda 12, título 20', () {
    final t = AppTheme.light.textTheme;
    expect(t.bodyLarge!.fontSize, AppType.body);
    expect(t.bodyMedium!.fontSize, AppType.detail);
    expect(t.bodySmall!.fontSize, AppType.caption);
    expect(t.titleLarge!.fontSize, AppType.title);
    expect(t.headlineLarge!.fontSize, AppType.screenTitle);
  });
}
