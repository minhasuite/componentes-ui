// v1.72.0 (meu-financeiro#172): o rodapé do item da caixa da IA (SsAiInboxItem(footer:)). Aparece embaixo da linha,
// fica fora do toque da linha (tocar no voto não abre o item), o voto continua com o nome próprio no leitor de tela,
// sem footer a linha fica igual, e a auditoria de acessibilidade com o texto grande.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:componentes_ui/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {ThemeData? theme}) => MaterialApp(
  theme: theme ?? AppTheme.light,
  locale: const Locale('pt', 'BR'),
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  home: Scaffold(
    body: ListView(padding: const EdgeInsets.all(16), children: [child]),
  ),
);

SsAiInbox _caixa({Widget? footer, ValueChanged<SsAiInboxItem>? onOpen}) => SsAiInbox(
  assistantName: 'Eva',
  now: DateTime(2026, 12, 15, 12),
  onOpen: onOpen ?? (_) {},
  items: [
    SsAiInboxItem(
      id: 1,
      kind: SsAiInboxKind.suggestion,
      title: 'Orçamento de Mercado em 85%',
      summary: 'Dezembro',
      at: DateTime(2026, 12, 15, 11),
      footer: footer,
    ),
  ],
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('o footer sai embaixo da linha e tocar nele não abre o item', (t) async {
    final abertos = <Object>[];
    final votos = <String>[];
    await t.pumpWidget(
      _app(
        _caixa(
          onOpen: (i) => abertos.add(i.id),
          footer: SsFeedbackVote(question: '', onVote: (v) async => votos.add(v)),
        ),
      ),
    );
    await t.pump();
    final titulo = t.getRect(find.text('Orçamento de Mercado em 85%'));
    final util = t.getRect(find.text('Útil'));
    expect(util.top, greaterThan(titulo.bottom));
    await t.tap(find.text('Útil'));
    await t.pump();
    expect(votos, ['util']);
    expect(abertos, isEmpty);
    await t.tap(find.text('Orçamento de Mercado em 85%'));
    await t.pump();
    expect(abertos, [1]);
  });

  testWidgets('o voto do footer tem o nome próprio no leitor de tela', (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(
      _app(
        _caixa(
          footer: SsFeedbackVote(question: '', onVote: (_) async {}),
        ),
      ),
    );
    await t.pump();
    expect(find.bySemanticsLabel(RegExp('Não útil')), findsOneWidget);
    h.dispose();
  });

  testWidgets('sem footer a linha fica como antes', (t) async {
    await t.pumpWidget(_app(_caixa()));
    await t.pump();
    expect(find.byType(SsFeedbackVote), findsNothing);
    expect(find.text('Orçamento de Mercado em 85%'), findsOneWidget);
  });

  for (final (nome, tema) in [('claro', AppTheme.light), ('escuro', AppTheme.dark)]) {
    testWidgets('tema $nome sem erro de layout em 320', (t) async {
      t.view.physicalSize = const Size(320, 700);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        _app(
          _caixa(
            footer: SsFeedbackVote(question: '', onVote: (_) async {}),
          ),
          theme: tema,
        ),
      );
      await t.pump();
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('acessibilidade (alvo 48, rótulos, texto grande)', (t) async {
    await t.pumpWidget(
      _app(
        _caixa(
          footer: SsFeedbackVote(question: '', value: 'util', onVote: (_) async {}),
        ),
      ),
    );
    await ssA11yAudit(t, settle: const Duration(milliseconds: 100));
  });

  test('versão 1.104.0; seção no README, linha em Versões, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.104.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.104.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.72.0: rodapé no item da caixa da IA'));
    expect(readme, contains('- `v1.72.0` ('));
    expect(File('../paridade.yml').readAsStringSync(), contains('v1.72.0'));
    expect(File('test/catalogo_v1720.dart').readAsStringSync(), contains("'ss-ai-inbox-footer'"));
  });
}
