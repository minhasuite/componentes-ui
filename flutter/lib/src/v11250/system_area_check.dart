// v1.125.0: o teste das áreas do sistema (ui-design 6b, minhasuite/issues#462), exportado só em `testing.dart`.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'system_bars.dart' show SsSystemBars;

/// Um modo do [ssSystemAreaCheck]: claro ou escuro, com a navegação de 3 botões (48 dp) ou de gestos (24 dp).
class SsSystemAreaMode {
  const SsSystemAreaMode(this.brightness, this.nav);

  final Brightness brightness;

  /// Altura da barra de navegação do sistema (dp): 48 com 3 botões, 24 com gestos.
  final double nav;

  /// Altura da barra de status (dp).
  static const status = 24.0;

  bool get dark => brightness == Brightness.dark;
  bool get threeButton => nav >= SsSystemBars.threeButtonMin;

  /// O tema do app para este modo (quem não segue o do sistema).
  ThemeMode get themeMode => dark ? ThemeMode.dark : ThemeMode.light;

  /// `claro-3botoes`, `escuro-gestos`: o pedaço do nome do PNG.
  String get slug => '${dark ? 'escuro' : 'claro'}-${threeButton ? '3botoes' : 'gestos'}';

  static const all = [
    SsSystemAreaMode(Brightness.light, 48),
    SsSystemAreaMode(Brightness.light, 24),
    SsSystemAreaMode(Brightness.dark, 48),
    SsSystemAreaMode(Brightness.dark, 24),
  ];

  @override
  String toString() => slug;
}

const _shotKey = ValueKey('ss-system-area-shot');

Rect _rect(RenderBox b) => MatrixUtils.transformRect(b.getTransformTo(null), Offset.zero & b.size);

bool _invisivel(RenderObject o) =>
    (o is RenderOpacity && o.opacity == 0) ||
    (o is RenderAnimatedOpacity && o.opacity.value == 0) ||
    (o is RenderOffstage && o.offstage) ||
    (o is RenderSliverOpacity && o.opacity == 0);

/// Os textos visíveis (com o retângulo na tela) e o recorte de quem os contém.
List<(String, Rect)> _textos(WidgetTester tester) {
  final achados = <(String, Rect)>[];
  void visita(RenderObject o, Rect clip) {
    if (_invisivel(o)) return;
    var c = clip;
    if (o is RenderBox && o.hasSize && o.attached) {
      if (o is RenderClipRect || o is RenderClipRRect || o is RenderViewportBase) c = c.intersect(_rect(o));
      if (o is RenderParagraph) {
        final r = _rect(o).intersect(c);
        final texto = o.text.toPlainText().trim();
        if (r.width > 1 && r.height > 1 && texto.isNotEmpty) achados.add((texto, r));
        return;
      }
    }
    o.visitChildren((f) => visita(f, c));
  }

  for (final v in tester.binding.renderViews) {
    final tela = Offset.zero & v.size;
    v.visitChildren((f) => visita(f, tela));
  }
  return achados;
}

/// Textos que caem sob a barra de status (com [topo]) ou sob a de navegação (com [fundo]), na tela de [size].
List<String> ssSystemAreaProblems(
  WidgetTester tester, {
  required Size size,
  required double nav,
  bool topo = true,
  bool fundo = true,
  double status = SsSystemAreaMode.status,
}) {
  final problemas = <String>[];
  for (final (texto, r) in _textos(tester)) {
    final curto = texto.length > 40 ? '${texto.substring(0, 40)}…' : texto;
    if (topo && r.top < status - .5 && r.bottom > 0) {
      problemas.add('"$curto" sob a barra de status (topo ${r.top.toStringAsFixed(1)} < $status)');
    }
    if (fundo && r.bottom > size.height - nav + .5 && r.top < size.height) {
      problemas.add('"$curto" sob a barra de navegação (fim ${r.bottom.toStringAsFixed(1)} > ${size.height - nav})');
    }
  }
  return problemas;
}

