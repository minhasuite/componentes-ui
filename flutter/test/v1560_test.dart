// v1.56.0 (minhasuite/issues#252): SsAmount.signed (valor com sinal e cor do sentido, o MoneyText do Financeiro)
// e SsMoneyText (texto corrido com cada valor em DM Mono, o MoneyText do Gestor).
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _nb = ' ';

Widget _app(Widget child, {bool hidden = false, SsFormats? formats}) {
  Widget body = Center(child: child);
  if (formats != null) body = SsFormatsScope(formats: formats, child: body);
  return MaterialApp(
    theme: AppTheme.light,
    supportedLocales: SsStrings.supportedLocales,
    localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
    home: Scaffold(
      body: SsPrivacyScope(hidden: hidden, child: body),
    ),
  );
}

/// Texto inteiro e cor do 1º span do [SsAmount] na tela.
(String, Color?) _visto(WidgetTester t) {
  final rich = t.widget<RichText>(find.descendant(of: find.byType(SsAmount), matching: find.byType(RichText)).last);
  return (rich.text.toPlainText(), _primeiro(rich.text)?.style?.color);
}

/// O 1º span com texto (o Text.rich põe o do texto dentro de um span com o DefaultTextStyle).
TextSpan? _primeiro(InlineSpan s) {
  TextSpan? achou;
  s.visitChildren((c) {
    if (c is TextSpan && c.text != null) achou = c;
    return achou == null;
  });
  return achou;
}

SsColors _c(WidgetTester t) => SsColors.of(t.element(find.byType(Scaffold)));

