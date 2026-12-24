// v1.97.0 (minhasuite/issues#349): a variante barra do SsMorphButton. Ao tocar, a pílula encolhe na altura até uma
// barra fina (5 px) na largura toda, dentro de uma caixa que guarda a altura do botão; enche da esquerda com
// progress (ou a faixa corre sem ele); no sucesso volta a ser botão verde "Pronto" com o ✓ desenhado e, no erro,
// vermelho com ✗ e "Não deu certo"; volta ao rótulo em 1,6 s. Texto AA no claro, escuro e OLED; Reduzir movimento
// sem animar; leitor de tela com carregando/concluído/falhou; segundo toque ignorado. Sem variant, o anel de sempre.
import 'dart:async';
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:componentes_ui/testing.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {bool reduzir = false, ThemeData? tema, Locale locale = const Locale('pt', 'BR')}) =>
    MaterialApp(
      theme: tema ?? AppTheme.light,
      locale: locale,
      supportedLocales: SsStrings.supportedLocales,
      localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduzir),
        child: child!,
      ),
      home: Scaffold(
        body: Center(child: SizedBox(width: 320, child: child)),
      ),
    );

SsMorphButton _barra({
  required Future<void> Function() onPressed,
  ValueListenable<double>? progress,
  String? doneLabel,
  String? failedLabel,
}) => SsMorphButton(
  label: 'Importar',
  icon: Icons.upload_rounded,
  variant: SsMorphVariant.bar,
  progress: progress,
  doneLabel: doneLabel,
  failedLabel: failedLabel,
  onPressed: onPressed,
);

final _barraF = find.byKey(const ValueKey('ss-morph-bar'));
final _caixaF = find.byKey(const ValueKey('ss-morph-bar-box'));
final _fillF = find.byKey(const ValueKey('ss-morph-fill'));

Color _fundo(WidgetTester t) =>
    ((t.widget<AnimatedContainer>(_barraF).decoration as BoxDecoration?)?.color) ?? AppColors.transparent;

List<String> _vibra(WidgetTester t) {
  final v = <String>[];
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') v.add('${call.arguments}');
    return null;
  });
  return v;
}

