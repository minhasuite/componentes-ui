// v1.112.0 (minhasuite/issues#391): o SsMorphButton com confirm: opcional, chamado antes do carregando. true segue
// (carregando, onPressed, ✓ ou ✗); false ou null deixa o botão parado no rótulo, sem animar, sem vibrar e sem chamar o
// onPressed. Com a confirmação aberta, outro toque não faz nada. Nas duas variantes (anel e barra) e com controller.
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
  if (variant == SsMorphVariant.bar) return _fillF.evaluate().isNotEmpty && find.text('Atualizar').evaluate().isEmpty;
  final c = find.byType(SsSuccessCheck);
  return c.evaluate().isNotEmpty && t.widget<SsSuccessCheck>(c).loading;
}

Future<void> _desmonta(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 3));
  expect(t.takeException(), isNull);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('versão 1.112.1; seção no README, linha em Versões e paridade', () {
    expect(ssComponentesUiVersion, '1.112.1');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.112.1'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.112.0: confirmação antes do SsMorphButton'));
    expect(readme, contains('- `v1.112.0` ('));
    expect(readme, contains('ref: v1.112.1'));
    expect(readme.indexOf('## v1.112.0'), lessThan(readme.indexOf('## v1.111.0')));
    expect(File('../paridade.yml').readAsStringSync(), contains('v1.112.0: sem par novo'));
    expect(File('test/catalogo_v09_b.dart').readAsStringSync(), contains('v1.112.0 · confirm:'));
  });

  for (final variant in SsMorphVariant.values) {
    final n = variant.name;

    testWidgets('$n: sem confirm, o toque vira carregando como antes', (t) async {
      final fim = Completer<void>();
      await t.pumpWidget(_app(SsMorphButton(label: 'Atualizar', variant: variant, onPressed: () => fim.future)));
      expect(find.text('Atualizar'), findsOneWidget, reason: 'parado: o rótulo');
      await t.tap(find.text('Atualizar'));
      await t.pump();
      await t.pump(SsMotion.long);
      expect(_rodando(t, variant), isTrue);
      fim.complete();
      await _desmonta(t);
    });

    testWidgets('$n: confirmação recusada (false ou null) deixa o botão parado, sem vibrar', (t) async {
      final vibra = _vibra(t);
      for (final resposta in <bool?>[false, null]) {
        var perguntas = 0, chamadas = 0;
        await t.pumpWidget(
          _app(
            SsMorphButton(
              label: 'Atualizar',
              variant: variant,
              confirm: () async {
                perguntas++;
                return resposta;
              },
              onPressed: () async => chamadas++,
            ),
          ),
        );
        await t.tap(find.text('Atualizar'));
        await t.pump();
        await t.pump(SsMotion.long);
        expect((perguntas, chamadas), (1, 0), reason: 'recusou ($resposta): o onPressed não roda');
        expect(_rodando(t, variant), isFalse);
        expect(find.text('Atualizar'), findsOneWidget, reason: 'segue no rótulo');
        expect(_erroF, findsNothing, reason: 'sem ✗');
        expect(find.byType(SsSuccessCheck), findsNothing, reason: 'sem ✓');
        await _desmonta(t);
      }
      // Só o toque do SsPressable (lightImpact, um por toque); nada da vibração de sucesso ou de erro do fim.
      expect(vibra, [
        'HapticFeedbackType.lightImpact',
        'HapticFeedbackType.lightImpact',
      ], reason: 'recusar não vibra o fim');
    });

    testWidgets('$n: a confirmação vem antes do carregando; aceita, roda e termina em ✓', (t) async {
      final resposta = Completer<bool>();
      final fim = Completer<void>();
      var perguntas = 0, chamadas = 0;
      await t.pumpWidget(
        _app(
          SsMorphButton(
            label: 'Atualizar',
            variant: variant,
            doneLabel: 'Atualização iniciada',
            confirm: () {
              perguntas++;
              return resposta.future;
            },
            onPressed: () {
              chamadas++;
              return fim.future;
            },
          ),
        ),
      );
      await t.tap(find.text('Atualizar'));
      await t.pump();
      await t.pump(SsMotion.long);
      expect(_rodando(t, variant), isFalse, reason: 'com a confirmação aberta, nada anda');
      expect(chamadas, 0);

      // Outro toque com a confirmação aberta não pergunta de novo.
      await t.tap(find.text('Atualizar'));
      await t.pump();
      expect(perguntas, 1);

      resposta.complete(true);
      await t.pump();
      await t.pump(SsMotion.long);
      expect(chamadas, 1);
      expect(_rodando(t, variant), isTrue, reason: 'aceitou: carregando');

      fim.complete();
      await t.pump();
      await t.pump(SsMotion.long);
      if (variant == SsMorphVariant.bar) expect(find.text('Atualização iniciada'), findsOneWidget);
      expect(find.byType(SsSuccessCheck), findsOneWidget, reason: 'o ✓');
      await t.pump(const Duration(seconds: 2));
      await t.pump(SsMotion.long);
      expect(find.text('Atualizar'), findsOneWidget, reason: 'volta ao rótulo');
      await _desmonta(t);
    });

    testWidgets('$n: aceita e o onPressed lança: termina em ✗', (t) async {
      await t.pumpWidget(
        _app(
          SsMorphButton(
            label: 'Atualizar',
            variant: variant,
            confirm: () async => true,
            onPressed: () async => throw StateError('recusou'),
          ),
        ),
      );
      await t.tap(find.text('Atualizar'));
      await t.pump();
      await t.pump();
      await t.pump(SsMotion.long);
      expect(_erroF, findsOneWidget);
      if (variant == SsMorphVariant.bar) expect(find.text('Não deu certo'), findsOneWidget);
      await _desmonta(t);
    });

    testWidgets('$n: com controller, a confirmação também vem antes do onPressed', (t) async {
      final c = SsMorphController();
      addTearDown(c.dispose);
      var chamadas = 0;
      var sim = false;
      await t.pumpWidget(
        _app(
          SsMorphButton(
            label: 'Atualizar',
            variant: variant,
            controller: c,
            confirm: () async => sim,
            onPressed: () async => chamadas++,
          ),
        ),
      );
      await t.tap(find.text('Atualizar'));
      await t.pump();
      expect(chamadas, 0);
      sim = true;
      await t.tap(find.text('Atualizar'));
      await t.pump();
      expect(chamadas, 1);
      expect(c.state, SsMorphState.idle, reason: 'comandado de fora: o botão não vira carregando sozinho');
      await _desmonta(t);
    });
  }
}
