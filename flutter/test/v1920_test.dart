// v1.92.0 (minhasuite/issues#341): o carregando que vira check. SsSuccessCheck(loading:, progress:) gira um arco no
// lugar do círculo e, quando o loading vira false, o próprio arco fecha de onde parou e o ✓ se desenha (sem troca de
// widget); vibração e onDone uma vez, só na conclusão; Reduzir movimento sem animar. O SsMorphButton passa do anel ao
// ✓ com um SsSuccessCheck só, um haptic só, e volta à pílula depois do desenho.
import 'dart:async';
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {bool reduzir = false}) => MaterialApp(
  theme: AppTheme.light,
  locale: const Locale('pt', 'BR'),
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduzir),
    child: child!,
  ),
  home: Scaffold(
    body: Center(
      child: SizedBox(width: 280, child: Center(child: child)),
    ),
  ),
);

/// Os toques do SsHaptics.success (dois lightImpact por sucesso no Android).
List<String> _vibra(WidgetTester t) {
  final v = <String>[];
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') v.add('${call.arguments}');
    return null;
  });
  return v;
}

int _sucessos(List<String> v) => v.where((e) => e.contains('lightImpact')).length ~/ 2;

String _pintor(WidgetTester t) => t
    .widgetList<CustomPaint>(find.descendant(of: find.byType(SsSuccessCheck), matching: find.byType(CustomPaint)))
    .map((c) => c.painter.runtimeType.toString())
    .firstWhere((s) => s != 'Null');

