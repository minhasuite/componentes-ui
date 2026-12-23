// v1.99.0 (minhasuite/issues#350): o menu ⋮/+ (SsOverflowMenu) e o balão (SsPopover) nascem do botão e voltam para
// ele ao fechar. A conferência mede o painel no meio da animação e no fim: o ponto que fica parado na escala (a
// origem) é o centro do botão no menu e a ponta da seta no balão, abrindo para baixo e para cima. Fechar (toque fora,
// Esc, escolha) anima de volta; com Reduzir movimento aparece e some no 1º quadro.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:componentes_ui/testing.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {bool reduzir = false, bool escuro = false}) => MaterialApp(
  theme: escuro ? AppTheme.dark : AppTheme.light,
  locale: const Locale('pt', 'BR'),
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduzir),
    child: child!,
  ),
  home: Scaffold(body: child),
);

List<SsMenuAction> _video(List<String> feitos) => [
  SsMenuAction(Icons.edit_outlined, 'Renomear', () => feitos.add('renomear')),
  SsMenuAction(Icons.copy_rounded, 'Duplicar', () => feitos.add('duplicar')),
  SsMenuAction(Icons.drive_file_move_outline, 'Mover para…', () => feitos.add('mover')),
  SsMenuAction(Icons.delete_outline, 'Apagar', () => feitos.add('apagar'), destructive: true),
];

/// O painel do menu: o Material mais perto da primeira linha.
Rect _painel(WidgetTester t) =>
    t.getRect(find.ancestor(of: find.text('Renomear'), matching: find.byType(Material)).first);

/// O ponto que ficou parado entre o painel [meio] (escalado) e o [fim] (escala 1).
Offset _origem(Rect meio, Rect fim) {
  final s = meio.width / fim.width;
  expect(s, lessThan(.98), reason: 'no meio do caminho a escala ainda é menor que 1');
  return Offset((meio.left - s * fim.left) / (1 - s), (meio.top - s * fim.top) / (1 - s));
}

Matcher _perto(Offset o) => predicate<Offset>((p) => (p - o).distance < 1.5, 'perto de $o');

