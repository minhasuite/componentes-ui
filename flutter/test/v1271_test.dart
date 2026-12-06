import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// v1.27.1: o erro do formulário de entrar é região viva (minhasuite/issues#127).
void main() {
  testWidgets('SsAuthError: região viva com a mensagem, lida sem tirar o foco', (tester) async {
    final h = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: SsAuthError('E-mail ou senha incorretos')),
      ),
    );
    expect(find.text('E-mail ou senha incorretos'), findsOneWidget);
    expect(
      tester.getSemantics(find.byType(SsAuthError)),
      isSemantics(isLiveRegion: true, label: 'E-mail ou senha incorretos'),
    );
    h.dispose();
  });

  for (final ligada in [true, false]) {
    testWidgets('SsSwitch(semanticLabel:): um nó só com nome, estado e toque (${ligada ? 'ligada' : 'desligada'})', (
      tester,
    ) async {
      final h = tester.ensureSemantics();
      bool? pedido;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Center(
              child: SsSwitch(value: ligada, semanticLabel: 'Luz da sala', onChanged: (v) => pedido = v),
            ),
          ),
        ),
      );
      final no = tester.getSemantics(find.byType(SsSwitch));
      expect(
        no,
        isSemantics(
          label: 'Luz da sala',
          hasToggledState: true,
          isToggled: ligada,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      no.owner!.performAction(no.id, SemanticsAction.tap);
      expect(pedido, !ligada);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      h.dispose();
    });
  }

  testWidgets('SsSwitch sem semanticLabel: como antes, dentro da SsSwitchRow o nome é o título', (tester) async {
    final h = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SsSwitchRow(title: 'Avisos por e-mail', value: true, onChanged: (_) {}),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Avisos por e-mail'), findsOneWidget);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    h.dispose();
  });
}
