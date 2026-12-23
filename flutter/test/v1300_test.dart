// v1.30.0: SsSortChips (fichas de ordenação para lista que não é tabela), par do cabeçalho que ordena do
// Ss::DataTableComponent. O SsDataTable usa as mesmas fichas no celular. Pedido do meu-financeiro (#111).
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:componentes_ui/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child) => MaterialApp(
  theme: AppTheme.light,
  locale: const Locale('pt'),
  supportedLocales: const [Locale('pt'), Locale('en'), Locale('es')],
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  home: Scaffold(body: child),
);

const _opcoes = [SsSortOption('Nome'), SsSortOption('Saldo', descendingFirst: true)];

/// Lista ordenável de exemplo: o estado da ordem fica no pai, como num app.
class _Lista extends StatefulWidget {
  const _Lista();
  @override
  State<_Lista> createState() => _ListaState();
}

class _ListaState extends State<_Lista> {
  int? col;
  bool asc = true;
  final itens = const [('Banco B', 50), ('Banco A', 300), ('Carteira', 10)];

  @override
  Widget build(BuildContext context) {
    final l = [...itens];
    if (col == 0) l.sort((a, b) => a.$1.compareTo(b.$1));
    if (col == 1) l.sort((a, b) => a.$2.compareTo(b.$2));
    final ordem = col != null && !asc ? l.reversed.toList() : l;
    return Column(
      children: [
        SsSortChips(
          options: _opcoes,
          selected: col,
          ascending: asc,
          onChanged: (i, a) => setState(() {
            col = i;
            asc = a;
          }),
        ),
        for (final i in ordem) Text(i.$1),
      ],
    );
  }
}

List<String> _ordem(WidgetTester t) => [
  for (final w in t.widgetList<Text>(find.byType(Text)))
    if (w.data!.startsWith('Banco') || w.data == 'Carteira') w.data!,
];

void main() {
  test('versão 1.38.0; seção v1.30.0 no README e par no paridade.yml', () {
    expect(ssComponentesUiVersion, '1.108.0');
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.30.0: fichas de ordenação (SsSortChips)'));
    expect(readme, contains('- `v1.30.0` ('));
    expect(
      File('../paridade.yml').readAsStringSync(),
      contains('SsSortChips: ["Ss::DataTableComponent", "css:.ss-sort"]'),
    );
  });

  testWidgets('nome começa crescente, saldo começa decrescente e a escolhida inverte', (t) async {
    await t.pumpWidget(_app(const _Lista()));
    expect(_ordem(t), ['Banco B', 'Banco A', 'Carteira']);

    await t.tap(find.text('Nome'));
    await t.pumpAndSettle();
    expect(_ordem(t), ['Banco A', 'Banco B', 'Carteira']);

    await t.tap(find.text('Nome'));
    await t.pumpAndSettle();
    expect(_ordem(t), ['Carteira', 'Banco B', 'Banco A']);

    await t.tap(find.text('Saldo'));
    await t.pumpAndSettle();
    expect(_ordem(t), ['Banco A', 'Banco B', 'Carteira']);
  });

  testWidgets('leitor de tela: botão com o rótulo, o sentido e o selecionado', (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(_app(SsSortChips(options: _opcoes, selected: 1, ascending: false, onChanged: (_, _) {})));
    expect(
      t.getSemantics(find.bySemanticsLabel('Ordenar por Saldo, decrescente')),
      matchesSemantics(
        label: 'Ordenar por Saldo, decrescente',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
      ),
    );
    expect(
      t.getSemantics(find.bySemanticsLabel('Ordenar por Nome')),
      matchesSemantics(label: 'Ordenar por Nome', isButton: true, hasSelectedState: true, hasTapAction: true),
    );
    h.dispose();
  });

  testWidgets('alvo de 48 no toque e no leitor de tela (ssA11yAudit)', (t) async {
    await t.pumpWidget(_app(SsSortChips(options: _opcoes, selected: 0, onChanged: (_, _) {})));
    await ssA11yAudit(t);
  });

  testWidgets('o SsDataTable no celular usa as mesmas fichas', (t) async {
    bool? pedido;
    await t.pumpWidget(
      _app(
        SizedBox(
          width: 360,
          child: SsDataTable(
            mobile: SsDataTableMobile.compact,
            columns: [
              SsDataColumn('Nome', mobile: SsDataSlot.title, onSort: (a) => pedido = a),
              const SsDataColumn('Saldo', numeric: true, mobile: SsDataSlot.value),
            ],
            rows: [
              SsDataRow.text(['Banco A', '300']),
            ],
            sortColumn: 0,
          ),
        ),
      ),
    );
    expect(find.byType(SsSortChips), findsOneWidget);
    await t.tap(find.descendant(of: find.byType(SsSortChips), matching: find.text('Nome')));
    expect(pedido, isFalse);
  });
}
