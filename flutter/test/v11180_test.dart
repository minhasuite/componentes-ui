// v1.118.0 · responder aviso pelo controle da TV (minha-automacao-app#40): o SsTvNotice com vários botões (foco no
// primeiro, setas, um envio por vez, o foco que volta) e a SsTvConfirm (foco em Cancelar, Voltar e 10 s cancelam, só
// o Confirmar confirma), só com as teclas do controle; os textos novos do SsStrings e as capturas (SHOTS_DIR).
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
  home: Scaffold(
    body: Align(alignment: Alignment.topRight, child: child),
  ),
);

String? _focusedLabel() {
  final ctx = FocusManager.instance.primaryFocus?.context;
  if (ctx == null) return null;
  final btn = ctx.findAncestorWidgetOfExactType<SsButton>();
  return btn?.label;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional);
  tearDown(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic);

  group('SsTvNotice com botões', () {
    testWidgets('foco no primeiro, as setas andam entre eles e o OK aciona o focado', (t) async {
      final hits = <String>[];
      await t.pumpWidget(
        _app(
          SsTvNotice(
            title: 'Alguém no portão',
            actions: [
              SsTvNoticeAction(label: 'Abrir', onPressed: () => hits.add('abrir')),
              SsTvNoticeAction(label: 'Agora não', onPressed: () => hits.add('nao')),
            ],
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(_focusedLabel(), 'Abrir');
      expect(find.text('Voltar esconde sem responder'), findsOneWidget);

      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pumpAndSettle();
      expect(_focusedLabel(), 'Agora não');
      await t.sendKeyEvent(LogicalKeyboardKey.select);
      await t.pump();
      expect(hits, ['nao']);

      await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await t.pumpAndSettle();
      expect(_focusedLabel(), 'Abrir');
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pump();
      expect(hits, ['nao', 'abrir']);
    });

    testWidgets('enviando: o OK nos outros é ignorado e, ao terminar, o foco volta ao botão', (t) async {
      var hits = 0;
      Widget aviso({bool loading = false, String? error}) => _app(
        SsTvNotice(
          title: 'Alguém no portão',
          error: error,
          errorIcon: Icons.lock_outline_rounded,
          actions: [
            SsTvNoticeAction(label: 'Abrir', onPressed: () => hits++),
            SsTvNoticeAction(label: 'Agora não', loading: loading, onPressed: () => hits++),
          ],
        ),
      );
      await t.pumpWidget(aviso());
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pumpAndSettle();
      await t.pumpWidget(aviso(loading: true));
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.select);
      await t.pump();
      expect(hits, 0);

      await t.pumpWidget(aviso(error: 'Sem permissão para isso.'));
      await t.pumpAndSettle();
      expect(find.text('Sem permissão para isso.'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
      expect(_focusedLabel(), isNotNull);
    });

    testWidgets('error sem botões: a frase sozinha, com o ícone dado', (t) async {
      await t.pumpWidget(
        _app(
          const SsTvNotice(title: 'Portão', error: 'Sem permissão para isso.', errorIcon: Icons.lock_outline_rounded),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Sem permissão para isso.'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
    });

    testWidgets('note: a linha neutra sem botões', (t) async {
      await t.pumpWidget(_app(const SsTvNotice(title: 'Alguém no portão', note: 'Já respondido: Abrir, por Ana.')));
      await t.pumpAndSettle();
      expect(find.text('Já respondido: Abrir, por Ana.'), findsOneWidget);
      expect(find.byType(SsButton), findsNothing);
    });
  });

  group('SsTvConfirm', () {
    testWidgets('foco em Cancelar; dois OK seguidos cancelam, não confirmam', (t) async {
      var ok = 0, cancel = 0;
      await t.pumpWidget(
        _app(
          SsTvConfirm(title: 'Crítico', message: 'Acionar Portão?', onConfirm: () => ok++, onCancel: () => cancel++),
        ),
      );
      await t.pumpAndSettle(const Duration(milliseconds: 100));
      expect(find.text('Crítico'), findsOneWidget);
      expect(find.text('Acionar Portão?'), findsOneWidget);
      expect(_focusedLabel(), 'Cancelar');
      await t.sendKeyEvent(LogicalKeyboardKey.select);
      await t.sendKeyEvent(LogicalKeyboardKey.select);
      await t.pump();
      expect((ok, cancel), (0, 1));
    });

    testWidgets('a seta leva ao Confirmar e só ele confirma', (t) async {
      var ok = 0, cancel = 0;
      await t.pumpWidget(
        _app(SsTvConfirm(message: 'Acionar Portão?', onConfirm: () => ok++, onCancel: () => cancel++)),
      );
      await t.pump();
      expect(find.text('Confirmar?'), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pump();
      expect(_focusedLabel(), 'Confirmar');
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight); // presa na caixa
      await t.pump();
      expect(_focusedLabel(), 'Confirmar');
      await t.sendKeyEvent(LogicalKeyboardKey.select);
      await t.pump();
      expect((ok, cancel), (1, 0));
    });

    testWidgets('Voltar cancela; 10 s sem tecla cancelam e cada tecla recomeça a contagem', (t) async {
      var ok = 0, cancel = 0;
      await t.pumpWidget(_app(SsTvConfirm(message: 'x', onConfirm: () => ok++, onCancel: () => cancel++)));
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.goBack, physicalKey: PhysicalKeyboardKey.browserBack, platform: 'web');
      await t.pump();
      expect((ok, cancel), (0, 1));

      await t.pumpWidget(const SizedBox());
      cancel = 0;
      await t.pumpWidget(_app(SsTvConfirm(message: 'y', onConfirm: () => ok++, onCancel: () => cancel++)));
      await t.pump();
      await t.pump(const Duration(seconds: 8));
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pump(); // o quadro em que a contagem recomeça
      await t.pump(const Duration(seconds: 8));
      expect(cancel, 0);
      await t.pump(const Duration(seconds: 2, milliseconds: 100));
      expect((ok, cancel), (0, 1));
      await t.pump(const Duration(seconds: 20));
      expect(cancel, 1);
    });

    testWidgets('em inglês e espanhol', (t) async {
      await t.pumpWidget(
        _app(
          SsTvConfirm(onConfirm: () {}, onCancel: () {}),
          locale: const Locale('en'),
        ),
      );
      await t.pump();
      expect(find.text('Confirm?'), findsOneWidget);
      expect(find.text('Back or 10 s without a key cancels'), findsOneWidget);
      await t.pumpWidget(
        _app(
          SsTvConfirm(onConfirm: () {}, onCancel: () {}),
          locale: const Locale('es'),
        ),
      );
      await t.pump();
      expect(find.text('¿Confirmar?'), findsOneWidget);
      expect(find.text('Volver o 10 s sin tecla cancelan'), findsOneWidget);
    });
  });

  testWidgets('capturas (SHOTS_DIR): botões, sem permissão, respondido e confirmação, claro e escuro, 960x540', (
    t,
  ) async {
    const dir = String.fromEnvironment('SHOTS_DIR');
    final temas = {
      'claro': AppTheme.build(Brightness.light, brand: SsBrand.ambar),
      'escuro': AppTheme.build(Brightness.dark, brand: SsBrand.ambar),
    };
    List<SsTvNoticeAction> botoes({bool loading = false}) => [
      SsTvNoticeAction(label: 'Abrir o portão', icon: Icons.lock_open_rounded, loading: loading, onPressed: () {}),
      SsTvNoticeAction(label: 'Agora não', onPressed: () {}),
      SsTvNoticeAction(label: 'Ciente', icon: Icons.check_rounded, onPressed: () {}),
    ];
    final telas = <String, Widget Function()>{
      'botoes': () => SsTvNotice(
        title: 'Alguém no portão',
        body: 'A campainha da frente tocou.',
        level: SsTvNoticeLevel.high,
        time: '19:42',
        actions: botoes(),
      ),
      'enviando': () => SsTvNotice(title: 'Alguém no portão', time: '19:42', actions: botoes(loading: true)),
      'sem-permissao': () => SsTvNotice(
        title: 'Alguém no portão',
        time: '19:42',
        error: 'Sem permissão para isso.',
        errorIcon: Icons.lock_outline_rounded,
        actions: botoes(),
      ),
      'respondido': () =>
          const SsTvNotice(title: 'Alguém no portão', time: '19:42', note: 'Já respondido: Abrir o portão, por Ana.'),
      'confirmar': () => SsTvConfirm(title: 'Crítico', message: 'Acionar Portão?', onConfirm: () {}, onCancel: () {}),
    };
    t.view.physicalSize = const Size(960, 540);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (final MapEntry(key: tema, value: theme) in temas.entries) {
      for (final MapEntry(key: nome, value: tela) in telas.entries) {
        await t.pumpWidget(const SizedBox());
        await t.pumpWidget(
          MaterialApp(
            theme: theme,
            localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
            supportedLocales: const [Locale('pt')],
            home: Material(
              child: RepaintBoundary(
                key: const ValueKey('shot'),
                child: Builder(
                  builder: (c) => ColoredBox(
                    color: SsColors.of(c).page,
                    child: Align(
                      alignment: Alignment.topRight,
                      child: Padding(padding: const EdgeInsets.all(32), child: tela()),
                    ),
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
            File('$dir/cui-tv-$nome-$tema.png')
              ..createSync(recursive: true)
              ..writeAsBytesSync(png!.buffer.asUint8List());
          });
        }
      }
    }
    await t.pumpWidget(const SizedBox());
  });

  test('versão 1.118.0; seção no README, linha em Versões e paridade', () {
    expect(ssComponentesUiVersion, '1.118.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.118.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.118.0'));
    expect(readme, contains('- `v1.118.0`'));
    expect(readme, contains('ref: v1.118.0'));
    expect(File('../paridade.yml').readAsStringSync(), contains('SsTvConfirm:'));
  });
}
