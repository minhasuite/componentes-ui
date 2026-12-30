// v1.124.0: a trava da escala de espaçamento (SsSpace). Dart puro, sem Flutter: roda no
// `dart run componentes_ui:conferir_espacamento <pasta>` de qualquer app e nos testes do pacote.
// Não é exportado pelo componentes_ui.dart (é ferramenta, não peça de tela).
import 'dart:io';

/// Valores que passam: a escala do `SsSpace` e o 0.
final Set<double> ssSpaceEscala = {0, 4, 8, 12, 16, 24, 32, 48};

/// Marca de exceção, no fim da linha (ou sozinha na linha de cima): `// ss-space: ok <motivo>`.
final RegExp _excecao = RegExp(r'//\s*ss-space:\s*ok\s+\S');

/// Um literal fora da escala.
class SsSpaceAchado {
  const SsSpaceAchado(this.arquivo, this.linha, this.valor, this.onde);

  final String arquivo;
  final int linha;

  /// O literal como está no código (`10`, `14.0`).
  final String valor;

  /// Onde apareceu: `EdgeInsets.all`, `SizedBox`, `Gap`, `spacing`...
  final String onde;

  @override
  String toString() => '$arquivo:$linha:$valor  $onde';
}

final RegExp _literal = RegExp(r'^-?(\d+(\.\d*)?|\.\d+)$');

/// Chamadas conferidas e, para cada uma, os argumentos que contam (`null` = todos os posicionais).
final List<(RegExp, String, Set<String>?)> _chamadas = [
  (RegExp(r'\bEdgeInsets\.all\s*\('), 'EdgeInsets.all', null),
  (RegExp(r'\bEdgeInsets\.symmetric\s*\('), 'EdgeInsets.symmetric', {'horizontal', 'vertical'}),
  (RegExp(r'\bEdgeInsets\.only\s*\('), 'EdgeInsets.only', {'left', 'top', 'right', 'bottom'}),
  (RegExp(r'\bEdgeInsets\.fromLTRB\s*\('), 'EdgeInsets.fromLTRB', null),
  (RegExp(r'(?<![\w.$])SizedBox\s*\('), 'SizedBox', {'height', 'width'}),
  (RegExp(r'(?<![\w.$])Gap\s*\('), 'Gap', null),
];

final RegExp _spacing = RegExp(r'(?<![\w.$])(spacing|runSpacing)\s*:');

/// O código com comentários e textos trocados por espaço (mesmos índices e quebras de linha),
/// para nada dentro de `///` ou de uma string virar achado.
String ssSpaceSoCodigo(String s) {
  final b = StringBuffer();
  var i = 0;
  void branco(int ate) {
    for (; i < ate && i < s.length; i++) {
      b.write(s[i] == '\n' ? '\n' : ' ');
    }
  }

  while (i < s.length) {
    final c = s[i];
    if (s.startsWith('//', i)) {
      final fim = s.indexOf('\n', i);
      branco(fim < 0 ? s.length : fim);
    } else if (s.startsWith('/*', i)) {
      var prof = 0, j = i;
      while (j < s.length) {
        if (s.startsWith('/*', j)) {
          prof++;
          j += 2;
        } else if (s.startsWith('*/', j)) {
          prof--;
          j += 2;
          if (prof == 0) break;
        } else {
          j++;
        }
      }
      branco(j);
    } else if (c == "'" || c == '"') {
      final cru = i > 0 && s[i - 1] == 'r';
      final tripla = s.startsWith('$c$c$c', i);
      final fecho = tripla ? '$c$c$c' : c;
      var j = i + fecho.length;
      while (j < s.length) {
        if (!cru && s[j] == r'\') {
          j += 2;
          continue;
        }
        if (s.startsWith(fecho, j)) {
          j += fecho.length;
          break;
        }
        if (!tripla && s[j] == '\n') break;
        j++;
      }
      branco(j);
    } else {
      b.write(c);
      i++;
    }
  }
  return b.toString();
}

/// Onde termina o valor que começa em [i]: na `,` ou no fechamento do nível de cima.
int _fimDoValor(String s, int i) {
  var prof = 0;
  for (var j = i; j < s.length; j++) {
    final c = s[j];
    if (c == '(' || c == '[' || c == '{') {
      prof++;
    } else if (c == ')' || c == ']' || c == '}') {
      if (prof == 0) return j;
      prof--;
    } else if (c == ',' && prof == 0) {
      return j;
    }
  }
  return s.length;
}

/// O `)` que fecha a chamada aberta logo antes de [i].
int _fecho(String s, int i) {
  var j = i;
  while (j < s.length && s[j] == ',') {
    j++;
  }
  while (j < s.length) {
    final f = _fimDoValor(s, j);
    if (f >= s.length || s[f] != ',') return f;
    j = f + 1;
  }
  return s.length;
}

