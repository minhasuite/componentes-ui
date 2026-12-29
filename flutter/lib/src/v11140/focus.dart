import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';

/// v1.114.0: as teclas do OK: o centro do D-pad da TV (`DPAD_CENTER` = [LogicalKeyboardKey.select]), o Enter e o
/// Enter do teclado numérico. O Flutter já liga as três ao [ActivateIntent]; o [SsFocusRing] só as lê para o
/// "segurar o OK".
final Set<LogicalKeyboardKey> ssOkKeys = {
  LogicalKeyboardKey.select,
  LogicalKeyboardKey.enter,
  LogicalKeyboardKey.numpadEnter,
};

/// v1.114.0: quanto segurar o OK para valer como toque longo (o mesmo do dedo: 500 ms).
const Duration ssOkHold = Duration(milliseconds: 500);

/// v1.114.0: o foco está sendo dado pelo teclado ou pelo D-pad ([FocusHighlightMode.traditional]). No toque
/// (o padrão do celular) o anel nunca aparece; a primeira tecla troca o modo, o primeiro toque destroca.
bool ssFocusVisible() => FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

/// v1.114.0: o anel do controle com foco pelo teclado ou pelo controle remoto da TV, e o "segurar o OK".
///
/// Passivo: não pega foco. Desenha o anel na cor [SsColors.focusRing] (≥ 3:1 sobre a página, a superfície e o
/// campo nos três modos e em qualquer marca), 2 px por fora da peça, quando o foco está nela ou num filho e o
/// modo é o tradicional ([ssFocusVisible]). Com [focusNode], só quando esse nó é o foco (a peça com um botão
/// dentro, como a bolha do [SsDeviceTile], não acende inteira).
///
/// Com [onLongPress], segurar o OK por [ssOkHold] chama o [onLongPress]; soltar antes aciona a peça: [onActivate]
/// ou, sem ele, o [ActivateIntent] do foco (o `InkWell` de dentro).
///
/// As peças `Ss*` que recebem foco já vêm com ele (SsButton, SsIconButton, SsTextField, SsListItem, SsDeviceTile,
/// SsFilterChip, SsCard com onTap, abas, trilho e menu lateral, e tudo montado no [SsPressable] com toque).
/// Use direto só numa peça nova que não passa por elas.
class SsFocusRing extends StatefulWidget {
  const SsFocusRing({
    super.key,
    required this.child,
    this.radius = const BorderRadius.all(Radius.circular(AppRadius.field)),
    this.circle = false,
    this.focusNode,
    this.onLongPress,
    this.onActivate,
    this.enabled = true,
    this.color,
    this.inside = false,
    this.ring = true,
  });

  final Widget child;

  /// Desenha o anel por dentro da peça (o segmento de um grupo cortado pelo canto do grupo).
  final bool inside;

  /// v1.119.0: falso, sem desenhar o anel (o segurar o OK continua); quem contém a peça desenha o dele.
  final bool ring;

  /// Cor do anel sobre um fundo que não é a página nem a superfície (o trilho na cor da marca usa
  /// `AppColors.onDark`). Nula: [SsColors.focusRing].
  final Color? color;

  /// Canto da peça (o anel segue com 2 px a mais).
  final BorderRadius radius;

  /// Peça redonda (botão de ícone): o anel é um círculo.
  final bool circle;

  /// O nó que conta como "a peça com foco". Nulo: qualquer foco dentro.
  final FocusNode? focusNode;

  /// Segurar o OK. Nulo: o OK fica com o padrão do Flutter (aciona ao apertar).
  final VoidCallback? onLongPress;

  /// Soltar o OK antes do [ssOkHold], quando há [onLongPress]. Nulo: o [ActivateIntent] do foco.
  final VoidCallback? onActivate;

  /// Falso: sem anel e sem o segurar.
  final bool enabled;

  @override
  State<SsFocusRing> createState() => _SsFocusRingState();
}

