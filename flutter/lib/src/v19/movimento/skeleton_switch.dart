// v1.9 · movimento: o skeleton que vira conteúdo. O SsAsyncBody usa esta troca em vez de trocar seco (o
// SsAsyncSliver usa o SsSliverEntrance, mais abaixo).
// v1.95.0 · saindo do esqueleto, o conteúdo se revela com uma varredura (SsSkeletonReveal.sweep, o padrão; par do
// ss-skeleton da gem com reveal "sweep" e da classe .ss-skel-reveal).
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../motion.dart';

/// Como o conteúdo aparece quando sai do esqueleto ([SsSkeletonSwitch.reveal], [SsAsyncBody.reveal]).
enum SsSkeletonReveal {
  /// Varredura da esquerda para a direita (da direita em RTL), com borda suave: o padrão desde a v1.95.0.
  sweep,

  /// O crossfade com a subida curta de antes da v1.95.0.
  fade,
}

/// Troca de estado (carregando → dado, erro → dado) sem trocar seco. [stateKey] diz qual estado é: o mesmo
/// estado com dado novo (revalidou) não anima. Com menos movimento, troca direto.
///
/// v1.95.0: quando quem sai é o esqueleto ([skeletonKey], padrão `'carregando'`, a chave do [SsAsyncBody]), o
/// conteúdo que chega (dado ou vazio) se revela com uma varredura ([SsSweepReveal]: [SsMotion.medium],
/// [SsMotion.enter], do começo para o fim da linha) enquanto o esqueleto esmaece no mesmo ritmo. As outras trocas
/// (erro → dado, dado → vazio) e `reveal: SsSkeletonReveal.fade` fazem o crossfade com a subida curta de antes
/// ([ssContentEntrance]). Quem sai fica fora da semântica (o leitor de tela não anuncia de novo o esqueleto). No fim
/// não sobra máscara: o filho pinta direto, na mesma árvore (o estado dele não se perde).
///
/// O layout é o do filho: os estados ficam empilhados só durante a troca, cada um com as
/// restrições do pai (como se estivesse sozinho).
///
/// `SsSkeletonSwitch(stateKey: carregando ? 'carregando' : 'dado', child: carregando ? const SkeletonList() : Lista(l))`
class SsSkeletonSwitch extends StatefulWidget {
  const SsSkeletonSwitch({
    super.key,
    required this.stateKey,
    required this.child,
    this.duration = SsMotion.medium,
    this.skeletonKey = 'carregando',
    this.reveal = SsSkeletonReveal.sweep,
  });

  final Object stateKey;
  final Widget child;
  final Duration duration;

  /// O [stateKey] do esqueleto: a varredura só vale saindo dele.
  final Object skeletonKey;

  /// [SsSkeletonReveal.sweep] (padrão) ou [SsSkeletonReveal.fade] (o crossfade de antes).
  final SsSkeletonReveal reveal;

  @override
  State<SsSkeletonSwitch> createState() => _SsSkeletonSwitchState();
}

class _SsSkeletonSwitchState extends State<SsSkeletonSwitch> {
  /// O estado que entrou saindo do esqueleto (o que se revela com a varredura); nulo nas outras trocas.
  Object? _varre;

  @override
  void didUpdateWidget(SsSkeletonSwitch old) {
    super.didUpdateWidget(old);
    if (old.stateKey != widget.stateKey) {
      _varre = old.stateKey == widget.skeletonKey && widget.reveal == SsSkeletonReveal.sweep ? widget.stateKey : null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduzido = reduceMotion(context);
    final filho = KeyedSubtree(key: ValueKey<Object>(widget.stateKey), child: widget.child);
    return AnimatedSwitcher(
      duration: reduzido ? Duration.zero : widget.duration,
      switchInCurve: SsMotion.enter,
      switchOutCurve: SsMotion.exit,
      layoutBuilder: (atual, anteriores) =>
          Stack(fit: StackFit.passthrough, alignment: AlignmentDirectional.topStart, children: [...anteriores, ?atual]),
      transitionBuilder: (child, animation) =>
          _troca(child, animation, varre: !reduzido && _varre != null && child.key == ValueKey<Object>(_varre!)),
      child: filho,
    );
  }
}

/// A mesma estrutura para todo estado (o estado do filho não se perde se o modo muda no meio): esmaecer, subir,
/// varrer e, saindo, fora da semântica. Com [varre], quem entra não esmaece nem sobe: só a varredura anda.
Widget _troca(Widget child, Animation<double> animation, {required bool varre}) => FadeTransition(
  opacity: varre ? kAlwaysCompleteAnimation : animation,
  child: AnimatedBuilder(
    animation: animation,
    builder: (_, filho) {
      final saindo = animation.status == AnimationStatus.reverse;
      return ExcludeSemantics(
        excluding: saindo,
        child: Transform.translate(
          offset: Offset(0, varre || saindo ? 0 : (1 - animation.value) * SsMotion.distMedium),
          child: SsSweepReveal(progress: varre && !saindo ? animation.value : 1, child: filho),
        ),
      );
    },
    child: child,
  ),
);

/// Revela o [child] com uma varredura em gradiente: [progress] 0 = nada à vista, 1 = tudo. A máscara mexe só no alfa
/// (sem cor: serve no claro, no escuro e no OLED) e começa em `AlignmentDirectional.centerStart` (em RTL, entra pela
/// direita), com uma borda suave de [edge] da largura. É o mesmo `ShaderMaskLayer` do `ShaderMask`, mas só enquanto
/// [progress] < 1: no fim o filho pinta direto, sem camada nem máscara, e sem trocar de lugar na árvore.
class SsSweepReveal extends SingleChildRenderObjectWidget {
  const SsSweepReveal({super.key, required this.progress, this.edge = .3, super.child});

