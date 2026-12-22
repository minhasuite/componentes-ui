// v1.47.0: a rotina única da primeira abertura dos apps (SsFirstRun.run): modal de novidades do portal → folha
// "O que mudou" → passeio, uma etapa de cada vez, cada uma pulada em silêncio sem conteúdo.
// Origem: minhasuite/issues#216.
import 'dart:async';
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _nav = GlobalKey<NavigatorState>();
final _alvo = GlobalKey(debugLabel: 'alvo');
late BuildContext _ctx;
late Future<void> _rodando;

Future<void> _app(WidgetTester t) async {
  await t.pumpWidget(
    MaterialApp(
      navigatorKey: _nav,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: const Locale('pt', 'BR'),
      supportedLocales: SsStrings.supportedLocales,
      localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
      home: Scaffold(
        body: Builder(
          builder: (c) {
            _ctx = c;
            return Center(child: Text('Painel', key: _alvo));
          },
        ),
      ),
    ),
  );
}

const _novidades = [SsWhatsNewItem(id: 'a', title: 'Mudança A'), SsWhatsNewItem(id: 'b', title: 'Mudança B')];

SsFirstRunFeed _feed({VoidCallback? verTodas}) => SsFirstRunFeed(
  items: [SsNewsItem(id: '1', title: 'Pix no caixa', onWatch: () {})],
  more: 2,
  onSeeAll: verTodas ?? () {},
);

final _passos = [SsTourStep(target: _alvo, title: 'O painel', text: 'Seus números.')];

/// Qual etapa está na tela agora (e garante que só uma).
String? _etapa(WidgetTester t) {
  final abertas = [
    if (find.byType(SsNewsDialog).evaluate().isNotEmpty) 'modal',
    if (find.byType(SsWhatsNewList).evaluate().isNotEmpty) 'folha',
    if (find.text('O painel').evaluate().isNotEmpty) 'passeio',
  ];
  expect(abertas.length, lessThanOrEqualTo(1), reason: 'duas etapas ao mesmo tempo: $abertas');
  return abertas.isEmpty ? null : abertas.single;
}

Future<void> _fecha(WidgetTester t) async {
  _nav.currentState!.pop();
  await t.pumpAndSettle();
}

/// Roda a rotina sem esperar e deixa a 1ª etapa aparecer.
Future<void> _roda(
  WidgetTester t,
  SsSeenStore store, {
  Future<SsFirstRunFeed>? news,
  Future<void> Function()? marca,
  VoidCallback? depois,
  bool Function()? pode,
  bool passeio = true,
}) async {
  _rodando = SsFirstRun.run(
    _ctx,
    store: store,
    news: news,
    markNewsSeen: marca,
    onNewsSeen: depois,
    whatsNew: _novidades,
    whatsNewId: 'app',
    tourId: passeio ? 'app-v1' : null,
    tourSteps: () => _passos,
    canShow: pode,
    settle: Duration.zero,
  );
  await t.pumpAndSettle();
}