void main() {
  group('SsOverflowMenu nasce do botão', () {
    for (final (nome, lugar) in [('para baixo', Alignment.topRight), ('para cima', Alignment.bottomLeft)]) {
      testWidgets('abre $nome com a origem no centro do ⋮ e fecha voltando para ele', (t) async {
        final feitos = <String>[];
        await t.pumpWidget(
          _app(
            Align(
              alignment: lugar,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SsOverflowMenu(items: _video(feitos)),
              ),
            ),
          ),
        );
        final botao = t.getRect(find.byType(IconButton));
        await t.tap(find.byType(IconButton));
        await t.pump();
        await t.pump();
        await t.pump(const Duration(milliseconds: 90));
        final meio = _painel(t);
        await t.pumpAndSettle();
        final fim = _painel(t);
        expect(_origem(meio, fim), _perto(botao.center));
        if (lugar == Alignment.bottomLeft) {
          expect(fim.bottom, lessThanOrEqualTo(botao.top), reason: 'sem espaço embaixo, abre para cima');
        } else {
          expect(fim.top, greaterThanOrEqualTo(botao.bottom));
          expect(fim.right, moreOrLessEquals(botao.right), reason: 'na metade direita, alinhado pelo fim');
        }
        // Linhas: botões no leitor de tela, com o alvo de 48 no padrão.
        expect(t.getSemantics(find.text('Renomear')), isSemantics(label: 'Renomear', isButton: true));
        expect(
          t.getRect(find.ancestor(of: find.text('Apagar'), matching: find.byType(InkWell)).first).height,
          greaterThanOrEqualTo(48),
        );

        // Toque fora: encolhe de volta para o botão e some.
        await t.tapAt(const Offset(200, 300));
        await t.pump();
        await t.pump(const Duration(milliseconds: 60));
        expect(find.text('Renomear'), findsOneWidget, reason: 'a saída anima');
        final saindo = _painel(t);
        expect(_origem(saindo, fim), _perto(botao.center));
        await t.pumpAndSettle();
        expect(find.text('Renomear'), findsNothing);
        expect(feitos, isEmpty);
      });
    }

    testWidgets('com child (+) abre do centro dele; Esc fecha animando; escolher chama a ação', (t) async {
      final feitos = <String>[];
      await t.pumpWidget(
        _app(
          Center(
            child: SsOverflowMenu(
              tooltip: 'Novo',
              items: _video(feitos),
              child: const SizedBox(width: 48, height: 48, child: Icon(Icons.add_rounded)),
            ),
          ),
        ),
      );
      final botao = t.getRect(find.byIcon(Icons.add_rounded));
      expect(find.ssTooltip('Novo'), findsOneWidget);
      await t.tap(find.byIcon(Icons.add_rounded));
      await t.pump();
      await t.pump();
      await t.pump(const Duration(milliseconds: 90));
      final meio = _painel(t);
      await t.pumpAndSettle();
      expect(_origem(meio, _painel(t)), _perto(botao.center));

      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pump();
      await t.pump(const Duration(milliseconds: 60));
      expect(find.text('Renomear'), findsOneWidget, reason: 'o Esc fecha com a saída animada');
      await t.pumpAndSettle();
      expect(find.text('Renomear'), findsNothing);

      await t.tap(find.byIcon(Icons.add_rounded));
      await t.pumpAndSettle();
      await t.tap(find.text('Apagar'));
      await t.pumpAndSettle();
      expect(feitos, ['apagar']);
      expect(find.text('Renomear'), findsNothing);
    });

    testWidgets('teclado: Tab chega à linha e o Enter escolhe', (t) async {
      final feitos = <String>[];
      await t.pumpWidget(_app(Center(child: SsOverflowMenu(items: _video(feitos)))));
      await t.tap(find.byType(IconButton));
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(feitos, ['renomear']);
    });

    testWidgets('Reduzir movimento: pronto no 1º quadro e some direto', (t) async {
      await t.pumpWidget(_app(Center(child: SsOverflowMenu(items: _video([]))), reduzir: true));
      await t.tap(find.byType(IconButton));
      await t.pump();
      final primeiro = _painel(t);
      expect(ModalRoute.of(t.element(find.text('Renomear')))!.animation!.value, 1);
      await t.pumpAndSettle();
      expect(_painel(t), primeiro);
      await t.tapAt(const Offset(5, 5));
      await t.pump();
      expect(find.text('Renomear'), findsNothing);
    });
  });

  group('SsPopover nasce da ponta da seta', () {
    for (final (nome, lugar) in [('para baixo', Alignment.topLeft), ('para cima', Alignment.bottomLeft)]) {
      testWidgets('abre $nome com a origem na seta e volta para ela', (t) async {
        await t.pumpWidget(
          _app(
            Align(
              alignment: lugar,
              child: const Padding(
                padding: EdgeInsets.all(24),
                child: SsPopover(label: 'Detalhes', title: 'Como calculamos', child: Text('Média de 3 meses.')),
              ),
            ),
          ),
        );
        final botao = t.getRect(find.text('Detalhes'));
        await t.tap(find.text('Detalhes'));
        await t.pump();
        await t.pump();
        await t.pump(const Duration(milliseconds: 90));
        Rect balao() => t.getRect(
          find.ancestor(
            of: find.text('Média de 3 meses.'),
            matching: find.byWidgetPredicate((w) => w is CustomPaint && '${w.painter.runtimeType}' == '_Moldura'),
          ),
        );
        final meio = balao();
        await t.pumpAndSettle();
        final fim = balao();
        final up = lugar == Alignment.bottomLeft;
        // A ponta da seta: o x do centro do botão, 8 px para fora da borda do balão do lado do botão.
        final ponta = Offset(botao.center.dx, up ? fim.bottom + 8 : fim.top - 8);
        expect(_origem(meio, fim), _perto(ponta));
        if (up) expect(fim.bottom, lessThan(botao.top));

        await t.sendKeyEvent(LogicalKeyboardKey.escape);
        await t.pump();
        await t.pump(const Duration(milliseconds: 60));
        expect(find.text('Média de 3 meses.'), findsOneWidget, reason: 'a saída anima');
        expect(_origem(balao(), fim), _perto(ponta));
        await t.pumpAndSettle();
        expect(find.text('Média de 3 meses.'), findsNothing);
      });
    }

    testWidgets('Reduzir movimento: pronto no 1º quadro; SsPopover.close fecha direto', (t) async {
      await t.pumpWidget(
        _app(
          Center(
            child: SsPopover(
              label: 'Detalhes',
              child: Builder(
                builder: (ctx) => SsButton.text(label: 'Entendi', onPressed: () => SsPopover.close(ctx)),
              ),
            ),
          ),
          reduzir: true,
        ),
      );
      await t.tap(find.text('Detalhes'));
      await t.pump();
      expect(ModalRoute.of(t.element(find.text('Entendi')))!.animation!.value, 1);
      await t.tap(find.text('Entendi'));
      await t.pump();
      expect(find.text('Entendi'), findsNothing);
    });
  });

  test('versão 1.108.0; seção no README, linha em Versões e catálogo', () {
    expect(ssComponentesUiVersion, '1.108.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.108.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.99.0: menu e balão que nascem do botão'));
    expect(readme, contains('- `v1.99.0` ('));
    expect(readme, contains('ref: v1.108.0'));
    expect(readme, contains('minhasuite/issues#350'));
    expect(File('test/catalogo.dart').readAsStringSync(), contains('comV1990('));
  });
}
