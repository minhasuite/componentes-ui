// v1.133.0 (minhasuite/issues#461, parte 5 de #457): a trava de fontes em modo produto (`--produto`) para a CI dos
// apps, que também reprova os nomes antigos do AppType. O comportamento é provado em scripts/test_conferir_fontes.py;
// aqui, a versão e a seção do README.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('versão 1.133.0; seção no README acima da v1.132.0, com o passo da CI do app, e linha em Versões', () {
    expect(ssComponentesUiVersion, '1.134.1');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.134.1'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.133.0: a trava de fontes em modo produto'));
    expect(readme, contains('- `v1.133.0` ('));
    expect(readme, contains('ref: v1.134.1'));
    expect(readme.indexOf('## v1.133.0'), lessThan(readme.indexOf('## v1.132.0')));
    expect(readme.indexOf('## v1.133.0'), lessThan(readme.indexOf('## v1.131.0')));
    final secao = RegExp(r'## v1\.133\.0.*?(?=\n## v1\.132\.0)', dotAll: true).firstMatch(readme)!.group(0)!;
    for (final t in [
      '--produto',
      'package_config.json',
      'AppType.caption',
      'Menor, nada sai',
      'python3',
      'conferir-fontes.sh" --produto .',
    ]) {
      expect(secao, contains(t));
    }
  });

  test('o script tem o modo produto e a seção v1.131.0 aponta para ele', () {
    expect(File('../scripts/conferir_fontes.py').readAsStringSync(), contains('--produto'));
    expect(File('../scripts/conferir-fontes.sh').readAsStringSync(), contains('--produto'));
    final readme = File('../README.md').readAsStringSync();
    final v11310 = RegExp(r'## v1\.131\.0.*?(?=\n## v1\.130\.0)', dotAll: true).firstMatch(readme)!.group(0)!;
    expect(v11310, contains('--produto'));
    expect(v11310, contains('seção v1.133.0'));
  });
}
