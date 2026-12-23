// v1.59.0 (minhasuite/issues#249): SsPagedList.fetch, a lista paginada que busca as páginas sozinha, com os
// estados (esqueleto, erro, sem conexão, vazio), grupos com total, recarga por chave, descarte da resposta de um
// filtro antigo, remoção local do "Desfazer" e o erro de "carregar mais" no rodapé. O construtor antigo continua igual.
import 'dart:async';
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {ThemeData? theme}) => MaterialApp(
  theme: theme ?? AppTheme.light,
  locale: const Locale('pt', 'BR'),
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  home: Scaffold(body: child),
);

class _Rede implements Exception {}

/// As ilustrações e o esqueleto animam para sempre: pump fixo no lugar do pumpAndSettle.
Future<void> _assenta(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 250));
  }
}

/// (dia, nome, valor)
typedef _It = (String, String, int);

Widget _linha(BuildContext context, _It it) => SizedBox(height: 56, child: Text('${it.$2} ${it.$3}'));

void main() {
  testWidgets('carrega a 1ª página com esqueleto, a 2ª ao rolar e para no fim', (t) async {
    final pedidas = <int>[];
    await t.pumpWidget(
      _app(
        SsPagedList<int>.fetch(
          fetch: (p) async {
            pedidas.add(p);
            await Future<void>.delayed(const Duration(milliseconds: 10));
            return SsPage([for (var i = 0; i < 20; i++) (p - 1) * 20 + i], hasMore: p < 2);
          },
          emptyTitle: 'Nenhum item',
          itemBuilder: (_, i) => SizedBox(height: 56, child: Text('item $i')),
        ),
      ),
    );
    expect(find.byType(SkeletonList), findsOneWidget);
    await t.pump(const Duration(milliseconds: 20));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('item 0'), findsOneWidget);
    expect(pedidas, [1]);

    await t.drag(find.byType(CustomScrollView), const Offset(0, -900));
    await t.pump(const Duration(milliseconds: 20));
    await t.pump(const Duration(seconds: 1));
    expect(pedidas, [1, 2]);

    await t.drag(find.byType(CustomScrollView), const Offset(0, -3000));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('item 39'), findsOneWidget);
    expect(pedidas, [1, 2], reason: 'sem hasMore não pede de novo');
  });

  testWidgets('grupos com total que se completa quando a página seguinte traz mais do mesmo dia', (t) async {
    final paginas = <int, List<_It>>{
      1: [('Hoje', 'Mercado', 10), ('Hoje', 'Padaria', 5)],
      2: [('Hoje', 'Feira', 7), ('Ontem', 'Posto', 50)],
    };
    final chave = GlobalKey<SsPagedListState<_It>>();
    await t.pumpWidget(
      _app(
        SsPagedList<_It>.fetch(
          key: chave,
          fetch: (p) async => SsPage(paginas[p]!, hasMore: p == 1),
          emptyTitle: 'Nenhum lançamento',
          sectionOf: (it) => it.$1,
          sectionTotal: (l) => 'total ${l.fold<int>(0, (s, it) => s + it.$3)}',
          itemBuilder: _linha,
        ),
      ),
    );
    await _assenta(t);
    expect(find.text('HOJE'), findsOneWidget);
    expect(find.text('total 15'), findsOneWidget);

    await t.tap(find.text(SsStrings.pt.loadMore));
    await _assenta(t);
    expect(find.text('total 22'), findsOneWidget);
    expect(find.text('ONTEM'), findsOneWidget);
    expect(find.text('total 50'), findsOneWidget);
    expect(find.byType(SsGroupHeader), findsNWidgets(2));
    expect(chave.currentState!.items.length, 4);
  });

  testWidgets('reloadKey recarrega do zero e a resposta do filtro antigo é descartada', (t) async {
    final pendentes = <String, Completer<SsPage<String>>>{};
    final metas = <Object?>[];
    Widget lista(String filtro) => _app(
      SsPagedList<String>.fetch(
        reloadKey: filtro,
        fetch: (p) => (pendentes[filtro] = Completer<SsPage<String>>()).future,
        onFirstPage: (pg) => metas.add(pg.meta),
        emptyTitle: 'Nenhum',
        header: const TextField(key: ValueKey('busca')),
        itemBuilder: (_, s) => SizedBox(height: 56, child: Text(s)),
      ),
    );
    await t.pumpWidget(lista('a'));
    await t.pumpWidget(lista('b'));
    pendentes['b']!.complete(const SsPage(['de b'], hasMore: false, meta: 'meta b'));
    await _assenta(t);
    pendentes['a']!.complete(const SsPage(['de a'], hasMore: false, meta: 'meta a'));
    await _assenta(t);
    expect(find.text('de b'), findsOneWidget);
    expect(find.text('de a'), findsNothing);
    expect(metas, ['meta b']);

    // O campo do cabeçalho continua o mesmo (não perde o foco a cada letra).
    await t.tap(find.byKey(const ValueKey('busca')));
    await t.pump();
    final foco = FocusManager.instance.primaryFocus;
    await t.pumpWidget(lista('c'));
    expect(FocusManager.instance.primaryFocus, same(foco));
    pendentes['c']!.complete(const SsPage(['de c'], hasMore: false));
    await _assenta(t);
    expect(find.text('de c'), findsOneWidget);
  });

  testWidgets('remoção local (Desfazer) e refresh pela chave sem ir ao servidor na remoção', (t) async {
    var pedidos = 0;
    final chave = GlobalKey<SsPagedListState<String>>();
    await t.pumpWidget(
      _app(
        SsPagedList<String>.fetch(
          key: chave,
          fetch: (p) async {
            pedidos++;
            return const SsPage(['A', 'B', 'C'], hasMore: false);
          },
          emptyTitle: 'Nenhum',
          itemBuilder: (_, s) => SizedBox(height: 56, child: Text('linha $s')),
        ),
      ),
    );
    await _assenta(t);
    final st = chave.currentState!;
    final i = st.indexOf('B');
    st.removeLocal('B');
    await t.pump();
    expect(find.text('linha B'), findsNothing);
    st.insertLocal(i, 'B');
    await t.pump();
    expect(st.items, ['A', 'B', 'C']);
    st.removeWhereLocal((s) => s == 'C');
    await t.pump();
    expect(st.items, ['A', 'B']);
    expect(pedidos, 1);

    await st.refresh();
    await _assenta(t);
    expect(st.items, ['A', 'B', 'C']);
    expect(pedidos, 2);
  });

  testWidgets('hiddenWhere esconde sem ir ao servidor; o vazio e o total do grupo contam só o que aparece', (t) async {
    var pedidos = 0;
    var ocultos = <String>{};
    late StateSetter refaz;
    final chave = GlobalKey<SsPagedListState<_It>>();
    await t.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) {
            refaz = setState;
            return SsPagedList<_It>.fetch(
              key: chave,
              fetch: (p) async {
                pedidos++;
                return const SsPage([('Hoje', 'pão', 5), ('Hoje', 'leite', 7)], hasMore: false);
              },
              hiddenWhere: (it) => ocultos.contains(it.$2),
              sectionOf: (it) => it.$1,
              sectionTotal: (l) => 'total ${l.fold<int>(0, (a, it) => a + it.$3)}',
              emptyTitle: 'Nenhum lançamento',
              itemBuilder: _linha,
            );
          },
        ),
      ),
    );
    await _assenta(t);
    expect(find.text('total 12'), findsOneWidget);
    refaz(() => ocultos = {'pão'});
    await _assenta(t);
    expect(find.text('pão 5'), findsNothing);
    expect(find.text('total 7'), findsOneWidget);
    expect(chave.currentState!.items, hasLength(1));
    refaz(() => ocultos = {'pão', 'leite'});
    await _assenta(t);
    expect(find.text('Nenhum lançamento'), findsOneWidget);
    refaz(() => ocultos = {});
    await _assenta(t);
    expect(find.text('pão 5'), findsOneWidget);
    expect(pedidos, 1);
  });

  testWidgets('vazio com título, frase e ação; com título de tela, dentro do SsScreenHeader', (t) async {
    var tocou = false;
    await t.pumpWidget(
      _app(
        SsPagedList<String>.fetch(
          title: 'Categorias',
          actions: [SsHeaderAction(icon: Icons.add, tooltip: 'Nova categoria', onPressed: () {})],
          fetch: (p) async => const SsPage([], hasMore: false),
          emptyIllustration: SsIllustration.empty,
          emptyTitle: 'Nenhuma categoria',
          emptySubtitle: 'As categorias que você criar aparecem aqui.',
          emptyActionLabel: 'Nova categoria',
          onEmptyAction: () => tocou = true,
          itemBuilder: (_, s) => Text(s),
        ),
      ),
    );
    await _assenta(t);
    expect(find.byType(SsScreenHeader), findsOneWidget);
    expect(find.text('Nenhuma categoria'), findsOneWidget);
    expect(find.text('As categorias que você criar aparecem aqui.'), findsOneWidget);
    await t.tap(find.widgetWithText(SsButton, 'Nova categoria'));
    expect(tocou, isTrue);
  });

  testWidgets('erro da 1ª página com Tentar de novo, sem conexão e o erro do app', (t) async {
    var falhar = true;
    await t.pumpWidget(
      _app(
        SsPagedList<String>.fetch(
          fetch: (p) async => falhar ? throw StateError('x') : const SsPage(['ok'], hasMore: false),
          errorMessage: (_) => 'A API caiu.',
          emptyTitle: 'Nenhum',
          itemBuilder: (_, s) => Text(s),
        ),
      ),
    );
    await _assenta(t);
    expect(find.byType(SsErrorView), findsOneWidget);
    expect(find.text('A API caiu.'), findsOneWidget);
    falhar = false;
    await t.tap(find.text(SsStrings.pt.retry));
    await _assenta(t);
    expect(find.text('ok'), findsOneWidget);

    await t.pumpWidget(
      _app(
        SsPagedList<String>.fetch(
          key: const ValueKey('rede'),
          fetch: (p) async => throw _Rede(),
          isOffline: (e) => e is _Rede,
          emptyTitle: 'Nenhum',
          itemBuilder: (_, s) => Text(s),
        ),
      ),
    );
    await _assenta(t);
    expect(find.text(SsStrings.pt.offlineError), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is SsIllustrationArt && w.illustration == SsIllustration.offline),
      findsOneWidget,
    );

    await t.pumpWidget(
      _app(
        SsPagedList<String>.fetch(
          key: const ValueKey('plano'),
          fetch: (p) async => throw StateError('plano'),
          errorBuilder: (_, e) => const Text('Recurso do plano Pro'),
          emptyTitle: 'Nenhum',
          itemBuilder: (_, s) => Text(s),
        ),
      ),
    );
    await _assenta(t);
    expect(find.text('Recurso do plano Pro'), findsOneWidget);
  });

  testWidgets('erro ao carregar mais deixa os itens e põe Tentar de novo no rodapé', (t) async {
    var falhar = true;
    await t.pumpWidget(
      _app(
        SsPagedList<String>.fetch(
          fetch: (p) async {
            if (p == 1) return const SsPage(['primeiro'], hasMore: true);
            if (falhar) throw StateError('x');
            return const SsPage(['segundo'], hasMore: false);
          },
          emptyTitle: 'Nenhum',
          itemBuilder: (_, s) => SizedBox(height: 56, child: Text(s)),
        ),
      ),
    );
    await _assenta(t);
    await t.tap(find.text(SsStrings.pt.loadMore));
    await _assenta(t);
    expect(find.text('primeiro'), findsOneWidget);
    expect(find.text(SsStrings.pt.genericError), findsOneWidget);
    falhar = false;
    await t.tap(find.text(SsStrings.pt.retry));
    await _assenta(t);
    expect(find.text('segundo'), findsOneWidget);
    expect(find.text(SsStrings.pt.genericError), findsNothing);
  });

  testWidgets('refresh falha com itens na tela: Tentar de novo recarrega a 1ª página, sem emendar a 2ª', (t) async {
    final pedidas = <int>[];
    var versao = 1;
    var falhar = false;
    final chave = GlobalKey<SsPagedListState<String>>();
    await t.pumpWidget(
      _app(
        SsPagedList<String>.fetch(
          key: chave,
          fetch: (p) async {
            pedidas.add(p);
            if (falhar) throw StateError('x');
            return SsPage(['v$versao p$p'], hasMore: p == 1);
          },
          emptyTitle: 'Nenhum',
          itemBuilder: (_, s) => SizedBox(height: 56, child: Text(s)),
        ),
      ),
    );
    await _assenta(t);
    expect(find.text('v1 p1'), findsOneWidget);

    // Com hasMore: o retry não pode buscar a página 2 e emendar na lista velha.
    falhar = true;
    await chave.currentState!.refresh();
    await _assenta(t);
    expect(find.text('v1 p1'), findsOneWidget);
    expect(find.text(SsStrings.pt.genericError), findsOneWidget);
    falhar = false;
    versao = 2;
    pedidas.clear();
    await t.tap(find.text(SsStrings.pt.retry));
    await _assenta(t);
    expect(pedidas, [1]);
    expect(chave.currentState!.items, ['v2 p1']);
    expect(find.text(SsStrings.pt.genericError), findsNothing);

    // Sem hasMore (fim da lista): o retry não fica morto.
    await t.tap(find.text(SsStrings.pt.loadMore));
    await _assenta(t);
    expect(chave.currentState!.items, ['v2 p1', 'v2 p2']);
    falhar = true;
    await chave.currentState!.refresh();
    await _assenta(t);
    expect(find.text(SsStrings.pt.retry), findsOneWidget);
    falhar = false;
    versao = 3;
    pedidas.clear();
    await t.tap(find.text(SsStrings.pt.retry));
    await _assenta(t);
    expect(pedidas, [1]);
    expect(chave.currentState!.items, ['v3 p1']);
  });

  testWidgets('troca de filtro que falha tira os itens do filtro antigo e mostra o erro inteiro', (t) async {
    var falhar = false;
    Widget lista(String filtro) => _app(
      SsPagedList<String>.fetch(
        reloadKey: filtro,
        fetch: (p) async => falhar ? throw StateError('x') : SsPage(['de $filtro'], hasMore: false),
        errorMessage: (_) => 'A API caiu.',
        emptyTitle: 'Nenhum',
        itemBuilder: (_, s) => SizedBox(height: 56, child: Text(s)),
      ),
    );
    await t.pumpWidget(lista('a'));
    await _assenta(t);
    expect(find.text('de a'), findsOneWidget);
    falhar = true;
    await t.pumpWidget(lista('b'));
    await _assenta(t);
    expect(find.text('de a'), findsNothing);
    expect(find.byType(SsErrorView), findsOneWidget);
    falhar = false;
    await t.tap(find.text(SsStrings.pt.retry));
    await _assenta(t);
    expect(find.text('de b'), findsOneWidget);
  });

  testWidgets('o construtor antigo continua igual (lista pronta, Carregar mais, sem esqueleto)', (t) async {
    var mais = 0;
    await t.pumpWidget(
      _app(
        SsPagedList<String>(
          items: const ['um', 'dois'],
          hasMore: true,
          onLoadMore: () async => mais++,
          itemBuilder: (_, s) => Text(s),
        ),
      ),
    );
    await t.pump();
    expect(find.text('um'), findsOneWidget);
    expect(find.byType(SkeletonList), findsNothing);
    expect(find.byType(ListView), findsOneWidget);
    await t.tap(find.text(SsStrings.pt.loadMore));
    await t.pump();
    expect(mais, greaterThan(0));
  });

  testWidgets('escuro e texto em 1,6×: vazio e rodapé de erro sem estouro', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(
      _app(
        theme: AppTheme.dark,
        SsPagedList<String>.fetch(
          title: 'Pedidos',
          fetch: (p) async => const SsPage([], hasMore: false),
          emptyTitle: 'Nenhum pedido aberto',
          emptySubtitle: 'Os pedidos que você abrir aparecem aqui, do mais novo para o mais antigo.',
          emptyActionLabel: 'Novo pedido',
          onEmptyAction: () {},
          itemBuilder: (_, s) => Text(s),
        ),
      ),
    );
    await _assenta(t);
    expect(t.takeException(), isNull);
    expect(find.text('Nenhum pedido aberto'), findsOneWidget);
  });

  test('versão 1.107.0; seção no README, linha em Versões, MIGRACAO e catálogo', () {
    expect(ssComponentesUiVersion, '1.107.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.107.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.59.0: SsPagedList.fetch'));
    expect(readme, contains('- `v1.59.0` ('));
    expect(File('../docs/MIGRACAO.md').readAsStringSync(), contains('SsPagedList.fetch'));
    expect(File('test/catalogo_v1590.dart').readAsStringSync(), contains("'ss-paged-list-fetch'"));
  });
}
