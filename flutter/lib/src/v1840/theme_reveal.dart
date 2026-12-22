// v1.84.0: a troca de tema claro ↔ escuro que se espalha em círculo a partir do toque (par do ss-theme do web,
// minhasuite/issues#334). O app envolve tudo com [SsThemeReveal] no `builder` do MaterialApp; o
// [SsAppearancePanel] e o seletor de tema do [SsMenuLayout] usam a revelação quando ela está acima deles.
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../motion.dart';

/// Revela o novo tema em círculo a partir de um ponto: captura a tela atual, aplica a troca e abre o tema novo
/// por baixo da captura num círculo que cresce da origem até o canto mais distante ([SsMotion.long],
/// [SsMotion.standard]). Com "Reduzir movimento", troca direto, sem captura.
///
/// ```dart
/// MaterialApp(
///   theme: c.theme(Brightness.light), darkTheme: c.theme(Brightness.dark), themeMode: c.value.themeMode,
///   builder: (context, child) => SsThemeReveal(child: child!),
/// )
/// ```
///
/// Para um botão próprio: `SsThemeReveal.maybeOf(context)?.revealFrom(context, change: () => ...)` (sem o
/// [SsThemeReveal] acima, chame a troca direto).
class SsThemeReveal extends StatefulWidget {
  const SsThemeReveal({super.key, required this.child});

  final Widget child;

  /// O estado do [SsThemeReveal] acima, ou `null` quando o app não tem a revelação.
  static SsThemeRevealState? maybeOf(BuildContext context) => context.findAncestorStateOfType<SsThemeRevealState>();

  @override
  State<SsThemeReveal> createState() => SsThemeRevealState();
}

class SsThemeRevealState extends State<SsThemeReveal> with SingleTickerProviderStateMixin {
  final _boundary = GlobalKey();
  late final AnimationController _anim = AnimationController(vsync: this, duration: SsMotion.long);
  late final Animation<double> _curve = CurvedAnimation(parent: _anim, curve: SsMotion.standard);
  ui.Image? _image;
  Offset _origin = Offset.zero;

  /// Há uma revelação na tela agora.
  bool get revealing => _image != null;

  /// Captura a tela, chama [change] (que troca o tema) e abre o tema novo em círculo a partir de [origin]
  /// (coordenadas globais). Com "Reduzir movimento", ou se a captura falhar, só chama [change]. Uma revelação
  /// nova no meio de outra recomeça da tela atual.
  Future<void> reveal({required Offset origin, required FutureOr<void> Function() change}) async {
    if (!mounted || reduceMotion(context)) {
      await change();
      return;
    }
    final image = _capture();
    if (image == null) {
      await change();
      return;
    }
    final box = context.findRenderObject() as RenderBox?;
    _clear();
    setState(() {
      _image = image;
      _origin = box != null && box.hasSize ? box.globalToLocal(origin) : origin;
    });
    // A captura já está por cima: a troca reconstrói o app por baixo dela.
    try {
      await change();
    } catch (_) {
      // Sem a troca não há o que revelar: tira a captura para não deixar a tela congelada.
      if (mounted && _image == image) setState(_clear);
      rethrow;
    }
    if (!mounted || _image != image) return;
    try {
      await _anim.forward(from: 0).orCancel;
    } on TickerCanceled {
      return;
    }
    if (mounted && _image == image) setState(_clear);
  }

  /// Atalho: a origem é o centro do widget de [target] (o botão tocado).
  Future<void> revealFrom(BuildContext target, {required FutureOr<void> Function() change}) {
    final box = target.findRenderObject() as RenderBox?;
    final origin = box != null && box.hasSize ? box.localToGlobal(box.size.center(Offset.zero)) : _center();
    return reveal(origin: origin, change: change);
  }

  Offset _center() {
    final box = context.findRenderObject() as RenderBox?;
    return box != null && box.hasSize ? box.localToGlobal(box.size.center(Offset.zero)) : Offset.zero;
  }

  ui.Image? _capture() {
    final boundary = _boundary.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary || !boundary.hasSize) return null;
    // Só no modo debug existe a pergunta (o toImageSync reprova uma camada ainda não pintada).
    var pending = false;
    assert(() {
      pending = boundary.debugNeedsPaint;
      return true;
    }());
    if (pending) return null;
    try {
      return boundary.toImageSync(pixelRatio: View.of(context).devicePixelRatio);
    } catch (_) {
      return null;
    }
  }

  /// Solta a captura (memória da GPU) sem pedir reconstrução.
  void _clear() {
    _image?.dispose();
    _image = null;
  }

  @override
  void dispose() {
    _anim.dispose();
    _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    return Stack(
      alignment: Alignment.topLeft,
      fit: StackFit.passthrough,
      children: [
        RepaintBoundary(key: _boundary, child: widget.child),
        if (image != null)
          Positioned.fill(
            // A captura do tema antigo, com um furo redondo que cresce e mostra o novo; não recebe toque.
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _curve,
                builder: (context, _) => ClipPath(
                  clipper: _HoleClipper(_origin, _curve.value),
                  child: RawImage(image: image, fit: BoxFit.fill, filterQuality: FilterQuality.none),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// A tela inteira menos o círculo de [origin] com o raio de [t] × a distância até o canto mais distante.
class _HoleClipper extends CustomClipper<Path> {
  const _HoleClipper(this.origin, this.t);

  final Offset origin;
  final double t;

  @override
  Path getClip(Size size) {
    final dx = math.max(origin.dx, size.width - origin.dx);
    final dy = math.max(origin.dy, size.height - origin.dy);
    final radius = math.sqrt(dx * dx + dy * dy) * t;
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addOval(Rect.fromCircle(center: origin, radius: radius));
  }

  @override
  bool shouldReclip(_HoleClipper old) => old.origin != origin || old.t != t;
}

/// O brilho que [mode] mostra agora, com o brilho do sistema para [ThemeMode.system].
Brightness ssBrightnessFor(BuildContext context, ThemeMode mode) => switch (mode) {
  ThemeMode.light => Brightness.light,
  ThemeMode.dark => Brightness.dark,
  ThemeMode.system => MediaQuery.platformBrightnessOf(context),
};

/// Interno (não exportado): a área de um seletor de tema que guarda onde foi o último toque e troca o tema
/// pela revelação quando há um [SsThemeReveal] acima. O [builder] recebe a função que o `onChanged` do seletor
/// chama com o modo novo; [change] aplica a troca de fato.
class ThemeRevealArea extends StatefulWidget {
  const ThemeRevealArea({super.key, required this.change, required this.builder});

  final void Function(ThemeMode mode) change;
  final Widget Function(BuildContext context, ValueChanged<ThemeMode> onChanged) builder;

  @override
  State<ThemeRevealArea> createState() => _ThemeRevealAreaState();
}

class _ThemeRevealAreaState extends State<ThemeRevealArea> {
  Offset? _tap;

  void _onChanged(ThemeMode mode) {
    final tap = _tap;
    _tap = null;
    final reveal = SsThemeReveal.maybeOf(context);
    // Sem a revelação, ou se o brilho na tela não muda (Sistema já no mesmo brilho): troca direto, como antes.
    if (reveal == null || ssBrightnessFor(context, mode) == Theme.of(context).brightness) {
      widget.change(mode);
      return;
    }
    if (tap != null) {
      reveal.reveal(origin: tap, change: () => widget.change(mode));
    } else {
      reveal.revealFrom(context, change: () => widget.change(mode));
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (e) => _tap = e.position,
    child: widget.builder(context, _onChanged),
  );
}