void main() {
  test('versão 1.112.1; seção no README, linha em Versões e o paridade.yml', () {
    expect(ssComponentesUiVersion, '1.112.1');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.112.1'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.56.0: SsAmount.signed e SsMoneyText'));
    expect(readme, contains('- `v1.56.0` ('));
    expect(File('../paridade.yml').readAsStringSync(), contains('SsMoneyText: "helper:ss_money"'));
  });

  group('SsAmount.signedText/signedColor', () {
    test('sinal escrito, sem "+" no zero e no neutral', () {
      expect(SsAmount.signedText(123456), '+R\$${_nb}1.234,56');
      expect(SsAmount.signedText(-123456), '-R\$${_nb}1.234,56');
      expect(SsAmount.signedText(0), 'R\$${_nb}0,00');
      expect(SsAmount.signedText(1200, neutral: true), 'R\$${_nb}12,00');
      expect(SsAmount.signedText(-1200, neutral: true), '-R\$${_nb}12,00');
    });

    test('moeda estrangeira pelo forCurrency (e o symbol: dele)', () {
      expect(SsAmount.signedText(1200, formats: SsFormats.forCurrency('USD')), '+US\$${_nb}12,00');
      expect(SsAmount.signedText(-1200, formats: SsFormats.forCurrency('EUR')), '-€${_nb}12,00');
      expect(SsAmount.signedText(1200, formats: SsFormats.forCurrency('ARS', symbol: r'AR$')), '+AR\$${_nb}12,00');
      expect(SsAmount.signedText(123456, formats: SsFormats.usd), '+\$1,234.56');
      expect(SsAmount.signedText(-1200, formats: SsFormats.eur), '-12,00$_nb€');
    });

    testWidgets('cor do sentido', (t) async {
      await t.pumpWidget(_app(const SizedBox()));
      final ctx = t.element(find.byType(Scaffold));
      final c = SsColors.of(ctx);
      expect(SsAmount.signedColor(ctx, 5), c.successText);
      expect(SsAmount.signedColor(ctx, -5), c.dangerText);
      expect(SsAmount.signedColor(ctx, 0), c.muted);
      expect(SsAmount.signedColor(ctx, 5, neutral: true), c.ink);
      expect(SsAmount.signedColor(ctx, 0, neutral: true), c.ink);
      expect(SsAmount.signedColor(ctx, -5, neutral: true), c.dangerText);
    });
  });

  group('SsAmount.signed', () {
    testWidgets('positivo: "+" e verde', (t) async {
      await t.pumpWidget(_app(const SsAmount.signed(123456)));
      expect(_visto(t), ('+R\$${_nb}1.234,56', _c(t).successText));
    });

    testWidgets('negativo: "-" e vermelho', (t) async {
      await t.pumpWidget(_app(const SsAmount.signed(-990)));
      expect(_visto(t), ('-R\$${_nb}9,90', _c(t).dangerText));
    });

    testWidgets('zero: sem sinal e apagado', (t) async {
      await t.pumpWidget(_app(const SsAmount.signed(0)));
      expect(_visto(t), ('R\$${_nb}0,00', _c(t).muted));
    });

    testWidgets('neutral: sem "+" e em ink; negativo segue vermelho', (t) async {
      await t.pumpWidget(_app(const SsAmount.signed(5000, neutral: true)));
      expect(_visto(t), ('R\$${_nb}50,00', _c(t).ink));
      await t.pumpWidget(_app(const SsAmount.signed(-5000, neutral: true)));
      expect(_visto(t), ('-R\$${_nb}50,00', _c(t).dangerText));
    });

    testWidgets('moeda: formats explícito e o do SsFormatsScope', (t) async {
      await t.pumpWidget(_app(SsAmount.signed(1200, formats: SsFormats.forCurrency('USD'))));
      expect(_visto(t).$1, '+US\$${_nb}12,00');
      await t.pumpWidget(_app(SsAmount.signed(-1200, formats: SsFormats.forCurrency('EUR'))));
      expect(_visto(t).$1, '-€${_nb}12,00');
      await t.pumpWidget(_app(const SsAmount.signed(123456), formats: SsFormats.usd));
      expect(_visto(t).$1, '+\$1,234.56');
    });

    testWidgets('color fixa manda, também oculto', (t) async {
      await t.pumpWidget(_app(const SsAmount.signed(-1200, color: AppColors.onDark)));
      expect(_visto(t), ('-R\$${_nb}12,00', AppColors.onDark));
      await t.pumpWidget(_app(const SsAmount.signed(-1200, color: AppColors.onDark), hidden: true));
      expect(_visto(t), ('R\$$_nb•••', AppColors.onDark));
    });

    testWidgets('oculto: "R\$ •••" sem sinal, em ink, e o leitor diz "valor oculto"', (t) async {
      final h = t.ensureSemantics();
      for (final v in [123456, -123456, 0]) {
        await t.pumpWidget(_app(SsAmount.signed(v), hidden: true));
        expect(_visto(t), ('R\$$_nb•••', _c(t).ink), reason: '$v');
        expect(find.bySemanticsLabel(SsStrings.of(t.element(find.byType(Scaffold))).hiddenValue), findsOneWidget);
        expect(find.textContaining('1.234'), findsNothing);
      }
      await t.pumpWidget(_app(SsAmount.signed(1200, formats: SsFormats.forCurrency('USD')), hidden: true));
      expect(_visto(t).$1, 'US\$$_nb•••');
      h.dispose();
    });
  });

  group('SsMoneyText', () {
    List<InlineSpan> spans(WidgetTester t) {
      final rich = t.widget<RichText>(find.descendant(of: find.byType(SsMoneyText), matching: find.byType(RichText)));
      final out = <InlineSpan>[];
      rich.text.visitChildren((s) {
        if (s is TextSpan && s.text != null) out.add(s);
        return true;
      });
      return out;
    }

    List<String> mono(WidgetTester t) => [
      for (final s in spans(t).cast<TextSpan>())
        if (s.style?.fontFamily?.contains('Mono') ?? false) s.text!,
    ];

    String plano(WidgetTester t) => spans(t).cast<TextSpan>().map((s) => s.text).join();

    testWidgets('sem valor: o texto como veio, sem DM Mono', (t) async {
      await t.pumpWidget(_app(const SsMoneyText('Nada a pagar hoje')));
      expect(plano(t), 'Nada a pagar hoje');
      expect(mono(t), isEmpty);
    });

    testWidgets('valor no meio, com espaço comum: vira NBSP e DM Mono', (t) async {
      await t.pumpWidget(_app(const SsMoneyText(r'Aprovar R$ 1.234,56 do fornecedor', style: TextStyle(fontSize: 13))));
      expect(mono(t), ['R\$${_nb}1.234,56']);
      expect(plano(t), 'Aprovar R\$${_nb}1.234,56 do fornecedor');
      final v = spans(t).cast<TextSpan>().firstWhere((s) => s.text!.startsWith('R'));
      expect(v.style!.fontSize, 13);
      expect(v.style!.fontFamily, contains('Mono'));
    });

    testWidgets('vários valores, negativo, NBSP e sem espaço', (t) async {
      await t.pumpWidget(_app(SsMoneyText('De R\$${_nb}10,00 para -R\$ 2.000,00 e R\$5,50 (meta 10%)')));
      expect(mono(t), ['R\$${_nb}10,00', '-R\$${_nb}2.000,00', 'R\$5,50']);
      expect(plano(t), 'De R\$${_nb}10,00 para -R\$${_nb}2.000,00 e R\$5,50 (meta 10%)');
    });

    testWidgets('outra moeda pelo SsFormatsScope', (t) async {
      await t.pumpWidget(_app(const SsMoneyText(r'Total $1,234.56 (R$ 9,00 não casa)'), formats: SsFormats.usd));
      expect(mono(t), [r'$1,234.56']);
      await t.pumpWidget(_app(const SsMoneyText('Total 12,00 € hoje'), formats: SsFormats.eur));
      expect(mono(t), ['12,00$_nb€']);
    });

    testWidgets('privacidade: cada valor vira a máscara e o resto fica', (t) async {
      await t.pumpWidget(_app(const SsMoneyText(r'De R$ 10,00 para -R$ 2.000,00'), hidden: true));
      expect(plano(t), 'De R\$$_nb••• para R\$$_nb•••');
      expect(mono(t), ['R\$$_nb•••', 'R\$$_nb•••']);
    });
  });
}
