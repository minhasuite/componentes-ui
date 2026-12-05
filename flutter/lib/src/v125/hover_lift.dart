// v1.25: hover com o mouse dos cards de painel tocáveis (SsStatCard e SsKpiCard com onTap), par do
// `.ss-kpi-card.is-link:hover` do web: sombra de hover ([AppShadows.hoverOf]) e subida de 2 px em
// [SsMotion.short], com o cursor de clique. Interno: não sai no pacote.
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../motion.dart';

/// Envolve um card tocável. [enabled] falso (card sem onTap) devolve o [child] como está.
/// Com movimento reduzido, só a sombra muda (sem subir).
class SsHoverLift extends StatefulWidget {
  const SsHoverLift({super.key, required this.child, required this.borderRadius, this.enabled = true});

  final Widget child;
  final BorderRadius borderRadius;
  final bool enabled;

  /// Quanto o card sobe com o mouse em cima.
  static const lift = 2.0;

  @override
  State<SsHoverLift> createState() => _SsHoverLiftState();
}

class _SsHoverLiftState extends State<SsHoverLift> {
  bool _hover = false;

  void _set(bool v) {
    if (_hover != v && mounted) setState(() => _hover = v);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    final sobe = _hover && !reduceMotion(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => _set(true),
      onExit: (_) => _set(false),
      child: AnimatedContainer(
        duration: SsMotion.short,
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, sobe ? -SsHoverLift.lift : 0, 0),
        // A sombra de hover fica por baixo do card (que segue com a dele): o card não muda por dentro.
        decoration: BoxDecoration(
          borderRadius: widget.borderRadius,
          boxShadow: _hover ? AppShadows.hoverOf(context) : const <BoxShadow>[],
        ),
        child: widget.child,
      ),
    );
  }
}
