// v1.126.0 (minhasuite/issues#448, parte 2 da #447): as peças da raiz de lib/src na grade de 8 pelo SsSpace.
// A trava zera nos .dart da raiz (as subpastas ficam para as próximas partes), as exceções são poucas e com
// motivo, e os padrões públicos que mudaram estão no README.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:componentes_ui/src/conferir_espacamento.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// Os .dart da raiz de lib/src, sem os gerados (o paletas.g.dart não tem respiro).
List<File> _raiz() =>
    Directory('lib/src')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

void main() {
  test('a trava não acusa nada nos .dart da raiz de lib/src', () {
    final achados = [for (final f in _raiz()) ...ssSpaceConferirPasta(f.path)];
    expect(achados, isEmpty, reason: achados.join('\n'));
  });

  test('exceção só com motivo e no máximo 15 na raiz', () {
    final marca = RegExp(r'//\s*ss-space:\s*ok\b(.*)$');
    final marcas = <String>[];
    for (final f in _raiz()) {
      // A ferramenta e a escala só citam a marca na documentação.
      if (f.path.endsWith('conferir_espacamento.dart') || f.path.endsWith('/space.dart')) continue;
      final linhas = f.readAsLinesSync();
      for (var i = 0; i < linhas.length; i++) {
        final m = marca.firstMatch(linhas[i]);
        if (m == null) continue;
        marcas.add('${f.path}:${i + 1}');
        expect(m.group(1)!.trim().length, greaterThan(10), reason: '${f.path}:${i + 1} sem motivo');
      }
    }
    expect(marcas.length, lessThanOrEqualTo(15), reason: marcas.join('\n'));
  });

  test('o padding padrão da folha está na grade (24 dos lados)', () {
    const folha = SsSheet(child: SizedBox());
    expect(folha.padding, const EdgeInsets.fromLTRB(SsSpace.betweenGroups, 0, SsSpace.betweenGroups, SsSpace.standard));
  });

  test('versão atual; seção da v1.126.0 no README e linha em Versões', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.134.1'));
    expect(ssComponentesUiVersion, '1.134.1');
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.126.0: as peças da raiz do pacote Flutter na grade de 8'));
    expect(readme, contains('- `v1.126.0` ('));
    expect(readme, contains('ref: v1.134.1'));
    expect(readme.indexOf('## v1.126.0'), lessThan(readme.indexOf('## v1.125.0')));
  });
}
