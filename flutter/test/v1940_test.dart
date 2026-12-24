// v1.94.0 (minhasuite/issues#343): SsAnimatedItem, o item de lista que entra abrindo espaço (animateIn) e sai
// encolhendo sem desfazer (remove() → onRemoved), par do Ss::AnimatedListComponent (ss-animated-list). Altura no meio
// e no fim da animação, o vizinho descendo e subindo, sem animar com Reduzir movimento, item montado sem a marca
// parado, a entrada que não repete quando o ListView.builder recicla o item, semântica e foco.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _alto = 56.0;

Widget _app(Widget child, {bool reduzir = false}) => MaterialApp(
  theme: AppTheme.light,
  locale: const Locale('pt', 'BR'),
  supportedLocales: const [Locale('pt', 'BR')],
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduzir),
    child: child!,
  ),
  home: Scaffold(body: child),
);

/// Lista com Duplicar (o novo entra com animateIn) e Excluir (sai encolhendo), como a do catálogo.
class _Lista extends StatefulWidget {
  const _Lista();
  @override
  State<_Lista> createState() => _ListaState();
}

class _ListaState extends State<_Lista> {
  final itens = ['Arroz', 'Feijão', 'Café'];
  final novos = <String>{};
  int _n = 0;

  void duplicar(String s) => setState(() {
    final c = '$s (${++_n})';
    itens.insert(itens.indexOf(s) + 1, c);
    novos.add(c);
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final s in itens)
        SsAnimatedItem(
          key: ValueKey(s),
          animateIn: novos.contains(s),
          onRemoved: () => setState(() => itens.remove(s)),
          builder: (context, remove) => SizedBox(
            height: _alto,
            child: Row(
              children: [
                Expanded(child: Text(s)),
                TextButton(key: ValueKey('dup $s'), onPressed: () => duplicar(s), child: const Text('Duplicar')),
                TextButton(key: ValueKey('del $s'), onPressed: remove, child: const Text('Excluir')),
              ],
            ),
          ),
        ),
      const SizedBox(key: ValueKey('fim'), height: 10),
    ],
  );
}

double _h(WidgetTester t, String s) => t.getSize(find.byKey(ValueKey(s))).height;

/// O controlador da altura do item: parado e cheio quando não há animação.
AnimationController _fator(WidgetTester t, String s) =>
    t
            .widget<SizeTransition>(
              find.descendant(of: find.byKey(ValueKey(s)), matching: find.byType(SizeTransition)).first,
            )
            .sizeFactor
        as AnimationController;

double _y(WidgetTester t, Key k) => t.getTopLeft(find.byKey(k)).dy;

