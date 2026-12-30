// v1.123.0: o teste da tela inicial (ui-design 4b, minhasuite/issues#438), exportado só em `testing.dart`.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../ss_screen_header.dart' show SsSliverHeader;
import '../v10/tela.dart' show SsFab;
import 'hierarquia.dart' show SsHeroSlot;

/// Um modo do [ssHomeScreenCheck]: claro ou escuro, com o texto do sistema em 1,0 ou 1,6×.
class SsHomeMode {
  const SsHomeMode(this.brightness, this.textScale);

  final Brightness brightness;
  final double textScale;

  bool get dark => brightness == Brightness.dark;

  /// O tema do app para este modo (quem não segue o do sistema).
  ThemeMode get themeMode => dark ? ThemeMode.dark : ThemeMode.light;

  /// `claro-1-0`, `escuro-1-6`: o pedaço do nome do PNG.
  String get slug => '${dark ? 'escuro' : 'claro'}-${textScale.toStringAsFixed(1).replaceAll('.', '-')}';

  /// Os 4 modos da 4b: claro e escuro, cada um com texto 1,0 e 1,6×.
  static const all = [
    SsHomeMode(Brightness.light, 1),
    SsHomeMode(Brightness.light, 1.6),
    SsHomeMode(Brightness.dark, 1),
    SsHomeMode(Brightness.dark, 1.6),
  ];

  @override
  String toString() => slug;
}

const _shotKey = ValueKey('ss-home-shot');

Rect _rect(RenderBox b) => MatrixUtils.transformRect(b.getTransformTo(null), Offset.zero & b.size);

/// O que conta como "coisa na tela": texto, imagem, ícone e superfície desenhada (card, caixa, botão).
bool _conteudo(RenderObject o) =>
    o is RenderParagraph ||
    o is RenderImage ||
    o is RenderDecoratedBox ||
    o is RenderPhysicalShape ||
    o is RenderPhysicalModel;

/// Subárvore que não aparece (opacidade 0, fora do palco).
bool _invisivel(RenderObject o) =>
    (o is RenderOpacity && o.opacity == 0) ||
    (o is RenderAnimatedOpacity && o.opacity.value == 0) ||
    (o is RenderOffstage && o.offstage) ||
    (o is RenderSliverOpacity && o.opacity == 0);

String _nome(RenderObject o) {
  if (o is RenderParagraph) {
    final t = o.text.toPlainText().replaceAll('\n', ' ');
    return 'texto "${t.length > 40 ? '${t.substring(0, 40)}…' : t}"';
  }
  final dono = o.debugCreator is DebugCreator ? (o.debugCreator! as DebugCreator).element.widget : null;
  return '${o.runtimeType}${dono == null ? '' : ' (${dono.runtimeType})'}';
}

void _anda(RenderObject raiz, Set<RenderObject> pula, bool Function(RenderObject o) visita) {
  void v(RenderObject o) {
    if (pula.contains(o) || _invisivel(o)) return;
    if (visita(o)) return;
    o.visitChildren(v);
  }

  raiz.visitChildren(v);
}

/// (a) Confere que nada vem antes do [SsHeroSlot] na rolagem dele (fora o cabeçalho, o [SsSliverHeader]). O que
/// casar com [allowBeforeHero] (estado vazio, onboarding) pode vir antes. Devolve os problemas (vazio = passou).
List<String> ssHeroFirstProblems(WidgetTester tester, {Finder? allowBeforeHero, bool requireHero = true}) {
  final heroi = find.byType(SsHeroSlot);
  final achados = heroi.evaluate().toList();
  if (achados.isEmpty) return requireHero ? ['nenhum SsHeroSlot na tela (o herói precisa da marca)'] : const [];
  final caixa = achados.first.renderObject! as RenderBox;
  final topo = _rect(caixa).top;
  final vpAchado = find.ancestor(of: heroi.first, matching: find.byType(Viewport)).evaluate();
  if (vpAchado.isEmpty) return const [];
  final vp = vpAchado.first.renderObject! as RenderBox;
  final tela = _rect(vp);
  final pula = <RenderObject>{caixa};
  for (final e
      in find
          .descendant(of: find.byElementPredicate((x) => x == vpAchado.first), matching: find.byType(SsSliverHeader))
          .evaluate()) {
    pula.add(e.renderObject!);
  }
  if (allowBeforeHero != null) {
    for (final e in allowBeforeHero.evaluate()) {
      if (e.renderObject != null) pula.add(e.renderObject!);
    }
  }
  final acima = <RenderObject>{};
  for (RenderObject? p = caixa.parent; p != null; p = p.parent) {
    acima.add(p);
  }
  final problemas = <String>[];
  _anda(vp, pula, (o) {
    if (acima.contains(o) || !_conteudo(o) || o is! RenderBox || !o.hasSize) return false;
    final r = _rect(o);
    if (r.isEmpty || !r.overlaps(tela)) return false;
    if (r.top < topo - 0.5) {
      problemas.add('${_nome(o)} vem antes do herói (topo ${r.top.toStringAsFixed(0)} < ${topo.toStringAsFixed(0)})');
      return true;
    }
    return false;
  });
  return problemas;
}

