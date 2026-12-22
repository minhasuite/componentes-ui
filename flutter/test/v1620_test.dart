// v1.62.0 (meu-gestor#198): o SsApprovalCard ganha o estado falhou (a execução deu erro, com a mensagem, sem Aprovar
// nem Recusar; Editar fica para abrir a origem) e o aviso de que o dado mudou ([SsApprovalCard.notice]) no pendente.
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

final _agora = DateTime(2026, 12, 14, 10);

Future<void> _assenta(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 250));
  }
}

void main() {
  testWidgets('falhou: selo "Falhou", "Não deu para executar" e a mensagem; sem Aprovar e Recusar, Editar fica', (
    t,
  ) async {
    var editou = false;
    await t.pumpWidget(
      _app(
        SsApprovalCard(
          ai: true,
          assistantName: 'Eva',
          summary: 'Pedido de compra: 3 itens',
          state: SsApprovalState.failed,
          failureMessage: 'Produto não está mais na cópia do Minhas Vendas.',
          expiresAt: _agora.add(const Duration(hours: 3)),
          now: _agora,
          onApprove: () {},
          onReject: () {},
          onEdit: () => editou = true,
        ),
      ),
    );
    await _assenta(t);
    expect(find.text('Falhou'), findsOneWidget);
    expect(find.text('Não deu para executar'), findsOneWidget);
    expect(find.text('Produto não está mais na cópia do Minhas Vendas.'), findsOneWidget);
    expect(find.text('Aprovar'), findsNothing);
    expect(find.text('Recusar'), findsNothing);
    expect(find.textContaining('Expira em', findRichText: true), findsNothing);
    await t.tap(find.text('Editar'));
    expect(editou, isTrue);
    await ssA11yAudit(t);
  });

  testWidgets('aviso de mudança só no pendente, com o título padrão ou o do produto', (t) async {
    await t.pumpWidget(
      _app(
        SsApprovalCard(
          summary: 'Mudança de preço',
          notice: 'Preço sugerido: de R\$ 10,00 para R\$ 11,00.',
          now: _agora,
          onApprove: () {},
          onReject: () {},
        ),
      ),
    );
    await _assenta(t);
    expect(find.text('O dado mudou'), findsOneWidget);
    expect(find.text('Preço sugerido: de R\$ 10,00 para R\$ 11,00.'), findsOneWidget);
    expect(find.text('Aprovar'), findsOneWidget);
    await ssA11yAudit(t);

    await t.pumpWidget(
      _app(
        SsApprovalCard(
          summary: 'Mudança de preço',
          notice: 'x',
          noticeTitle: 'Mudou desde que preparei',
          now: _agora,
          onApprove: () {},
        ),
      ),
    );
    await _assenta(t);
    expect(find.text('Mudou desde que preparei'), findsOneWidget);

    await t.pumpWidget(
      _app(
        SsApprovalCard(
          summary: 'Mudança de preço',
          notice: 'x',
          state: SsApprovalState.approved,
          decidedBy: 'Ana',
          decidedAt: _agora,
          now: _agora,
        ),
      ),
    );
    await _assenta(t);
    expect(find.text('O dado mudou'), findsNothing);
  });

  testWidgets('inglês, espanhol e tema escuro', (t) async {
    for (final (loc, nome) in [(const Locale('en'), 'Failed'), (const Locale('es'), 'Falló')]) {
      await t.pumpWidget(
        _app(
          SsApprovalCard(summary: 'x', state: SsApprovalState.failed, now: _agora),
          locale: loc,
          theme: AppTheme.dark,
        ),
      );
      await _assenta(t);
      expect(find.text(nome), findsOneWidget);
      expect(t.takeException(), isNull);
    }
  });

  test('versão 1.100.0; seção no README, linha em Versões e o paridade.yml', () {
    expect(ssComponentesUiVersion, '1.100.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.100.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.62.0: cartão de aprovação com falha e aviso de mudança'));
    expect(readme, contains('- `v1.62.0` ('));
    expect(File('../paridade.yml').readAsStringSync(), contains('v1.62.0'));
  });
}
