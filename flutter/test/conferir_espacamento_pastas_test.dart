// v1.127.0 (minhasuite/issues#449, parte 3 da #447): as pastas de lib/src já migradas para o SsSpace ficam
// travadas em zero, para nenhum respiro solto voltar. Cada parte nova da migração acrescenta as pastas dela
// em [ssSpacePastasMigradas]; a raiz de lib/src tem o teste próprio (v11260_test).
import 'dart:io';

import 'package:componentes_ui/src/conferir_espacamento.dart';
import 'package:flutter_test/flutter_test.dart';

/// As pastas de lib/src que já estão na escala do SsSpace.
const List<String> ssSpacePastasMigradas = ['lib/src/v09', 'lib/src/v10', 'lib/src/v12', 'lib/src/v13'];

/// O teto de `// ss-space: ok` nas pastas da parte 3 (~10% dos achados de antes da migração).
const int _tetoExcecoesParte3 = 34;

void main() {
  for (final pasta in ssSpacePastasMigradas) {
    test('a trava não acusa nada em $pasta', () {
      expect(Directory(pasta).existsSync(), isTrue, reason: '$pasta não existe');
      final achados = ssSpaceConferirPasta(pasta);
      expect(achados, isEmpty, reason: 'fora da escala do SsSpace:\n${achados.join('\n')}');
    });
  }

  test('exceção só com motivo e no máximo $_tetoExcecoesParte3 nas pastas da parte 3', () {
    final marca = RegExp(r'//\s*ss-space:\s*ok\b(.*)$');
    final marcas = <String>[];
    for (final pasta in const ['lib/src/v09', 'lib/src/v10', 'lib/src/v12', 'lib/src/v13']) {
      final arquivos = Directory(pasta)
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));
      for (final f in arquivos) {
        final linhas = f.readAsLinesSync();
        for (var i = 0; i < linhas.length; i++) {
          final m = marca.firstMatch(linhas[i]);
          if (m == null) continue;
          marcas.add('${f.path}:${i + 1}');
          expect(m.group(1)!.trim().length, greaterThan(15), reason: '${f.path}:${i + 1} sem motivo claro');
        }
      }
    }
    expect(marcas.length, lessThanOrEqualTo(_tetoExcecoesParte3), reason: marcas.join('\n'));
  });
}