void main() {
  test('versão 1.47.0; seção no README, linha em Versões, MIGRACAO, paridade.yml e catálogo', () {
    expect(ssComponentesUiVersion, '1.101.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.101.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.47.0: primeira abertura única nos apps (SsFirstRun)'));
    expect(readme, contains('- `v1.47.0` ('));
    expect(File('../docs/MIGRACAO.md').readAsStringSync(), contains('SsFirstRun.run'));
    expect(File('../paridade.yml').readAsStringSync(), contains('v1.47.0: sem par novo'));
    expect(File('test/catalogo_v1470.dart').readAsStringSync(), contains("'ss-first-run'"));
  });

  testWidgets('ordem 1 → 2 → 3, uma de cada vez, e grava tudo como visto', (t) async {
    await _app(t);
    final store = SsMemorySeenStore();
    var marcou = 0;
    var depois = 0;
    await _roda(t, store, news: Future.value(_feed()), marca: () async => marcou++, depois: () => depois++);
    expect(_etapa(t), 'modal');
    await t.tap(find.text('Fechar'));
    await t.pumpAndSettle();
    expect(marcou, 1);
    expect(depois, 1);
    expect(_etapa(t), 'folha');
    expect(store.values[SsWhatsNew.keyFor('app')], '["a","b"]');
    await _fecha(t);
    expect(_etapa(t), 'passeio');
    expect(store.values[SsTour.keyFor('app-v1')], isNull, reason: 'só grava ao concluir ou pular');
    await t.tap(find.text('Concluir'));
    await t.pumpAndSettle();
    await _rodando;
    expect(_etapa(t), isNull);
    expect(store.values[SsTour.keyFor('app-v1')], '1');
  });

  testWidgets('segunda execução com o mesmo store (e sem o feed, sessão salva): nada aparece', (t) async {
    await _app(t);
    final store = SsMemorySeenStore({SsWhatsNew.keyFor('app'): '["a","b"]', SsTour.keyFor('app-v1'): '1'});
    await _roda(t, store);
    await _rodando;
    expect(_etapa(t), isNull);
  });

  testWidgets('marca como visto uma vez só: no primeiro link aberto, não de novo ao fechar', (t) async {
    await _app(t);
    var marcou = 0;
    var abriu = 0;
    await _roda(
      t,
      SsMemorySeenStore(),
      news: Future.value(_feed(verTodas: () => abriu++)),
      marca: () async => marcou++,
      passeio: false,
    );
    await t.tap(find.text('Ver todas as novidades'));
    await t.pumpAndSettle();
    expect(abriu, 1);
    expect(marcou, 1);
    await t.tap(find.text('Fechar'));
    await t.pumpAndSettle();
    expect(marcou, 1);
    await _fecha(t); // a folha
    await _rodando;
  });

  testWidgets('falha ao marcar como visto é silenciosa e não chama o depois', (t) async {
    await _app(t);
    var depois = 0;
    await _roda(
      t,
      SsMemorySeenStore(),
      news: Future.value(_feed()),
      marca: () async => throw Exception('sem rede'),
      depois: () => depois++,
      passeio: false,
    );
    await t.tap(find.text('Fechar'));
    await t.pumpAndSettle();
    expect(depois, 0);
    expect(_etapa(t), 'folha');
    await _fecha(t);
    await _rodando;
  });

  for (final (nome, feed) in [
    ('feed vazio', () => Future.value(SsFirstRunFeed.empty)),
    ('erro', () => Future<SsFirstRunFeed>.error(Exception('500'))),
  ]) {
    testWidgets('etapa 1 pulada com $nome: vai direto à folha, sem marcar', (t) async {
      await _app(t);
      var marcou = 0;
      await _roda(t, SsMemorySeenStore(), news: feed(), marca: () async => marcou++, passeio: false);
      expect(_etapa(t), 'folha');
      expect(marcou, 0);
      await _fecha(t);
      await _rodando;
    });
  }

  testWidgets('etapa 1 pulada no tempo-limite (4 s)', (t) async {
    await _app(t);
    final lento = Completer<SsFirstRunFeed>();
    final f = SsFirstRun.run(
      _ctx,
      store: SsMemorySeenStore(),
      news: lento.future,
      whatsNew: _novidades,
      whatsNewId: 'app',
    );
    await t.pump(const Duration(seconds: 3));
    expect(_etapa(t), isNull);
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();
    expect(_etapa(t), 'folha');
    lento.complete(_feed()); // chegou tarde: não abre mais
    await _fecha(t);
    await f;
    expect(_etapa(t), isNull);
  });

  testWidgets('etapa 2 pulada sem item novo; etapa 3 pulada sem passos', (t) async {
    await _app(t);
    final store = SsMemorySeenStore({SsWhatsNew.keyFor('app'): '["a","b"]'});
    final f = SsFirstRun.run(_ctx, store: store, news: Future.value(_feed()), whatsNew: _novidades, whatsNewId: 'app');
    await t.pumpAndSettle();
    expect(_etapa(t), 'modal');
    await t.tap(find.text('Fechar'));
    await t.pumpAndSettle();
    await f;
    expect(_etapa(t), isNull);
  });

  testWidgets('canShow falso pula a etapa sem marcar nada; verdadeiro de novo, a próxima abre', (t) async {
    await _app(t);
    final store = SsMemorySeenStore();
    var marcou = 0;
    var pode = false;
    final f = SsFirstRun.run(
      _ctx,
      store: store,
      news: Future.value(_feed()),
      markNewsSeen: () async => marcou++,
      whatsNew: _novidades,
      whatsNewId: 'app',
      tourId: 'app-v1',
      tourSteps: () => _passos,
      settle: const Duration(milliseconds: 600),
      // Fora da tela inicial no modal e na folha; de volta antes do passeio.
      canShow: () => pode,
    );
    await t.pumpAndSettle();
    expect(_etapa(t), isNull);
    pode = true; // a rotina está esperando o quadro assentar antes do passeio
    await t.pump(const Duration(milliseconds: 700));
    await t.pumpAndSettle();
    expect(marcou, 0);
    expect(store.values.containsKey(SsWhatsNew.keyFor('app')), isFalse);
    expect(_etapa(t), 'passeio');
    await t.tap(find.text('Concluir'));
    await t.pumpAndSettle();
    await f;
    expect(store.values[SsTour.keyFor('app-v1')], '1');
  });

  testWidgets('passeio pela GlobalKey<SsTourState> do SsTour da tela', (t) async {
    final tour = GlobalKey<SsTourState>();
    final store = SsMemorySeenStore();
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('pt', 'BR'),
        supportedLocales: SsStrings.supportedLocales,
        localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
        home: SsTour(
          key: tour,
          id: 'app-v1',
          store: store,
          autostart: false,
          steps: _passos,
          child: Scaffold(
            body: Builder(
              builder: (c) {
                _ctx = c;
                return Center(child: Text('Painel', key: _alvo));
              },
            ),
          ),
        ),
      ),
    );
    final f = SsFirstRun.run(_ctx, store: store, tourId: 'app-v1', tour: tour);
    await t.pump(const Duration(milliseconds: 700));
    await t.pumpAndSettle();
    expect(_etapa(t), 'passeio');
    await t.tap(find.text('Concluir'));
    await t.pumpAndSettle();
    await f;
    expect(store.values[SsTour.keyFor('app-v1')], '1');
  });
}
