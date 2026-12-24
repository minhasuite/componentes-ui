// v1.91.0 (minhasuite/issues#342): o modo profundidade do carrossel, SsSnapCarousel(depth: true). O central fica em
// escala 1, sem desfoque e pintado por último (à frente); os vizinhos (até 2 de cada lado) menores, com ImageFiltered
// e por trás, puxados para o meio. O toque na área em que o central cobre o vizinho vai ao central; o vizinho segue
// tocável na parte que aparece. Arrastar troca o cartão (onPageChanged) e o leitor de tela lê só o central. Com
// Reduzir movimento o estado final vem do item atual, sem interpolar pelo arrasto. Sem depth, nada muda: nenhum
// ImageFiltered e a escala 1 - .1d de sempre.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _largura = 400.0;

Widget _app(Widget child, {bool reduzir = false, ThemeData? tema}) => MaterialApp(
  theme: tema ?? AppTheme.light,
  locale: const Locale('pt', 'BR'),
  supportedLocales: const [Locale('pt', 'BR')],
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduzir),
    child: child!,
  ),
  home: Scaffold(
    body: Center(
      child: SizedBox(width: _largura, child: child),
    ),
  ),
);

Widget _cartao(int i, List<int> toques) => GestureDetector(
  onTap: () => toques.add(i),
  child: ColoredBox(
    color: AppColors.series[i],
    child: SizedBox.expand(child: Text('Cartão $i')),
  ),
);

Widget _carrossel(List<int> toques, {bool depth = true, int inicial = 2, ValueChanged<int>? mudou, int n = 5}) =>
    SsSnapCarousel(
      depth: depth,
      itemCount: n,
      height: 160,
      initialPage: inicial,
      indicator: SsCarouselIndicator.none,
      onPageChanged: mudou,
      itemBuilder: (_, i) => _cartao(i, toques),
    );

/// O Transform.scale (o de fora, do carrossel) acima do cartão [i].
double _escala(WidgetTester t, int i) {
  final scale = find.ancestor(of: find.text('Cartão $i'), matching: find.byType(Transform)).evaluate();
  // Ancestrais vêm do mais perto ao mais longe; o 1º Transform com escala ≠ translação pura.
  for (final e in scale) {
    final m = (e.widget as Transform).transform;
    if (m.getTranslation().x == 0 && m.getTranslation().y == 0) return m.entry(0, 0);
  }
  return 1;
}

bool _desfocado(int i) =>
    // v1.118.0: o filtro fica na árvore e só liga com desfoque.
    find
        .ancestor(of: find.text('Cartão $i'), matching: find.byWidgetPredicate((w) => w is ImageFiltered && w.enabled))
        .evaluate()
        .isNotEmpty;

/// Ordem de pintura: os filhos do Stack dos cartões, do fundo para a frente (pela chave = índice).
List<int> _ordem(WidgetTester t) {
  final stack = t
      .widgetList<Stack>(find.byType(Stack))
      .firstWhere((s) => s.children.isNotEmpty && s.children.every((c) => c.key is ValueKey<int>));
  return [for (final c in stack.children) (c.key! as ValueKey<int>).value];
}

