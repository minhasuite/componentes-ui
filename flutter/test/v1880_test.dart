// v1.88.0 (minhasuite/issues#364): o segurar no diálogo de confirmação, showSsConfirm(hold: true). Um toque não
// confirma; segurar até encher devolve true; soltar antes volta; Cancelar e tocar fora devolvem false; o leitor de
// tela confirma com um toque; rótulo padrão nos três idiomas; sem hold, o botão de sempre.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(void Function(BuildContext) abrir, {Locale locale = const Locale('pt', 'BR'), ThemeData? theme}) =>
    MaterialApp(
      theme: theme ?? AppTheme.light,
      locale: locale,
      supportedLocales: SsStrings.supportedLocales,
      localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: SsButton(label: 'Abrir', expand: false, onPressed: () => abrir(context)),
          ),
        ),
      ),
    );

Future<List<bool>> _abrir(WidgetTester t, {bool hold = true, String? label, Locale? locale}) async {
  final r = <bool>[];
  await t.pumpWidget(
    _app(
      (c) async =>
          r.add(await showSsConfirm(c, title: 'Acionar Portão?', confirmLabel: label, danger: true, hold: hold)),
      locale: locale ?? const Locale('pt', 'BR'),
    ),
  );
  await t.tap(find.text('Abrir'));
  await t.pumpAndSettle();
  return r;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('hold: o diálogo mostra o segurar, sem botão de confirmar', (t) async {
    await _abrir(t, label: 'Segure para acionar');
    expect(find.byType(SsHoldToConfirm), findsOneWidget);
    expect(find.text('Segure para acionar'), findsWidgets);
    expect(find.widgetWithText(SsButton, 'Confirmar'), findsNothing);
  });

  testWidgets('um toque não confirma; soltar antes volta; segurar até o fim devolve true', (t) async {
    final r = await _abrir(t, label: 'Segure para acionar');
    await t.tap(find.byType(SsHoldToConfirm));
    await t.pump(const Duration(milliseconds: 500));
    expect(r, isEmpty);
    expect(find.byType(SsHoldToConfirm), findsOneWidget);

    final g = await t.startGesture(t.getCenter(find.byType(SsHoldToConfirm)));
    await t.pump(const Duration(milliseconds: 600));
    await g.up();
    await t.pump(const Duration(milliseconds: 400));
    expect(r, isEmpty);

    final g2 = await t.startGesture(t.getCenter(find.byType(SsHoldToConfirm)));
    await t.pump();
    await t.pump(const Duration(milliseconds: 1300));
    await g2.up();
    await t.pumpAndSettle();
    expect(r, [true]);
    expect(find.byType(SsHoldToConfirm), findsNothing);
  });

  testWidgets('Cancelar devolve false', (t) async {
    final r = await _abrir(t);
    await t.tap(find.text(SsStrings.pt.cancel));
    await t.pumpAndSettle();
    expect(r, [false]);
  });

  testWidgets('tocar fora devolve false', (t) async {
    final r = await _abrir(t);
    await t.tapAt(const Offset(4, 4));
    await t.pumpAndSettle();
    expect(r, [false]);
  });

  testWidgets('leitor de tela: a ação de tocar confirma', (t) async {
    final h = t.ensureSemantics();
    final r = await _abrir(t, label: 'Segure para acionar');
    t.semantics.tap(find.semantics.byLabel('Segure para acionar'));
    await t.pumpAndSettle();
    expect(r, [true]);
    h.dispose();
  });

  testWidgets('rótulo padrão nos três idiomas', (t) async {
    for (final (loc, texto) in [
      (const Locale('pt', 'BR'), 'Segure para confirmar'),
      (const Locale('en'), 'Hold to confirm'),
      (const Locale('es'), 'Mantén presionado para confirmar'),
    ]) {
      await _abrir(t, locale: loc);
      expect(find.text(texto), findsWidgets, reason: '$loc');
      await t.tap(find.text(SsStrings.forLocale(loc)!.cancel));
      await t.pumpAndSettle();
    }
  });

  testWidgets('sem hold: o botão de confirmar de sempre', (t) async {
    final r = await _abrir(t, hold: false);
    expect(find.byType(SsHoldToConfirm), findsNothing);
    await t.tap(find.text(SsStrings.pt.confirm));
    await t.pumpAndSettle();
    expect(r, [true]);
  });

  test('versão 1.109.0; seção no README, linha em Versões, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.109.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.109.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.88.0: segurar para confirmar no diálogo de confirmação'));
    expect(readme, contains('- `v1.88.0` ('));
    expect(readme, contains('ref: v1.109.0'));
    expect(File('../paridade.yml').readAsStringSync(), contains('v1.88.0: sem par novo'));
    final cat = File('test/catalogo_v1880.dart').readAsStringSync();
    for (final e in ["'ss-confirm-hold'", "'critico'", "'padrao'"]) {
      expect(cat, contains(e));
    }
  });
}
