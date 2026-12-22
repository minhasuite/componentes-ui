// v1.78.0 (minha-eva#1): o cartão de aprovação no chat. SsChatActionCard com Editar entre Cancelar e Confirmar, o
// nome do produto no rótulo, a validade no pendente, busy travando os três, os estados Venceu e Substituído sem
// botões, os rótulos em pt, en e es e a auditoria de acessibilidade.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:componentes_ui/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {ThemeData? theme, Locale locale = const Locale('pt', 'BR')}) => MaterialApp(
  theme: theme ?? AppTheme.light,
  locale: locale,
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  home: Scaffold(
    body: ListView(padding: const EdgeInsets.all(16), children: [child]),
  ),
);

SsChatActionCard _cartao({
  SsChatActionState state = SsChatActionState.pending,
  bool busy = false,
  VoidCallback? onConfirm,
  VoidCallback? onEdit,
  VoidCallback? onCancel,
  String? editLabel,
}) => SsChatActionCard(
  title: 'Criar pedido de compra',
  source: 'Meu Gestor',
  expiresLabel: 'Vale até 19/12, 14:30',
  rows: const [('Itens', '3')],
  state: state,
  busy: busy,
  onConfirm: onConfirm ?? () {},
  onEdit: onEdit ?? () {},
  onCancel: onCancel ?? () {},
  editLabel: editLabel,
);

void main() {
  testWidgets('pendente: Cancelar e Editar lado a lado, Confirmar inteiro embaixo, produto e validade', (t) async {
    var conf = 0, edit = 0, canc = 0;
    await t.pumpWidget(_app(_cartao(onConfirm: () => conf++, onEdit: () => edit++, onCancel: () => canc++)));
    await t.pumpAndSettle();
    expect(find.text('AÇÃO PROPOSTA · MEU GESTOR'), findsOneWidget);
    expect(find.text('Vale até 19/12, 14:30'), findsOneWidget);
    final cancelar = t.getCenter(find.text('Cancelar')), editar = t.getCenter(find.text('Editar'));
    final confirmar = t.getRect(find.widgetWithText(SsButton, 'Confirmar'));
    expect(cancelar.dx < editar.dx && cancelar.dy == editar.dy, isTrue);
    expect(confirmar.top > editar.dy, isTrue);
    expect(confirmar.width, greaterThan(t.getRect(find.widgetWithText(SsButton, 'Editar')).width * 1.5));
    await t.tap(find.text('Editar'));
    await t.tap(find.text('Confirmar'));
    await t.tap(find.text('Cancelar'));
    expect((conf, edit, canc), (1, 1, 1));
  });

  testWidgets('sem onEdit não há Editar (quem já usa fica igual)', (t) async {
    await t.pumpWidget(_app(SsChatActionCard(title: 'x', onConfirm: () {}, onCancel: () {})));
    await t.pumpAndSettle();
    expect(find.text('Editar'), findsNothing);
    expect(find.text('AÇÃO PROPOSTA'), findsOneWidget);
  });

  testWidgets('ocupado: nenhum dos três responde', (t) async {
    var n = 0;
    await t.pumpWidget(_app(_cartao(busy: true, onConfirm: () => n++, onEdit: () => n++, onCancel: () => n++)));
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.text('Editar'), warnIfMissed: false);
    await t.tap(find.text('Cancelar'), warnIfMissed: false);
    expect(n, 0);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('Venceu e Substituído: sem botões e sem a validade', (t) async {
    for (final (st, frase) in [(SsChatActionState.expired, 'Venceu'), (SsChatActionState.replaced, 'Substituído')]) {
      await t.pumpWidget(_app(_cartao(state: st)));
      await t.pumpAndSettle();
      expect(find.text(frase), findsOneWidget);
      expect(find.text('Confirmar'), findsNothing);
      expect(find.text('Editar'), findsNothing);
      expect(find.text('Vale até 19/12, 14:30'), findsNothing);
    }
  });

  testWidgets('rótulos em en e es; editLabel ganha', (t) async {
    await t.pumpWidget(_app(_cartao(), locale: const Locale('en')));
    await t.pumpAndSettle();
    expect(find.text('Edit'), findsOneWidget);
    await t.pumpWidget(_app(_cartao(state: SsChatActionState.expired), locale: const Locale('es')));
    await t.pumpAndSettle();
    expect(find.text('Venció'), findsOneWidget);
    await t.pumpWidget(_app(_cartao(editLabel: 'Ajustar')));
    await t.pumpAndSettle();
    expect(find.text('Ajustar'), findsOneWidget);
  });

  testWidgets('escuro e texto grande sem estouro', (t) async {
    t.view.physicalSize = const Size(320, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(320, 900), textScaler: TextScaler.linear(1.6)),
        child: _app(_cartao(), theme: AppTheme.dark),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets('acessibilidade (alvo 48, rótulos, texto grande)', (t) async {
    await t.pumpWidget(_app(_cartao()));
    await ssA11yAudit(t, settle: const Duration(milliseconds: 500));
  });

  test('versão 1.102.0; seção no README, linha em Versões, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.102.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.102.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.78.0: cartão de aprovação no chat (Editar, produto, validade, Venceu)'));
    expect(readme, contains('- `v1.78.0` ('));
    expect(File('../paridade.yml').readAsStringSync(), contains('v1.78.0'));
    final cat = File('test/catalogo_v1780.dart').readAsStringSync();
    expect(cat, contains("'ss-chat-approval'"));
    for (final e in ["'pendente'", "'ocupado'", "'vencido'"]) {
      expect(cat, contains(e));
    }
  });
}
