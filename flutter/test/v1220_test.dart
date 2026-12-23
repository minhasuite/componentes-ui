// v1.22.0: grade de escala (SsRosterGrid ↔ Ss::RosterGridComponent). Pedido do meu-gestor (meu-gestor#132).
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _t = SsRosterCell(code: 'T', label: 'Trabalha', tone: SsRosterTone.accent, detail: '08:00–16:20', working: true);
const _f = SsRosterCell(code: 'F', label: 'Folga', tone: SsRosterTone.muted);
const _ft = SsRosterCell(code: 'FT', label: 'Falta', tone: SsRosterTone.danger, alert: '7º dia seguido');

final _dias = [for (var i = 0; i < 7; i++) SsRosterDay(DateTime(2026, 12, 7 + i), alert: i == 1 ? '1 furo' : null)];
const _pessoas = [
  SsRosterPerson(name: 'Ana Souza', subtitle: '6x1', cells: [_t, _f, _t, _t, _t, _t, _f]),
  SsRosterPerson(name: 'Bruno Lima', cells: [_t, _ft, _t, _f, _t, _t, _t]),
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
  test('versão 1.108.0', () {
    expect(ssComponentesUiVersion, '1.108.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.108.0'));
  });

  testWidgets('grade: célula lida por extenso e o toque diz pessoa e dia', (t) async {
    (int, int)? tocou;
    await t.pumpWidget(
      _app(SsRosterGrid(days: _dias, people: _pessoas, today: DateTime(2026, 12, 8), onTap: (p, d) => tocou = (p, d))),
    );
    await t.pump();
    expect(find.bySemanticsLabel('Bruno Lima, terça 08/12: Falta. 7º dia seguido'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Ana Souza, quarta 09/12: Trabalha'));
    expect(tocou, (0, 2));
    // grade: o nome fica na 1ª coluna, sem a faixa de dias
    expect(find.text('Pessoa'), findsOneWidget);
  });

  testWidgets('abaixo de 600: lista do dia (hoje aberto), quem trabalha antes, e a faixa troca o dia', (t) async {
    DateTime? dia;
    await t.pumpWidget(
      _app(
        SsRosterGrid(days: _dias, people: _pessoas, today: DateTime(2026, 12, 8), onDayChanged: (d) => dia = d),
        width: 390,
      ),
    );
    await t.pump();
    expect(find.text('Pessoa'), findsNothing);
    expect(find.text('Terça, 08/12 · 1 furo'), findsOneWidget);
    // terça: Bruno falta e Ana folga; ninguém trabalha, então a ordem é a da lista
    expect(find.text('Falta'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('quarta 09/12'));
    await t.pump();
    expect(dia, DateTime(2026, 12, 9));
    expect(find.text('Quarta, 09/12'), findsOneWidget);
    expect(find.text('08:00–16:20'), findsNWidgets(2));
  });

  testWidgets('sem pessoas: o vazio', (t) async {
    await t.pumpWidget(_app(SsRosterGrid(days: _dias, people: const [])));
    await t.pump();
    expect(find.text('Ninguém na escala ainda.'), findsOneWidget);
  });
}
