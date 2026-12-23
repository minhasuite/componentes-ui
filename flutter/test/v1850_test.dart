// v1.85.0: modo de botões do SsSwipeAction (endActions:) e do SsListItem (swipeEndActions:), minhasuite/issues#340.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {bool reduz = false}) => MaterialApp(
  theme: AppTheme.light,
  home: Builder(
    builder: (ctx) => MediaQuery(
      data: MediaQuery.of(ctx).copyWith(disableAnimations: reduz),
      child: Scaffold(body: child),
    ),
  ),
);

class _Registro {
  final arquivou = <String>[];
  final apagou = <String>[];
  var tocou = 0;
}

List<SsSwipeSide> _acoes(String i, _Registro r, {void Function(String)? apagar}) => [
  SsSwipeSide(
    icon: Icons.archive_outlined,
    label: 'Arquivar',
    color: AppColors.success,
    onTrigger: () => r.arquivou.add(i),
  ),
  SsSwipeSide(
    icon: Icons.delete_outline,
    label: 'Apagar',
    color: AppColors.danger,
    destructive: true,
    onTrigger: () => (apagar ?? r.apagou.add)(i),
  ),
];

Widget _lista(List<String> itens, _Registro r, {void Function(String)? apagar, int extra = 0}) => ListView(
  children: [
    for (final i in itens)
      SsSwipeAction(
        key: ValueKey(i),
        endActions: _acoes(i, r, apagar: apagar),
        child: GestureDetector(
          onTap: () => r.tocou++,
          child: SizedBox(height: 56, child: Text(i)),
        ),
      ),
    for (var k = 0; k < extra; k++) SizedBox(height: 80, child: Text('Fim $k')),
  ],
);

