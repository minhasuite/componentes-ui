// v1.58.0: paginação em sliver (SsAsyncSliver(hasMore:, onLoadMore:), minhasuite/meu-gestor-app#67): a lista
// paginada debaixo do SsScreenHeader, com o comportamento do SsPagedList.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget sliver) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(
    body: CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(child: SizedBox(height: 120, child: Text('Cabeçalho'))),
        sliver,
      ],
    ),
  ),
);

/// Lista que cresce de 30 em 30 até [total]; [falhaNa] faz a página de número dado lançar.
class _Paginada extends StatefulWidget {
  const _Paginada({this.falhaNa});
  final int total = 90;
  final int? falhaNa;
  @override
  State<_Paginada> createState() => _PaginadaState();
}

class _PaginadaState extends State<_Paginada> {
  final itens = <int>[for (var i = 0; i < 30; i++) i];
  var paginas = 1;
  var pedidos = 0;

  Future<void> _mais() async {
    pedidos++;
    await Future<void>.delayed(const Duration(milliseconds: 10));
    if (paginas + 1 == widget.falhaNa) throw Exception('falhou');
    setState(() {
      paginas++;
      itens.addAll([for (var i = itens.length; i < itens.length + 30 && i < widget.total; i++) i]);
    });
  }

  @override
  Widget build(BuildContext context) => _app(
    SsAsyncSliver<List<int>>(
      value: AsyncValue.data(List.of(itens)),
      data: (l) => [for (final i in l) SizedBox(height: 48, child: Text('Item $i'))],
      hasMore: itens.length < widget.total,
      onLoadMore: _mais,
    ),
  );
}

/// Rola de 300 em 300 (deixando as páginas chegarem) até [alvo] aparecer.
Future<void> _rolarAte(WidgetTester t, Finder alvo) async {
  for (var i = 0; i < 60 && alvo.evaluate().isEmpty; i++) {
    await t.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await t.pumpAndSettle();
  }
  expect(alvo, findsOneWidget);
}

void main() {
  testWidgets('rolar até perto do fim pede a próxima página, e no fim mostra "Fim da lista"', (t) async {
    await t.pumpWidget(const _Paginada());
    final s = t.state<_PaginadaState>(find.byType(_Paginada));
    expect(s.pedidos, 0, reason: 'abrir não pede a 2ª página');
    expect(find.text('Item 0'), findsOneWidget);

    await _rolarAte(t, find.text('Item 40'));
    expect(s.paginas, greaterThanOrEqualTo(2));

    await _rolarAte(t, find.text('Fim da lista'));
    expect(s.paginas, 3);
    expect(find.text('Item 89'), findsOneWidget);
    expect(find.text('Fim da lista'), findsOneWidget);
    final antes = s.pedidos;
    await t.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await t.pumpAndSettle();
    expect(s.pedidos, antes, reason: 'sem mais páginas não pede de novo');
  });

  testWidgets('a página seguinte falha: a lista fica, para de pedir sozinha e o "Carregar mais" tenta de novo', (
    t,
  ) async {
    await t.pumpWidget(const _Paginada(falhaNa: 2));
    final s = t.state<_PaginadaState>(find.byType(_Paginada));
    await _rolarAte(t, find.text('Carregar mais'));
    expect(s.pedidos, 1);
    expect(find.text('Item 29'), findsOneWidget);
    await t.drag(find.byType(Scrollable).first, const Offset(0, -100));
    await t.pumpAndSettle();
    expect(s.pedidos, 1, reason: 'depois da falha não insiste sozinho');

    await t.tap(find.text('Carregar mais'));
    await t.pumpAndSettle();
    expect(s.pedidos, 2);
  });

  testWidgets('lista vazia e sem mais páginas não tem rodapé', (t) async {
    await t.pumpWidget(
      _app(
        SsAsyncSliver<List<int>>(
          value: const AsyncValue.data([]),
          data: (_) => const [],
          hasMore: false,
          onLoadMore: () async {},
        ),
      ),
    );
    expect(find.byType(SsLoadMore), findsNothing);
  });

  testWidgets('sem onLoadMore não é paginada (nem rodapé)', (t) async {
    await t.pumpWidget(
      _app(SsAsyncSliver<List<int>>(value: const AsyncValue.data([1]), data: (l) => [for (final i in l) Text('$i')])),
    );
    expect(find.byType(SsLoadMore), findsNothing);
  });

  for (final (escala, empilha) in [(1.0, false), (1.6, true)]) {
    testWidgets('SsStickyActionBar com texto $escala×: resumo ${empilha ? 'em cima' : 'ao lado'} dos botões', (
      t,
    ) async {
      t.platformDispatcher.textScaleFactorTestValue = escala;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      t.view.physicalSize = const Size(390, 844) * 3;
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            bottomNavigationBar: SsStickyActionBar(
              summary: const Text('12 marcados · nunca abaixo do piso'),
              actions: [SsButton(label: 'Enviar para aprovação', expand: false, onPressed: () {})],
            ),
          ),
        ),
      );
      final resumo = t.getRect(find.text('12 marcados · nunca abaixo do piso'));
      final botao = t.getRect(find.byType(SsButton));
      expect(resumo.bottom <= botao.top, empilha);
      if (empilha) expect(botao.right, greaterThan(resumo.center.dx), reason: 'botões à direita, embaixo');
    });
  }

  test('versão 1.103.0; seção no README, linha em Versões, catálogo', () {
    expect(ssComponentesUiVersion, '1.103.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.103.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.58.0: paginação em sliver (SsAsyncSliver com hasMore e onLoadMore)'));
    expect(readme, contains('- `v1.58.0` ('));
    expect(readme, contains('`SsAsyncSliver(hasMore:, onLoadMore:)`'));
    expect(File('test/catalogo_v1580.dart').readAsStringSync(), contains("'ss-async-sliver-paginada'"));
  });
}
