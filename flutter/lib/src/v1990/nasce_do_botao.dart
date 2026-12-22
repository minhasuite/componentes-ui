// v1.99.0 (minhasuite/issues#350): o menu ⋮/+ (SsOverflowMenu) e o balão (SsPopover) nascem do botão e voltam para
// ele ao fechar. Interno: não sai no `componentes_ui.dart` (a API pública dos dois não muda).
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../motion.dart';

/// Onde o painel ficou em relação ao botão: se abriu para cima, se alinhou pelo fim, o x da seta (do balão), o
/// centro do botão e o tamanho do painel, tudo nas coordenadas do painel.
@immutable
class LugarAncora {
  const LugarAncora({
    required this.up,
    required this.arrowX,
    required this.end,
    this.center = Offset.zero,
    this.size = Size.zero,
  });

  final bool up;
  final double arrowX;
  final bool end;

  /// O centro do botão, relativo ao canto de cima à esquerda do painel.
  final Offset center;
  final Size size;

  @override
  bool operator ==(Object other) =>
      other is LugarAncora &&
      other.up == up &&
      other.arrowX == arrowX &&
      other.end == end &&
      other.center == center &&
      other.size == size;

  @override
  int get hashCode => Object.hash(up, arrowX, end, center, size);
}

/// Põe o painel junto do botão ([anchor], nas coordenadas da rota): embaixo (ou em cima com [preferUp]) e alinhado
/// pelo começo ou pelo fim ([end]); sem espaço do lado preferido, vira; sem espaço nenhum, fica dentro da tela.
/// Avisa em [onPlace] onde ficou (no quadro seguinte), para a seta e a origem da animação.
class AncoraLayout extends SingleChildLayoutDelegate {
  AncoraLayout({
    required this.anchor,
    required this.end,
    required this.padding,
    required this.onPlace,
    this.preferUp = false,
    this.gap = 10,
    this.margin = 12,
    this.arrowInset = 18,
  });

  final Rect anchor;
  final bool end;
  final bool preferUp;
  final EdgeInsets padding;
  final double gap;
  final double margin;
  final double arrowInset;
  final ValueNotifier<LugarAncora> onPlace;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => BoxConstraints.loose(
    Size(
      math.max(0, constraints.maxWidth - 2 * margin),
      math.max(0, constraints.maxHeight - padding.vertical - 2 * margin),
    ),
  );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    var x = end ? anchor.right - childSize.width : anchor.left;
    x = x.clamp(margin, math.max(margin, size.width - childSize.width - margin)).toDouble();
    final topo = padding.top + margin;
    final fundo = size.height - padding.bottom - margin;
    final cabeEmbaixo = anchor.bottom + gap + childSize.height <= fundo;
    final cabeEmCima = anchor.top - gap - childSize.height >= topo;
    final up = preferUp ? (cabeEmCima || !cabeEmbaixo) : (!cabeEmbaixo && cabeEmCima);
    var y = up ? anchor.top - gap - childSize.height : anchor.bottom + gap;
    y = y.clamp(topo, math.max(topo, fundo - childSize.height)).toDouble();
    final seta = (anchor.center.dx - x)
        .clamp(arrowInset, math.max(arrowInset, childSize.width - arrowInset))
        .toDouble();
    final l = LugarAncora(up: up, arrowX: seta, end: end, center: anchor.center - Offset(x, y), size: childSize);
    if (onPlace.value != l) WidgetsBinding.instance.addPostFrameCallback((_) => onPlace.value = l);
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(AncoraLayout old) =>
      old.anchor != anchor || old.end != end || old.preferUp != preferUp || old.padding != padding || old.gap != gap;
}

/// O painel cresce a partir de [origin] (coordenadas do painel: o centro do botão ou a ponta da seta) com a mola e
/// aparece junto (fade); ao fechar, encolhe de volta para ele e some. Escala inicial [NasceDoPonto.inicio]: tão pequena
/// que parece sair do botão, mas o fade junto não deixa o texto aparecer opaco e ilegível no meio.
class NasceDoPonto extends StatelessWidget {
  const NasceDoPonto({super.key, required this.animation, required this.origin, required this.child});

  /// Escala do painel no começo da entrada e no fim da saída.
  static const inicio = .2;

  final Animation<double> animation;
  final Offset origin;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Curvas aplicadas no builder, sem CurvedAnimation: criada aqui, cada rebuild deixaria um listener de status
    // pendurado no controller da rota até ela fechar.
    double curva(Curve entrada, double t) {
      if (t == 0 || t == 1) return t;
      return (animation.status == AnimationStatus.reverse ? SsMotion.exit : entrada).transform(t);
    }

    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final t = animation.value;
        final s = inicio + (1 - inicio) * curva(SsMotion.spring, t);
        return Opacity(
          opacity: curva(SsMotion.enter, t).clamp(0.0, 1.0),
          child: Transform(transform: Matrix4.diagonal3Values(s, s, 1), origin: origin, child: child),
        );
      },
    );
  }
}