/// Os literais fora da escala de um arquivo Dart ([texto]), com [arquivo] só para o relatório.
List<SsSpaceAchado> ssSpaceConferirTexto(String texto, {String arquivo = ''}) {
  final codigo = ssSpaceSoCodigo(texto);
  final linhas = texto.split('\n');
  final inicioDaLinha = <int>[0];
  for (var i = 0; i < texto.length; i++) {
    if (texto.codeUnitAt(i) == 10) inicioDaLinha.add(i + 1);
  }
  int linhaDe(int pos) {
    var lo = 0, hi = inicioDaLinha.length - 1;
    while (lo < hi) {
      final m = (lo + hi + 1) >> 1;
      if (inicioDaLinha[m] <= pos) {
        lo = m;
      } else {
        hi = m - 1;
      }
    }
    return lo + 1;
  }

  bool liberada(int linha) {
    if (_excecao.hasMatch(linhas[linha - 1])) return true;
    if (linha >= 2) {
      final acima = linhas[linha - 2].trim();
      return acima.startsWith('//') && _excecao.hasMatch(acima);
    }
    return false;
  }

  final achados = <SsSpaceAchado>[];
  void conferir(int inicio, int fim, String onde) {
    final bruto = codigo.substring(inicio, fim);
    final valor = bruto.trim();
    if (!_literal.hasMatch(valor)) return;
    final v = double.parse(valor);
    if (ssSpaceEscala.contains(v)) return;
    final pos = inicio + bruto.indexOf(valor);
    final linha = linhaDe(pos);
    if (liberada(linha)) return;
    achados.add(SsSpaceAchado(arquivo, linha, valor, onde));
  }

  for (final (re, onde, nomes) in _chamadas) {
    for (final m in re.allMatches(codigo)) {
      final abre = m.end;
      final fecha = _fecho(codigo, abre);
      // Os argumentos da chamada, no nível de cima.
      final args = <(int, int)>[];
      var i = abre;
      while (i < fecha) {
        final f = _fimDoValor(codigo, i);
        args.add((i, f));
        i = f + 1;
      }
      // SizedBox com filho é tamanho, não respiro.
      if (onde == 'SizedBox' && args.any((a) => codigo.substring(a.$1, a.$2).trimLeft().startsWith('child'))) {
        continue;
      }
      for (final (a, f) in args) {
        final arg = codigo.substring(a, f);
        final nome = RegExp(r'^\s*(\w+)\s*:').firstMatch(arg);
        if (nomes == null) {
          if (nome == null) conferir(a, f, onde);
        } else if (nome != null && nomes.contains(nome.group(1))) {
          conferir(a + nome.end, f, '$onde(${nome.group(1)}:)');
        }
      }
    }
  }
  for (final m in _spacing.allMatches(codigo)) {
    conferir(m.end, _fimDoValor(codigo, m.end), '${m.group(1)}:');
  }
  achados.sort((a, b) => a.linha.compareTo(b.linha));
  return achados;
}

/// Confere os `.dart` de [raiz] (pasta ou arquivo), menos os gerados (`*.g.dart`, `*.freezed.dart`).
/// O caminho do achado sai relativo ao diretório atual quando dá.
List<SsSpaceAchado> ssSpaceConferirPasta(String raiz) {
  final ent = FileSystemEntity.typeSync(raiz);
  final arquivos = <File>[];
  if (ent == FileSystemEntityType.file) {
    arquivos.add(File(raiz));
  } else if (ent == FileSystemEntityType.directory) {
    arquivos.addAll(
      Directory(raiz)
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart') && !f.path.endsWith('.freezed.dart')),
    );
  }
  arquivos.sort((a, b) => a.path.compareTo(b.path));
  return [for (final f in arquivos) ...ssSpaceConferirTexto(f.readAsStringSync(), arquivo: f.path)];
}

/// A contagem por pasta (o diretório de cada arquivo), em ordem de pasta.
Map<String, int> ssSpacePorPasta(List<SsSpaceAchado> achados) {
  final m = <String, int>{};
  for (final a in achados) {
    final i = a.arquivo.lastIndexOf('/');
    final pasta = i < 0 ? '.' : a.arquivo.substring(0, i);
    m[pasta] = (m[pasta] ?? 0) + 1;
  }
  return Map.fromEntries(m.entries.toList()..sort((a, b) => a.key.compareTo(b.key)));
}

/// O que o executável faz: devolve o código de saída e escreve em [saida].
/// Sem flag: 1 se achar algo. Com `--relatorio`: lista e contagem por pasta, sempre 0.
int ssSpaceMain(List<String> args, StringSink saida) {
  final relatorio = args.contains('--relatorio');
  if (args.contains('-h') || args.contains('--help')) {
    saida.writeln(_uso);
    return 0;
  }
  final pastas = args.where((a) => !a.startsWith('-')).toList();
  if (pastas.isEmpty) pastas.add('lib');
  for (final p in pastas) {
    if (FileSystemEntity.typeSync(p) == FileSystemEntityType.notFound) {
      saida.writeln('conferir_espacamento: $p não existe');
      return 2;
    }
  }
  final achados = [for (final p in pastas) ...ssSpaceConferirPasta(p)];
  for (final a in achados) {
    saida.writeln(a);
  }
  if (relatorio) {
    saida.writeln('');
    saida.writeln('Por pasta:');
    for (final e in ssSpacePorPasta(achados).entries) {
      saida.writeln('  ${e.value.toString().padLeft(5)}  ${e.key}');
    }
    saida.writeln('Total: ${achados.length} fora da escala (4, 8, 12, 16, 24, 32, 48 e 0).');
    return 0;
  }
  if (achados.isEmpty) {
    saida.writeln('conferir_espacamento: tudo na escala.');
    return 0;
  }
  saida.writeln(
    '\n${achados.length} literal(is) fora da escala. Use o SsSpace (4, 8, 12, 16, 24, 32, 48) '
    'ou marque a linha com // ss-space: ok <motivo>.',
  );
  return 1;
}

const _uso = '''
dart run componentes_ui:conferir_espacamento [--relatorio] [pasta ...]

Acusa número literal fora da escala do SsSpace (4, 8, 12, 16, 24, 32, 48; o 0 passa) em
EdgeInsets.all/symmetric/only/fromLTRB, SizedBox(height:/width:) sem filho, Gap(n) e
spacing:/runSpacing:. Exceção na linha: // ss-space: ok <motivo>.
Sem pasta confere lib/. Sem --relatorio sai com 1 se achar algo; com --relatorio lista
arquivo:linha:valor e a contagem por pasta e sai com 0.''';