Future<void> _assenta(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Future<void> _salva(WidgetTester tester, String pasta, String nome) async {
  final achado = find.byKey(_shotKey);
  if (achado.evaluate().isEmpty) return;
  final b = tester.renderObject<RenderRepaintBoundary>(achado);
  await tester.runAsync(() async {
    final img = await b.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(pasta).createSync(recursive: true);
    File('$pasta/$nome.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

ScrollableState? _rolagem(WidgetTester tester, Finder? scrollable) {
  final alvo =
      scrollable ??
      find.byWidgetPredicate((w) => w is Scrollable && axisDirectionToAxis(w.axisDirection) == Axis.vertical);
  // A maior rolagem vertical (a lista da tela, não um campo de várias linhas).
  ScrollableState? melhor;
  var area = 0.0;
  for (final e in alvo.evaluate()) {
    final s = (e as StatefulElement).state as ScrollableState;
    final box = s.context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) continue;
    final a = box.size.width * box.size.height;
    if (a > area) (melhor, area) = (s, a);
  }
  return melhor;
}

/// v1.125.0 (ui-design 6b): o teste das áreas do sistema de todo app. Monta a tela por [build] em cada um dos
/// [modes] (padrão: claro e escuro, cada um com 3 botões e com gestos), num celular de [size] com a barra de status
/// de 24 e a de navegação do modo (pelo `tester.view.viewPadding`), e confere:
///
/// - (a) o app passa pelo `SsSystemBars` (no `builder:` do `MaterialApp`);
/// - (b) no topo, nenhum texto sob a barra de status; rolando até o fim (com [scroll]), nenhum texto sob a barra
///   de navegação (o último item da lista acima dela). Sem rolagem (o login), as duas na mesma tela;
/// - (c) com `SHOTS_DIR` (`--dart-define` ou ambiente) ou [shotsDir], salva `<name>-<modo>.png` (o topo) e, com
///   rolagem, `<name>-<modo>-fim.png`.
///
/// O tema vem do `platformBrightnessTestValue`; o app que não segue o do sistema usa o `mode.themeMode`. [prepare]
/// roda depois de montar (ex.: ir para a rota). [scrollable] escolhe a rolagem (padrão: a maior vertical).
///
/// ```dart
/// testWidgets('áreas do sistema: lançamentos', (tester) async {
///   await ssSystemAreaCheck(tester, name: 'lancamentos', build: (mode) => MeuApp(themeMode: mode.themeMode),
///       prepare: (_) async => router.go('/lancamentos'));
/// });
/// ```
Future<void> ssSystemAreaCheck(
  WidgetTester tester, {
  required FutureOr<Widget> Function(SsSystemAreaMode mode) build,
  FutureOr<void> Function(SsSystemAreaMode mode)? prepare,
  String name = 'tela',
  Size size = const Size(390, 844),
  List<SsSystemAreaMode> modes = SsSystemAreaMode.all,
  bool scroll = true,
  Finder? scrollable,
  bool requireSystemBars = true,
  String? shotsDir,
}) async {
  const definido = String.fromEnvironment('SHOTS_DIR');
  final pasta = shotsDir ?? (definido.isNotEmpty ? definido : Platform.environment['SHOTS_DIR']);
  final problemas = <String>[];
  const dpr = 2.0;
  tester.view.physicalSize = size * dpr;
  tester.view.devicePixelRatio = dpr;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  for (final mode in modes) {
    final p = FakeViewPadding(top: SsSystemAreaMode.status * dpr, bottom: mode.nav * dpr);
    tester.view.padding = p;
    tester.view.viewPadding = p;
    tester.platformDispatcher.platformBrightnessTestValue = mode.brightness;
    await tester.pumpWidget(const SizedBox());
    final tela = await build(mode);
    await tester.pumpWidget(RepaintBoundary(key: _shotKey, child: tela));
    await _assenta(tester);
    if (prepare != null) {
      await prepare(mode);
      await _assenta(tester);
    }
    if (requireSystemBars && find.byType(SsSystemBars).evaluate().isEmpty) {
      problemas.add('[$name $mode] sem o SsSystemBars (no builder: do MaterialApp)');
    }
    final rolagem = scroll ? _rolagem(tester, scrollable) : null;
    final rola = rolagem != null && rolagem.position.maxScrollExtent > 0;
    for (final x in ssSystemAreaProblems(tester, size: size, nav: mode.nav, fundo: !rola)) {
      problemas.add('[$name $mode] $x');
    }
    if (pasta != null && pasta.isNotEmpty) await _salva(tester, pasta, '$name-${mode.slug}');
    if (rola) {
      // O fim pode crescer quando a lista monta o resto: vai até ele de novo até parar.
      for (var i = 0; i < 6; i++) {
        final fim = rolagem.position.maxScrollExtent;
        rolagem.position.jumpTo(fim);
        await _assenta(tester);
        if (rolagem.position.maxScrollExtent == fim) break;
      }
      for (final x in ssSystemAreaProblems(tester, size: size, nav: mode.nav, topo: false)) {
        problemas.add('[$name $mode fim] $x');
      }
      if (pasta != null && pasta.isNotEmpty) await _salva(tester, pasta, '$name-${mode.slug}-fim');
    }
  }
  await tester.pumpWidget(const SizedBox());
  await _assenta(tester);
  if (problemas.isNotEmpty) fail('A tela não respeita as áreas do sistema (ui-design 6b):\n${problemas.join('\n')}');
}
