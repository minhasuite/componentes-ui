import 'package:material_ui/material_ui.dart';

/// v1.116.0: o D-pad sai de uma área pela borda e chega a uma peça de fora dela.
///
/// O Flutter para a seta na borda da rota (o escopo de foco de cada aba do `go_router` não passa ao de fora), e uma
/// peça da casca por cima das abas (o botão de sair do canto do quiosque) nunca recebe o foco pelo controle. Em volta
/// da área, o [SsFocusEdge] tenta a seta como sempre; se nada dentro está naquela direção, o foco vai ao alvo de
/// [targets] (o `focusNode` da peça de fora). Seta dentro de um campo de texto fica com o campo.
///
/// `SsFocusEdge(targets: {TraversalDirection.down: sair, TraversalDirection.left: sair}, child: abas)`
class SsFocusEdge extends StatelessWidget {
  const SsFocusEdge({super.key, required this.targets, required this.child});

  final Map<TraversalDirection, FocusNode> targets;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Actions(actions: <Type, Action<Intent>>{DirectionalFocusIntent: _EdgeAction(targets)}, child: child);
}

class _EdgeAction extends Action<DirectionalFocusIntent> {
  _EdgeAction(this.targets);

  final Map<TraversalDirection, FocusNode> targets;

  @override
  void invoke(DirectionalFocusIntent intent) {
    final primary = FocusManager.instance.primaryFocus;
    if (primary == null) return;
    if (intent.ignoreTextFields && primary.context?.widget is EditableText) return;
    if (primary.focusInDirection(intent.direction)) return;
    final target = targets[intent.direction];
    if (target == null || target == primary || target.context == null || !target.canRequestFocus) return;
    target.requestFocus();
  }
}