void main() {
  test('versão 1.116.0; seção no README, linha em Versões, paridade e exportado', () {
    expect(ssComponentesUiVersion, '1.117.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.117.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.94.0: lista que abre e fecha o espaço'));
    expect(readme, contains('- `v1.94.0` ('));
    expect(readme, contains('ref: v1.117.0'));
    expect(readme.indexOf('## v1.94.0'), lessThan(readme.indexOf('## v1.90.0')));
    expect(
      File('../paridade.yml').readAsStringSync(),
      contains('SsAnimatedItem: ["Ss::AnimatedListComponent", "js:ss-animated-list"]'),
    );
    expect(
      File('lib/componentes_ui.dart').readAsStringSync(),
      contains("export 'src/v19/movimento/animated_item.dart';"),
    );
    expect(File('test/catalogo.dart').readAsStringSync(), contains('comV1940('));
    expect(File('example/lib/categorias.dart').readAsStringSync(), contains("'ss-animated-item'"));
  });

  testWidgets('sem a marca, o item montado não anima (a lista que carrega fica parada)', (t) async {
    await t.pumpWidget(_app(const _Lista()));
    expect(_h(t, 'Arroz'), _alto);
    expect(_fator(t, 'Arroz').isAnimating, isFalse);
  });

  testWidgets('Duplicar: a cópia entra abrindo espaço e o de baixo desce aos poucos', (t) async {
    await t.pumpWidget(_app(const _Lista()));
    final feijao0 = _y(t, const ValueKey('Feijão'));
    await t.tap(find.byKey(const ValueKey('dup Arroz')));
    await t.pump();
    expect(_h(t, 'Arroz (1)'), 0, reason: 'começa sem altura');
    expect(_y(t, const ValueKey('Feijão')), feijao0);
    await t.pump(SsMotion.medium ~/ 2);
    final meio = _h(t, 'Arroz (1)');
    expect(meio, greaterThan(0));
    expect(meio, lessThan(_alto));
    final feijaoMeio = _y(t, const ValueKey('Feijão'));
    expect(feijaoMeio, greaterThan(feijao0));
    expect(feijaoMeio, lessThan(feijao0 + _alto));
    await t.pumpAndSettle();
    expect(_h(t, 'Arroz (1)'), _alto);
    expect(_y(t, const ValueKey('Feijão')), feijao0 + _alto);
    // A entrada não pega o foco.
    expect(FocusManager.instance.primaryFocus?.context?.widget is EditableText, isFalse);
  });

  testWidgets('Excluir: encolhe, o de baixo sobe e só no fim chama onRemoved', (t) async {
    await t.pumpWidget(_app(const _Lista()));
    final cafe0 = _y(t, const ValueKey('Café'));
    await t.tap(find.byKey(const ValueKey('del Feijão')));
    await t.pump();
    await t.pump(SsMotion.medium ~/ 2);
    final meio = _h(t, 'Feijão');
    expect(meio, greaterThan(0));
    expect(meio, lessThan(_alto));
    expect(_y(t, const ValueKey('Café')), lessThan(cafe0));
    expect(find.text('Feijão'), findsOneWidget, reason: 'ainda na lista durante a saída');
    // Saindo: fora do toque e da semântica.
    final st = t.state<SsAnimatedItemState>(find.byKey(const ValueKey('Feijão')));
    expect(st.removing, isTrue);
    expect(find.bySemanticsLabel('Feijão'), findsNothing);
    await t.pumpAndSettle();
    expect(find.text('Feijão'), findsNothing);
    expect(_y(t, const ValueKey('Café')), cafe0 - _alto);
    // Chamar de novo não faz nada (o item já saiu).
    await st.remove();
  });

  testWidgets('Reduzir movimento: entra e sai direto, sem animar', (t) async {
    await t.pumpWidget(_app(const _Lista(), reduzir: true));
    await t.tap(find.byKey(const ValueKey('dup Arroz')));
    await t.pump();
    expect(_h(t, 'Arroz (1)'), _alto);
    expect(_fator(t, 'Arroz (1)').isAnimating, isFalse);
    await t.tap(find.byKey(const ValueKey('del Feijão')));
    await t.pump();
    await t.pump();
    expect(find.text('Feijão'), findsNothing);
  });

  testWidgets('a entrada roda uma vez: o ListView.builder que recicla o item não repete', (t) async {
    final itens = List.generate(40, (i) => 'Item $i');
    Widget lista() => ListView.builder(
      itemCount: itens.length,
      itemBuilder: (context, i) => SsAnimatedItem(
        key: ValueKey(itens[i]),
        animateIn: i == 1, // o app ainda marca o item como novo
        child: SizedBox(height: _alto, child: Text(itens[i])),
      ),
    );
    await t.pumpWidget(_app(lista()));
    await t.pump(SsMotion.medium ~/ 2);
    expect(_h(t, 'Item 1'), lessThan(_alto));
    await t.pumpAndSettle();
    await t.drag(find.byType(ListView), const Offset(0, -2000));
    await t.pumpAndSettle();
    expect(find.text('Item 1'), findsNothing, reason: 'saiu da tela e foi reciclado');
    await t.drag(find.byType(ListView), const Offset(0, 4000));
    await t.pump();
    expect(_h(t, 'Item 1'), _alto, reason: 'voltou sem animar de novo');
    expect(_fator(t, 'Item 1').isAnimating, isFalse);
  });

  testWidgets('foco no item que sai vai para o vizinho (o próximo; no fim, o anterior)', (t) async {
    await t.pumpWidget(_app(const _Lista()));
    Key? itemDoFoco() =>
        FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<SsAnimatedItem>()?.key;
    Future<void> tecla(LogicalKeyboardKey k) async {
      await t.sendKeyEvent(k);
      await t.pump();
    }

    for (var i = 0; i < 4; i++) {
      await tecla(LogicalKeyboardKey.tab); // Duplicar e Excluir do Arroz, Duplicar e Excluir do Feijão
    }
    expect(itemDoFoco(), const ValueKey('Feijão'));
    await tecla(LogicalKeyboardKey.enter);
    expect(itemDoFoco(), const ValueKey('Café'), reason: 'o foco foi para o próximo item');
    await t.pumpAndSettle();
    await tecla(LogicalKeyboardKey.tab); // Excluir do Café, o último
    expect(itemDoFoco(), const ValueKey('Café'));
    await tecla(LogicalKeyboardKey.enter);
    expect(itemDoFoco(), const ValueKey('Arroz'), reason: 'sem próximo, o foco foi para o anterior');
    await t.pumpAndSettle();
    expect(find.text('Café'), findsNothing);
  });

  testWidgets('remove() pela GlobalKey e child sem builder', (t) async {
    final key = GlobalKey<SsAnimatedItemState>();
    var saiu = false;
    await t.pumpWidget(
      _app(
        SsAnimatedItem(
          key: key,
          onRemoved: () => saiu = true,
          child: const SizedBox(height: _alto, child: Text('x')),
        ),
      ),
    );
    key.currentState!.remove();
    await t.pump();
    await t.pump(SsMotion.medium ~/ 2);
    expect(saiu, isFalse);
    await t.pumpAndSettle();
    expect(saiu, isTrue);
  });
}