/// (b) Confere que nenhuma coisa visível das rolagens verticais cruza o retângulo do [SsFab]. Sem o botão, nada a
/// conferir. Devolve os problemas (vazio = passou).
List<String> ssFabOverlapProblems(WidgetTester tester) {
  final fabs = find.byType(SsFab).evaluate().toList();
  if (fabs.isEmpty) return const [];
  final botao = _rect(fabs.first.renderObject! as RenderBox);
  final problemas = <String>[];
  final vistos = <RenderObject>{};
  for (final e in find.byType(Viewport).evaluate()) {
    final vp = e.renderObject! as RenderViewport;
    if (vp.axis != Axis.vertical) continue;
    // Rolagem de dentro de outra já foi andada pela de fora.
    var dentro = false;
    for (RenderObject? p = vp.parent; p != null; p = p.parent) {
      if (vistos.contains(p)) dentro = true;
    }
    vistos.add(vp);
    if (dentro) continue;
    final tela = _rect(vp);
    _anda(vp, const {}, (o) {
      if (!_conteudo(o) || o is! RenderBox || !o.hasSize) return false;
      final r = _rect(o).intersect(tela);
      if (r.isEmpty || r.width <= 0 || r.height <= 0) return false;
      final cruza = r.intersect(botao);
      if (cruza.width > 0.5 && cruza.height > 0.5) {
        problemas.add('${_nome(o)} fica sob o botão flutuante ($r × $botao)');
        return true;
      }
      return false;
    });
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

ScrollableState? _rolagem(WidgetTester tester) {
  final heroi = find.byType(SsHeroSlot);
  final Finder alvo = heroi.evaluate().isNotEmpty
      ? find.ancestor(of: heroi.first, matching: find.byType(Scrollable))
      : find.byWidgetPredicate((w) => w is Scrollable && axisDirectionToAxis(w.axisDirection) == Axis.vertical);
  final achados = alvo.evaluate();
  if (achados.isEmpty) return null;
  return (achados.first as StatefulElement).state as ScrollableState;
}

/// v1.123.0 (ui-design 4b): o teste da tela inicial de todo app. Monta a tela por [build] em cada um dos [modes]
/// (padrão: claro e escuro, cada um com texto 1,0 e 1,6×), num celular de [size], e confere em cada modo:
///
/// - (a) o primeiro bloco depois do cabeçalho é o [SsHeroSlot]; o que casar com [allowBeforeHero] (estado vazio,
///   onboarding) pode vir antes; sem herói na tela, reprova (a não ser com `requireHero: false`);
/// - (b) rolando até o fim, nada visível cruza o retângulo do [SsFab] (sem o botão, nada a conferir; com
///   `requireFab: true`, reprova sem ele);
/// - (c) com `SHOTS_DIR` (`--dart-define` ou variável de ambiente) ou [shotsDir], salva `<name>-<modo>.png` (o
///   topo) e `<name>-<modo>-fim.png` (o fim da rolagem).
///
/// O tema e o texto vêm do sistema de teste (`platformBrightnessTestValue` e `textScaleFactorTestValue`); o app que
/// não segue o tema do sistema usa o `mode.themeMode`. [prepare] roda depois de montar (ex.: ir para a rota do
/// Início). Fontes: carregue com `ssPreloadFonts()` no `flutter_test_config.dart`, como os outros testes.
///
/// ```dart
/// testWidgets('Início na 4b', (tester) async {
///   await ssHomeScreenCheck(tester, build: (mode) => MeuApp(themeMode: mode.themeMode), requireFab: true);
/// });
/// ```
Future<void> ssHomeScreenCheck(
  WidgetTester tester, {
  required FutureOr<Widget> Function(SsHomeMode mode) build,
  FutureOr<void> Function(SsHomeMode mode)? prepare,
  String name = 'inicio',
  Size size = const Size(390, 844),
  List<SsHomeMode> modes = SsHomeMode.all,
  Finder? allowBeforeHero,
  bool requireHero = true,
  bool requireFab = false,
  String? shotsDir,
}) async {
  const definido = String.fromEnvironment('SHOTS_DIR');
  final pasta = shotsDir ?? (definido.isNotEmpty ? definido : Platform.environment['SHOTS_DIR']);
  final problemas = <String>[];
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  for (final mode in modes) {
    tester.platformDispatcher.platformBrightnessTestValue = mode.brightness;
    tester.platformDispatcher.textScaleFactorTestValue = mode.textScale;
    await tester.pumpWidget(const SizedBox());
    final tela = await build(mode);
    await tester.pumpWidget(RepaintBoundary(key: _shotKey, child: tela));
    await _assenta(tester);
    if (prepare != null) {
      await prepare(mode);
      await _assenta(tester);
    }
    for (final p in ssHeroFirstProblems(tester, allowBeforeHero: allowBeforeHero, requireHero: requireHero)) {
      problemas.add('[$name $mode] $p');
    }
    if (pasta != null && pasta.isNotEmpty) await _salva(tester, pasta, '$name-${mode.slug}');
    final rolagem = _rolagem(tester);
    if (rolagem != null) {
      // O fim pode crescer quando a lista monta o resto: vai até ele de novo até parar.
      for (var i = 0; i < 4; i++) {
        final fim = rolagem.position.maxScrollExtent;
        rolagem.position.jumpTo(fim);
        await _assenta(tester);
        if (rolagem.position.maxScrollExtent == fim) break;
      }
    }
    if (requireFab && find.byType(SsFab).evaluate().isEmpty) problemas.add('[$name $mode] sem o SsFab na tela');
    for (final p in ssFabOverlapProblems(tester)) {
      problemas.add('[$name $mode] $p');
    }
    if (pasta != null && pasta.isNotEmpty) await _salva(tester, pasta, '$name-${mode.slug}-fim');
  }
  await tester.pumpWidget(const SizedBox());
  await _assenta(tester);
  if (problemas.isNotEmpty) fail('A tela inicial não segue a ui-design 4b:\n${problemas.join('\n')}');
}
