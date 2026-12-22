// v1.61.0 (minhasuite/issues#265): a caixa da IA (SsAiInbox) e o cartão de aprovação (SsApprovalCard). Filtro por tipo
// com contagem, vazio geral × vazio do filtro, item novo no leitor de tela, carregando e erro, validade "Vale até" ×
// "Expira em", expirado sem Aprovar, executado com quem aprovou, recusado, enviando com os botões travados, Editar
// ausente sem callback, temas (claro, escuro, OLED), densidades e a auditoria de acessibilidade com o texto grande.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:componentes_ui/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo_v1610.dart' show agora, itensCaixa;

Widget _app(Widget child, {ThemeData? theme, Locale locale = const Locale('pt', 'BR')}) => MaterialApp(
  theme: theme ?? AppTheme.light,
  locale: locale,
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  home: Scaffold(
    body: ListView(padding: const EdgeInsets.all(16), children: [child]),
  ),
);

Future<void> _assenta(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 250));
  }
}

SsApprovalCard _cartao({
  SsApprovalState state = SsApprovalState.pending,
  DateTime? expiresAt,
  VoidCallback? onApprove,
  VoidCallback? onEdit,
  VoidCallback? onReject,
  VoidCallback? onReview,
  VoidCallback? onPrepareAgain,
  String? decidedBy,
  DateTime? decidedAt,
  bool ai = true,
}) => SsApprovalCard(
  ai: ai,
  assistantName: 'Assistente',
  summary: 'Criar pedido de compra: Laticínios Serra Azul, 3 itens, R\$ 1.837,20',
  details: const [('Fornecedor', 'Laticínios Serra Azul'), ('Total', 'R\$ 1.837,20')],
  reason: 'O queijo acaba em 2 dias.',
  expiresAt: expiresAt,
  now: agora,
  state: state,
  decidedBy: decidedBy,
  decidedAt: decidedAt,
  onApprove: onApprove,
  onEdit: onEdit,
  onReject: onReject,
  onReview: onReview,
  onPrepareAgain: onPrepareAgain,
);

