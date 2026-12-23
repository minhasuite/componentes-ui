// v1.107.0 (minhas-vendas#188): a lupa fechada do SsSearchField(collapsible: true) é o botão "Buscar" do leitor de
// tela com o alvo inteiro de 48 × 48 (antes o nó ficava dentro da caixa e o recorte dela o deixava com 44, e a
// ssA11yAudit do app acusava). Abrir e fechar não troca os widgets: o campo mantém o foco e o texto.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {SsDensity density = SsDensity.standard}) => MaterialApp(
  theme: AppTheme.build(Brightness.light, density: density),
  locale: const Locale('pt', 'BR'),
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  home: Scaffold(
    body: Center(
      child: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            child,
            const TextField(key: ValueKey('outro')),
          ],
        ),
      ),
    ),
  ),
);

final _campo = find.descendant(of: find.byType(SsSearchField), matching: find.byType(TextField));
final _lupa = find.descendant(of: find.byType(SsSearchField), matching: find.byIcon(Icons.search_rounded));

void main() {
  test('versão 1.112.2; seção no README', () {
    expect(ssComponentesUiVersion, '1.112.2');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.112.2'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.107.0: a busca pela lupa vai ao servidor'));
    expect(readme, contains('ref: v1.112.2'));
  });

  for (final density in [SsDensity.compact, SsDensity.standard, SsDensity.comfortable]) {
    testWidgets('fechada (${density.name}): o botão "Buscar" tem o alvo de 48 × 48', (t) async {
      final sem = t.ensureSemantics();
      await t.pumpWidget(_app(const SsSearchField(collapsible: true), density: density));
      final node = t.getSemantics(_lupa);
      expect(node.label, 'Buscar');
      expect(node.rect.width, greaterThanOrEqualTo(48));
      expect(node.rect.height, greaterThanOrEqualTo(48));
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      sem.dispose();
    });
  }

  testWidgets('abrir pela semântica (o toque do leitor de tela) põe o foco no campo', (t) async {
    final sem = t.ensureSemantics();
    await t.pumpWidget(_app(const SsSearchField(collapsible: true)));
    t.getSemantics(_lupa).owner!.performAction(t.getSemantics(_lupa).id, SemanticsAction.tap);
    await t.pumpAndSettle();
    final foco = t.widget<TextField>(_campo).focusNode!;
    expect(foco.hasFocus, isTrue);

    // Texto, perde o foco: continua aberta e com o texto (o campo não foi recriado).
    await t.enterText(_campo, 'arroz');
    await t.tap(find.byKey(const ValueKey('outro')));
    await t.pumpAndSettle();
    expect(t.widget<TextField>(_campo).focusNode, same(foco));
    expect(find.text('arroz'), findsOneWidget);
    sem.dispose();
  });
}
