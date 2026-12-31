// v1.132.0 (minhasuite/issues#465, ui-design 6b): a luz ambiente da foto de destaque (SsAmbientLight, a opção
// ambient: do SsSliverHeader) e o halo atrás do número de destaque só no escuro (SsHalo, SsHeroCard(halo:)).
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// A conta do WCAG feita aqui, sem a ssContrast do pacote: o teste não confia na própria peça.
double _luz(Color c) {
  double canal(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * canal(c.r) + 0.7152 * canal(c.g) + 0.0722 * canal(c.b);
}

double _contraste(Color a, Color b) {
  final la = _luz(a), lb = _luz(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// A cor dos ícones da barra de status para o estilo escolhido (escuros = preto, claros = branco).
Color _icones(SystemUiOverlayStyle s) =>
    s.statusBarIconBrightness == Brightness.dark ? const Color(0xFF000000) : const Color(0xFFFFFFFF);

const _fotos = {
  'branco': Color(0xFFFFFFFF),
  'preto': Color(0xFF000000),
  'amarelo': Color(0xFFFFFF00),
  'verde-limão': Color(0xFFA6FF00),
  'vermelho': Color(0xFFFF0000),
  'azul escuro': Color(0xFF0A1A4F),
  'cinza': Color(0xFF777777),
};

final _temas = {'claro': AppTheme.light, 'escuro': AppTheme.dark, 'oled': AppTheme.build(Brightness.dark, oled: true)};

Widget _app(ThemeData tema, Widget child, {bool reduzir = false}) => MaterialApp(
  theme: tema,
  themeAnimationDuration: Duration.zero,
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduzir, padding: const EdgeInsets.only(top: 24)),
    child: Scaffold(body: child),
  ),
);

/// A cor do alto do degradê que está na tela.
Color _topoDoDegrade(WidgetTester t) {
  final box = t.widget<DecoratedBox>(find.byKey(const ValueKey('ss-ambient-light')));
  return ((box.decoration as BoxDecoration).gradient! as LinearGradient).colors.first;
}

Future<Uint8List> _png(Color fundo, Color mancha) async {
  final r = ui.PictureRecorder();
  final c = Canvas(r);
  c.drawRect(const Rect.fromLTWH(0, 0, 64, 64), Paint()..color = fundo);
  c.drawRect(const Rect.fromLTWH(0, 0, 64, 20), Paint()..color = mancha);
  final img = await r.endRecording().toImage(64, 64);
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  return bytes!.buffer.asUint8List();
}

void main() {
  setUp(SsAmbientLight.clearCache);

  test('versão 1.132.0; seção no README, linha em Versões e exemplo', () {
    expect(ssComponentesUiVersion, '1.137.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.137.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.132.0: a luz ambiente da foto de destaque'));
    expect(readme, contains('- `v1.132.0` ('));
    expect(readme, contains('ref: v1.137.0'));
    expect(readme, contains('ambient: planta.fotoUrl == null ? null : SsAmbientLight('));
    expect(readme.indexOf('## v1.132.0'), lessThan(readme.indexOf('## v1.131.0')));
  });

  group('contraste da cor final com qualquer foto', () {
    for (final tema in _temas.entries) {
      for (final foto in _fotos.entries) {
        testWidgets('${foto.key} no ${tema.key}: texto da barra e ícones da barra de status ≥ 4,5:1', (t) async {
          late SsColors c;
          late Color fundo;
          await t.pumpWidget(
            _app(
              tema.value,
              Builder(
                builder: (context) {
                  c = SsColors.of(context);
                  fundo = Theme.of(context).scaffoldBackgroundColor;
                  return const SizedBox();
                },
              ),
            ),
          );
          final cor = SsAmbientLight.tone(foto.value, background: fundo, ink: c.ink);
          final estilo = SsAmbientLight.overlayStyleFor(cor);
          expect(_contraste(c.ink, cor), greaterThanOrEqualTo(4.5), reason: 'texto da barra');
          expect(_contraste(_icones(estilo), cor), greaterThanOrEqualTo(4.5), reason: 'ícones da barra de status');
          // E no meio do degradê (da cor final até o fundo da tela).
          for (var i = 0; i <= 4; i++) {
            final meio = Color.lerp(cor, fundo, i / 4)!;
            expect(_contraste(c.ink, meio), greaterThanOrEqualTo(4.5), reason: 'texto no degradê ($i/4)');
          }
          // A foto tinge mesmo (não é o fundo puro), menos o cinza e o branco/preto que já são quase o fundo.
          if (foto.key == 'verde-limão' || foto.key == 'vermelho') expect(cor, isNot(fundo));
        });
      }
    }
  });

  test('a saturação cai até 35% antes da mistura', () {
    final cor = SsAmbientLight.tone(
      const Color(0xFFFF0000),
      background: const Color(0xFFFFFFFF),
      ink: const Color(0xFF000000),
    );
    // Misturada ao branco, a saturação HSL do resultado não passa da da cor calma.
    expect(HSLColor.fromColor(cor).saturation, lessThanOrEqualTo(.36));
  });

  test('dominantFromRgba: a cor que mais aparece ganha, e pixel com cor pesa mais que o cinza', () {
    // 60 pixels verdes, 70 cinza-claro (o fundo), 10 transparentes.
    final px = <int>[
      for (var i = 0; i < 60; i++) ...[40, 140, 60, 255],
      for (var i = 0; i < 70; i++) ...[230, 230, 230, 255],
      for (var i = 0; i < 10; i++) ...[255, 0, 0, 0],
    ];
    expect(SsAmbientLight.dominantFromRgba(Uint8List.fromList(px)), const Color(0xFF288C3C));
    expect(SsAmbientLight.dominantFromRgba(Uint8List.fromList([255, 0, 0, 0])), isNull);
  });

  testWidgets('dominantColor: tira a cor da foto reduzida e, da segunda vez, sai do cache na hora', (t) async {
    final bytes = (await t.runAsync(() => _png(const Color(0xFF3B7A2A), const Color(0xFFF4F4F4))))!;
    final foto = MemoryImage(bytes);
    final cor = await t.runAsync(() => SsAmbientLight.dominantColor(foto));
    expect(cor, isNotNull);
    expect((cor!.g * 255).round(), greaterThan((cor.r * 255).round()));
    final deNovo = SsAmbientLight.dominantColor(foto);
    expect(deNovo, isA<SynchronousFuture<Color?>>());
  });

  testWidgets('foto que falha: nula, e a peça fica na cor da marca', (t) async {
    final quebrada = MemoryImage(Uint8List.fromList(const [0, 1, 2, 3]));
    expect(await t.runAsync(() => SsAmbientLight.dominantColor(quebrada)), isNull);
    await t.pumpWidget(_app(AppTheme.light, SizedBox(height: 80, child: SsAmbientLight(image: quebrada))));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pump();
    final c = SsColors.of(t.element(find.byType(SsAmbientLight)));
    expect(_topoDoDegrade(t), SsAmbientLight.tone(c.accent, background: AppColors.pageLight, ink: c.ink));
  });

  testWidgets('a foto sai (image vira nula): a peça volta à cor da marca, sem a cor da foto anterior', (t) async {
    final bytes = (await t.runAsync(() => _png(const Color(0xFFB03A2E), const Color(0xFFB03A2E))))!;
    final foto = MemoryImage(bytes);
    await t.runAsync(() => SsAmbientLight.dominantColor(foto));
    Widget luz(ImageProvider? image) =>
        _app(AppTheme.light, SizedBox(height: 80, child: SsAmbientLight(image: image)), reduzir: true);
    await t.pumpWidget(luz(foto));
    await t.pump();
    final c = SsColors.of(t.element(find.byType(SsAmbientLight)));
    final marca = SsAmbientLight.tone(c.accent, background: AppColors.pageLight, ink: c.ink);
    expect(_topoDoDegrade(t), isNot(marca));
    await t.pumpWidget(luz(null));
    await t.pump();
    expect(_topoDoDegrade(t), marca);
  });

  testWidgets('com a cor da foto chega um fade curto; com "reduzir movimento", na hora', (t) async {
    Widget luz(Color cor, {bool reduzir = false}) => _app(
      AppTheme.light,
      SizedBox(height: 80, child: SsAmbientLight(color: cor)),
      reduzir: reduzir,
    );
    await t.pumpWidget(luz(const Color(0xFF3B7A2A)));
    final c = SsColors.of(t.element(find.byType(SsAmbientLight)));
    final alvo = SsAmbientLight.tone(const Color(0xFFB03A2E), background: AppColors.pageLight, ink: c.ink);
    await t.pumpWidget(luz(const Color(0xFFB03A2E)));
    await t.pump(const Duration(milliseconds: 60));
    expect(_topoDoDegrade(t), isNot(alvo));
    await t.pump(SsMotion.short);
    expect(_topoDoDegrade(t), alvo);

    await t.pumpWidget(luz(const Color(0xFF3B7A2A), reduzir: true));
    await t.pump();
    expect(
      _topoDoDegrade(t),
      SsAmbientLight.tone(const Color(0xFF3B7A2A), background: AppColors.pageLight, ink: c.ink),
    );
  });

  for (final tema in _temas.entries) {
    testWidgets('SsSliverHeader(ambient:): pinta a faixa da barra de status e da barra (${tema.key})', (t) async {
      const foto = Color(0xFFA6FF00);
      Widget tela({required bool luz}) => _app(
        tema.value,
        CustomScrollView(
          slivers: [
            SsSliverHeader(
              title: 'Jiboia',
              background: const ColoredBox(color: foto),
              ambient: luz ? const SsAmbientLight(color: foto) : null,
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 1200)),
          ],
        ),
      );
      await t.pumpWidget(tela(luz: true));
      final faixa = t.getRect(find.byType(SsAmbientLight));
      expect(faixa.top, 0);
      expect(faixa.height, 24 + 56);
      // O estilo da barra de status sai da cor final, dentro da peça.
      final regiao = t.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
        find.descendant(of: find.byType(SsAmbientLight), matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>)),
      );
      expect(regiao.value, SsAmbientLight.overlayStyleFor(_topoDoDegrade(t)));
      // Recolhido, a faixa continua lá.
      await t.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('ss-ambient-light')), findsOneWidget);
      expect(t.getRect(find.byType(SsAmbientLight)).height, 24 + 56);
      // O título pequeno (c.ink) sobre ela.
      final titulo = t.widget<Text>(find.text('Jiboia'));
      expect(_contraste(titulo.style!.color!, _topoDoDegrade(t)), greaterThanOrEqualTo(4.5));

      // Sem a opção, nada da luz.
      await t.pumpWidget(tela(luz: false));
      expect(find.byType(SsAmbientLight), findsNothing);
      expect(find.byKey(const ValueKey('ss-ambient-light')), findsNothing);
    });
  }

  group('SsHalo', () {
    testWidgets('no escuro desenha o halo, no claro não existe, e o filho não muda de tamanho', (t) async {
      const numero = Text('18', key: ValueKey('n'), style: TextStyle(fontSize: 40));
      await t.pumpWidget(_app(AppTheme.light, const Center(child: numero)));
      final sem = t.getSize(find.byKey(const ValueKey('n')));

      await t.pumpWidget(_app(AppTheme.light, const Center(child: SsHalo(child: numero))));
      expect(find.byKey(const ValueKey('ss-halo')), findsNothing);
      expect(t.getSize(find.byType(SsHalo)), sem);

      await t.pumpWidget(_app(AppTheme.dark, const Center(child: SsHalo(child: numero))));
      expect(find.byKey(const ValueKey('ss-halo')), findsOneWidget);
      expect(t.getSize(find.byType(SsHalo)), sem);
      expect(t.getSize(find.byKey(const ValueKey('n'))), sem);
    });

    testWidgets('SsHeroCard(halo: true) põe o halo no número grande só no escuro; sem a opção, nada', (t) async {
      const hero = SsHeroCard(label: 'Treinos', value: '18', halo: true);
      await t.pumpWidget(_app(AppTheme.dark, hero));
      expect(find.ancestor(of: find.text('18'), matching: find.byKey(const ValueKey('ss-halo'))), findsOneWidget);
      await t.pumpWidget(_app(AppTheme.light, hero));
      expect(find.byKey(const ValueKey('ss-halo')), findsNothing);
      await t.pumpWidget(_app(AppTheme.dark, const SsHeroCard(label: 'Treinos', value: '18')));
      expect(find.byType(SsHalo), findsNothing);
    });
  });
}