Future<void> _desmonta(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 3));
  expect(t.takeException(), isNull);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('versão 1.113.0; seção no README, linha em Versões, paridade e strings', () {
    expect(ssComponentesUiVersion, '1.113.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.113.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.97.0: botão que vira barra'));
    expect(readme, contains('- `v1.97.0` ('));
    expect(readme, contains('ref: v1.113.0'));
    expect(readme.indexOf('## v1.97.0'), lessThan(readme.indexOf('## v1.96.0')));
    expect(readme, contains('SsMorphVariant.bar'));
    expect(readme, contains('variant: :bar'));
    expect(File('../paridade.yml').readAsStringSync(), contains('Ss::MorphButtonComponent'));
    for (final s in [SsStrings.pt, SsStrings.en, SsStrings.es]) {
      expect(s.debugSamples['failedShort'], isNotEmpty);
      expect(s.done, isNotEmpty);
    }
    expect(SsStrings.pt.failedShort, 'Não deu certo');
    expect(SsStrings.en.failedShort, "Didn't work");
    expect(SsStrings.es.failedShort, 'No funcionó');
    expect(SsStrings.pt.done, 'Pronto');
  });

  testWidgets('sem variant: o anel de sempre (sem a barra)', (t) async {
    await t.pumpWidget(_app(SsMorphButton(label: 'Enviar', onPressed: () async {})));
    expect(const SsMorphButton(label: 'x', onPressed: null).variant, SsMorphVariant.ring);
    expect(_barraF, findsNothing);
    await t.tap(find.text('Enviar'));
    await t.pump();
    await t.pump(SsMotion.long);
    expect(find.byType(SsSuccessCheck), findsOneWidget);
    expect(find.text('Pronto'), findsNothing);
    await _desmonta(t);
  });

  testWidgets('idle → barra fina na caixa do botão → Pronto ✓ → idle em 1,6 s', (t) async {
    final v = _vibra(t);
    final pronto = Completer<void>();
    var chamadas = 0;
    await t.pumpWidget(
      _app(
        _barra(
          onPressed: () {
            chamadas++;
            return pronto.future;
          },
        ),
      ),
    );
    final d = SsDensity.of(t.element(_barraF));
    expect(t.getSize(_barraF).height, d.controlHeight);
    expect(t.getSize(_caixaF).height, d.controlHeight);
    final largura = t.getSize(_barraF).width;
    expect(largura, 320);

    await t.tap(find.text('Importar'));
    await t.pump();
    await t.pump(SsMotion.long);
    final barra = t.getSize(_barraF);
    expect(barra.height, inInclusiveRange(4, 6), reason: 'a barra fina');
    expect(barra.width, largura, reason: 'na largura toda');
    expect(t.getSize(_caixaF).height, d.controlHeight, reason: 'a caixa guarda a altura do botão (o layout não pula)');
    expect(find.text('Importar'), findsNothing, reason: 'o texto some');
    expect(find.byIcon(Icons.upload_rounded), findsNothing, reason: 'o ícone some');
    expect(_fundo(t), SsColors.of(t.element(_barraF)).accentSoft, reason: 'trilho accentSoft');
    expect(_fillF, findsOneWidget);

    // Segundo toque durante o carregando: ignorado.
    await t.tapAt(t.getCenter(_caixaF));
    await t.pump();
    expect(chamadas, 1);

    pronto.complete();
    await t.pump();
    await t.pump(SsMotion.long);
    expect(t.getSize(_barraF).height, d.controlHeight, reason: 'cresce de volta à altura do botão');
    expect(find.text('Pronto'), findsOneWidget);
    expect(find.byType(SsSuccessCheck), findsOneWidget);
    expect(_fundo(t), isNot(SsColors.of(t.element(_barraF)).accent));
    expect(v.where((e) => e.contains('lightImpact')), isNotEmpty, reason: 'a vibração de sucesso');

    await t.tap(find.text('Pronto'), warnIfMissed: false);
    await t.pump();
    expect(chamadas, 1, reason: 'toque no Pronto também é ignorado');

    await t.pump(const Duration(milliseconds: 900));
    expect(find.text('Importar'), findsNothing, reason: 'antes de 1,6 s ainda é o Pronto');
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle();
    expect(find.text('Importar'), findsOneWidget);
    expect(t.getSize(_barraF).height, d.controlHeight);
    await _desmonta(t);
  });

  testWidgets('erro: botão vermelho com ✗ e texto curto; volta ao rótulo', (t) async {
    final v = _vibra(t);
    await t.pumpWidget(_app(_barra(onPressed: () async => throw Exception('x'))));
    await t.tap(find.text('Importar'));
    await t.pump();
    await t.pump(SsMotion.long);
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    expect(find.text('Não deu certo'), findsOneWidget);
    expect(find.byType(SsSuccessCheck), findsNothing);
    expect(v, isNotEmpty, reason: 'a vibração de erro');
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();
    expect(find.text('Importar'), findsOneWidget);
    await _desmonta(t);
  });

  testWidgets('doneLabel e failedLabel trocam o texto; en e es traduzem o padrão', (t) async {
    await t.pumpWidget(_app(_barra(doneLabel: 'Importado', onPressed: () async {})));
    await t.tap(find.text('Importar'));
    await t.pump();
    await t.pump(SsMotion.long);
    expect(find.text('Importado'), findsOneWidget);
    expect(find.text('Pronto'), findsNothing);
    await _desmonta(t);

    await t.pumpWidget(_app(_barra(failedLabel: 'Arquivo inválido', onPressed: () async => throw Exception('x'))));
    await t.tap(find.text('Importar'));
    await t.pump();
    await t.pump(SsMotion.long);
    expect(find.text('Arquivo inválido'), findsOneWidget);
    await _desmonta(t);

    await t.pumpWidget(_app(_barra(onPressed: () async {}), locale: const Locale('en')));
    await t.tap(find.text('Importar'));
    await t.pump();
    await t.pump(SsMotion.long);
    expect(find.text('Done'), findsOneWidget);
    await _desmonta(t);

    await t.pumpWidget(_app(_barra(onPressed: () async => throw Exception('x')), locale: const Locale('es')));
    await t.tap(find.text('Importar'));
    await t.pump();
    await t.pump(SsMotion.long);
    expect(find.text('No funcionó'), findsOneWidget);
    await _desmonta(t);
  });

  testWidgets('com progress: o preenchimento segue o valor, da esquerda', (t) async {
    final p = ValueNotifier<double>(0);
    final pronto = Completer<void>();
    await t.pumpWidget(_app(_barra(progress: p, onPressed: () => pronto.future)));
    await t.tap(find.text('Importar'));
    await t.pump();
    await t.pump(SsMotion.long);
    expect(t.getSize(_fillF).width, closeTo(0, .5));
    p.value = .6;
    await t.pump();
    await t.pump(SsMotion.medium);
    final barra = t.getRect(_barraF), fill = t.getRect(_fillF);
    expect(fill.width, closeTo(barra.width * .6, 1));
    expect(fill.left, closeTo(barra.left, 1), reason: 'enche da esquerda');
    p.value = 1;
    await t.pump();
    await t.pump(SsMotion.medium);
    expect(t.getSize(_fillF).width, closeTo(barra.width, 1));
    pronto.complete();
    await t.pump();
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();
    expect(find.text('Importar'), findsOneWidget);
    await _desmonta(t);
  });

  testWidgets('sem progress: a faixa corre e para fora do carregando', (t) async {
    final pronto = Completer<void>();
    await t.pumpWidget(_app(_barra(onPressed: () => pronto.future)));
    await t.tap(find.text('Importar'));
    await t.pump();
    await t.pump(SsMotion.long);
    final a = t.getRect(_fillF).left;
    await t.pump(SsMotion.medium);
    final b = t.getRect(_fillF).left;
    expect(a, isNot(b), reason: 'a faixa anda');
    pronto.complete();
    await t.pump();
    await t.pump(SsMotion.long);
    expect(_fillF, findsNothing);
    // Depois do ✓ desenhado (antes de 1,6 s), nada mais anda: a faixa parou com o carregando.
    await t.pump(SsMotion.long);
    expect(find.text('Pronto'), findsOneWidget);
    expect(t.binding.hasScheduledFrame, isFalse, reason: 'nenhuma animação contínua sobra no Pronto');
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();
    await _desmonta(t);
  });

  testWidgets('Reduzir movimento: troca sem animar; a faixa vira meia barra parada', (t) async {
    final pronto = Completer<void>();
    await t.pumpWidget(_app(_barra(onPressed: () => pronto.future), reduzir: true));
    await t.tap(find.text('Importar'));
    await t.pump();
    expect(t.getSize(_barraF).height, inInclusiveRange(4, 6), reason: 'já no 1º quadro');
    final barra = t.getRect(_barraF);
    expect(t.getSize(_fillF).width, closeTo(barra.width / 2, 1));
    expect(t.binding.hasScheduledFrame, isFalse, reason: 'nada correndo');
    pronto.complete();
    await t.pump();
    await t.pump();
    final d = SsDensity.of(t.element(_barraF));
    expect(t.getSize(_barraF).height, d.controlHeight);
    expect(find.text('Pronto'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    await t.pump();
    expect(find.text('Importar'), findsOneWidget);
    await _desmonta(t);
  });

  testWidgets('leitor de tela: carregando, concluído e falhou; nó sem toque enquanto roda', (t) async {
    final h = t.ensureSemantics();
    final pronto = Completer<void>();
    await t.pumpWidget(_app(_barra(onPressed: () => pronto.future)));
    expect(find.bySemanticsLabel('Importar'), findsOneWidget);
    await t.tap(find.text('Importar'));
    await t.pump();
    await t.pump(SsMotion.long);
    final carregando = find.bySemanticsLabel('Importar: carregando');
    expect(carregando, findsOneWidget);
    final no = t.getSemantics(carregando);
    expect(no.getSemanticsData().flagsCollection.isLiveRegion, isTrue);
    expect(no.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
    pronto.complete();
    await t.pump();
    await t.pump(SsMotion.long);
    expect(find.bySemanticsLabel('Importar: concluído'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();
    await _desmonta(t);

    await t.pumpWidget(_app(_barra(onPressed: () async => throw Exception('x'))));
    await t.tap(find.text('Importar'));
    await t.pump();
    await t.pump(SsMotion.long);
    expect(find.bySemanticsLabel('Importar: falhou'), findsOneWidget);
    await _desmonta(t);
    h.dispose();
  });

  for (final (nome, tema) in [
    ('claro', AppTheme.light),
    ('escuro', AppTheme.dark),
    ('OLED', AppTheme.build(Brightness.dark, oled: true)),
  ]) {
    testWidgets('contraste AA do texto no ocioso, no verde e no vermelho ($nome)', (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(_barra(onPressed: () async {}), tema: tema));
      await t.pumpAndSettle();
      expect(ssContrast(AppColors.onDark, _fundo(t)), greaterThanOrEqualTo(4.5), reason: 'a pílula no ocioso');
      await expectLater(t, meetsGuideline(textContrastGuideline));
      await t.tap(find.text('Importar'));
      await t.pump();
      await t.pumpAndSettle();
      expect(find.text('Pronto'), findsOneWidget);
      expect(ssContrast(AppColors.onDark, _fundo(t)), greaterThanOrEqualTo(4.5));
      await expectLater(t, meetsGuideline(textContrastGuideline));
      await _desmonta(t);

      await t.pumpWidget(_app(_barra(onPressed: () async => throw Exception('x')), tema: tema));
      await t.tap(find.text('Importar'));
      await t.pump();
      await t.pumpAndSettle();
      expect(find.text('Não deu certo'), findsOneWidget);
      expect(ssContrast(AppColors.onDark, _fundo(t)), greaterThanOrEqualTo(4.5));
      await expectLater(t, meetsGuideline(textContrastGuideline));
      await _desmonta(t);
      h.dispose();
    });
  }

  testWidgets('a variante anel não muda de cor (sucesso puro da suíte)', (t) async {
    await t.pumpWidget(_app(SsMorphButton(label: 'Enviar', onPressed: () async {})));
    await t.tap(find.text('Enviar'));
    await t.pump();
    await t.pumpAndSettle();
    final ac = t.widget<AnimatedContainer>(
      find.ancestor(of: find.byType(SsSuccessCheck), matching: find.byType(AnimatedContainer)).first,
    );
    expect((ac.decoration as BoxDecoration).color, AppColors.success);
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();
    await _desmonta(t);
  });

  testWidgets('a11y: alvo de 48 e rótulo no ocioso', (t) async {
    await t.pumpWidget(_app(_barra(onPressed: () async {})));
    await ssA11yAudit(t);
  });
}