void main() {
  group('SsSnapCarousel(depth: true)', () {
    testWidgets('central à frente, em escala 1 e sem desfoque; vizinhos menores, desfocados e por trás', (t) async {
      await t.pumpWidget(_app(_carrossel([])));
      await t.pump();
      expect(_escala(t, 2), closeTo(1, .001));
      expect(_desfocado(2), isFalse);
      for (final v in [1, 3]) {
        expect(_escala(t, v), closeTo(.82, .01));
        expect(_desfocado(v), isTrue);
      }
      // O segundo vizinho, ainda menor e atrás do primeiro.
      expect(_escala(t, 0), lessThan(_escala(t, 1)));
      // No máximo 2 de cada lado: com 7 itens e o 3 no centro, o 0 e o 6 não são pintados.
      expect(_ordem(t).last, 2);
      expect(_ordem(t).take(2).toSet(), {0, 4});
    });

    testWidgets('só 2 vizinhos de cada lado são pintados', (t) async {
      await t.pumpWidget(_app(_carrossel([], n: 7, inicial: 3)));
      await t.pump();
      expect(_ordem(t).toSet(), {1, 2, 3, 4, 5});
      expect(find.text('Cartão 0'), findsNothing);
      expect(find.text('Cartão 6'), findsNothing);
      expect(_ordem(t).last, 3);
    });

    testWidgets('o vizinho fica puxado para o meio, por baixo do central', (t) async {
      await t.pumpWidget(_app(_carrossel([])));
      await t.pump();
      final central = t.getRect(find.text('Cartão 2'));
      final direita = t.getRect(find.text('Cartão 3'));
      expect(direita.left, lessThan(central.right), reason: 'sobrepõe o central');
      expect(direita.right, greaterThan(central.right), reason: 'e aparece do lado');
    });

    testWidgets('toque na área sobreposta vai ao central; o vizinho só vem para o centro (v1.111.0)', (t) async {
      final toques = <int>[];
      final paginas = <int>[];
      await t.pumpWidget(_app(_carrossel(toques, mudou: paginas.add)));
      await t.pump();
      final central = t.getRect(find.text('Cartão 2'));
      final direita = t.getRect(find.text('Cartão 3'));
      // Meio da faixa onde os dois se cobrem.
      await t.tapAt(Offset((direita.left + central.right) / 2, central.center.dy));
      expect(toques, [2]);
      // A parte do vizinho que aparece (entre a borda do central e a do carrossel): até a v1.109.0 o toque ia ao filho
      // do vizinho; desde a v1.111.0 o filho não recebe e o vizinho vem para o centro.
      final borda = t.getRect(find.byType(SsSnapCarousel)).right;
      await t.tapAt(Offset((central.right + borda) / 2, central.center.dy));
      await t.pumpAndSettle();
      expect(toques, [2]);
      expect(paginas, [3]);
    });

    testWidgets('arrastar traz o próximo para a frente e chama onPageChanged', (t) async {
      final paginas = <int>[];
      await t.pumpWidget(_app(_carrossel([], mudou: paginas.add)));
      await t.pump();
      // No meio do arrasto, o próximo já cresceu e perdeu parte do desfoque.
      final g = await t.startGesture(t.getCenter(find.byType(SsSnapCarousel)));
      await g.moveBy(const Offset(-40, 0));
      await g.moveBy(const Offset(-80, 0));
      await t.pump();
      expect(_escala(t, 3), greaterThan(.82));
      expect(_escala(t, 2), lessThan(1));
      // O da frente fica opaco na troca (não deixa ver o de trás).
      final frente = _ordem(t).last;
      final op = find.ancestor(of: find.text('Cartão $frente'), matching: find.byType(Opacity)).first;
      expect(t.widget<Opacity>(op).opacity, 1);
      await g.moveBy(const Offset(-80, 0));
      await g.up();
      await t.pumpAndSettle();
      expect(paginas, [3]);
      expect(_ordem(t).last, 3);
      expect(_escala(t, 3), closeTo(1, .001));
      expect(_desfocado(3), isFalse);
      expect(_desfocado(2), isTrue);
    });

    testWidgets('leitor de tela: só o central é lido, e rolar passa de cartão', (t) async {
      final semantica = t.ensureSemantics();
      final paginas = <int>[];
      await t.pumpWidget(_app(_carrossel([], mudou: paginas.add)));
      await t.pump();
      expect(find.bySemanticsLabel(RegExp('Item 3 de 5')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Item 2 de 5')), findsNothing);
      expect(find.bySemanticsLabel(RegExp('Item 4 de 5')), findsNothing);
      // O carrossel oferece rolar ao leitor de tela (scrollLeft = próximo).
      final rolar = t
          .widgetList<Semantics>(find.byType(Semantics))
          .where((w) => w.properties.onScrollLeft != null)
          .toList();
      expect(rolar, hasLength(1));
      expect(t.getSemantics(find.bySemanticsLabel(RegExp('Item 3 de 5'))).getSemanticsData().label, contains('Item 3'));
      rolar.single.properties.onScrollLeft!();
      await t.pumpAndSettle();
      expect(paginas, [3]);
      expect(find.bySemanticsLabel(RegExp('Item 4 de 5')), findsOneWidget);
      semantica.dispose();
    });

    testWidgets('Reduzir movimento: estado final direto, sem acompanhar o arrasto', (t) async {
      final paginas = <int>[];
      await t.pumpWidget(_app(_carrossel([], mudou: paginas.add), reduzir: true));
      await t.pump();
      // Já no primeiro quadro: central inteiro e nítido, vizinhos no estado final.
      expect(_escala(t, 2), closeTo(1, .001));
      expect(_escala(t, 3), closeTo(.82, .01));
      expect(_desfocado(3), isTrue);
      final g = await t.startGesture(t.getCenter(find.byType(SsSnapCarousel)));
      await g.moveBy(const Offset(-40, 0));
      await g.moveBy(const Offset(-60, 0));
      await t.pump();
      // No meio do arrasto nada interpola.
      expect(_escala(t, 2), closeTo(1, .001));
      expect(_escala(t, 3), closeTo(.82, .01));
      await g.moveBy(const Offset(-120, 0));
      await g.up();
      await t.pumpAndSettle();
      expect(paginas, [3]);
      expect(_ordem(t).last, 3);
      expect(_escala(t, 3), closeTo(1, .001));
      expect(_desfocado(3), isFalse);
    });

    testWidgets('claro e escuro montam sem erro', (t) async {
      for (final tema in [AppTheme.light, AppTheme.dark]) {
        await t.pumpWidget(_app(_carrossel([]), tema: tema));
        await t.pump();
        expect(t.takeException(), isNull);
      }
    });
  });

  group('SsSnapCarousel sem depth (padrão de sempre)', () {
    testWidgets('nenhum ImageFiltered e a escala 1 - .1d', (t) async {
      await t.pumpWidget(_app(_carrossel([], depth: false)));
      await t.pump();
      expect(find.byType(ImageFiltered), findsNothing);
      expect(find.byType(PageView), findsOneWidget);
      final central = find.ancestor(of: find.text('Cartão 2'), matching: find.byType(Transform)).first;
      expect(t.widget<Transform>(central).transform.entry(0, 0), closeTo(1, .001));
      final vizinho = find.ancestor(of: find.text('Cartão 3'), matching: find.byType(Transform)).first;
      expect(t.widget<Transform>(vizinho).transform.entry(0, 0), closeTo(.9, .001));
      final op = find.ancestor(of: find.text('Cartão 3'), matching: find.byType(Opacity)).first;
      expect(t.widget<Opacity>(op).opacity, closeTo(.65, .001));
    });
  });

  test('o código novo não tem cor literal', () {
    final src = File('lib/src/v09/b_media.dart').readAsStringSync();
    final ini = src.indexOf('// ---- modo profundidade');
    final novo =
        src.substring(ini, src.indexOf('  @override', ini)) +
        src.substring(src.indexOf('/// Escala, deslocamento'), src.indexOf('/// Física de página com mola'));
    expect(novo, isNot(matches(RegExp(r'Color\(0x|Colors\.|fromARGB|fromRGBO'))));
  });

  test('versão 1.116.0; seção no README, linha em Versões e catálogo', () {
    expect(ssComponentesUiVersion, '1.118.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.118.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.91.0: carrossel com profundidade'));
    expect(readme, contains('- `v1.91.0` ('));
    expect(readme, contains('ref: v1.118.0'));
    expect(readme.indexOf('## v1.91.0'), lessThan(readme.indexOf('## v1.90.0')));
    final cat = File('test/catalogo_v09_b.dart').readAsStringSync();
    expect(cat, contains("'profundidade'"));
    for (final nome in ['Halo', 'Órbita', 'Maré', 'Flor']) {
      expect(cat, contains("('$nome'"));
    }
    expect(File('test/catalogo_mov_b.dart').readAsStringSync(), contains('SsSnapCarousel(depth: true) (v1.91.0)'));
  });
}