/// Desmonta e anda o relógio: nada de ticker nem timer pendente.
Future<void> _desmonta(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 3));
  expect(t.takeException(), isNull);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('SsSuccessCheck(loading:)', () {
    testWidgets('sem loading: desenha como antes (o pintor de sempre, onDone 1 vez)', (t) async {
      var fim = 0;
      await t.pumpWidget(_app(SsSuccessCheck(haptic: false, onDone: () => fim++)));
      expect(_pintor(t), '_CheckPainter');
      await t.pumpAndSettle();
      expect(fim, 1);
      await _desmonta(t);
    });

    testWidgets('carregando: gira, sem vibrar, sem onDone, lido como Carregando; concluir fecha e desenha uma vez', (
      t,
    ) async {
      final h = t.ensureSemantics();
      final v = _vibra(t);
      final sons = <SsSound>[];
      SsSounds.player = sons.add;
      SsSounds.enabled = true;
      var fim = 0;
      Widget check(bool loading) => SsSuccessCheck(loading: loading, sound: true, onDone: () => fim++);
      await t.pumpWidget(_app(check(true)));
      await t.pump(const Duration(seconds: 2));
      expect(t.binding.hasScheduledFrame, isTrue, reason: 'o arco gira');
      expect(_pintor(t), '_PassagemPainter');
      expect(find.bySemanticsLabel('Carregando'), findsOneWidget);
      expect(v, isEmpty);
      expect(sons, isEmpty);
      expect(fim, 0);
      final estado = t.state(find.byType(SsSuccessCheck));

      await t.pumpWidget(_app(check(false)));
      await t.pump(SsMotion.short);
      // Mesmo widget e mesmo estado: sem AnimatedSwitcher nem fade no meio.
      expect(t.state(find.byType(SsSuccessCheck)), same(estado));
      expect(find.descendant(of: find.byType(SsSuccessCheck), matching: find.byType(AnimatedSwitcher)), findsNothing);
      expect(find.descendant(of: find.byType(SsSuccessCheck), matching: find.byType(FadeTransition)), findsNothing);
      expect(fim, 0, reason: 'onDone só no fim do desenho');
      await t.pumpAndSettle();
      expect(fim, 1);
      expect(_sucessos(v), 1);
      expect(sons, [SsSound.success]);
      expect(find.bySemanticsLabel('Concluído'), findsOneWidget);

      // Um rebuild depois não repete nada.
      await t.pumpWidget(_app(check(false)));
      await t.pumpAndSettle();
      expect(fim, 1);
      expect(_sucessos(v), 1);

      // De volta ao carregando: recomeça sem chamar onDone; concluir de novo chama mais uma vez.
      await t.pumpWidget(_app(check(true)));
      await t.pump(const Duration(milliseconds: 500));
      expect(find.bySemanticsLabel('Carregando'), findsOneWidget);
      expect(fim, 1);
      await t.pumpWidget(_app(check(false)));
      await t.pumpAndSettle();
      expect(fim, 2);
      SsSounds.player = null;
      h.dispose();
      await _desmonta(t);
    });

    testWidgets('filled e progress: o disco depois do arco; o arco segue o valor', (t) async {
      var fim = 0;
      await t.pumpWidget(_app(SsSuccessCheck(loading: true, filled: true, progress: .4, haptic: false)));
      await t.pump();
      expect(t.binding.hasScheduledFrame, isFalse, reason: 'determinado não gira');
      await t.pumpWidget(_app(SsSuccessCheck(loading: true, filled: true, progress: .8, haptic: false)));
      await t.pump();
      await t.pumpWidget(
        _app(SsSuccessCheck(loading: false, filled: true, progress: .8, haptic: false, onDone: () => fim++)),
      );
      await t.pumpAndSettle();
      expect(fim, 1);
      await _desmonta(t);
    });

    testWidgets('progress que chega ou sai no meio do carregando: o giro para ou volta', (t) async {
      await t.pumpWidget(_app(const SsSuccessCheck(loading: true, haptic: false)));
      await t.pump(const Duration(milliseconds: 300));
      expect(t.binding.hasScheduledFrame, isTrue, reason: 'indeterminado gira');
      await t.pumpWidget(_app(const SsSuccessCheck(loading: true, progress: .5, haptic: false)));
      await t.pump(const Duration(milliseconds: 300));
      expect(t.binding.hasScheduledFrame, isFalse, reason: 'determinado não gira à toa');
      await t.pumpWidget(_app(const SsSuccessCheck(loading: true, haptic: false)));
      await t.pump(const Duration(milliseconds: 300));
      expect(t.binding.hasScheduledFrame, isTrue, reason: 'sem progress volta a girar');
      await _desmonta(t);
    });

    testWidgets('play: false segura a conclusão até ligar', (t) async {
      var fim = 0;
      await t.pumpWidget(_app(SsSuccessCheck(loading: true, haptic: false, onDone: () => fim++)));
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpWidget(_app(SsSuccessCheck(loading: false, play: false, haptic: false, onDone: () => fim++)));
      await t.pump(const Duration(seconds: 2));
      expect(fim, 0);
      await t.pumpWidget(_app(SsSuccessCheck(loading: false, haptic: false, onDone: () => fim++)));
      await t.pumpAndSettle();
      expect(fim, 1);
      await _desmonta(t);
    });

    testWidgets('reduzir movimento: carregando parado e o check pronto, ainda vibra e chama onDone', (t) async {
      final v = _vibra(t);
      var fim = 0;
      await t.pumpWidget(_app(SsSuccessCheck(loading: true, onDone: () => fim++), reduzir: true));
      await t.pump();
      expect(t.binding.hasScheduledFrame, isFalse, reason: 'nada gira');
      await t.pumpWidget(_app(SsSuccessCheck(loading: false, onDone: () => fim++), reduzir: true));
      expect(fim, 1, reason: 'aparece pronto, na hora');
      await t.pump();
      expect(t.binding.hasScheduledFrame, isFalse, reason: 'nada se desenha');
      await t.pump(const Duration(milliseconds: 200));
      expect(_sucessos(v), 1);
      await _desmonta(t);
    });
  });

  group('SsMorphButton', () {
    testWidgets('sucesso: um SsSuccessCheck só do anel ao ✓, um haptic só, volta depois do desenho', (t) async {
      final v = _vibra(t);
      final pronto = Completer<void>();
      await t.pumpWidget(_app(SsMorphButton(label: 'Enviar', onPressed: () => pronto.future)));
      await t.tap(find.text('Enviar'));
      await t.pump();
      await t.pump(SsMotion.long);
      expect(find.byType(SsSuccessCheck), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(t.widget<SsSuccessCheck>(find.byType(SsSuccessCheck)).loading, isTrue);
      final estado = t.state(find.byType(SsSuccessCheck));

      pronto.complete();
      await t.pump();
      await t.pump(SsMotion.short);
      expect(find.byType(SsSuccessCheck), findsOneWidget);
      expect(t.state(find.byType(SsSuccessCheck)), same(estado), reason: 'o mesmo anel fecha e vira ✓');
      expect(t.widget<SsSuccessCheck>(find.byType(SsSuccessCheck)).loading, isFalse);
      await t.pump(const Duration(milliseconds: 1200));
      expect(find.text('Enviar'), findsNothing, reason: 'antes de 1,6 s ainda é o ✓');
      await t.pump(const Duration(milliseconds: 500));
      await t.pumpAndSettle();
      expect(find.text('Enviar'), findsOneWidget);
      expect(_sucessos(v), 1);
      await _desmonta(t);
    });

    testWidgets('com progress: o arco segue o valor e fecha dele', (t) async {
      final p = ValueNotifier<double>(0);
      final pronto = Completer<void>();
      await t.pumpWidget(_app(SsMorphButton(label: 'Enviar', progress: p, onPressed: () => pronto.future)));
      await t.tap(find.text('Enviar'));
      await t.pump();
      await t.pump(SsMotion.long);
      p.value = .6;
      await t.pump();
      expect(t.widget<SsSuccessCheck>(find.byType(SsSuccessCheck)).progress, .6);
      pronto.complete();
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
      expect(find.text('Enviar'), findsOneWidget);
      await _desmonta(t);
    });

    testWidgets('erro continua no ✗', (t) async {
      await t.pumpWidget(_app(SsMorphButton(label: 'Enviar', onPressed: () async => throw Exception('x'))));
      await t.tap(find.text('Enviar'));
      await t.pump();
      await t.pump(SsMotion.long);
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);
      expect(find.byType(SsSuccessCheck), findsNothing);
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
      expect(find.text('Enviar'), findsOneWidget);
      await _desmonta(t);
    });
  });

  test('versão 1.108.0; seção no README, linha em Versões, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.108.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.108.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.92.0: carregando que vira check'));
    expect(readme, contains('- `v1.92.0` ('));
    expect(readme, contains('ref: v1.108.0'));
    expect(File('../paridade.yml').readAsStringSync(), contains('v1.92.0: sem par novo'));
    final cat = File('test/catalogo_v1140.dart').readAsStringSync();
    for (final e in ["'carregando'", "'fechando'", "'concluido'", 'filled: true']) {
      expect(cat, contains(e));
    }
  });
}