class _SsFocusRingState extends State<SsFocusRing> {
  bool _focused = false;
  bool _down = false;
  bool _held = false;
  Timer? _hold;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_mode);
    widget.focusNode?.addListener(_node);
  }

  @override
  void didUpdateWidget(SsFocusRing old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      old.focusNode?.removeListener(_node);
      widget.focusNode?.addListener(_node);
      _node();
    }
  }

  @override
  void dispose() {
    _hold?.cancel();
    FocusManager.instance.removeHighlightModeListener(_mode);
    widget.focusNode?.removeListener(_node);
    super.dispose();
  }

  void _mode(FocusHighlightMode _) {
    if (mounted && _focused) setState(() {});
  }

  void _node() {
    final v = widget.focusNode?.hasPrimaryFocus ?? false;
    if (mounted && v != _focused) setState(() => _focused = v);
  }

  void _any(bool v) {
    if (widget.focusNode != null || v == _focused) return;
    setState(() => _focused = v);
  }

  KeyEventResult _key(FocusNode _, KeyEvent e) {
    if (!widget.enabled || widget.onLongPress == null || !ssOkKeys.contains(e.logicalKey)) {
      return KeyEventResult.ignored;
    }
    if (widget.focusNode != null && !widget.focusNode!.hasPrimaryFocus) return KeyEventResult.ignored;
    switch (e) {
      case KeyDownEvent():
        _down = true;
        _held = false;
        _hold?.cancel();
        _hold = Timer(ssOkHold, () {
          _held = true;
          if (mounted) widget.onLongPress?.call();
        });
      case KeyRepeatEvent():
        break;
      case KeyUpEvent():
        if (!_down) return KeyEventResult.ignored;
        _down = false;
        _hold?.cancel();
        if (!_held) _activate();
    }
    return KeyEventResult.handled;
  }

  void _activate() {
    if (widget.onActivate != null) return widget.onActivate!();
    final ctx = FocusManager.instance.primaryFocus?.context;
    if (ctx != null) Actions.maybeInvoke(ctx, const ActivateIntent());
  }

  @override
  Widget build(BuildContext context) {
    final show = widget.ring && widget.enabled && _focused && ssFocusVisible();
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onFocusChange: _any,
      onKeyEvent: _key,
      child: CustomPaint(
        foregroundPainter: show
            ? _RingPainter(widget.color ?? SsColors.of(context).focusRing, widget.radius, widget.circle, widget.inside)
            : null,
        child: widget.child,
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.color, this.radius, this.circle, [this.inside = false]);

  final Color color;
  final BorderRadius radius;
  final bool circle;
  final bool inside;

  /// Largura do anel e a folga entre ele e a peça.
  static const width = 3.0, gap = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    final out = inside ? -width / 2 : gap + width / 2;
    final rect = (Offset.zero & size).inflate(out);
    if (circle) {
      canvas.drawCircle(rect.center, rect.shortestSide / 2, paint);
      return;
    }
    final r = radius.resolve(TextDirection.ltr);
    Radius grow(Radius x) => Radius.elliptical(math.max(0, x.x + out), math.max(0, x.y + out));
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        rect,
        topLeft: grow(r.topLeft),
        topRight: grow(r.topRight),
        bottomLeft: grow(r.bottomLeft),
        bottomRight: grow(r.bottomRight),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.color != color || old.radius != radius || old.circle != circle || old.inside != inside;
}

/// v1.114.0: o Voltar do controle remoto e do teclado (a tecla `goBack` do Android, `BACK` do D-pad) passa pelo
/// mesmo caminho do voltar do sistema (`handlePopRoute`: diálogo e folha fecham, `PopScope` decide e, sem nada
/// para fechar, o app sai). Ponha uma vez em volta do `Navigator` (`MaterialApp(builder:)`). Trata a tecla
/// inteira (apertar e soltar), para o Android não repetir o voltar ao soltar.
class SsBackKey extends StatelessWidget {
  const SsBackKey({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    includeSemantics: false,
    onKeyEvent: (_, e) {
      if (e.logicalKey != LogicalKeyboardKey.goBack) return KeyEventResult.ignored;
      // O mesmo caminho do voltar do sistema (o `popRoute` do canal de navegação), que não tem API pública.
      // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
      if (e is KeyDownEvent) WidgetsBinding.instance.handlePopRoute();
      return KeyEventResult.handled;
    },
    child: child,
  );
}

/// v1.114.0 (interno): dá foco, o [ActivateIntent] do OK/Enter e o anel a uma peça montada num `GestureDetector`
/// que não passa pelo [SsPressable] (a chave do [SsSwitch]). [enabled] falso: fora do foco.
class SsFocusTarget extends StatefulWidget {
  const SsFocusTarget({
    super.key,
    required this.child,
    required this.onActivate,
    this.enabled = true,
    this.radius = const BorderRadius.all(Radius.circular(AppRadius.field)),
  });

  final Widget child;
  final VoidCallback onActivate;
  final bool enabled;
  final BorderRadius radius;

  @override
  State<SsFocusTarget> createState() => _SsFocusTargetState();
}

class _SsFocusTargetState extends State<SsFocusTarget> {
  final _node = FocusNode(debugLabel: 'SsFocusTarget');

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SsFocusRing(
    radius: widget.radius,
    focusNode: _node,
    enabled: widget.enabled,
    child: FocusableActionDetector(
      focusNode: _node,
      enabled: widget.enabled,
      includeFocusSemantics: false,
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onActivate()),
        ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(onInvoke: (_) => widget.onActivate()),
      },
      child: widget.child,
    ),
  );
}
