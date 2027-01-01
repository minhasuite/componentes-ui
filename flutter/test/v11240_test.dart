// v1.124.0 (minhasuite/issues#447): a escala de espaçamento SsSpace, a densidade na grade de 8 (iguais
// no web e no app) e o SsDensity.space() que devolve sempre um valor da escala.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('versão 1.124.0; seção no README, linha em Versões e catálogo', () {
    expect(ssComponentesUiVersion, '1.142.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.142.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.124.0: escala de espaçamento (SsSpace)'));
    expect(readme, contains('- `v1.124.0` ('));
    expect(readme, contains('ref: v1.142.0'));
    expect(readme.indexOf('## v1.124.0'), lessThan(readme.indexOf('## v1.123.0')));
    expect(File('test/catalogo_v11240.dart').readAsStringSync(), contains("'ss-space'"));
    expect(File('../rails/catalogo/index.html').readAsStringSync(), contains('data-comp="ss-space"'));
  });

  group('SsSpace', () {
    test('a escala com os nomes pelo uso', () {
      expect(SsSpace.values, [4, 8, 12, 16, 24, 32, 48]);
      expect([
        SsSpace.fine,
        SsSpace.inGroup,
        SsSpace.betweenItems,
        SsSpace.standard,
        SsSpace.betweenGroups,
        SsSpace.betweenSections,
        SsSpace.block,
      ], SsSpace.values);
    });

    test('todos múltiplos de 4, em ordem crescente e sem repetidos', () {
      for (final v in SsSpace.values) {
        expect(v % 4, 0, reason: '$v');
      }
      for (var i = 1; i < SsSpace.values.length; i++) {
        expect(SsSpace.values[i], greaterThan(SsSpace.values[i - 1]));
      }
      expect(SsSpace.values.toSet().length, SsSpace.values.length);
    });

    test('nearest: ≤ 0 vira 0, empate para o maior, acima de 48 no múltiplo de 8', () {
      expect(SsSpace.nearest(0), 0);
      expect(SsSpace.nearest(-3), 0);
      expect(SsSpace.nearest(1), 4);
      expect(SsSpace.nearest(6), 8);
      expect(SsSpace.nearest(10), 12);
      expect(SsSpace.nearest(14), 16);
      expect(SsSpace.nearest(20), 24);
      expect(SsSpace.nearest(28), 32);
      expect(SsSpace.nearest(40), 48);
      expect(SsSpace.nearest(39.9), 32);
      expect(SsSpace.nearest(52), 56);
      expect(SsSpace.nearest(60), 64);
      expect(SsSpace.nearest(64), 64);
      expect(SsSpace.nearest(66), 64);
    });
  });

  group('SsDensity', () {
    test('gap, rowPadV, padX e cardPad só da escala e iguais ao web', () {
      const esperado = {
        'compact': [8, 8, 12, 12],
        'standard': [12, 12, 16, 16],
        'comfortable': [16, 16, 24, 24],
      };
      for (final d in SsDensity.values) {
        final v = [d.gap, d.rowPadV, d.padX, d.cardPad];
        expect(v, esperado[d.name], reason: d.name);
        for (final x in v) {
          expect(SsSpace.values, contains(x), reason: '${d.name}: $x');
        }
      }
    });

    test('space() sempre na escala, nas três densidades', () {
      for (final d in SsDensity.values) {
        for (var v = 0.0; v <= 80; v += .5) {
          final r = d.space(v);
          expect(r == 0 || SsSpace.values.contains(r) || (r > 48 && r % 8 == 0), isTrue, reason: '${d.name} $v → $r');
        }
      }
    });

    test('space(): os casos da regra', () {
      expect(SsDensity.compact.space(10), 8, reason: '7,5 → 8');
      expect(SsDensity.standard.space(10), 12, reason: 'empate 10 → 12');
      expect(SsDensity.comfortable.space(10), 12, reason: '12 → 12');
      for (final d in SsDensity.values) {
        expect(d.space(0), 0);
        expect(d.space(-4), 0);
      }
      expect(SsDensity.standard.space(64), 64, reason: 'acima de 48 não cai para 48');
      expect(SsDensity.comfortable.space(60), 72, reason: '72 → 72');
      expect(SsDensity.compact.space(80), 64, reason: '60 → 64 (empate para cima)');
    });
  });
}
