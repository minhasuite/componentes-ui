// v1.114.0 · TV e teclado: o anel de foco (SsFocusRing, token SsColors.focusRing), o OK do D-pad, segurar o OK,
// o campo que só abre o teclado no OK, o menu lateral que recebe o foco e o Voltar do controle (SsBackKey).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {ThemeData? theme}) => MaterialApp(
  theme: theme ?? AppTheme.build(Brightness.light, brand: SsBrand.ambar),
  locale: const Locale('pt'),
  supportedLocales: const [Locale('pt')],
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  builder: (_, c) => SsBackKey(child: c!),
  home: Scaffold(body: child),
);

/// Os anéis desenhados agora.
Finder get _rings =>
    find.byWidgetPredicate((w) => w is CustomPaint && w.foregroundPainter?.runtimeType.toString() == '_RingPainter');

Future<void> _key(WidgetTester t, LogicalKeyboardKey k) async {
  // O BACK do controle remoto chega como goBack; o simulador não tem tecla física para ele.
  await (k == LogicalKeyboardKey.goBack
      ? t.sendKeyEvent(k, physicalKey: PhysicalKeyboardKey.browserBack, platform: 'web')
      : t.sendKeyEvent(k));
  await t.pump();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  tearDown(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic);

  test('versão 1.116.0', () {
    expect(ssComponentesUiVersion, '1.116.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.116.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.114.0'));
    expect(readme, contains('ref: v1.116.0'));
    expect(File('../paridade.yml').readAsStringSync(), contains('SsFocusRing:'));
  });

  test('focusRing passa 3:1 sobre a página, a superfície e o campo no claro, no escuro e no preto total', () {
    for (final brand in [SsBrand.violeta, SsBrand.ambar, SsBrand.ambar.highContrast()]) {
      for (final (dark, oled) in [(false, false), (true, false), (true, true)]) {
        final c = SsColors.forDark(dark, brand, oled);
        for (final fundo in [c.page, c.surface, c.field]) {
          expect(ssContrast(c.focusRing, fundo), greaterThanOrEqualTo(3), reason: '$brand dark=$dark oled=$oled');
        }
      }
    }
  });

  testWidgets('o anel aparece no foco pelo teclado/D-pad e nunca no toque', (t) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await t.pumpWidget(
      _app(
        Center(
          child: SsButton(label: 'Entrar', focusNode: node, expand: false, onPressed: () {}),
        ),
      ),
    );
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTouch;
    node.requestFocus();
    await t.pump();
    expect(node.hasPrimaryFocus, isTrue);
    expect(_rings, findsNothing);
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
    await t.pump();
    expect(_rings, findsOneWidget);
  });

  testWidgets('setas passam pelos controles e o OK (select/Enter) aciona botão, chip, linha e card', (t) async {
    final log = <String>[];
    await t.pumpWidget(
      _app(
        ListView(
          padding: const EdgeInsets.all(24),
          children: [
            SsButton(label: 'Um', autofocus: true, onPressed: () => log.add('botao')),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: SsFilterChip('Chip', selected: false, onTap: () => log.add('chip')),
            ),
            const SizedBox(height: 12),
            SsListItem(title: 'Linha', onTap: () => log.add('linha')),
            const SizedBox(height: 12),
            SsCard(onTap: () => log.add('card'), child: const Text('Card')),
            const SizedBox(height: 12),
            SsIconButton(icon: Icons.notifications_none, tooltip: 'Sino', onPressed: () => log.add('sino')),
          ],
        ),
      ),
    );
    await t.pump();
    await _key(t, LogicalKeyboardKey.select);
    for (final k in [LogicalKeyboardKey.enter, LogicalKeyboardKey.numpadEnter, LogicalKeyboardKey.select]) {
      await _key(t, LogicalKeyboardKey.arrowDown);
      expect(_rings, findsOneWidget);
      await _key(t, k);
    }
    await _key(t, LogicalKeyboardKey.arrowDown);
    await _key(t, LogicalKeyboardKey.select);
    expect(log, ['botao', 'chip', 'linha', 'card', 'sino']);
  });

  testWidgets('segurar o OK chama o toque longo; soltar antes aciona o toque', (t) async {
    final log = <String>[];
    await t.pumpWidget(
      _app(
        Column(
          children: [
            SizedBox(
              width: 200,
              child: SsDeviceTile(
                name: 'Luz',
                icon: Icons.lightbulb_outline,
                on: false,
                onPress: () => log.add('tile'),
                onLongPress: () => log.add('tile-longo'),
              ),
            ),
            SsListItem(title: 'Linha', onTap: () => log.add('linha'), onLongPress: () => log.add('linha-longo')),
          ],
        ),
      ),
    );
    await _key(t, LogicalKeyboardKey.arrowDown);
    await t.sendKeyDownEvent(LogicalKeyboardKey.select);
    await t.pump(const Duration(milliseconds: 100));
    await t.sendKeyUpEvent(LogicalKeyboardKey.select);
    await t.pump();
    await t.sendKeyDownEvent(LogicalKeyboardKey.select);
    await t.pump(ssOkHold + const Duration(milliseconds: 50));
    await t.sendKeyUpEvent(LogicalKeyboardKey.select);
    await t.pump();
    await _key(t, LogicalKeyboardKey.arrowDown);
    await t.sendKeyDownEvent(LogicalKeyboardKey.enter);
    await t.pump(ssOkHold + const Duration(milliseconds: 50));
    await t.sendKeyUpEvent(LogicalKeyboardKey.enter);
    await t.pump();
    await _key(t, LogicalKeyboardKey.enter);
    await t.pump(const Duration(seconds: 1));
    expect(log, ['tile', 'tile-longo', 'linha-longo', 'linha']);
  });

  testWidgets('campo: o D-pad para nele sem teclado, OK abre a edição e as setas saem do campo', (t) async {
    final a = TextEditingController(), b = TextEditingController();
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    var entrou = 0;
    await t.pumpWidget(
      _app(
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              SsTextField(label: 'E-mail', controller: a),
              const SizedBox(height: 12),
              SsTextField(
                label: 'Senha',
                controller: b,
                obscureText: true,
                validator: (v) => (v ?? '').isEmpty ? 'Informe a senha' : null,
              ),
              const SizedBox(height: 12),
              SsButton(label: 'Entrar', onPressed: () => entrou++),
            ],
          ),
        ),
      ),
    );
    EditableText campo(int i) => t.widget<EditableText>(find.byType(EditableText).at(i));
    await _key(t, LogicalKeyboardKey.arrowDown);
    expect(campo(0).focusNode.hasFocus, isTrue);
    expect(campo(0).readOnly, isTrue, reason: 'parado pelo foco: sem teclado');
    expect(_rings, findsOneWidget);
    await _key(t, LogicalKeyboardKey.select);
    expect(campo(0).readOnly, isFalse, reason: 'OK entra na edição');
    await _key(t, LogicalKeyboardKey.arrowDown);
    expect(campo(1).focusNode.hasFocus, isTrue, reason: 'seta para baixo sai do campo de uma linha');
    expect(campo(1).readOnly, isTrue);
    await _key(t, LogicalKeyboardKey.arrowDown);
    await t.pump();
    expect(find.text('Informe a senha'), findsNothing, reason: 'só passou pelo campo: não valida ao sair');
    await _key(t, LogicalKeyboardKey.select);
    expect(entrou, 1);
    await _key(t, LogicalKeyboardKey.arrowUp);
    expect(campo(1).focusNode.hasFocus, isTrue);
  });

  testWidgets('folha de controles: OK alterna a chave, esquerda/direita mudam o slider e baixo segue', (t) async {
    var ligado = false;
    double valor = 50;
    final log = <String>[];
    await t.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, set) => Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                SsSwitch(value: ligado, semanticLabel: 'Luz', onChanged: (v) => set(() => ligado = v)),
                SsSlider(value: valor, label: 'Brilho', onChanged: (v) => set(() => valor = v)),
                SsButton(label: 'Pronto', onPressed: () => log.add('pronto')),
              ],
            ),
          ),
        ),
      ),
    );
    await _key(t, LogicalKeyboardKey.arrowDown);
    await _key(t, LogicalKeyboardKey.select);
    await t.pumpAndSettle();
    expect(ligado, isTrue);
    await _key(t, LogicalKeyboardKey.arrowDown);
    await _key(t, LogicalKeyboardKey.arrowRight);
    expect(valor, greaterThan(50));
    await _key(t, LogicalKeyboardKey.arrowLeft);
    await _key(t, LogicalKeyboardKey.arrowLeft);
    expect(valor, lessThan(50));
    await _key(t, LogicalKeyboardKey.arrowDown);
    await _key(t, LogicalKeyboardKey.select);
    expect(log, ['pronto']);
  });

  testWidgets('menu lateral: abrir leva o foco ao menu, fechar devolve ao controle que abriu', (t) async {
    final host = GlobalKey<SsSideMenuHostState>();
    final abrir = FocusNode();
    addTearDown(abrir.dispose);
    await t.pumpWidget(
      _app(
        SsSideMenuHost(
          key: host,
          menu: SsSideMenu(
            title: 'Casa',
            sections: [
              SsSideMenuSection([SsSideMenuItem(Icons.home_outlined, 'Início', onTap: () {})]),
            ],
          ),
          child: Center(
            child: SsButton(label: 'Menu', expand: false, focusNode: abrir, onPressed: () => host.currentState!.open()),
          ),
        ),
      ),
    );
    await _key(t, LogicalKeyboardKey.arrowDown);
    expect(abrir.hasPrimaryFocus, isTrue);
    await _key(t, LogicalKeyboardKey.select);
    await t.pumpAndSettle();
    expect(host.currentState!.isOpen, isTrue);
    expect(abrir.hasFocus, isFalse);
    expect(FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<SsSideMenu>(), isNotNull);
    await _key(t, LogicalKeyboardKey.goBack);
    await t.pumpAndSettle();
    expect(host.currentState!.isOpen, isFalse);
    expect(abrir.hasPrimaryFocus, isTrue);
  });

  testWidgets('Voltar do controle fecha o diálogo, que abre com o foco no Cancelar', (t) async {
    bool? r;
    await t.pumpWidget(
      _app(
        Builder(
          builder: (context) => Center(
            child: SsButton(
              label: 'Abrir',
              expand: false,
              autofocus: true,
              onPressed: () async => r = await showSsConfirm(context, title: 'Abrir o portão?'),
            ),
          ),
        ),
      ),
    );
    await _key(t, LogicalKeyboardKey.select);
    await t.pumpAndSettle();
    expect(find.text('Abrir o portão?'), findsOneWidget);
    final foco = FocusManager.instance.primaryFocus!.context!;
    expect(foco.findAncestorWidgetOfExactType<SsButton>()?.label, 'Cancelar');
    await _key(t, LogicalKeyboardKey.goBack);
    await t.pumpAndSettle();
    expect(find.text('Abrir o portão?'), findsNothing);
    expect(r, isFalse);
    expect(FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<SsButton>()?.label, 'Abrir');
  });

  testWidgets('captura do anel (SHOTS_DIR): claro, escuro e preto total', (t) async {
    const dir = String.fromEnvironment('SHOTS_DIR');
    final temas = {
      'claro': AppTheme.build(Brightness.light, brand: SsBrand.ambar),
      'escuro': AppTheme.build(Brightness.dark, brand: SsBrand.ambar),
      'preto': AppTheme.build(Brightness.dark, brand: SsBrand.ambar, oled: true),
    };
    t.view.physicalSize = const Size(960, 540);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (final MapEntry(key: nome, value: tema) in temas.entries) {
      await t.pumpWidget(const SizedBox());
      final node = FocusNode();
      await t.pumpWidget(
        _app(
          theme: tema,
          RepaintBoundary(
            key: const ValueKey('shot'),
            child: Builder(
              builder: (c) => ColoredBox(
                color: SsColors.of(c).page,
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SsButton(label: 'Entrar', focusNode: node, onPressed: () {}),
                      const SizedBox(height: 16),
                      const SsTextField(label: 'E-mail'),
                      const SizedBox(height: 16),
                      SsListItem(icon: Icons.home_rounded, title: 'Casa', subtitle: '192.168.0.10', onTap: () {}),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
      node.requestFocus();
      await t.pumpAndSettle();
      expect(_rings, findsOneWidget, reason: nome);
      await t.runAsync(GoogleFonts.pendingFonts);
      if (dir.isNotEmpty) {
        final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
        await t.runAsync(() async {
          final img = await b.toImage(pixelRatio: 2);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          File('$dir/anel-foco-$nome.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(png!.buffer.asUint8List());
        });
      }
      node.dispose();
    }
  });
}
