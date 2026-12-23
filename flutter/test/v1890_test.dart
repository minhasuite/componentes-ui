// v1.89.0 (minhasuite/issues#336): o texto que se decifra, SsScrambleText. Começa embaralhado, resolve letra a letra
// até a frase, troca para a próxima em ciclo, reserva a largura da frase mais longa, mostra a frase direto com
// "Reduzir movimento", o leitor de tela lê só a frase atual (sem liveRegion) e nada fica pendente no fim.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:componentes_ui/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

const _f1 = 'Detalhe faz o produto';
const _f2 = 'Cuidado vira hábito';

Widget _app(Widget child, {ThemeData? theme, bool reduzir = false}) => MaterialApp(
  theme: theme ?? AppTheme.light,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduzir),
    child: child!,
  ),
  home: Scaffold(
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Align(alignment: Alignment.topLeft, child: child),
    ),
  ),
);

/// O texto que aparece agora (o RichText visível, não a reserva de largura, que é toda de '0').
String _visivel(WidgetTester t) {
  final rich = t
      .widgetList<RichText>(find.descendant(of: find.byType(SsScrambleText), matching: find.byType(RichText)))
      .map((r) => r.text.toPlainText())
      .where((s) => !RegExp(r'^[0\s]+$').hasMatch(s));
  return rich.single;
}

Size _tamanho(WidgetTester t) => t.getSize(find.byType(SsScrambleText));

