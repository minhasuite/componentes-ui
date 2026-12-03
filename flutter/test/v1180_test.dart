// v1.18: estado desabilitado e somente leitura dos campos (par do .ss-input:disabled/[readonly] do web).
import 'dart:math' as math;

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {ThemeData? theme}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  themeAnimationDuration: Duration.zero,
  theme: theme ?? AppTheme.light,
  locale: const Locale('pt'),
  supportedLocales: const [Locale('pt')],
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  home: Scaffold(
    body: Padding(padding: const EdgeInsets.all(16), child: child),
  ),
);

InputDecoration _decoracao(WidgetTester tester) =>
    tester.widget<InputDecorator>(find.byType(InputDecorator).first).decoration;
TextStyle _estilo(WidgetTester tester) => tester.widget<EditableText>(find.byType(EditableText).first).style;

double _luz(Color c) {
  double canal(double v) => v <= .03928 ? v / 12.92 : math.pow((v + .055) / 1.055, 2.4).toDouble();
  return .2126 * canal(c.r) + .7152 * canal(c.g) + .0722 * canal(c.b);
}

double _contraste(Color a, Color b) {
  final la = _luz(a), lb = _luz(b);
  return ((la > lb ? la : lb) + .05) / ((la > lb ? lb : la) + .05);
}

void main() {
  final temas = {
    'claro': (AppTheme.light, SsColors.forDark(false)),
    'escuro': (AppTheme.dark, SsColors.forDark(true)),
    'oled': (AppTheme.build(Brightness.dark, oled: true), SsColors.forDark(true, SsBrand.violeta, true)),
  };

  for (final MapEntry(key: nome, value: (tema, c)) in temas.entries) {
    testWidgets('$nome: SsTextField(enabled: false) tem fundo próprio e texto em muted, AA', (tester) async {
      await tester.pumpWidget(
        _app(
          const SsTextField(label: 'Código', initialValue: '000123', enabled: false),
          theme: tema,
        ),
      );
      final dec = _decoracao(tester);
      expect(dec.fillColor, c.fieldOff);
      expect(dec.fillColor, isNot(c.field));
      expect(_estilo(tester).color, c.muted);
      expect(_contraste(c.muted, c.fieldOff), greaterThanOrEqualTo(4.5));
      expect(_contraste(c.ink2, c.fieldOff), greaterThanOrEqualTo(4.5));
    });

    testWidgets('$nome: SsMoneyField(enabled: false) apaga o estilo que vem de fora', (tester) async {
      await tester.pumpWidget(
        _app(
          SsMoneyField(label: 'Valor', cents: 1234, enabled: false, onChanged: (_) {}),
          theme: tema,
        ),
      );
      expect(_decoracao(tester).fillColor, c.fieldOff);
      expect(_estilo(tester).color, c.muted);
    });
  }

  testWidgets('readOnly sem onTap: fundo apagado, texto ink2, sem halo, selecionável e sem teclado', (tester) async {
    final c = SsColors.forDark(false);
    await tester.pumpWidget(_app(const SsTextField(label: 'Descrição', initialValue: 'Arroz 5 kg', readOnly: true)));
    expect(_decoracao(tester).fillColor, c.fieldOff);
    expect(_estilo(tester).color, c.ink2);
    final editavel = tester.widget<EditableText>(find.byType(EditableText));
    expect(editavel.readOnly, isTrue);
    expect(editavel.selectionEnabled, isTrue);
    await tester.tap(find.byType(EditableText));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isFalse);
    // A borda do foco some e não há halo (BoxShadow) em volta.
    expect(_decoracao(tester).focusedBorder!.borderSide.color, Colors.transparent);
    final halo = tester.widgetList<AnimatedContainer>(find.byType(AnimatedContainer));
    for (final a in halo) {
      final deco = a.decoration;
      if (deco is BoxDecoration) expect(deco.boxShadow ?? const [], isEmpty);
    }
    // Copia: o texto inteiro selecionado vai para a área de transferência.
    final st = tester.state<EditableTextState>(find.byType(EditableText));
    st.selectAll(SelectionChangedCause.keyboard);
    await tester.pump();
    expect(st.textEditingValue.selection.textInside(st.textEditingValue.text), 'Arroz 5 kg');
    expect(st.copyEnabled, isTrue);
  });

  testWidgets('SsMoneyField(keypad: true) mantém o fundo normal', (tester) async {
    final c = SsColors.forDark(false);
    await tester.pumpWidget(_app(SsMoneyField(label: 'Valor', cents: 1234, keypad: true, onChanged: (_) {})));
    expect(_decoracao(tester).fillColor, c.field);
    expect(_estilo(tester).color, c.ink);
  });

  testWidgets('SsMoneyField(readOnly: true) sem keypad: fundo apagado e texto ink2', (tester) async {
    final c = SsColors.forDark(false);
    await tester.pumpWidget(
      _app(SsMoneyField(label: 'Valor', cents: 1234, readOnly: true, keypad: true, onChanged: (_) {})),
    );
    expect(_decoracao(tester).fillColor, c.fieldOff);
    expect(_estilo(tester).color, c.ink2);
  });

  testWidgets('SsChoiceField e SsTimeField desabilitados usam o fundo apagado', (tester) async {
    final c = SsColors.forDark(true);
    await tester.pumpWidget(
      _app(
        Column(
          children: [
            SsChoiceField<String>(
              label: 'UF',
              value: 'PR',
              options: const {'PR': 'Paraná'},
              enabled: false,
              onChanged: (_) {},
            ),
            SsTimeField(label: 'Hora', value: const TimeOfDay(hour: 9, minute: 0), enabled: false, onChanged: (_) {}),
          ],
        ),
        theme: AppTheme.dark,
      ),
    );
    final fundos = tester
        .widgetList<Container>(find.byType(Container))
        .map((x) => x.decoration)
        .whereType<BoxDecoration>()
        .where((d) => d.color == c.fieldOff);
    expect(fundos.length, 2);
    expect(tester.widget<Text>(find.text('Paraná')).style!.color, c.muted);
  });

  testWidgets('SsChoiceField(readOnly: true) vira campo para ler e copiar', (tester) async {
    await tester.pumpWidget(
      _app(
        SsChoiceField<String>(
          label: 'UF',
          value: 'PR',
          options: const {'PR': 'Paraná'},
          readOnly: true,
          onChanged: (_) {},
        ),
      ),
    );
    final editavel = tester.widget<EditableText>(find.byType(EditableText));
    expect(editavel.readOnly, isTrue);
    expect(editavel.controller.text, 'Paraná');
  });

  testWidgets('SsDateField(enabled: false) deixa os chips sem toque', (tester) async {
    DateTime? mudou;
    await tester.pumpWidget(
      _app(SsDateField(label: 'Vencimento', value: null, enabled: false, onChanged: (d) => mudou = d)),
    );
    for (final chip in tester.widgetList<SsFilterChip>(find.byType(SsFilterChip))) {
      expect(chip.onTap, isNull);
    }
    await tester.tap(find.byType(SsFilterChip).first, warnIfMissed: false);
    expect(mudou, isNull);
  });

  testWidgets('SsDateTimeField aceita enabled e readOnly', (tester) async {
    await tester.pumpWidget(
      _app(SsDateTimeField(label: 'Visita', value: DateTime(2027, 3, 15, 14, 30), readOnly: true, onChanged: (_) {})),
    );
    expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, '15/03/2027 14:30');
  });
}
