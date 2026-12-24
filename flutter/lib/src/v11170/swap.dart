// v1.117.0 · troca de conteúdo com efeito (par do Ss::SwapComponent / ss-swap), minhasuite/issues#409.
import 'package:material_ui/material_ui.dart';

import '../motion.dart';

/// Monta o filho na troca. [animation] vai de 0 a 1 em quem entra e de 1 a 0 em quem sai; [incoming] diz qual
/// dos dois é este filho (o deslize usa para mandar o que sai para o outro lado).
typedef SsSwapBuilder = Widget Function(Widget child, Animation<double> animation, bool incoming);

/// Um efeito de troca do [SsSwap]: como desenhar quem entra e quem sai, e em quanto tempo (um token do
/// [SsMotion]). Efeito novo é uma entrada no [SsSwapEffects.register], sem mexer no [SsSwap].
@immutable
class SsSwapEffect {
  const SsSwapEffect({required this.builder, this.duration = SsMotion.long});

  final SsSwapBuilder builder;
  final Duration duration;
}

/// O registro dos efeitos de troca (aberto/fechado): `none`, `fade`, `slide` e `zoom` vêm de fábrica, o produto
/// acrescenta com [register]. O mesmo nome vale nos dois lados (`Ss::SwapComponent.effects` e o `ss-swap` do web).
abstract final class SsSwapEffects {
  /// Sem efeito: a troca é na hora.
  static const String none = 'none';
  static const String fade = 'fade';
  static const String slide = 'slide';
  static const String zoom = 'zoom';

  static final Map<String, SsSwapEffect> _registry = {
    none: SsSwapEffect(duration: Duration.zero, builder: (child, a, incoming) => child),
    fade: SsSwapEffect(
      duration: SsMotion.medium,
      builder: (child, a, _) => FadeTransition(opacity: a, child: child),
    ),
    // Quem entra vem da direita; quem sai vai para a esquerda (a animação de quem sai corre de 1 a 0).
    slide: SsSwapEffect(
      builder: (child, a, incoming) => SlideTransition(
        position: Tween(begin: Offset(incoming ? 1 : -1, 0), end: Offset.zero).animate(a),
        child: child,
      ),
    ),
    // Quem entra cresce de .92 com o fade; quem sai cresce até 1,08 sumindo.
    zoom: SsSwapEffect(
      builder: (child, a, incoming) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
          scale: Tween(begin: incoming ? .92 : 1.08, end: 1.0).animate(a),
          child: child,
        ),
      ),
    ),
  };

  /// Os nomes registrados, na ordem em que entraram.
  static List<String> get names => List.unmodifiable(_registry.keys);

  static bool has(String? name) => name != null && _registry.containsKey(name);

  /// O efeito do nome; desconhecido ou nulo = [none].
  static SsSwapEffect of(String? name) => _registry[name] ?? _registry[none]!;

  /// Acrescenta (ou troca) um efeito pelo nome.
  static void register(String name, SsSwapEffect effect) => _registry[name] = effect;

  /// Tira um efeito que o produto registrou (os quatro de fábrica ficam).
  static void unregister(String name) {
    if (const {none, fade, slide, zoom}.contains(name)) return;
    _registry.remove(name);
  }
}

/// Troca de conteúdo com efeito (v1.117.0): o [child] novo (com outra `key`) entra com o efeito [effect] do
/// [SsSwapEffects] e o de antes sai; terminada a troca, o de antes sai da árvore (o `dispose` dele roda, e uma
/// câmera ao vivo nele fecha). Efeito desconhecido ou Reduzir movimento (`MediaQuery.disableAnimations`) = `none`.
/// Durante a troca os dois ficam empilhados, do tamanho de quem entra, e só quem entra recebe toque e leitor de
/// tela.
///
/// ```dart
/// SsSwap(effect: 'slide', child: KeyedSubtree(key: ValueKey(passo), child: painel))
/// ```
class SsSwap extends StatelessWidget {
  const SsSwap({
    super.key,
    required this.child,
    this.effect = SsSwapEffects.fade,
    this.duration,
    this.alignment = Alignment.topCenter,
  });

  final Widget child;

  /// Nome no registro ([SsSwapEffects]).
  final String effect;

  /// Troca o tempo do efeito (use um token do [SsMotion]); nulo = o do efeito.
  final Duration? duration;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final e = reduceMotion(context) ? SsSwapEffects.of(SsSwapEffects.none) : SsSwapEffects.of(effect);
    final d = e.duration == Duration.zero ? Duration.zero : (duration ?? e.duration);
    final current = child.key;
    return AnimatedSwitcher(
      duration: d,
      switchInCurve: SsMotion.enter,
      switchOutCurve: SsMotion.exit,
      // A mesma moldura (com a key do filho) em quem entra e em quem sai: o filho que passa a sair não troca de
      // lugar na árvore e não perde o estado no meio da troca.
      layoutBuilder: (now, previous) => Stack(
        alignment: alignment,
        clipBehavior: Clip.hardEdge,
        children: [for (final p in previous) _layer(p, false), ?_layerOrNull(now)],
      ),
      transitionBuilder: (c, a) => e.builder(c, a, c.key == current),
      child: child,
    );
  }

  Widget? _layerOrNull(Widget? c) => c == null ? null : _layer(c, true);

  static Widget _layer(Widget c, bool live) => IgnorePointer(
    key: c.key,
    ignoring: !live,
    child: ExcludeSemantics(excluding: !live, child: c),
  );
}
