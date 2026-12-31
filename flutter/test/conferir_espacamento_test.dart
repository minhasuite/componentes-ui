// v1.124.0: a trava da escala de espaçamento (bin/conferir_espacamento.dart). Cada caso é um
// trecho de código (fixture) que a trava confere; o modo pasta e os códigos de saída num
// diretório temporário.
import 'dart:io';

import 'package:componentes_ui/src/conferir_espacamento.dart';
import 'package:flutter_test/flutter_test.dart';

List<String> _valores(String codigo) => [for (final a in ssSpaceConferirTexto(codigo)) a.valor];

void main() {
  group('acusa literal fora da escala', () {
    final casos = <String, (String, List<String>)>{
      'EdgeInsets.all': ('const p = EdgeInsets.all(10);', ['10']),
      'EdgeInsets.symmetric': ('final p = EdgeInsets.symmetric(horizontal: 14, vertical: 6);', ['14', '6']),
      'EdgeInsets.only': ('final p = EdgeInsets.only(left: 16, top: 2, right: 20, bottom: 24);', ['2', '20']),
      'EdgeInsets.fromLTRB': ('final p = EdgeInsets.fromLTRB(16, 10, 16, 18);', ['10', '18']),
      'SizedBox(height:)': ('const s = SizedBox(height: 6);', ['6']),
      'SizedBox(width:)': ('const s = SizedBox(width: 20.0);', ['20.0']),
      'Gap': ('const g = Gap(14);', ['14']),
      'spacing:': ('Row(spacing: 10, children: [])', ['10']),
      'runSpacing:': ('Wrap(spacing: 8, runSpacing: 6, children: [])', ['6']),
      'decimal': ('const p = EdgeInsets.all(7.5);', ['7.5']),
    };
    for (final MapEntry(key: nome, value: (codigo, esperado)) in casos.entries) {
      test(nome, () => expect(_valores(codigo), esperado));
    }
  });

  group('deixa passar', () {
    final casos = <String, String>{
      'valores da escala e o 0': '''
        const a = EdgeInsets.all(16);
        const b = EdgeInsets.symmetric(horizontal: 24, vertical: 0);
        const c = EdgeInsets.fromLTRB(4, 8, 12, 48);
        const d = SizedBox(height: 32);
        const e = Gap(8);
        Wrap(spacing: 12, runSpacing: 4, children: []);
        const f = EdgeInsets.only(top: 16.0);
      ''',
      'SsSpace e tokens': '''
        const a = EdgeInsets.all(SsSpace.standard);
        final b = EdgeInsets.symmetric(horizontal: d.padX, vertical: d.space(10));
        const c = SizedBox(height: SsSpace.betweenGroups);
        Row(spacing: d.gap, children: []);
      ''',
      'SizedBox com filho (tamanho, não respiro)': '''
        const s = SizedBox(width: 220, height: 140, child: Text('x'));
        const t = SizedBox(
          height: 52,
          child: Placeholder(),
        );
      ''',
      'comentário, doc e texto': '''
        /// Use `EdgeInsets.all(10)` com cuidado.
        // SizedBox(height: 6)
        /* Gap(14) */
        final s = 'EdgeInsets.all(10) spacing: 3';
        final r = r"""SizedBox(height: 7)""";
      ''',
      'outros nomes': '''
        final t = TextStyle(letterSpacing: 1.5);
        final g = SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10);
        const s = SizedBox.square(dimension: 10);
        const k = SsGap(10);
      ''',
    };
    for (final MapEntry(key: nome, value: codigo) in casos.entries) {
      test(nome, () => expect(_valores(codigo), isEmpty));
    }
  });

  group('exceção comentada', () {
    test('na mesma linha, com motivo', () {
      expect(_valores('const p = EdgeInsets.all(10); // ss-space: ok alinha com o ícone de 20'), isEmpty);
    });
    test('sozinha na linha de cima', () {
      expect(_valores('// ss-space: ok o desenho do cartão pede 6\nconst s = SizedBox(height: 6);'), isEmpty);
    });
    test('sem motivo não vale', () {
      expect(_valores('const p = EdgeInsets.all(10); // ss-space: ok'), ['10']);
    });
    test('vale só para a própria linha', () {
      expect(_valores('const a = Gap(6); // ss-space: ok motivo\nconst b = Gap(6);\nconst c = Gap(6);'), ['6', '6']);
    });
  });

  test('linha do literal numa chamada de várias linhas', () {
    final a = ssSpaceConferirTexto(
      'final p = EdgeInsets.only(\n  left: 16,\n  top: 10,\n);\nfinal w = Wrap(\n  spacing: 6,\n);',
      arquivo: 'lib/x.dart',
    );
    expect([for (final x in a) '$x'], ['lib/x.dart:3:10  EdgeInsets.only(top:)', 'lib/x.dart:6:6  spacing:']);
  });

  group('pasta e códigos de saída', () {
    late Directory dir;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('ss_space');
      Directory('${dir.path}/a').createSync();
      Directory('${dir.path}/b').createSync();
      File('${dir.path}/a/um.dart')
          .writeAsStringSync('const p = EdgeInsets.all(10);\nconst s = SizedBox(height: 6);\n');
      File('${dir.path}/b/dois.dart').writeAsStringSync('const g = Gap(14);\n');
      File('${dir.path}/b/dois.g.dart').writeAsStringSync('const g = Gap(14);\n');
      File('${dir.path}/b/ok.dart').writeAsStringSync('const g = Gap(16);\n');
    });
    tearDown(() => dir.deleteSync(recursive: true));

    test('sem flag: sai com 1 e lista arquivo:linha:valor', () {
      final out = StringBuffer();
      expect(ssSpaceMain([dir.path], out), 1);
      expect(out.toString(), contains('${dir.path}/a/um.dart:1:10'));
      expect(out.toString(), contains('${dir.path}/a/um.dart:2:6'));
      expect(out.toString(), contains('${dir.path}/b/dois.dart:1:14'));
      expect(out.toString(), isNot(contains('dois.g.dart')));
    });

    test('--relatorio: sai com 0, com a contagem por pasta', () {
      final out = StringBuffer();
      expect(ssSpaceMain(['--relatorio', dir.path], out), 0);
      expect(out.toString(), contains('2  ${dir.path}/a'));
      expect(out.toString(), contains('1  ${dir.path}/b'));
      expect(out.toString(), contains('Total: 3'));
    });

    test('tudo na escala: sai com 0', () {
      final out = StringBuffer();
      expect(ssSpaceMain(['${dir.path}/b/ok.dart'], out), 0);
    });

    test('pasta que não existe: sai com 2', () {
      expect(ssSpaceMain(['${dir.path}/nada'], StringBuffer()), 2);
    });
  });

  // v1.129.0 (minhasuite/issues#450, parte 4 da #447): o pacote inteiro está na escala, e a trava
  // reprova na CI. Este teste pega o literal que voltar antes mesmo do passo da CI.
  group('flutter/lib inteira', () {
    test('a trava não acusa nada em lib', () {
      final achados = ssSpaceConferirPasta('lib');
      expect(achados, isEmpty, reason: 'fora da escala do SsSpace:\n${achados.join('\n')}');
    });

    test('toda exceção (// ss-space: ok) tem motivo concreto', () {
      final marca = RegExp(r'//\s*ss-space:\s*ok\b(.*)$');
      final vago = RegExp(r'^(ajuste visual|fica melhor|ajuste|visual|ok)\.?$', caseSensitive: false);
      final ruins = <String>[];
      final arquivos = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          // A ferramenta e a escala citam a marca na documentação.
          .where((f) => !f.path.endsWith('conferir_espacamento.dart') && !f.path.endsWith('/space.dart'));
      for (final f in arquivos) {
        final linhas = f.readAsLinesSync();
        for (var i = 0; i < linhas.length; i++) {
          final m = marca.firstMatch(linhas[i]);
          if (m == null) continue;
          final motivo = m.group(1)!.trim();
          if (motivo.length <= 15 || vago.hasMatch(motivo)) ruins.add('${f.path}:${i + 1}: "$motivo"');
        }
      }
      expect(ruins, isEmpty, reason: 'exceção sem motivo concreto:\n${ruins.join('\n')}');
    });
  });
}
