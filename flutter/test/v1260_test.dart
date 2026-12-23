// v1.26.0: grade de escala com a pessoa (SsRosterGrid(onPersonTap:, onPersonAction:) e SsRosterPerson(note:,
// actionLabel:)), par do Ss::RosterGridComponent(people: [{ href:, note:, action: }]). Pedido do meu-gestor (#133).
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:componentes_ui/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _t = SsRosterCell(code: 'T', label: 'Trabalha', tone: SsRosterTone.accent, detail: '08:00–16:20', working: true);

final _dias = [for (var i = 0; i < 7; i++) SsRosterDay(DateTime(2026, 12, 7 + i))];
const _pessoas = [
  SsRosterPerson(name: 'Ana Souza', subtitle: '6x1', cells: [_t, _t, _t, _t, _t, _t, _t]),
  SsRosterPerson(
    name: 'Diego Alves',
    note: 'sem padrão: conta como trabalhando todo dia',
    actionLabel: 'Pôr num padrão',
    cells: [_t, _t, _t, _t, _t, _t, _t],
  ),
];

Widget _app(Widget child, {double width = 800}) => MaterialApp(
  theme: AppTheme.light,
  locale: const Locale('pt'),
  supportedLocales: const [Locale('pt'), Locale('en'), Locale('es')],
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  home: Scaffold(
    body: Center(
      child: SizedBox(
        width: width,
        child: SingleChildScrollView(child: child),
      ),
    ),
  ),
);

void main() {
  test('versão 1.109.0', () {
    expect(ssComponentesUiVersion, '1.109.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.109.0'));
  });

  testWidgets('grade: o nome abre a pessoa e a linha da situação chama a ação', (t) async {
    int? pessoa;
    int? acao;
    (int, int)? dia;
    await t.pumpWidget(
      _app(
        SsRosterGrid(
          days: _dias,
          people: _pessoas,
          today: DateTime(2026, 12, 8),
          onTap: (p, d) => dia = (p, d),
          onPersonTap: (p) => pessoa = p,
          onPersonAction: (p) => acao = p,
        ),
      ),
    );
    await t.pump();
    await t.tap(find.bySemanticsLabel('Ver Ana Souza'));
    expect(pessoa, 0);
    expect(find.text('sem padrão: conta como trabalhando todo dia'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Pôr num padrão: Diego Alves'));
    expect(acao, 1);
    await t.tap(find.bySemanticsLabel('Diego Alves, quarta 09/12: Trabalha'));
    expect(dia, (1, 2));
  });

  testWidgets('lista do dia: Ver <nome> ao lado do item, que continua abrindo o dia', (t) async {
    int? pessoa;
    (int, int)? dia;
    await t.pumpWidget(
      _app(
        SsRosterGrid(
          days: _dias,
          people: _pessoas,
          today: DateTime(2026, 12, 8),
          onTap: (p, d) => dia = (p, d),
          onPersonTap: (p) => pessoa = p,
          onPersonAction: (_) {},
        ),
        width: 390,
      ),
    );
    await t.pump();
    await t.tap(find.ssTooltip('Ver Diego Alves'));
    expect(pessoa, 1);
    await t.tap(find.bySemanticsLabel('Ana Souza, terça 08/12: Trabalha'));
    expect(dia, (0, 1));
    expect(find.text('Pôr num padrão'), findsOneWidget);
  });

  testWidgets('sem onPersonTap nem note: igual à v1.22 (sem botão de pessoa)', (t) async {
    await t.pumpWidget(
      _app(SsRosterGrid(days: _dias, people: [_pessoas.first], today: DateTime(2026, 12, 8)), width: 390),
    );
    await t.pump();
    expect(find.byType(SsIconButton), findsNothing);
  });
}
