// v1.108.0 (meu-financeiro#212): o SsMorphButton comandado de fora pelo SsMorphController (par do el.ssMorph do web).
// Com controller, o toque só chama o onPressed (o fim dele não dá ✓ nem ✗, e a exceção segue); start/progress mostram
// o anel ou a barra; succeed/fail dão o ✓ ou o ✗ com uma vibração por chamada; cancel volta ao rótulo na hora, sem
// resultado e sem vibrar. O estado mora no controller: o botão remontado nasce no estado atual, e o fim sem botão
// montado não quebra. Trocar o controller não vaza listener. Nas duas variantes, anel e barra.
import 'dart:async';
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child) => MaterialApp(
  theme: AppTheme.light,
  locale: const Locale('pt', 'BR'),
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  home: Scaffold(
    body: Center(child: SizedBox(width: 320, child: child)),
  ),
);

/// Expõe o hasListeners (protegido) para conferir que o botão largou a escuta.
class _Ctrl extends SsMorphController {
  bool get ouvindo => hasListeners;
}

SsMorphButton _botao(
  SsMorphVariant variant,
  SsMorphController? c, {
  Future<void> Function()? onPressed,
  ValueNotifier<double>? progress,
}) => SsMorphButton(
  label: 'Enviar',
  icon: Icons.upload_rounded,
  variant: variant,
  controller: c,
  progress: progress,
  onPressed: onPressed ?? () async {},
);

final _barraF = find.byKey(const ValueKey('ss-morph-bar'));
final _fillF = find.byKey(const ValueKey('ss-morph-fill'));
final _erroF = find.byIcon(Icons.close_rounded);

List<String> _vibra(WidgetTester t) {
  final v = <String>[];
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') v.add('${call.arguments}');
    return null;
  });
  return v;
}

/// Rodando: na barra, o preenchimento; no anel, o SsSuccessCheck carregando.
bool _rodando(WidgetTester t, SsMorphVariant variant) {
  if (variant == SsMorphVariant.bar) return _fillF.evaluate().isNotEmpty && find.text('Enviar').evaluate().isEmpty;
  final c = find.byType(SsSuccessCheck);
  return c.evaluate().isNotEmpty && t.widget<SsSuccessCheck>(c).loading;
}

/// O progresso que o botão mostra (o do fill na barra, o do SsSuccessCheck no anel).
double? _progresso(WidgetTester t, SsMorphVariant variant) {
  if (variant == SsMorphVariant.ring) return t.widget<SsSuccessCheck>(find.byType(SsSuccessCheck)).progress;
  final f = find.ancestor(of: _fillF, matching: find.byType(AnimatedFractionallySizedBox));
  if (f.evaluate().isEmpty) return null;
  return t.widget<AnimatedFractionallySizedBox>(f).widthFactor;
}