/// Desmonta e confere que não sobrou ticker nem timer (o flutter_test falha com timer pendente).
Future<void> _desmonta(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 10));
  expect(t.takeException(), isNull);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('SsScrambleText', () {
    testWidgets('começa embaralhada e resolve da esquerda para a direita até a frase', (t) async {
      await t.pumpWidget(_app(SsScrambleText(_f1)));
      final inicio = _visivel(t);
      expect(inicio.length, _f1.length);
      expect(inicio, isNot(_f1));
      // Espaços ficam espaços desde o começo.
      for (var k = 0; k < _f1.length; k++) {
        if (_f1[k] == ' ') expect(inicio[k], ' ');
      }

      // No meio: um prefixo resolvido, o fim ainda embaralhado; letra resolvida não muda mais.
      await t.pump(SsScrambleText.defaultDuration * .65);
      final meio = _visivel(t);
      expect(meio.substring(0, 5), _f1.substring(0, 5));
      expect(meio, isNot(_f1));
      await t.pump(SsScrambleText.defaultDuration * .1);
      expect(_visivel(t).substring(0, 5), _f1.substring(0, 5));

      await t.pumpAndSettle();
      expect(_visivel(t), _f1);
      await _desmonta(t);
    });

    testWidgets('com várias frases: pausa, embaralha de novo e passa para a próxima, em ciclo', (t) async {
      await t.pumpWidget(_app(const SsScrambleText.cycle([_f1, _f2])));
      final largura = _tamanho(t).width;
      await t.pump(SsScrambleText.defaultDuration);
      await t.pump();
      expect(_visivel(t), _f1);

      // Fim da pausa: a 2ª começa embaralhada e resolve.
      await t.pump(SsScrambleText.defaultPause);
      await t.pump(const Duration(milliseconds: 16));
      expect(_visivel(t).length, _f2.length);
      expect(_visivel(t), isNot(_f2));
      expect(_tamanho(t).width, largura, reason: 'a largura reservada é a da frase mais longa');
      await t.pump(SsScrambleText.defaultDuration);
      await t.pump();
      expect(_visivel(t), _f2);
      expect(_tamanho(t).width, largura);

      // E volta à primeira.
      await t.pump(SsScrambleText.defaultPause);
      await t.pump(const Duration(milliseconds: 16)); // o ticker conta a partir deste quadro
      expect(_visivel(t), isNot(_f1));
      await t.pump(SsScrambleText.defaultDuration);
      await t.pump();
      expect(_visivel(t), _f1);
      await _desmonta(t);
    });

    testWidgets('loop: false para na última', (t) async {
      await t.pumpWidget(_app(const SsScrambleText.cycle([_f1, _f2], loop: false)));
      await t.pump(SsScrambleText.defaultDuration + SsScrambleText.defaultPause);
      await t.pump(const Duration(milliseconds: 16));
      await t.pumpAndSettle();
      expect(_visivel(t), _f2);
      await _desmonta(t);
    });

    testWidgets('a largura não muda durante a animação (frase mais longa reservada)', (t) async {
      await t.pumpWidget(_app(const SsScrambleText.cycle([_f2, _f1])));
      final w = _tamanho(t).width;
      for (var i = 0; i < 40; i++) {
        await t.pump(const Duration(milliseconds: 120));
        expect(_tamanho(t).width, w);
      }
      await _desmonta(t);
    });

    testWidgets('trocar as frases por parâmetro recomeça sem vazar', (t) async {
      await t.pumpWidget(_app(const SsScrambleText.cycle([_f1, _f2])));
      await t.pump(const Duration(milliseconds: 500));
      await t.pumpWidget(_app(const SsScrambleText.cycle(['Outra frase', 'E mais uma'])));
      await t.pump();
      expect(_visivel(t).length, 'Outra frase'.length);
      await t.pump(SsScrambleText.defaultDuration);
      await t.pump();
      expect(_visivel(t), 'Outra frase');
      await _desmonta(t);
    });

    testWidgets('Reduzir movimento: a frase final no 1º quadro; com várias, troca direta depois da pausa', (t) async {
      await t.pumpWidget(_app(SsScrambleText(_f1), reduzir: true));
      expect(_visivel(t), _f1);
      expect(t.hasRunningAnimations, isFalse);
      await _desmonta(t);

      await t.pumpWidget(_app(const SsScrambleText.cycle([_f1, _f2]), reduzir: true));
      expect(_visivel(t), _f1);
      await t.pump(SsScrambleText.defaultPause - const Duration(milliseconds: 100));
      expect(_visivel(t), _f1);
      await t.pump(const Duration(milliseconds: 116));
      await t.pump();
      expect(_visivel(t), _f2, reason: 'troca direta, sem embaralhar');
      await _desmonta(t);
    });

    testWidgets('leitor de tela: só a frase atual, sem os caracteres aleatórios e sem liveRegion', (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(const SsScrambleText.cycle([_f1, _f2])));
      await t.pump(const Duration(milliseconds: 200));
      final no = t.getSemantics(find.byType(SsScrambleText));
      expect(no.label, _f1);
      expect(no.flagsCollection.isLiveRegion, isFalse);
      expect(find.bySemanticsLabel(RegExp(r'^0+')), findsNothing);
      await t.pump(SsScrambleText.defaultDuration + SsScrambleText.defaultPause);
      await t.pump(const Duration(milliseconds: 16));
      expect(t.getSemantics(find.byType(SsScrambleText)).label, _f2);
      await _desmonta(t);
      h.dispose();
    });

    testWidgets('cores do tema (sem cor fixa) e fonte mono do AppTheme.number', (t) async {
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        await t.pumpWidget(_app(SsScrambleText(_f1), theme: theme));
        await t.pump(const Duration(milliseconds: 100));
        final ctx = t.element(find.byType(SsScrambleText));
        final c = SsColors.of(ctx);
        final tons = {c.accentText, c.successText, c.aquecText, c.dangerText};
        final rich = t
            .widgetList<RichText>(find.descendant(of: find.byType(SsScrambleText), matching: find.byType(RichText)))
            .last;
        final raiz = rich.text as TextSpan;
        expect(raiz.style?.fontFamily, AppTheme.number(ctx).fontFamily);
        final cores = <Color>{};
        raiz.visitChildren((s) {
          final cor = s.style?.color;
          if (cor != null) cores.add(cor);
          return true;
        });
        expect(cores, isNotEmpty);
        expect(cores.difference(tons), isEmpty);
        await _desmonta(t);
      }
    });

    testWidgets('acessibilidade em claro e escuro', (t) async {
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        await t.pumpWidget(_app(SsScrambleText(_f1), theme: theme));
        await t.pumpAndSettle();
        await ssA11yAudit(t);
        await _desmonta(t);
      }
    });
  });

  test('versão 1.112.1; seção no README, linha em Versões, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.112.1');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.112.1'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.89.0: texto que se decifra'));
    expect(readme, contains('- `v1.89.0` ('));
    expect(readme, contains('ref: v1.112.1'));
    expect(File('../paridade.yml').readAsStringSync(), contains('SsScrambleText: "Ss::ScrambleTextComponent"'));
    expect(File('test/catalogo.dart').readAsStringSync(), contains('comV1890('));
    final cat = File('test/catalogo_v1890.dart').readAsStringSync();
    for (final e in ["'ss-scramble-text'", "'resolvida'", "'decifrando'", "'ciclo'", "'reduzido'", _f1]) {
      expect(cat, contains(e));
    }
  });
}
