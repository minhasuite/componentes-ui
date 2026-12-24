// v1.117.0 (minhasuite/issues#409): o SsSwap, a troca de conteúdo com efeito em registro. Confere o registro (os quatro
// de fábrica, desconhecido = none, efeito novo por uma entrada), o tempo dos tokens, quem sai deixando a árvore no fim
// (dispose), os dois empilhados no meio com toque só em quem entra, o deslize para lados opostos e o Reduzir movimento.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {bool reduzir = false}) => MaterialApp(
  theme: AppTheme.light,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduzir),
    child: child!,
  ),
  home: Scaffold(body: SizedBox(width: 300, height: 200, child: child)),
);

/// Conta os dispose (a câmera ao vivo fecha no dispose).
class _Painel extends StatefulWidget {
  const _Painel(this.nome, this.fechados, {super.key});
  final String nome;
  final List<String> fechados;

  @override
  State<_Painel> createState() => _PainelState();
}

class _PainelState extends State<_Painel> {
  @override
  void dispose() {
    widget.fechados.add(widget.nome);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.expand(child: Text(widget.nome));
}

Widget _swap(String effect, String nome, List<String> fechados) => SsSwap(
  effect: effect,
  child: _Painel(nome, fechados, key: ValueKey(nome)),
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('versão 1.117.0; seção no README, linha em Versões, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.118.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.118.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.117.0: troca de conteúdo com efeito em registro'));
    expect(readme, contains('- `v1.117.0` ('));
    expect(readme, contains('ref: v1.118.0'));
    expect(File('../paridade.yml').readAsStringSync(), contains('SsSwap: ["Ss::SwapComponent", "js:ss-swap"]'));
    expect(File('test/catalogo.dart').readAsStringSync(), contains('comV11170('));
    expect(File('example/lib/categorias.dart').readAsStringSync(), contains("'ss-swap'"));
  });

  group('registro', () {
    test('os quatro de fábrica, com o tempo dos tokens; desconhecido e nulo = none', () {
      expect(SsSwapEffects.names, containsAllInOrder(['none', 'fade', 'slide', 'zoom']));
      expect(SsSwapEffects.of('none').duration, Duration.zero);
      expect(SsSwapEffects.of('fade').duration, SsMotion.medium);
      expect(SsSwapEffects.of('slide').duration, SsMotion.long);
      expect(SsSwapEffects.of('zoom').duration, SsMotion.long);
      expect(SsSwapEffects.of('girar'), same(SsSwapEffects.of('none')));
      expect(SsSwapEffects.of(null), same(SsSwapEffects.of('none')));
      expect(SsSwapEffects.has('slide'), isTrue);
      expect(SsSwapEffects.has('girar'), isFalse);
    });

    testWidgets('efeito novo é uma entrada, sem mexer no SsSwap; os de fábrica não saem', (t) async {
      var usado = 0;
      SsSwapEffects.register(
        'girar',
        SsSwapEffect(
          duration: SsMotion.short,
          builder: (child, a, incoming) {
            usado++;
            return RotationTransition(turns: a, child: child);
          },
        ),
      );
      addTearDown(() => SsSwapEffects.unregister('girar'));
      final f = <String>[];
      await t.pumpWidget(_app(_swap('girar', 'A', f)));
      await t.pumpWidget(_app(_swap('girar', 'B', f)));
      await t.pump(const Duration(milliseconds: 60));
      expect(find.descendant(of: find.byType(SsSwap), matching: find.byType(RotationTransition)), findsNWidgets(2));
      expect(usado, greaterThan(0));
      await t.pumpAndSettle();
      expect(f, ['A']);
      SsSwapEffects.unregister('fade');
      expect(SsSwapEffects.has('fade'), isTrue);
    });
  });

  testWidgets('fade: os dois no meio, toque e leitor só em quem entra; quem sai faz dispose no fim', (t) async {
    final f = <String>[];
    await t.pumpWidget(_app(_swap('fade', 'Câmeras', f)));
    await t.pumpWidget(_app(_swap('fade', 'Jardim', f)));
    await t.pump(SsMotion.medium ~/ 2);
    expect(find.text('Câmeras'), findsOneWidget);
    expect(find.text('Jardim'), findsOneWidget);
    IgnorePointer camada(String s) =>
        t.widget<IgnorePointer>(find.ancestor(of: find.text(s), matching: find.byType(IgnorePointer)).first);
    ExcludeSemantics leitor(String s) =>
        t.widget<ExcludeSemantics>(find.ancestor(of: find.text(s), matching: find.byType(ExcludeSemantics)).first);
    expect(camada('Câmeras').ignoring, isTrue);
    expect(leitor('Câmeras').excluding, isTrue);
    expect(camada('Jardim').ignoring, isFalse);
    expect(leitor('Jardim').excluding, isFalse);
    expect(f, isEmpty);
    await t.pump(SsMotion.medium);
    await t.pump();
    expect(find.text('Câmeras'), findsNothing);
    expect(f, ['Câmeras']);
  });

  testWidgets('slide: quem entra vem da direita e quem sai vai para a esquerda', (t) async {
    final f = <String>[];
    await t.pumpWidget(_app(_swap('slide', 'A', f)));
    await t.pumpWidget(_app(_swap('slide', 'B', f)));
    await t.pump(SsMotion.long ~/ 2);
    final xa = t.getTopLeft(find.text('A')).dx;
    final xb = t.getTopLeft(find.text('B')).dx;
    final x0 = t.getTopLeft(find.byType(SsSwap)).dx;
    expect(xa, lessThan(x0));
    expect(xb, greaterThan(x0));
    await t.pumpAndSettle();
    expect(t.getTopLeft(find.text('B')).dx, x0);
  });

  testWidgets('zoom: escala e fade nos dois', (t) async {
    final f = <String>[];
    await t.pumpWidget(_app(_swap('zoom', 'A', f)));
    await t.pumpWidget(_app(_swap('zoom', 'B', f)));
    await t.pump(SsMotion.long ~/ 2);
    expect(find.descendant(of: find.byType(SsSwap), matching: find.byType(ScaleTransition)), findsNWidgets(2));
    await t.pumpAndSettle();
    expect(f, ['A']);
  });

  testWidgets('Reduzir movimento e efeito desconhecido: troca na hora', (t) async {
    final f = <String>[];
    await t.pumpWidget(_app(_swap('slide', 'A', f), reduzir: true));
    await t.pumpWidget(_app(_swap('slide', 'B', f), reduzir: true));
    await t.pump();
    expect(find.text('A'), findsNothing);
    expect(f, ['A']);
    await t.pumpWidget(_app(_swap('nao-existe', 'C', f)));
    await t.pump();
    expect(find.text('B'), findsNothing);
    expect(find.text('C'), findsOneWidget);
  });
}