Future<void> _desmonta(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 3));
  expect(t.takeException(), isNull);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('versão 1.109.0; seção no README, linha em Versões, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.109.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.109.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.108.0: o SsMorphButton comandado de fora'));
    expect(readme, contains('- `v1.108.0` ('));
    expect(readme, contains('ref: v1.109.0'));
    expect(readme.indexOf('## v1.108.0'), lessThan(readme.indexOf('## v1.106.0')));
    expect(readme, contains('SsMorphController'));
    expect(readme, contains('el.ssMorph.cancel()'));
    expect(File('../paridade.yml').readAsStringSync(), contains('v1.108.0: sem par novo'));
    expect(File('test/catalogo_v09_b.dart').readAsStringSync(), contains("'ss-morph-button-comandado'"));
    final js = File('../rails/app/javascript/componentes_ui/controllers/ss_morph_controller.js').readAsStringSync();
    expect(js, contains('this.element.ssMorph.cancel = () => this.cancel()'));
  });

  group('SsMorphController', () {
    test('start, progress, succeed, fail e cancel; progress fora do running não faz nada', () {
      TestWidgetsFlutterBinding.ensureInitialized();
      final c = SsMorphController();
      var avisos = 0;
      c.addListener(() => avisos++);
      expect(c.state, SsMorphState.idle);
      expect(c.value, isNull);

      c.progress(.5);
      c.cancel();
      expect(
        (c.state, c.value, avisos),
        (SsMorphState.idle, null, 0),
        reason: 'em idle, progress e cancel não fazem nada',
      );

      c.start();
      expect((c.state, c.isRunning, c.value), (SsMorphState.running, true, null));
      c.progress(.4);
      expect(c.value, .4);
      c.progress(3);
      expect(c.value, 1.0, reason: 'preso entre 0 e 1');
      c.progress(-1);
      expect(c.value, 0.0);
      c.cancel();
      expect((c.state, c.value), (SsMorphState.idle, null));

      c.start();
      c.succeed();
      expect(c.state, SsMorphState.ok);
      c.progress(.9);
      expect(c.value, isNull, reason: 'fora do running, progress não faz nada');
      c.cancel();
      expect(c.state, SsMorphState.idle, reason: 'em ok, cancel antecipa a volta');

      c.start();
      c.fail();
      expect(c.state, SsMorphState.error);
      c.start();
      expect(c.state, SsMorphState.running, reason: 'start em error recomeça');
      c.dispose();
    });

    testWidgets('a volta em 1,6 s e o dispose cancela o timer', (t) async {
      final c = SsMorphController()..start();
      c.succeed();
      await t.pump(const Duration(milliseconds: 1500));
      expect(c.state, SsMorphState.ok);
      await t.pump(const Duration(milliseconds: 200));
      await t.pump();
      expect(c.state, SsMorphState.idle);

      final d = SsMorphController()..start();
      d.fail();
      d.dispose();
      await t.pump(const Duration(seconds: 2));
      expect(t.takeException(), isNull, reason: 'o timer da volta não dispara depois do dispose');
    });
  });

  for (final variant in SsMorphVariant.values) {
    final n = variant.name;

    testWidgets('$n: com controller o toque só chama o onPressed', (t) async {
      final c = SsMorphController();
      addTearDown(c.dispose);
      var chamadas = 0;
      await t.pumpWidget(_app(_botao(variant, c, onPressed: () async => chamadas++)));
      await t.tap(find.text('Enviar'));
      await t.pump();
      await t.pump(SsMotion.long);
      expect(chamadas, 1);
      expect(c.state, SsMorphState.idle);
      expect(find.text('Enviar'), findsOneWidget, reason: 'o botão não vira carregando sozinho');
      expect(find.byType(SsSuccessCheck), findsNothing, reason: 'o fim do onPressed não dá ✓');
      expect(_erroF, findsNothing);
      await t.pump(const Duration(seconds: 2));
      expect(find.text('Enviar'), findsOneWidget);

      // Em running, ok e error o toque não faz nada.
      c.start();
      await t.pump();
      await t.tapAt(t.getCenter(find.byType(SsMorphButton)));
      await t.pump();
      expect(chamadas, 1);
      c.succeed();
      await t.pump();
      await t.tapAt(t.getCenter(find.byType(SsMorphButton)));
      await t.pump();
      expect(chamadas, 1);
      await _desmonta(t);
    });

    testWidgets('$n: a exceção do onPressed segue e não dá ✗', (t) async {
      final c = SsMorphController();
      addTearDown(c.dispose);
      final erros = <Object>[];
      await t.pumpWidget(_app(_botao(variant, c, onPressed: () async => throw StateError('falhou'))));
      await runZonedGuarded(() => t.tap(find.text('Enviar')), (e, _) => erros.add(e));
      await t.pump();
      await t.pump(SsMotion.long);
      expect(erros, [isA<StateError>()], reason: 'o botão não engole a exceção');
      expect(c.state, SsMorphState.idle);
      expect(_erroF, findsNothing);
      expect(find.text('Enviar'), findsOneWidget);
      await _desmonta(t);
    });

    testWidgets('$n: start mostra o carregando, progress enche, succeed dá ✓ e fail dá ✗ (uma vibração cada)', (
      t,
    ) async {
      final h = t.ensureSemantics();
      final v = _vibra(t);
      final c = SsMorphController();
      addTearDown(c.dispose);
      final ignorado = ValueNotifier(.9);
      await t.pumpWidget(_app(_botao(variant, c, progress: ignorado)));
      expect(find.bySemanticsLabel('Enviar'), findsOneWidget);

      c.start();
      await t.pump();
      await t.pump(SsMotion.long);
      expect(_rodando(t, variant), isTrue);
      expect(
        _progresso(t, variant),
        isNull,
        reason: 'sem progress() do controller, indeterminado (o progress: fica ignorado)',
      );
      expect(find.bySemanticsLabel('Enviar: carregando'), findsOneWidget);
      c.progress(.3);
      await t.pump();
      expect(_progresso(t, variant), .3);
      expect(v, isEmpty);

      c.succeed();
      await t.pump();
      await t.pump(SsMotion.long);
      expect(find.byType(SsSuccessCheck), findsOneWidget);
      expect(t.widget<SsSuccessCheck>(find.byType(SsSuccessCheck)).loading, isFalse);
      if (variant == SsMorphVariant.bar) expect(find.text('Pronto'), findsOneWidget);
      expect(find.bySemanticsLabel('Enviar: concluído'), findsOneWidget);
      await t.pump(const Duration(milliseconds: 200));
      expect(v.where((e) => e.contains('lightImpact')).length, 2, reason: 'o sucesso (dois toques leves), uma vez');
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
      expect(c.state, SsMorphState.idle);
      expect(find.text('Enviar'), findsOneWidget);

      v.clear();
      c.start();
      await t.pump();
      c.fail();
      await t.pump();
      await t.pump(SsMotion.long);
      expect(_erroF, findsOneWidget);
      expect(find.byType(SsSuccessCheck), findsNothing);
      expect(find.bySemanticsLabel('Enviar: falhou'), findsOneWidget);
      expect(v.where((e) => e.contains('heavyImpact')).length, 1, reason: 'o erro, uma vez');
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
      expect(find.text('Enviar'), findsOneWidget);
      await _desmonta(t);
      h.dispose();
    });

    testWidgets('$n: start → cancel volta ao rótulo, sem ✓, sem ✗ e sem vibrar', (t) async {
      final v = _vibra(t);
      final c = SsMorphController();
      addTearDown(c.dispose);
      await t.pumpWidget(_app(_botao(variant, c)));
      c.start();
      c.progress(.5);
      await t.pump();
      await t.pump(SsMotion.long);
      expect(_rodando(t, variant), isTrue);

      c.cancel();
      await t.pump();
      await t.pumpAndSettle();
      expect(c.state, SsMorphState.idle);
      expect(find.text('Enviar'), findsOneWidget);
      expect(find.byType(SsSuccessCheck), findsNothing);
      expect(_erroF, findsNothing);
      expect(find.text('Pronto'), findsNothing);
      if (variant == SsMorphVariant.bar) expect(t.getSize(_barraF).height, greaterThan(20));
      await t.pump(const Duration(seconds: 2));
      expect(find.byType(SsSuccessCheck), findsNothing);
      expect(v, isEmpty, reason: 'cancel não vibra');

      // Em ok, cancel antecipa a volta (sem vibrar de novo).
      c.start();
      c.succeed();
      await t.pump();
      // Os dois toques leves do sucesso (o 2º sai 90 ms depois) são do succeed(), não do cancel().
      await t.pump(const Duration(milliseconds: 200));
      v.clear();
      c.cancel();
      await t.pump();
      await t.pumpAndSettle();
      expect(find.text('Enviar'), findsOneWidget);
      expect(find.byType(SsSuccessCheck), findsNothing);
      await t.pump(const Duration(milliseconds: 200));
      expect(v, isEmpty);
      await _desmonta(t);
    });

    testWidgets('$n: botão remontado com o mesmo controller nasce no estado atual', (t) async {
      final c = SsMorphController();
      addTearDown(c.dispose);
      await t.pumpWidget(_app(_botao(variant, c)));
      c
        ..start()
        ..progress(.3);
      await t.pump();
      // A vista troca: o botão sai e outro entra com o mesmo controller.
      await t.pumpWidget(_app(const Text('lendo')));
      await t.pumpWidget(_app(Column(children: [const Text('outra vista'), _botao(variant, c)])));
      expect(_rodando(t, variant), isTrue, reason: 'nasce na barra ou no anel');
      expect(_progresso(t, variant), .3, reason: 'com o progresso atual');
      expect(find.text('Enviar'), findsNothing);
      c.succeed();
      await t.pump();
      await t.pump(SsMotion.long);
      expect(find.byType(SsSuccessCheck), findsOneWidget);
      // No anel, a volta espera o ✓ deste botão se desenhar, e acontece.
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
      expect(c.state, SsMorphState.idle);
      expect(find.text('Enviar'), findsOneWidget);
      await _desmonta(t);
    });

    testWidgets('$n: succeed repetido no ok não prende a volta', (t) async {
      final c = SsMorphController();
      addTearDown(c.dispose);
      await t.pumpWidget(_app(_botao(variant, c)));
      c.start();
      await t.pump();
      c.succeed();
      await t.pump();
      // O ✓ termina de se desenhar e só então vem o segundo succeed (no anel, o onDone não avisa de novo).
      await t.pump(const Duration(milliseconds: 1000));
      c.succeed();
      await t.pump();
      await t.pump(const Duration(milliseconds: 1700));
      await t.pumpAndSettle();
      expect(c.state, SsMorphState.idle);
      expect(find.text('Enviar'), findsOneWidget);

      // Dois seguidos, com o ✓ ainda desenhando, também voltam.
      c
        ..start()
        ..succeed()
        ..succeed();
      await t.pump();
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
      expect(c.state, SsMorphState.idle);
      await _desmonta(t);
    });

    testWidgets('$n: succeed sem botão montado não quebra; o botão montado depois nasce parado', (t) async {
      final c = SsMorphController();
      addTearDown(c.dispose);
      await t.pumpWidget(_app(_botao(variant, c)));
      c.start();
      await t.pump();
      await t.pumpWidget(_app(const Text('lendo')));
      c.succeed();
      await t.pump(const Duration(milliseconds: 1700));
      expect(t.takeException(), isNull);
      expect(c.state, SsMorphState.idle, reason: 'o timer do controller leva a idle mesmo sem botão');
      await t.pumpWidget(_app(_botao(variant, c)));
      expect(find.text('Enviar'), findsOneWidget);
      expect(find.byType(SsSuccessCheck), findsNothing);

      // fail sem botão também.
      await t.pumpWidget(_app(const Text('lendo')));
      c
        ..start()
        ..fail();
      await t.pump(const Duration(milliseconds: 1700));
      expect(c.state, SsMorphState.idle);
      await _desmonta(t);
    });

    testWidgets('$n: trocar ou tirar o controller larga a escuta antiga', (t) async {
      final a = _Ctrl();
      final b = _Ctrl();
      addTearDown(a.dispose);
      addTearDown(b.dispose);
      await t.pumpWidget(_app(_botao(variant, a)));
      expect(a.ouvindo, isTrue);
      await t.pumpWidget(_app(_botao(variant, b)));
      expect((a.ouvindo, b.ouvindo), (false, true));
      a.start();
      await t.pump();
      expect(find.text('Enviar'), findsOneWidget, reason: 'o controller antigo não manda mais');
      b.start();
      await t.pump();
      await t.pump(SsMotion.long);
      expect(_rodando(t, variant), isTrue);
      await t.pumpWidget(_app(_botao(variant, null)));
      expect(b.ouvindo, isFalse);
      expect(find.text('Enviar'), findsOneWidget, reason: 'sem controller, o botão de sempre');
      await t.pumpWidget(_app(_botao(variant, b)));
      await t.pumpWidget(const SizedBox());
      expect(b.ouvindo, isFalse, reason: 'o dispose do botão larga a escuta');
      b.cancel();
      a.cancel();
      await _desmonta(t);
    });
  }
}
