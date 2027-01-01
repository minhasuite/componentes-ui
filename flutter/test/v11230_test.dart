// v1.123.0 (minhasuite/issues#438, ui-design 4b): a linha que resume os avisos (SsAttentionLine) e a folha da
// lista, o respiro do botão flutuante dado pelo pacote (SsFabScaffold/SsFabScope) e a marca do herói (SsHeroSlot)
// com o teste da tela inicial (ssHomeScreenCheck, de testing.dart).
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:componentes_ui/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void _nada() {}

Widget _app(Widget home, {ThemeData? theme, double scale = 1}) => MaterialApp(
  theme: theme ?? AppTheme.light,
  localizationsDelegates: [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  supportedLocales: SsStrings.supportedLocales,
  locale: const Locale('pt', 'BR'),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  home: home,
);

const _sugestao = SsAttentionItem(
  title: 'Compra de R\$ 23,90 na padaria',
  subtitle: 'Cartão Roxinho',
  tone: SsTone.info,
);
const _acerto = SsAttentionItem(title: 'Parece o pagamento de Rebeca', tone: SsTone.success);

/// Tela com cabeçalho, herói, linha de avisos e [n] linhas.
Widget _tela({bool fab = true, bool avisoAntes = false, bool padFixo = false, int n = 30, bool comEscopo = true}) {
  final corpo = SsScreenHeader(
    title: 'Início',
    slivers: [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, padFixo ? 16 : 16),
        sliver: SliverList.list(
          children: [
            if (avisoAntes) const SsAttentionLine(items: [_sugestao]),
            const SsHeroSlot(
              child: SsCard(child: SizedBox(height: 120, child: Text('Resultado do mês'))),
            ),
            const SizedBox(height: 12),
            if (!avisoAntes) const SsAttentionLine(items: [_sugestao, _acerto]),
            for (var i = 0; i < n; i++) SizedBox(height: 48, child: Text('Linha $i', key: ValueKey('l$i'))),
          ],
        ),
      ),
    ],
  );
  final botao = fab ? SsFab(icon: Icons.add, tooltip: 'Novo', onPressed: _nada) : const SizedBox.shrink();
  return comEscopo
      ? SsFabScaffold(floatingActionButton: botao, body: corpo)
      : Scaffold(floatingActionButton: botao, body: corpo);
}

