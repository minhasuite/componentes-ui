// v1.81.0 (minhasuite/issues#310): a umidade do solo com planta (SsSoilMoisture). As quatro faixas desenham com o
// número e a faixa certos, o leitor de tela ouve "rótulo: valor, faixa", sem leitura mostra "—" sem faixa, o dado
// velho esmaece e entra no rótulo, a troca de valor é curta (≤ 600 ms) e some com menos movimento, e cabe no menor
// card (96 px) sem estouro.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:componentes_ui/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {ThemeData? theme, bool reduce = false, Locale locale = const Locale('pt', 'BR')}) =>
    MaterialApp(
      theme: theme ?? AppTheme.light,
      locale: locale,
      supportedLocales: SsStrings.supportedLocales,
      localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
        child: child!,
      ),
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('SsSoilBand.parse', () {
    expect(SsSoilBand.parse('dry'), SsSoilBand.dry);
    expect(SsSoilBand.parse('warn'), SsSoilBand.warn);
    expect(SsSoilBand.parse('ok'), SsSoilBand.ok);
    expect(SsSoilBand.parse('unknown'), SsSoilBand.unknown);
    expect(SsSoilBand.parse(null), SsSoilBand.unknown);
    expect(SsSoilBand.parse('x'), SsSoilBand.unknown);
  });

  for (final (band, v, faixa) in [
    (SsSoilBand.dry, .09, 'Seco'),
    (SsSoilBand.warn, .22, 'Atenção'),
    (SsSoilBand.ok, .42, 'Ok'),
  ]) {
    testWidgets('faixa ${band.name}: número, faixa, rótulo e semântica', (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(SsSoilMoisture(value: v, band: band, label: 'Horta')));
      await t.pumpAndSettle();
      final pct = '${(v * 100).round()}%';
      expect(find.text(pct, skipOffstage: false), findsOneWidget);
      expect(find.text(faixa, skipOffstage: false), findsOneWidget);
      expect(find.text('Horta', skipOffstage: false), findsOneWidget);
      expect(find.bySemanticsLabel('Horta: $pct, $faixa'), findsOneWidget);
      expect(t.takeException(), isNull);
      h.dispose();
    });
  }

  testWidgets('sem leitura: "—", sem faixa, rótulo "Sem sinal" e semântica sem faixa', (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(_app(const SsSoilMoisture(value: null, band: SsSoilBand.ok, label: 'Orquídea')));
    await t.pumpAndSettle();
    expect(find.text('—', skipOffstage: false), findsOneWidget);
    expect(find.text('Sem sinal', skipOffstage: false), findsOneWidget);
    expect(find.text('Ok', skipOffstage: false), findsNothing);
    expect(find.bySemanticsLabel('Orquídea: —'), findsOneWidget);
    h.dispose();
  });

  testWidgets('dado velho: desenho esmaecido e "dado antigo" no leitor de tela', (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(_app(const SsSoilMoisture(value: .35, band: SsSoilBand.ok, label: 'Vaso', stale: true)));
    await t.pumpAndSettle();
    expect(find.bySemanticsLabel('Vaso: 35%, Ok, dado antigo'), findsOneWidget);
    final op = t.widget<Opacity>(find.descendant(of: find.byType(SsSoilMoisture), matching: find.byType(Opacity)));
    expect(op.opacity, .5);
    h.dispose();
  });

  testWidgets('textos em en e es', (t) async {
    await t.pumpWidget(_app(const SsSoilMoisture(value: .1, band: SsSoilBand.dry), locale: const Locale('en')));
    await t.pumpAndSettle();
    expect(find.text('Dry', skipOffstage: false), findsOneWidget);
    await t.pumpWidget(_app(const SsSoilMoisture(value: .5, band: SsSoilBand.ok), locale: const Locale('es')));
    await t.pumpAndSettle();
    expect(find.text('Bien', skipOffstage: false), findsOneWidget);
  });

  testWidgets('troca de valor anima em até 600 ms e para (sem loop)', (t) async {
    Widget w(double v, SsSoilBand b) => _app(SsSoilMoisture(value: v, band: b, label: 'Horta'));
    await t.pumpWidget(w(.42, SsSoilBand.ok));
    await t.pumpAndSettle();
    await t.pumpWidget(w(.1, SsSoilBand.dry));
    await t.pump();
    expect(t.hasRunningAnimations, isTrue);
    await t.pump(const Duration(milliseconds: 600));
    expect(t.hasRunningAnimations, isFalse);
    expect(SsMotion.long.inMilliseconds, lessThanOrEqualTo(600));
  });

  testWidgets('menos movimento: estado final direto', (t) async {
    Widget w(double v, SsSoilBand b) => _app(SsSoilMoisture(value: v, band: b), reduce: true);
    await t.pumpWidget(w(.42, SsSoilBand.ok));
    await t.pump();
    await t.pumpWidget(w(.1, SsSoilBand.dry));
    await t.pump();
    await t.pump();
    expect(t.hasRunningAnimations, isFalse);
  });

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets('cabe no menor card (96 px), texto 1,6× e acessibilidade', (t) async {
      await t.pumpWidget(
        _app(
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
            child: SizedBox(
              width: 110,
              child: SsSoilMoisture(value: .27, band: SsSoilBand.warn, label: 'Jabuticabeira do quintal', size: 96),
            ),
          ),
          theme: theme,
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await ssA11yAudit(t);
    });
  }

  test('versão 1.116.0; seção no README, linha em Versões, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.141.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.141.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.81.0: umidade do solo com planta'));
    expect(readme, contains('- `v1.81.0` ('));
    expect(File('../paridade.yml').readAsStringSync(), contains('SsSoilMoisture: "helper:ss_soil_moisture"'));
    final cat = File('test/catalogo_v1810.dart').readAsStringSync();
    for (final e in ["'ss-soil-moisture'", "'ok'", "'atencao'", "'seco'", "'sem-leitura'", "'dado-velho'"]) {
      expect(cat, contains(e));
    }
  });

  testWidgets('peça estreita (< 88 px): faixa menor, nada abaixo de 12 e sem estouro', (tester) async {
    await tester.pumpWidget(
      _app(
        const SizedBox(
          width: 60,
          child: SsSoilMoisture(value: .22, band: SsSoilBand.warn, label: 'Vaso da varanda', size: 72),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.widget<Text>(find.text('Atenção')).style!.fontSize, AppType.caption);
    expect(tester.widget<Text>(find.text('Vaso da varanda')).style!.fontSize, AppType.caption);
    await tester.pumpWidget(_app(const SsSoilMoisture(value: .22, band: SsSoilBand.warn, label: 'Horta')));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.text('Atenção')).style!.fontSize, AppType.detail);
  });
}
