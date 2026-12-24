// v1.115.0 · o aviso na tela da TV (SsTvNotice): normal com a barra do tempo que some sozinho, crítico que fica até o
// OK no "Ciente", o erro com "Tentar de novo" e os textos novos do SsStrings.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {ThemeData? theme, Locale locale = const Locale('pt')}) => MaterialApp(
  theme: theme ?? AppTheme.build(Brightness.light, brand: SsBrand.ambar),
  locale: locale,
  supportedLocales: const [Locale('pt'), Locale('en'), Locale('es')],
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  home: Scaffold(body: child),
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  tearDown(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic);

  test('versão 1.115.0; seção no README, linha em Versões e paridade', () {
    expect(ssComponentesUiVersion, '1.118.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.118.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.115.0'));
    expect(readme, contains('- `v1.115.0`'));
    expect(readme, contains('ref: v1.118.0'));
    expect(File('../paridade.yml').readAsStringSync(), contains('SsTvNotice:'));
  });

  test('textos novos nos três idiomas', () {
    expect(SsStrings.pt.tvAcknowledge, 'Ciente');
    expect(SsStrings.en.tvAcknowledge, 'Got it');
    expect(SsStrings.es.tvAcknowledge, 'Entendido');
    expect(SsStrings.pt.tvBackHint, isNotEmpty);
    expect(SsStrings.pt.copyWith(tvAcknowledge: 'OK').tvAcknowledge, 'OK');
  });

  testWidgets('normal: barra do tempo, sem foco e onTimeout no fim', (t) async {
    var fim = 0;
    await t.pumpWidget(
      _app(
        SsTvNotice(
          title: 'Campainha',
          body: 'Alguém no portão',
          display: const Duration(seconds: 8),
          onTimeout: () => fim++,
        ),
      ),
    );
    expect(find.text('Campainha'), findsOneWidget);
    expect(find.byType(SsButton), findsNothing);
    expect(FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<SsTvNotice>(), isNull);
    await t.pump(const Duration(seconds: 7));
    expect(fim, 0);
    await t.pump(const Duration(seconds: 1, milliseconds: 50));
    expect(fim, 1);
  });

  testWidgets('crítico: foco no Ciente e o OK do controle chama onAcknowledge', (t) async {
    var ok = 0;
    await t.pumpWidget(
      _app(SsTvNotice(title: 'Fumaça na cozinha', level: SsTvNoticeLevel.critical, onAcknowledge: () => ok++)),
    );
    await t.pumpAndSettle();
    expect(find.text('Ciente'), findsOneWidget);
    expect(find.text('Voltar esconde o aviso'), findsOneWidget);
    expect(FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<SsButton>()?.label, 'Ciente');
    await t.sendKeyEvent(LogicalKeyboardKey.select);
    await t.pump();
    expect(ok, 1);
    // Sem barra do tempo no crítico, mesmo com display.
    await t.pump(const Duration(minutes: 1));
    expect(find.text('Fumaça na cozinha'), findsOneWidget);
  });

  testWidgets('erro: a frase e "Tentar de novo"; busy desliga o botão', (t) async {
    var ok = 0;
    await t.pumpWidget(
      _app(
        SsTvNotice(
          title: 'Fumaça',
          level: SsTvNoticeLevel.critical,
          error: 'Sem conexão com o servidor.',
          onAcknowledge: () => ok++,
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Sem conexão com o servidor.'), findsOneWidget);
    expect(find.text('Tentar de novo'), findsOneWidget);
    await t.pumpWidget(
      _app(SsTvNotice(title: 'Fumaça', level: SsTvNoticeLevel.critical, busy: true, onAcknowledge: () => ok++)),
    );
    await t.pump();
    expect(t.widget<SsButton>(find.byType(SsButton)).onPressed, isNull);
  });

  testWidgets('em inglês', (t) async {
    await t.pumpWidget(
      _app(
        locale: const Locale('en'),
        SsTvNotice(title: 'Smoke', level: SsTvNoticeLevel.critical, onAcknowledge: () {}),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Got it'), findsOneWidget);
  });

  testWidgets('capturas (SHOTS_DIR): normal, crítico e erro, claro e escuro, 960x540', (t) async {
    const dir = String.fromEnvironment('SHOTS_DIR');
    final temas = {
      'claro': AppTheme.build(Brightness.light, brand: SsBrand.ambar),
      'escuro': AppTheme.build(Brightness.dark, brand: SsBrand.ambar),
    };
    final avisos = <String, Widget>{
      'normal': const SsTvNotice(
        title: 'Campainha',
        body: 'Alguém tocou no portão da frente.',
        time: '19:42',
        display: Duration(seconds: 8),
      ),
      'critico': SsTvNotice(
        title: 'Fumaça na cozinha',
        body: 'O sensor da cozinha detectou fumaça.',
        level: SsTvNoticeLevel.critical,
        time: '19:43',
        onAcknowledge: () {},
      ),
      'erro': SsTvNotice(
        title: 'Fumaça na cozinha',
        body: 'O sensor da cozinha detectou fumaça.',
        level: SsTvNoticeLevel.critical,
        time: '19:43',
        error: 'Sem conexão com o servidor. Confira a rede e tente de novo.',
        onAcknowledge: () {},
      ),
    };
    t.view.physicalSize = const Size(960, 540);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (final MapEntry(key: tema, value: theme) in temas.entries) {
      for (final MapEntry(key: nome, value: aviso) in avisos.entries) {
        await t.pumpWidget(const SizedBox());
        FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
        await t.pumpWidget(
          _app(
            theme: theme,
            RepaintBoundary(
              key: const ValueKey('shot'),
              child: Builder(
                builder: (c) => ColoredBox(
                  color: SsColors.of(c).page,
                  child: Align(
                    alignment: Alignment.topRight,
                    child: Padding(padding: const EdgeInsets.all(32), child: aviso),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pump(const Duration(seconds: 2));
        await t.runAsync(GoogleFonts.pendingFonts);
        if (dir.isNotEmpty) {
          final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
          await t.runAsync(() async {
            final img = await b.toImage(pixelRatio: 2);
            final png = await img.toByteData(format: ui.ImageByteFormat.png);
            File('$dir/tv-aviso-$nome-$tema.png')
              ..createSync(recursive: true)
              ..writeAsBytesSync(png!.buffer.asUint8List());
          });
        }
      }
    }
    await t.pumpWidget(const SizedBox());
  });
}