Future<void> _assenta(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _fim(WidgetTester tester) async {
  final s = tester.state<ScrollableState>(find.byType(Scrollable).first);
  for (var i = 0; i < 3; i++) {
    s.position.jumpTo(s.position.maxScrollExtent);
    await _assenta(tester);
  }
}

void main() {
  test('versão 1.123.0; seção no README, linha em Versões, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.140.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.140.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.123.0: hierarquia da tela inicial'));
    expect(readme, contains('- `v1.123.0` ('));
    expect(readme, contains('ref: v1.140.0'));
    expect(readme.indexOf('## v1.123.0'), lessThan(readme.indexOf('## v1.122.0')));
    expect(readme, contains('ssHomeScreenCheck('));
    final paridade = File('../paridade.yml').readAsStringSync();
    for (final p in ['SsHeroSlot:', 'SsFabScope:', 'SsFabScaffold:', 'SsAttentionLine:']) {
      expect(paridade, contains('  $p'));
    }
    final catalogo = File('test/catalogo_v11230.dart').readAsStringSync();
    for (final p in ['SsAttentionLine', 'SsFabScaffold', 'SsHeroSlot']) {
      expect(catalogo, contains("'$p'"));
    }
  });

  group('SsAttentionLine', () {
    testWidgets('0 avisos não ocupa espaço', (tester) async {
      await tester.pumpWidget(
        _app(
          const Scaffold(
            body: Column(children: [SsAttentionLine(items: [])]),
          ),
        ),
      );
      expect(tester.getSize(find.byType(SsAttentionLine)), Size.zero);
    });

    testWidgets('1 aviso mostra o título dele; 2+ mostra "N coisas pedem atenção"', (tester) async {
      await tester.pumpWidget(_app(const Scaffold(body: SsAttentionLine(items: [_sugestao]))));
      expect(find.text(_sugestao.title), findsOneWidget);
      await tester.pumpWidget(
        _app(
          const Scaffold(
            body: SsAttentionLine(
              items: [
                _sugestao,
                _acerto,
                SsAttentionItem(title: 'Gasto fora do padrão'),
              ],
            ),
          ),
        ),
      );
      expect(find.text('3 coisas pedem atenção'), findsOneWidget);
      final t = tester.widget<Text>(find.text('3 coisas pedem atenção'));
      expect(t.maxLines, 2);
      expect(t.overflow, TextOverflow.ellipsis);
    });

    testWidgets('uma cor só: o tom do mais grave (perigo > atenção > sucesso/informação)', (tester) async {
      expect(SsAttentionLine.toneOf(const [_sugestao, _acerto]), SsTone.info);
      expect(SsAttentionLine.toneOf(const [_sugestao, SsAttentionItem(title: 'a'), _acerto]), SsTone.warning);
      expect(
        SsAttentionLine.toneOf(const [
          SsAttentionItem(title: 'a'),
          SsAttentionItem(title: 'b', tone: SsTone.danger),
          _acerto,
        ]),
        SsTone.danger,
      );
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        await tester.pumpWidget(
          _app(
            theme: theme,
            const Scaffold(
              body: SsAttentionLine(
                items: [
                  _acerto,
                  SsAttentionItem(title: 'b', tone: SsTone.danger),
                ],
              ),
            ),
          ),
        );
        final ctx = tester.element(find.byType(SsAttentionLine));
        final t = tester.widget<Text>(find.text('2 coisas pedem atenção'));
        expect(t.style!.color, SsTone.danger.colors(ctx).text);
      }
    });

    testWidgets('o toque abre a folha com todos os avisos; ação e toque fecham e chamam', (tester) async {
      final feito = <String>[];
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: SsAttentionLine(
              items: [
                SsAttentionItem(title: 'Sugestão', actions: [SsAttentionAction('Lançar', () => feito.add('lançar'))]),
                SsAttentionItem(title: 'Alerta', onTap: () => feito.add('alerta')),
              ],
              footer: [SsAttentionAction('Ver todos os alertas', () => feito.add('todos'))],
            ),
          ),
        ),
      );
      await tester.tap(find.text('2 coisas pedem atenção'));
      await tester.pumpAndSettle();
      expect(find.text('Pedem atenção'), findsOneWidget);
      expect(find.text('Sugestão'), findsOneWidget);
      expect(find.text('Alerta'), findsOneWidget);
      expect(find.text('Ver todos os alertas'), findsOneWidget);
      await tester.tap(find.text('Lançar'));
      await tester.pumpAndSettle();
      expect(feito, ['lançar']);
      expect(find.text('Pedem atenção'), findsNothing);
      await tester.tap(find.text('2 coisas pedem atenção'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alerta'));
      await tester.pumpAndSettle();
      expect(feito, ['lançar', 'alerta']);
      await tester.tap(find.text('2 coisas pedem atenção'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ver todos os alertas'));
      await tester.pumpAndSettle();
      expect(feito, ['lançar', 'alerta', 'todos']);
    });

    testWidgets('leitor de tela lê o texto e diz que abre a lista', (tester) async {
      final h = tester.ensureSemantics();
      await tester.pumpWidget(_app(const Scaffold(body: SsAttentionLine(items: [_sugestao, _acerto]))));
      expect(
        tester.getSemantics(find.byType(SsAttentionLine)),
        matchesSemantics(
          label: '2 coisas pedem atenção',
          hint: 'Abre a lista de avisos',
          isButton: true,
          hasTapAction: true,
        ),
      );
      h.dispose();
    });

    testWidgets('claro, escuro, OLED e texto 1,6× sem cortar nem sobrepor (linha e folha)', (tester) async {
      tester.view.physicalSize = const Size(360, 780) * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      for (final theme in [AppTheme.light, AppTheme.dark, AppTheme.build(Brightness.dark, oled: true)]) {
        await tester.pumpWidget(
          _app(
            theme: theme,
            scale: 1.6,
            Scaffold(
              body: SsAttentionLine(
                items: [
                  SsAttentionItem(
                    title: 'Parece o pagamento de Rebeca (R\$ 250,00). Marcar como acertado?',
                    subtitle: 'Entrou R\$ 250,00 em 11/11 · PIX RECEBIDO REBECA · Bradesco Conta',
                    tone: SsTone.success,
                    actions: [
                      SsAttentionAction('Marcar como acertado', _nada, primary: true),
                      SsAttentionAction('Não é', _nada),
                    ],
                  ),
                  _sugestao,
                ],
              ),
            ),
          ),
        );
        await tester.tap(find.byType(SsAttentionLine));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Marcar como acertado'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  group('SsFabScaffold / SsFabScope', () {
    testWidgets('com o SsFab, no fim da rolagem o último filho não cruza o botão', (tester) async {
      tester.view.physicalSize = const Size(390, 844) * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(_tela()));
      await _assenta(tester);
      await _fim(tester);
      final ultimo = tester.getRect(find.byKey(const ValueKey('l29')));
      final botao = tester.getRect(find.byType(SsFab));
      expect(ultimo.bottom, lessThanOrEqualTo(botao.top));
      expect(ssFabOverlapProblems(tester), isEmpty);
    });

    testWidgets('sem o botão (quem só lê) não sobra espaço a mais', (tester) async {
      tester.view.physicalSize = const Size(390, 844) * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      Future<double> extensao(Widget w) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(_app(w));
        await _assenta(tester);
        return tester.state<ScrollableState>(find.byType(Scrollable).first).position.maxScrollExtent;
      }

      final semEscopo = await extensao(_tela(fab: false, comEscopo: false));
      final semBotao = await extensao(_tela(fab: false));
      final comBotao = await extensao(_tela());
      expect(semBotao, semEscopo);
      expect(comBotao, greaterThan(semBotao));
    });

    testWidgets('fora do escopo nada muda (o Scaffold de sempre com o SsFab)', (tester) async {
      tester.view.physicalSize = const Size(390, 844) * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(_tela(fab: false, comEscopo: false)));
      await _assenta(tester);
      final sem = tester.state<ScrollableState>(find.byType(Scrollable).first).position.maxScrollExtent;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_app(_tela(comEscopo: false)));
      await _assenta(tester);
      expect(tester.state<ScrollableState>(find.byType(Scrollable).first).position.maxScrollExtent, sem);
    });

    testWidgets('safeListPadding no escopo: sobe pelo botão, some sem ele e não dobra no SsScreenHeader', (
      tester,
    ) async {
      final medidas = <String, double>{};
      Widget lista(String chave, {bool fab = true, bool noCabecalho = false}) {
        final medir = Builder(
          builder: (context) {
            medidas[chave] = safeListPadding(context, fab: true).bottom;
            return const SizedBox(height: 10);
          },
        );
        return SsFabScaffold(
          floatingActionButton: fab ? SsFab(icon: Icons.add, tooltip: 'Novo', onPressed: _nada) : null,
          body: noCabecalho
              ? SsScreenHeader(
                  title: 't',
                  slivers: [SliverToBoxAdapter(child: medir)],
                )
              : ListView(children: [medir]),
        );
      }

      await tester.pumpWidget(_app(lista('lista')));
      await _assenta(tester);
      final ctx = tester.element(find.byType(ListView));
      expect(medidas['lista'], 16 + SsFab.clearance(ctx));
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_app(lista('sem', fab: false)));
      await _assenta(tester);
      expect(medidas['sem'], 16);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_app(lista('cabecalho', noCabecalho: true)));
      await _assenta(tester);
      expect(medidas['cabecalho'], 16);
    });
  });

  group('ssHomeScreenCheck', () {
    testWidgets('a tela no padrão passa nos 4 modos', (tester) async {
      await ssHomeScreenCheck(
        tester,
        build: (mode) => _app(_tela(), theme: mode.dark ? AppTheme.dark : AppTheme.light),
        requireFab: true,
      );
    });

    testWidgets('aviso antes do herói reprova', (tester) async {
      Object? erro;
      try {
        await ssHomeScreenCheck(
          tester,
          modes: const [SsHomeMode(Brightness.light, 1)],
          build: (mode) => _app(_tela(avisoAntes: true)),
        );
      } on TestFailure catch (e) {
        erro = e;
      }
      expect('$erro', contains('vem antes do herói'));
    });

    testWidgets('o estado vazio declarado pode vir antes do herói', (tester) async {
      await ssHomeScreenCheck(
        tester,
        modes: const [SsHomeMode(Brightness.light, 1)],
        allowBeforeHero: find.byType(SsAttentionLine),
        build: (mode) => _app(_tela(avisoAntes: true)),
      );
    });

    testWidgets('item sob o botão reprova', (tester) async {
      Object? erro;
      try {
        await ssHomeScreenCheck(
          tester,
          modes: const [SsHomeMode(Brightness.dark, 1.6)],
          build: (mode) => _app(_tela(comEscopo: false), theme: AppTheme.dark),
        );
      } on TestFailure catch (e) {
        erro = e;
      }
      expect('$erro', contains('sob o botão flutuante'));
    });

    testWidgets('sem herói reprova', (tester) async {
      Object? erro;
      try {
        await ssHomeScreenCheck(
          tester,
          modes: const [SsHomeMode(Brightness.light, 1)],
          build: (mode) => _app(
            const Scaffold(
              body: SsScreenHeader(title: 't', slivers: []),
            ),
          ),
        );
      } on TestFailure catch (e) {
        erro = e;
      }
      expect('$erro', contains('nenhum SsHeroSlot'));
    });
  });
}
