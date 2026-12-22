// v1.93.0 (minhasuite/issues#346): o ímã. Par do Stimulus `ss-magnet` do web (e do
// `Ss::ButtonComponent(magnet: true)`); no SsButton é o `magnetic: true`.
import 'package:flutter/gestures.dart' show PointerDeviceKind, PointerExitEvent, PointerHoverEvent;
import 'package:material_ui/material_ui.dart';

import '../motion.dart';

/// Puxa o [child] de leve na direção do mouse enquanto o cursor está sobre ele, até [maxOffset] px em cada eixo
/// (proporcional à distância do centro: no centro não anda, na borda anda o máximo). O cursor saiu: volta ao centro
/// com a mola ([SsMotion.bounce]).
///
/// **Onde usar:** o site e o botão principal da tela de entrada ("Começar →", "Criar conta"), uma peça por tela.
/// **Onde não usar:** telas de trabalho, listas, formulários e botão de largura toda (`expand`/`block`): ali o
/// movimento distrai e, no botão largo, passa da borda do contêiner.
///
/// - Só com mouse: no toque e na caneta não anda, e o toque chega ao [child] igual, sem atraso.
/// - A área de atração é o próprio [child] (sem área invisível em volta). O deslocamento é só desenho
///   (`Transform.translate` sem mexer no toque): o layout e a área de toque ficam onde estavam.
/// - Com "reduzir movimento" ou [enabled] falso fica parado: devolve o [child] sem `MouseRegion` nem `Transform`
///   (o estado do filho continua o mesmo ao ligar e desligar).
/// - Foco pelo teclado não move.
///
/// `SsMagnetic(child: SsButton(label: 'Começar', trailingIcon: Icons.arrow_forward, expand: false, onPressed: ...))`;
/// no botão, o atalho é `SsButton(magnetic: true)`, que já para quando desabilitado ou carregando.
class SsMagnetic extends StatefulWidget {
  const SsMagnetic({super.key, required this.child, this.enabled = true, this.maxOffset = 6});

  final Widget child;
  final bool enabled;

  /// Quanto anda no máximo, em px lógicos, em cada eixo.
  final double maxOffset;

  @override
  State<SsMagnetic> createState() => _SsMagneticState();
}

class _SsMagneticState extends State<SsMagnetic> with SingleTickerProviderStateMixin {
  // O filho fica sob a mesma chave com ou sem o ímã: ligar e desligar (carregando, reduzir movimento) não recria o
  // estado dele (o cruzamento do carregando do SsButton, o InkWell).
  final _filho = GlobalKey();
  Offset _alvo = Offset.zero;
  Offset _de = Offset.zero;
  late final _volta = AnimationController(vsync: this, duration: SsMotion.indicator, value: 1)
    ..addListener(() => setState(() {}));

  Offset get _pose => Offset.lerp(_de, _alvo, SsMotion.bounce.transform(_volta.value))!;

  @override
  void didUpdateWidget(SsMagnetic old) {
    super.didUpdateWidget(old);
    if (!widget.enabled) _zera();
  }

  @override
  void dispose() {
    _volta.dispose();
    super.dispose();
  }

  void _zera() {
    _volta.value = 1;
    _alvo = Offset.zero;
    _de = Offset.zero;
  }

  void _move(PointerHoverEvent e) {
    if (e.kind != PointerDeviceKind.mouse) return;
    final size = context.size;
    if (size == null || size.isEmpty) return;
    final m = widget.maxOffset;
    _volta.value = 1;
    setState(() {
      _alvo = Offset(
        ((e.localPosition.dx / size.width) * 2 - 1).clamp(-1.0, 1.0) * m,
        ((e.localPosition.dy / size.height) * 2 - 1).clamp(-1.0, 1.0) * m,
      );
      _de = _alvo;
    });
  }

  void _solta(PointerExitEvent _) {
    if (_pose == Offset.zero) return;
    _de = _pose;
    _alvo = Offset.zero;
    _volta.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final filho = KeyedSubtree(key: _filho, child: widget.child);
    if (!widget.enabled || reduceMotion(context)) return filho;
    return MouseRegion(
      onHover: _move,
      onExit: _solta,
      child: Transform.translate(offset: _pose, transformHitTests: false, child: filho),
    );
  }
}
