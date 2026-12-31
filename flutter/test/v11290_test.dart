// v1.129.0 (minhasuite/issues#450, parte 4 da #447): as peças das pastas v14 em diante na grade de 8, a trava
// bloqueante na CI (sem --relatorio) e a seção no README.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('versão atual; seção da v1.129.0 no README acima da anterior e linha em Versões', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.131.0'));
    expect(ssComponentesUiVersion, '1.131.0');
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.129.0: as peças das pastas v14 em diante na grade de 8'));
    expect(readme, contains('- `v1.129.0` ('));
    expect(readme, contains('ref: v1.131.0'));
    expect(readme.indexOf('## v1.129.0'), lessThan(readme.indexOf('## v1.128.0')));
    final secao = RegExp(r'## v1\.129\.0.*?(?=\n## v1\.128\.0)', dotAll: true).firstMatch(readme)!.group(0)!;
    for (final t in ['ss-space: ok', 'Confira ao subir', 'minhasuite/issues#447', 'job_progress.dart']) {
      expect(secao, contains(t));
    }
    // A seção da v1.124.0 não promete mais que a trava "vira bloqueante".
    expect(readme, isNot(contains('vira bloqueante quando a última')));
  });

  test('a CI roda a trava bloqueante antes do flutter test, e o Verificar do README igual', () {
    final ci = File('../.github/workflows/ci.yml').readAsStringSync();
    final passo = ci.indexOf('- run: dart run bin/conferir_espacamento.dart lib\n');
    expect(passo, greaterThan(0));
    expect(ci, isNot(contains('conferir_espacamento.dart --relatorio')));
    expect(passo, lessThan(ci.indexOf('- run: flutter test', passo)));
    final readme = File('../README.md').readAsStringSync();
    final verificar = readme.substring(readme.indexOf('## Verificar'));
    expect(verificar, contains('dart run bin/conferir_espacamento.dart lib; flutter test'));
    expect(verificar.substring(0, verificar.indexOf('```\n\n')), isNot(contains('--relatorio')));
  });

  test('SsDetentSheet com 24 dos lados, igual à SsSheet', () {
    final folha = SsDetentSheet(detents: const [.5, 1], child: const SizedBox());
    expect(folha.padding, const EdgeInsets.fromLTRB(SsSpace.betweenGroups, 0, SsSpace.betweenGroups, SsSpace.standard));
  });
}
