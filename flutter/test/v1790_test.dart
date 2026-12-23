// v1.79.0 (minha-eva#9): o rodapé do aviso da central de notificações (SsNotificationItem(footer:)). Aparece embaixo
// do título, alinhado ao texto e depois dos botões, fica fora do toque da linha (tocar no voto não abre o aviso), o
// voto continua com o nome próprio no leitor de tela, sem footer o aviso fica igual, e a auditoria de acessibilidade.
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
  home: Scaffold(body: child),
);

Widget _lista(Widget child) => ListView(padding: const EdgeInsets.all(16), children: [child]);

SsNotificationItem _aviso({Widget? footer, List<SsNotificationAction> actions = const []}) => SsNotificationItem(
  id: '1',
  title: 'Conta de luz vence amanhã',
  body: r'R$ 230,00 · Meu Financeiro',
  createdAt: DateTime(2026, 12, 18, 11),
  actions: actions,
  footer: footer,
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('o footer sai embaixo do título, alinhado ao texto, e conta como botão dentro', (t) async {
    expect(_aviso().hasButtons, isFalse);
    expect(_aviso(footer: const SizedBox()).hasButtons, isTrue);
    expect(_aviso(footer: const SizedBox()).copyWith(read: true).footer, isA<SizedBox>());
    await t.pumpWidget(
      _app(
        _lista(
          SsNotificationTile(
            onTap: () {},
            item: _aviso(
              footer: SsFeedbackVote(question: '', onVote: (_) async {}),
              actions: [SsNotificationAction('Pagar', () {})],
            ),
          ),
        ),
      ),
    );
    await t.pump();
    final titulo = t.getRect(find.text('Conta de luz vence amanhã'));
    final pagar = t.getRect(find.text('Pagar'));
    final util = t.getRect(find.text('Útil'));
    expect(util.top, greaterThan(titulo.bottom));
    // Depois dos botões de resposta.
    expect(util.top, greaterThan(pagar.bottom));
    // Alinhado ao texto: começa depois do quadradinho do ícone.
    final voto = t.getRect(find.byType(SsFeedbackVote));
    expect(voto.left, closeTo(titulo.left, 1));
  });

  testWidgets('na central, tocar no voto não abre o aviso; tocar no título abre', (t) async {
    final abertos = <String>[];
    final votos = <String>[];
    await t.pumpWidget(
      _app(
        SsNotificationCenter(
          load: (_) async => SsNotificationPage([
            _aviso(
              footer: SsFeedbackVote(question: '', onVote: (v) async => votos.add(v)),
            ),
          ]),
          markRead: (_) async {},
          onOpen: (n) => abertos.add(n.id),
          now: () => DateTime(2026, 12, 18, 12),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Útil'));
    await t.pump(const Duration(milliseconds: 100));
    expect(votos, ['util']);
    expect(abertos, isEmpty);
    await t.tap(find.text('Conta de luz vence amanhã'));
    await t.pump(const Duration(milliseconds: 100));
    expect(abertos, ['1']);
    await t.pumpAndSettle();
  });

  testWidgets('o voto do footer tem o nome próprio no leitor de tela (fora do rótulo da linha)', (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(
      _app(
        _lista(
          SsNotificationTile(
            onTap: () {},
            item: _aviso(
              footer: SsFeedbackVote(question: '', onVote: (_) async {}),
            ),
          ),
        ),
      ),
    );
    await t.pump();
    expect(find.bySemanticsLabel(RegExp('Não útil')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Conta de luz vence amanhã')), findsOneWidget);
    h.dispose();
  });

  testWidgets('sem footer o aviso fica como antes (um toque só, sem voto)', (t) async {
    var abriu = 0;
    await t.pumpWidget(_app(_lista(SsNotificationTile(onTap: () => abriu++, item: _aviso()))));
    await t.pump();
    expect(find.byType(SsFeedbackVote), findsNothing);
    await t.tap(find.text('Conta de luz vence amanhã'));
    await t.pump(const Duration(milliseconds: 300));
    expect(abriu, 1);
  });

  for (final (nome, tema) in [('claro', AppTheme.light), ('escuro', AppTheme.dark)]) {
    testWidgets('tema $nome sem erro de layout em 320', (t) async {
      t.view.physicalSize = const Size(320, 700);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        _app(
          _lista(
            SsNotificationTile(
              onTap: () {},
              item: _aviso(
                footer: SsFeedbackVote(question: '', value: 'util', onVote: (_) async {}),
                actions: [SsNotificationAction('Pagar', () {})],
              ),
            ),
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
        _lista(
          SsNotificationTile(
            onTap: () {},
            item: _aviso(
              footer: SsFeedbackVote(question: '', value: 'util', onVote: (_) async {}),
            ),
          ),
        ),
      ),
    );
    await ssA11yAudit(t, settle: const Duration(milliseconds: 100));
  });

  test('versão 1.112.2; seção no README, linha em Versões, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.112.2');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.112.2'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.79.0: rodapé no aviso da central de notificações'));
    expect(readme, contains('- `v1.79.0` ('));
    expect(
      File('../paridade.yml').readAsStringSync(),
      contains('v1.79.0: sem par novo, só o footer do SsNotificationItem'),
    );
    final cat = File('test/catalogo_v1790.dart').readAsStringSync();
    expect(cat, contains("'ss-notification-footer'"));
    expect(cat, contains("'sem-voto'"));
    expect(cat, contains("'marcado'"));
  });
}
