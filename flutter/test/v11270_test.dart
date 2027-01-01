// v1.127.0 (minhasuite/issues#449, parte 3 da #447): as peças de lib/src/v09, v10, v12 e v13 na grade de 8 pelo
// SsSpace. A trava zerada nas pastas e o teto de exceções estão no conferir_espacamento_pastas_test; aqui, a versão,
// a seção do README e os degraus do SsSpace.nearest usados na migração.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('versão atual; seção da v1.127.0 no README e linha em Versões', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.139.0'));
    expect(ssComponentesUiVersion, '1.139.0');
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.127.0: as peças das pastas v09, v10, v12 e v13 do pacote Flutter na grade de 8'));
    expect(readme, contains('- `v1.127.0` ('));
    expect(readme, contains('ref: v1.139.0'));
    expect(readme, contains('Confira ao subir'));
    expect(readme.indexOf('## v1.127.0'), lessThan(readme.indexOf('## v1.126.0')));
  });

  test('a escala do SsSpace manda nos degraus usados na migração', () {
    expect(
      {
        for (final v in [3.0, 6.0, 10.0, 18.0, 20.0, 28.0]) v: SsSpace.nearest(v),
      },
      {
        3.0: SsSpace.fine,
        6.0: SsSpace.inGroup,
        10.0: SsSpace.betweenItems,
        18.0: SsSpace.standard,
        20.0: SsSpace.betweenGroups,
        28.0: SsSpace.betweenSections,
      },
    );
  });
}