void main() {
  group('SsAiInbox', () {
    testWidgets('filtra por tipo, com a contagem de cada um no filtro', (t) async {
      final abertos = <Object>[];
      await t.pumpWidget(_app(SsAiInbox(items: itensCaixa, now: agora, onOpen: (i) => abertos.add(i.id))));
      await _assenta(t);
      // A contagem sai da lista: 4 no total, 2 ações, 1 sugestão, 1 relatório.
      expect(find.text('Todos'), findsOneWidget);
      expect(find.text('Ações'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('1'), findsNWidgets(2));
      expect(find.text('Pedido de compra de laticínios'), findsOneWidget);
      expect(find.text('Fechamento da semana'), findsOneWidget);

      await t.tap(find.text('Ações'));
      await _assenta(t);
      expect(find.text('Pedido de compra de laticínios'), findsOneWidget);
      expect(find.text('Ajuste de preço do pão francês'), findsOneWidget);
      expect(find.text('Fechamento da semana'), findsNothing);
      expect(find.text('Repor o estoque de café antes do feriado'), findsNothing);

      await t.tap(find.text('Ajuste de preço do pão francês'));
      expect(abertos, [4]);
    });

    testWidgets('filtro controlado: avisa e mostra o que a tela manda', (t) async {
      final pedidos = <SsAiInboxFilter>[];
      await t.pumpWidget(
        _app(SsAiInbox(items: itensCaixa, now: agora, filter: SsAiInboxFilter.report, onFilterChanged: pedidos.add)),
      );
      await _assenta(t);
      expect(find.text('Fechamento da semana'), findsOneWidget);
      expect(find.text('Pedido de compra de laticínios'), findsNothing);
      await t.tap(find.text('Sugestões'));
      await _assenta(t);
      expect(pedidos, [SsAiInboxFilter.suggestion]);
      // Controlado: continua no que a tela passou.
      expect(find.text('Fechamento da semana'), findsOneWidget);
    });

    testWidgets('vazio geral (com o nome do assistente) × vazio do filtro (com Ver todos)', (t) async {
      await t.pumpWidget(_app(const SsAiInbox(items: [], assistantName: 'Eva')));
      await _assenta(t);
      expect(find.text('Nada por aqui ainda'), findsOneWidget);
      expect(find.textContaining('relatórios de Eva'), findsOneWidget);
      expect(find.text('Todos'), findsNothing);

      await t.pumpWidget(_app(SsAiInbox(items: itensCaixa.take(1).toList(), now: agora)));
      await _assenta(t);
      await t.tap(find.text('Sugestões'));
      await _assenta(t);
      expect(find.text('Nenhuma sugestão'), findsOneWidget);
      expect(find.text('Nada por aqui ainda'), findsNothing);
      await t.tap(find.text('Ações'));
      await _assenta(t);
      expect(find.text('Pedido de compra de laticínios'), findsOneWidget);
      await t.tap(find.text('Relatórios'));
      await _assenta(t);
      expect(find.text('Nenhum relatório'), findsOneWidget);
      await t.tap(find.text('Ver todos'));
      await _assenta(t);
      expect(find.text('Pedido de compra de laticínios'), findsOneWidget);
    });

    testWidgets('item novo: "Novo" na tela e no começo do rótulo do leitor de tela; lido sem', (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(SsAiInbox(items: itensCaixa, now: agora, onOpen: (_) {})));
      await _assenta(t);
      expect(find.text('Novo'), findsNWidgets(2));
      expect(
        find.bySemanticsLabel(RegExp(r'^Novo\. Ação preparada: Pedido de compra de laticínios\. .*há 20 min')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp(r'^Relatório: Fechamento da semana\. .*ontem')), findsOneWidget);
      expect(find.byWidgetPredicate((w) => w is SsBadge && w.label == 'Expira em 3 h'), findsOneWidget);
      h.dispose();
    });

    testWidgets('data relativa no fuso do aparelho e texto pronto no lugar', (t) async {
      await t.pumpWidget(
        _app(
          SsAiInbox(
            now: agora,
            items: [
              SsAiInboxItem(
                id: 1,
                kind: SsAiInboxKind.report,
                title: 'A',
                at: agora.toUtc().subtract(const Duration(hours: 2)),
              ),
              const SsAiInboxItem(id: 2, kind: SsAiInboxKind.report, title: 'B', atText: 'segunda'),
            ],
          ),
        ),
      );
      await _assenta(t);
      expect(find.text('há 2 h'), findsOneWidget);
      expect(find.text('segunda'), findsOneWidget);
    });

    testWidgets('carregando com esqueleto; erro com Tentar de novo', (t) async {
      await t.pumpWidget(_app(const SsAiInbox(loading: true)));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byType(SsSkeleton), findsOneWidget);

      var tentou = 0;
      await t.pumpWidget(_app(SsAiInbox(error: '', onRetry: () => tentou++)));
      await _assenta(t);
      expect(find.byType(SsErrorView), findsOneWidget);
      expect(find.text('Não deu para carregar a caixa.'), findsOneWidget);
      await t.tap(find.text('Tentar de novo'));
      expect(tentou, 1);
    });

    testWidgets('inglês e espanhol', (t) async {
      await t.pumpWidget(
        _app(
          SsAiInbox(items: itensCaixa, now: agora),
          locale: const Locale('en'),
        ),
      );
      await _assenta(t);
      expect(find.text('Suggestions'), findsOneWidget);
      await t.pumpWidget(
        _app(
          SsAiInbox(items: itensCaixa, now: agora),
          locale: const Locale('es'),
        ),
      );
      await _assenta(t);
      expect(find.text('Informes'), findsOneWidget);
    });
  });

  group('SsApprovalCard', () {
    testWidgets('pendente: "Vale até" com mais de 24 h, Aprovar/Editar/Recusar e a escolha volta', (t) async {
      final feitos = <String>[];
      await t.pumpWidget(
        _app(
          _cartao(
            expiresAt: DateTime(2026, 12, 15, 14),
            onApprove: () => feitos.add('aprovar'),
            onEdit: () => feitos.add('editar'),
            onReject: () => feitos.add('recusar'),
          ),
        ),
      );
      await _assenta(t);
      expect(find.text('Pendente'), findsOneWidget);
      expect(find.text('Assistente'), findsOneWidget);
      expect(find.text('POR QUÊ'), findsOneWidget);
      expect(find.textContaining('Vale até 15/12 às 14h', findRichText: true), findsOneWidget);
      await t.tap(find.text('Aprovar'));
      await t.tap(find.text('Editar'));
      await t.tap(find.text('Recusar'));
      expect(feitos, ['aprovar', 'editar', 'recusar']);
    });

    testWidgets('faltando menos de 24 h: "Expira em 3 h"', (t) async {
      await t.pumpWidget(_app(_cartao(expiresAt: agora.add(const Duration(hours: 3, minutes: 20)), onApprove: () {})));
      await _assenta(t);
      expect(find.textContaining('Expira em 3 h', findRichText: true), findsOneWidget);
      await t.pumpWidget(_app(_cartao(expiresAt: agora.add(const Duration(minutes: 25)), onApprove: () {})));
      await _assenta(t);
      expect(find.textContaining('Expira em 25 min', findRichText: true), findsOneWidget);
    });

    testWidgets('a validade com fuso sai no fuso do aparelho', (t) async {
      final local = DateTime(2026, 12, 15, 14);
      await t.pumpWidget(_app(_cartao(expiresAt: local.toUtc(), onApprove: () {})));
      await _assenta(t);
      expect(find.textContaining('Vale até 15/12 às 14h', findRichText: true), findsOneWidget);
    });

    testWidgets('Editar some sem callback; aprovação humana sem o selo de IA', (t) async {
      await t.pumpWidget(_app(_cartao(ai: false, onApprove: () {}, onReject: () {})));
      await _assenta(t);
      expect(find.text('Editar'), findsNothing);
      expect(find.text('Aprovar'), findsOneWidget);
      expect(find.text('Recusar'), findsOneWidget);
      expect(find.byType(SsAiMark), findsNothing);
      expect(find.text('APROVAÇÃO'), findsOneWidget);
    });

    testWidgets('Ver alterações chama o onReview (a prévia que já existe)', (t) async {
      var viu = 0;
      await t.pumpWidget(_app(_cartao(onApprove: () {}, onReview: () => viu++)));
      await _assenta(t);
      await t.tap(find.text('Ver alterações'));
      expect(viu, 1);
    });

    testWidgets('expirado: sem Aprovar/Editar/Recusar, "Expirou em" e Preparar de novo só com callback', (t) async {
      var preparou = 0;
      await t.pumpWidget(
        _app(
          _cartao(
            expiresAt: DateTime(2026, 12, 13, 8),
            onApprove: () {},
            onEdit: () {},
            onReject: () {},
            onPrepareAgain: () => preparou++,
          ),
        ),
      );
      await _assenta(t);
      // Pendente com a validade vencida vira expirado.
      expect(find.text('Expirado'), findsOneWidget);
      expect(find.text('Aprovar'), findsNothing);
      expect(find.text('Editar'), findsNothing);
      expect(find.text('Recusar'), findsNothing);
      expect(find.textContaining('Expirou em 13/12 às 8h', findRichText: true), findsOneWidget);
      await t.tap(find.text('Preparar de novo'));
      expect(preparou, 1);

      await t.pumpWidget(_app(_cartao(state: SsApprovalState.expired, expiresAt: DateTime(2026, 12, 12, 9))));
      await _assenta(t);
      expect(find.text('Preparar de novo'), findsNothing);
    });

    testWidgets('executado: "Aprovado por <nome> em <data>", sem botões', (t) async {
      await t.pumpWidget(
        _app(
          _cartao(
            state: SsApprovalState.approved,
            decidedBy: 'Ana Souza',
            decidedAt: DateTime(2026, 12, 13, 9, 30),
            onApprove: () {},
            onReject: () {},
          ),
        ),
      );
      await _assenta(t);
      expect(find.text('Aprovado'), findsOneWidget);
      expect(find.textContaining('Aprovado por Ana Souza em 13/12 às 9h30', findRichText: true), findsOneWidget);
      expect(find.text('Aprovar'), findsNothing);
      expect(find.text('Recusar'), findsNothing);
    });

    testWidgets('recusado: "Recusado por <nome> em <data>", sem botões', (t) async {
      await t.pumpWidget(
        _app(
          _cartao(
            state: SsApprovalState.rejected,
            decidedBy: 'Bruno Lima',
            decidedAt: DateTime(2026, 12, 13, 9),
            onApprove: () {},
          ),
        ),
      );
      await _assenta(t);
      expect(find.text('Recusado'), findsOneWidget);
      expect(find.textContaining('Recusado por Bruno Lima em 13/12 às 9h', findRichText: true), findsOneWidget);
      expect(find.text('Aprovar'), findsNothing);
    });

    testWidgets('enviando: carregando no Aprovar e Editar/Recusar/Ver alterações travados', (t) async {
      final feitos = <String>[];
      await t.pumpWidget(
        _app(
          _cartao(
            state: SsApprovalState.sending,
            expiresAt: agora.add(const Duration(hours: 3)),
            onApprove: () => feitos.add('aprovar'),
            onEdit: () => feitos.add('editar'),
            onReject: () => feitos.add('recusar'),
            onReview: () => feitos.add('ver'),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Enviando'), findsOneWidget);
      final botoes = t.widgetList<SsButton>(find.byType(SsButton)).toList();
      expect(botoes.where((b) => b.onPressed != null), isEmpty);
      expect(botoes.where((b) => b.loading).length, 1);
      await t.tap(find.text('Recusar'), warnIfMissed: false);
      await t.tap(find.text('Editar'), warnIfMissed: false);
      expect(feitos, isEmpty);
    });
  });

  group('temas, densidades e acessibilidade', () {
    final temas = {
      'claro': AppTheme.light,
      'escuro': AppTheme.dark,
      'oled': AppTheme.build(Brightness.dark, oled: true),
      'compacta': AppTheme.build(Brightness.light, density: SsDensity.compact),
      'confortavel': AppTheme.build(Brightness.dark, density: SsDensity.comfortable),
    };
    for (final e in temas.entries) {
      testWidgets('caixa e cartões no tema ${e.key}, sem erro de layout no celular', (t) async {
        t.view.physicalSize = const Size(390, 1600);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          _app(
            Column(
              children: [
                SsAiInbox(items: itensCaixa, now: agora, onOpen: (_) {}),
                _cartao(
                  expiresAt: agora.add(const Duration(hours: 3)),
                  onApprove: () {},
                  onEdit: () {},
                  onReject: () {},
                ),
                _cartao(state: SsApprovalState.approved, decidedBy: 'Ana', decidedAt: agora),
              ],
            ),
            theme: e.value,
          ),
        );
        await _assenta(t);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('ssA11yAudit: a caixa', (t) async {
      await t.pumpWidget(_app(SsAiInbox(items: itensCaixa, now: agora, onOpen: (_) {})));
      await _assenta(t);
      await ssA11yAudit(t);
    });

    testWidgets('ssA11yAudit: cartão pendente', (t) async {
      await t.pumpWidget(
        _app(
          _cartao(
            expiresAt: agora.add(const Duration(hours: 3)),
            onApprove: () {},
            onEdit: () {},
            onReject: () {},
            onReview: () {},
          ),
        ),
      );
      await _assenta(t);
      await ssA11yAudit(t);
    });

    testWidgets('ssA11yAudit: cartão expirado com Preparar de novo', (t) async {
      await t.pumpWidget(_app(_cartao(expiresAt: DateTime(2026, 12, 13, 8), onPrepareAgain: () {})));
      await _assenta(t);
      await ssA11yAudit(t);
    });

    testWidgets('ssA11yAudit: cartão enviando', (t) async {
      await t.pumpWidget(
        _app(
          _cartao(
            state: SsApprovalState.sending,
            expiresAt: agora.add(const Duration(hours: 3)),
            onApprove: () {},
            onEdit: () {},
            onReject: () {},
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 300));
      await ssA11yAudit(t, settle: const Duration(milliseconds: 100));
    });
  });

  test('versão 1.102.0; seção no README, linha em Versões, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.102.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.102.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.61.0: caixa da IA e cartão de aprovação'));
    expect(readme, contains('- `v1.61.0` ('));
    final paridade = File('../paridade.yml').readAsStringSync();
    expect(paridade, contains('SsAiInbox: "Ss::AiInboxComponent"'));
    expect(paridade, contains('SsApprovalCard: "Ss::ApprovalCardComponent"'));
    final cat = File('test/catalogo_v1610.dart').readAsStringSync();
    expect(cat, contains("'ss-ai-inbox'"));
    expect(cat, contains("'ss-approval-card'"));
  });
}