  final double progress;

  /// Largura da borda suave, em fração da largura do filho.
  final double edge;

  @override
  RenderSsSweepReveal createRenderObject(BuildContext context) => RenderSsSweepReveal(
    progress: progress,
    edge: edge,
    textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
  );

  @override
  void updateRenderObject(BuildContext context, RenderSsSweepReveal renderObject) => renderObject
    ..progress = progress
    ..edge = edge
    ..textDirection = Directionality.maybeOf(context) ?? TextDirection.ltr;
}

/// O render do [SsSweepReveal]. [masking] diz se a máscara está ligada (falso com o progresso completo).
class RenderSsSweepReveal extends RenderProxyBox {
  RenderSsSweepReveal({required double progress, required double edge, required TextDirection textDirection})
    : _progress = progress.clamp(0.0, 1.0),
      // ignore: prefer_initializing_formals
      _edge = edge,
      // ignore: prefer_initializing_formals
      _textDirection = textDirection;

  double _progress;
  double get progress => _progress;
  set progress(double v) {
    v = v.clamp(0.0, 1.0);
    if (v == _progress) return;
    final antes = masking;
    _progress = v;
    if (antes != masking) markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  double _edge;
  set edge(double v) {
    if (v == _edge) return;
    _edge = v;
    markNeedsPaint();
  }

  TextDirection _textDirection;
  TextDirection get textDirection => _textDirection;
  set textDirection(TextDirection v) {
    if (v == _textDirection) return;
    _textDirection = v;
    markNeedsPaint();
  }

  bool get masking => child != null && _progress < 1;

  @override
  bool get alwaysNeedsCompositing => masking;

  @override
  ShaderMaskLayer? get layer => super.layer as ShaderMaskLayer?;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) return;
    if (!masking) {
      layer = null;
      context.paintChild(child!, offset);
      return;
    }
    final rect = Offset.zero & size;
    final frente = _progress * (1 + _edge);
    final shader = LinearGradient(
      begin: AlignmentDirectional.centerStart,
      end: AlignmentDirectional.centerEnd,
      colors: const [Colors.black, Colors.black, Colors.transparent, Colors.transparent],
      stops: [0, (frente - _edge).clamp(0.0, 1.0), frente.clamp(0.0, 1.0), 1],
    ).createShader(rect, textDirection: _textDirection);
    layer ??= ShaderMaskLayer();
    layer!
      ..shader = shader
      ..maskRect = offset & size
      ..blendMode = BlendMode.dstIn;
    context.pushLayer(layer!, super.paint, offset);
  }
}

/// A transição da troca: aparece e sobe [SsMotion.distMedium]; quem sai só esmaece (a mesma
/// estrutura nos dois sentidos, para o estado do filho não se perder no meio).
Widget ssContentEntrance(Widget child, Animation<double> animation) => FadeTransition(
  opacity: animation,
  child: AnimatedBuilder(
    animation: animation,
    builder: (_, filho) => Transform.translate(
      offset: Offset(0, animation.status == AnimationStatus.reverse ? 0 : (1 - animation.value) * SsMotion.distMedium),
      child: filho,
    ),
    child: child,
  ),
);

/// O mesmo para sliver: o conteúdo entra esmaecendo quando [play] (o sliver não sobe: mudar a
/// posição dele mexeria na rolagem). Usado pelo [SsAsyncSliver] quando o dado chega depois do
/// skeleton.
class SsSliverEntrance extends StatefulWidget {
  const SsSliverEntrance({super.key, required this.sliver, this.play = true, this.duration = SsMotion.medium});

  final Widget sliver;
  final bool play;
  final Duration duration;

  @override
  State<SsSliverEntrance> createState() => _SsSliverEntranceState();
}

class _SsSliverEntranceState extends State<SsSliverEntrance> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: widget.duration, value: widget.play ? 0 : 1);
  late final _t = CurvedAnimation(parent: _c, curve: SsMotion.enter);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.value < 1 && !_c.isAnimating) {
      if (reduceMotion(context)) {
        _c.value = 1;
      } else {
        _c.forward();
      }
    }
  }

  @override
  void dispose() {
    _t.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SliverFadeTransition(opacity: _t, sliver: widget.sliver);
}