double _x(WidgetTester t, String texto) => t.getTopLeft(find.text(texto)).dx;

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  // Largura 800, 2 botões de 80: aberta em -160, metade em 80.
  testWidgets('arrastar além da metade abre e a linha para aberta mostrando os botões', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(_lista(['Leite', 'Pão'], r)));
    await t.drag(find.text('Leite'), const Offset(-120, 0));
    await t.pumpAndSettle();
    expect(_x(t, 'Leite'), -2 * SsSwipeAction.actionWidth);
    expect(find.text('Arquivar'), findsOneWidget);
    expect(find.text('Apagar'), findsOneWidget);
    expect(r.arquivou, isEmpty);
    expect(r.apagou, isEmpty);
  });

  testWidgets('soltar antes da metade volta', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(_lista(['Leite'], r)));
    await t.drag(find.text('Leite'), const Offset(-60, 0));
    await t.pumpAndSettle();
    expect(_x(t, 'Leite'), 0);
    expect(find.text('Arquivar'), findsNothing);
  });

  testWidgets('arrastar além da largura aberta é elástico e não dispara ação', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(_lista(['Leite'], r)));
    final g = await t.startGesture(t.getCenter(find.text('Leite')));
    for (var i = 0; i < 20; i++) {
      await g.moveBy(const Offset(-40, 0));
      await t.pump();
    }
    // 800 px de arrasto: o deslocamento mostrado fica bem aquém (elástico, no máximo +25% da largura).
    expect(_x(t, 'Leite'), greaterThan(-160 - 800 * .25 - 1));
    await g.up();
    await t.pumpAndSettle();
    expect(_x(t, 'Leite'), -160);
    expect(r.arquivou, isEmpty);
    expect(r.apagou, isEmpty);
  });

  testWidgets('tocar no botão faz a ação e fecha a linha', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(_lista(['Leite'], r)));
    await t.drag(find.text('Leite'), const Offset(-200, 0));
    await t.pumpAndSettle();
    await t.tap(find.text('Arquivar'));
    await t.pumpAndSettle();
    expect(r.arquivou, ['Leite']);
    expect(_x(t, 'Leite'), 0);
    expect(find.text('Arquivar'), findsNothing);
  });

  testWidgets('Apagar encolhe e sai da lista; se o app não tira, volta ao lugar', (t) async {
    final r = _Registro();
    final itens = ['Leite', 'Pão'];
    late StateSetter set;
    await t.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (_, s) {
            set = s;
            return _lista(itens, r, apagar: (i) => set(() => itens.remove(i)));
          },
        ),
      ),
    );
    await t.drag(find.text('Leite'), const Offset(-200, 0));
    await t.pumpAndSettle();
    await t.tap(find.text('Apagar'));
    await t.pumpAndSettle();
    expect(itens, ['Pão']);
    expect(find.text('Leite'), findsNothing);

    // O app não tira (cancelou): a linha volta fechada e com a altura.
    final r2 = _Registro();
    await t.pumpWidget(_app(_lista(['Ovos'], r2, apagar: (_) {})));
    await t.drag(find.text('Ovos'), const Offset(-200, 0));
    await t.pumpAndSettle();
    await t.tap(find.text('Apagar'));
    await t.pumpAndSettle();
    expect(t.getSize(find.byType(SsSwipeAction)).height, 56);
    expect(_x(t, 'Ovos'), 0);
  });

  testWidgets('tocar fora fecha; tocar na linha aberta fecha sem tocar no item', (t) async {
    final r = _Registro();
    await t.pumpWidget(
      _app(
        Column(
          children: [
            Expanded(child: _lista(['Leite'], r)),
            const SizedBox(height: 100, child: Text('Fora')),
          ],
        ),
      ),
    );
    await t.drag(find.text('Leite'), const Offset(-200, 0));
    await t.pumpAndSettle();
    await t.tap(find.text('Fora'));
    await t.pumpAndSettle();
    expect(_x(t, 'Leite'), 0);

    await t.drag(find.text('Leite'), const Offset(-200, 0));
    await t.pumpAndSettle();
    await t.tapAt(t.getCenter(find.byType(SsSwipeAction)) - const Offset(200, 0));
    await t.pumpAndSettle();
    expect(_x(t, 'Leite'), 0);
    expect(r.tocou, 0);
    // Fechada, o toque volta a chegar ao item.
    await t.tap(find.text('Leite'));
    expect(r.tocou, 1);
  });

  testWidgets('abrir a segunda linha fecha a primeira', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(_lista(['Leite', 'Pão'], r)));
    await t.drag(find.text('Leite'), const Offset(-200, 0));
    await t.pumpAndSettle();
    expect(_x(t, 'Leite'), -160);
    await t.drag(find.text('Pão'), const Offset(-200, 0));
    await t.pumpAndSettle();
    expect(_x(t, 'Pão'), -160);
    expect(_x(t, 'Leite'), 0);
  });

  testWidgets('rolar a lista fecha a aberta', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(_lista(['Leite', 'Pão'], r, extra: 12)));
    await t.drag(find.text('Leite'), const Offset(-200, 0));
    await t.pumpAndSettle();
    expect(_x(t, 'Leite'), -160);
    await t.drag(find.text('Fim 2'), const Offset(0, -30));
    await t.pumpAndSettle();
    expect(_x(t, 'Leite'), 0);
  });

  testWidgets('Reduzir movimento: abre e fecha direto, sem animação', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(_lista(['Leite'], r), reduz: true));
    await t.drag(find.text('Leite'), const Offset(-200, 0));
    await t.pump();
    expect(_x(t, 'Leite'), -160);
    expect(t.hasRunningAnimations, isFalse);
    await t.tap(find.text('Arquivar'));
    await t.pump();
    expect(_x(t, 'Leite'), 0);
    // Soltar antes da metade também volta direto.
    await t.drag(find.text('Leite'), const Offset(-60, 0));
    await t.pump();
    expect(_x(t, 'Leite'), 0);
  });

  testWidgets('leitor de tela: cada botão é ação personalizada; aberta, os botões têm rótulo e acionam', (t) async {
    final h = t.ensureSemantics();
    final r = _Registro();
    await t.pumpWidget(_app(_lista(['Leite'], r)));
    final node = t.getSemantics(find.byType(SsSwipeAction));
    final ids = node.getSemanticsData().customSemanticsActionIds!;
    expect(ids.map((i) => CustomSemanticsAction.getAction(i)!.label), containsAll(['Arquivar', 'Apagar']));
    final arquivar = ids.firstWhere((i) => CustomSemanticsAction.getAction(i)!.label == 'Arquivar');
    node.owner!.performAction(node.id, SemanticsAction.customAction, arquivar);
    await t.pumpAndSettle();
    expect(r.arquivou, ['Leite']);

    await t.drag(find.text('Leite'), const Offset(-200, 0));
    await t.pumpAndSettle();
    expect(find.bySemanticsLabel('Arquivar'), findsOneWidget);
    expect(find.bySemanticsLabel('Apagar'), findsOneWidget);
    expect(t.getSemantics(find.bySemanticsLabel('Arquivar')).getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    h.dispose();
  });

  testWidgets('aberta, Tab foca o botão e Enter aciona', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(_lista(['Leite'], r)));
    await t.drag(find.text('Leite'), const Offset(-200, 0));
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(r.arquivou, ['Leite']);
  });

  testWidgets('cor do botão: o fundo garante AA com o branco no claro e no escuro', (t) async {
    for (final tema in [AppTheme.light, AppTheme.dark]) {
      late SsColors c;
      await t.pumpWidget(
        MaterialApp(
          theme: tema,
          home: Builder(
            builder: (ctx) {
              c = SsColors.of(ctx);
              return const SizedBox();
            },
          ),
        ),
      );
      for (final cor in [c.accentSolid, AppColors.danger]) {
        final bg = ssUntilContrast(cor, AppColors.scrim, const [AppColors.onDark], 4.5);
        expect(ssContrast(AppColors.onDark, bg), greaterThanOrEqualTo(4.5));
      }
    }
  });

  testWidgets('SsListItem(swipeEndActions:) repassa ao SsSwipeAction', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(SsListItem(title: 'Leite', swipeEndActions: _acoes('Leite', r))));
    expect(t.widget<SsSwipeAction>(find.byType(SsSwipeAction)).endActions, hasLength(2));
    await t.drag(find.text('Leite'), const Offset(-200, 0));
    await t.pumpAndSettle();
    await t.tap(find.text('Arquivar'));
    await t.pumpAndSettle();
    expect(r.arquivou, ['Leite']);
  });

  test('end: e endActions: juntos é erro', () {
    expect(
      () => SsSwipeAction(
        end: SsSwipeSide(icon: Icons.delete, label: 'x', color: AppColors.danger, onTrigger: () {}),
        endActions: const [],
        child: const SizedBox(),
      ),
      throwsAssertionError,
    );
  });

  testWidgets('modo end: de antes continua disparando a 35%', (t) async {
    var excluiu = 0;
    await t.pumpWidget(
      _app(
        SsSwipeAction(
          end: SsSwipeSide(icon: Icons.delete, label: 'Excluir', color: AppColors.danger, onTrigger: () => excluiu++),
          child: const SizedBox(height: 56, child: Text('Leite')),
        ),
      ),
    );
    await t.drag(find.text('Leite'), const Offset(-250, 0)); // 31%: não arma
    await t.pumpAndSettle();
    expect(excluiu, 0);
    await t.drag(find.text('Leite'), const Offset(-320, 0)); // 40%: dispara
    await t.pumpAndSettle();
    expect(excluiu, 1);
    expect(_x(t, 'Leite'), 0);
  });

  test('versão 1.111.0; README, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.111.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.111.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.85.0: arrastar a linha e mostrar as ações'));
    expect(readme, contains('- `v1.85.0` ('));
    final par = File('../paridade.yml').readAsStringSync();
    expect(par, contains('SsSwipeAction: ["Ss::RowActionsComponent", "js:ss-row-swipe"]'));
    expect(File('test/catalogo_v1850.dart').readAsStringSync(), contains("'ss-swipe-action-botoes'"));
  });
}
