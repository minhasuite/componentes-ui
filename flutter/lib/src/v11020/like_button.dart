// v1.102.0 (minhasuite/issues#353): botão de curtir/favoritar com o coração que enche como líquido.
// Par do Ss::LikeButtonComponent (ss-like-button + v11020_like_web.css), com o mesmo path, a mesma onda e os
// mesmos tempos.
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../motion.dart';
import '../ss_strings.dart';

/// Botão de curtir/favoritar: ao marcar, o coração enche de baixo para cima como líquido, com a borda
/// ondulada andando de lado, em [fillDuration], e termina com um pulo leve (1,0 → 1,15 → 1,0 em
/// [popDuration]); ao desmarcar esvazia de cima para baixo, sem pulo. Se [value] mudar no meio, volta do
/// ponto em que está, sem salto.
///
/// O estado é do produto: [value] diz se está marcado e o toque chama [onChanged] com o valor invertido
/// (`null` desabilita, com opacidade reduzida e sem animar). Com Reduzir movimento
/// (`MediaQuery.disableAnimations`) aparece cheio ou vazio na hora, sem onda e sem pulo.
///
/// Acessibilidade: botão com `toggled` e rótulo fixo ([label], padrão `SsStrings.likeLabel`: "Curtir"),
/// alvo de toque de 48 mesmo com [size] 24, teclado (Enter/Espaço) e foco visível. A onda não vai ao
/// leitor de tela. Cor cheia: [color] ou o token `SsColors.heart`; o contorno vazio é o `muted`.
///
/// Só o pulo: o estouro de risquinhos é o [SsBurst], que o produto pode pôr em volta.
class SsLikeButton extends StatefulWidget {
  const SsLikeButton({super.key, required this.value, required this.onChanged, this.size = 24, this.label, this.color});

  final bool value;
  final ValueChanged<bool>? onChanged;

  /// Lado do coração desenhado (o alvo de toque é no mínimo 48).
  final double size;

  /// Rótulo do leitor de tela e da dica (ex.: "Favoritar produto"). Fixo: não troca com o estado.
  final String? label;

  /// Cor do líquido; padrão `SsColors.of(context).heart`.
  final Color? color;

  /// Tempo do enchimento (o mesmo `--ss-like-dur` do web).
  static const fillDuration = Duration(milliseconds: 700);

  /// Tempo do pulo no fim (o mesmo `--ss-like-pop-dur` do web).
  static const popDuration = Duration(milliseconds: 200);

  /// Curva do enchimento (a mesma `cubic-bezier(.65, 0, .35, 1)` do web).
  static const Curve fillCurve = Curves.easeInOutCubic;

  @override
  State<SsLikeButton> createState() => _SsLikeButtonState();
}

class _SsLikeButtonState extends State<SsLikeButton> with TickerProviderStateMixin {
  late final AnimationController _fill = AnimationController(
    vsync: this,
    duration: SsLikeButton.fillDuration,
    value: widget.value ? 1 : 0,
  );
  late final AnimationController _pop = AnimationController(vsync: this, duration: SsLikeButton.popDuration);

  @override
  void didUpdateWidget(SsLikeButton old) {
    super.didUpdateWidget(old);
    if (old.value == widget.value) return;
    if (reduceMotion(context) || widget.onChanged == null) {
      _pop.value = 0;
      _fill.value = widget.value ? 1 : 0;
    } else if (widget.value) {
      // O pulo só quando o enchimento chega ao fim (se for interrompido, o TickerFuture não completa).
      _fill.forward().then((_) {
        if (mounted && widget.value && _fill.isCompleted) _pop.forward(from: 0);
      });
    } else {
      _pop.value = 0;
      _fill.reverse();
    }
  }

  @override
  void dispose() {
    _fill.dispose();
    _pop.dispose();
    super.dispose();
  }

  void _tap() => widget.onChanged?.call(!widget.value);

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final enabled = widget.onChanged != null;
    final label = widget.label ?? SsStrings.of(context).likeLabel;
    final fill = widget.color ?? c.heart;
    final extent = widget.size < 48 ? 48.0 : widget.size;
    return Semantics(
      container: true,
      button: true,
      toggled: widget.value,
      enabled: enabled,
      label: label,
      onTap: enabled ? _tap : null,
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : .45,
        child: InkResponse(
          onTap: enabled ? _tap : null,
          excludeFromSemantics: true,
          radius: extent / 2,
          customBorder: const CircleBorder(),
          child: SizedBox.square(
            dimension: extent,
            child: Center(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: Listenable.merge([_fill, _pop]),
                  builder: (context, _) {
                    final p = _pop.value;
                    // 1,0 → 1,15 → 1,0: sobe na 1ª metade e assenta na 2ª.
                    final scale =
                        1 + .15 * (p < .5 ? Curves.easeOut.transform(p * 2) : Curves.easeIn.transform(2 - p * 2));
                    return Transform.scale(
                      scale: p == 0 ? 1 : scale,
                      child: CustomPaint(
                        size: Size.square(widget.size),
                        painter: _HeartPainter(
                          level: SsLikeButton.fillCurve.transform(_fill.value),
                          phase: (_fill.value * 2) % 1,
                          fill: fill,
                          outline: c.muted,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Desenho do coração do [SsLikeButton]: contorno, e o líquido até [level] (0 vazio, 1 cheio) com a borda
/// ondulada deslocada por [phase] (0..1 de um comprimento de onda). Mesmo path e mesma onda do SVG do web
/// (viewBox 0 0 24 24).
class _HeartPainter extends CustomPainter {
  _HeartPainter({required this.level, required this.phase, required this.fill, required this.outline});

  final double level;
  final double phase;
  final Color fill;
  final Color outline;

  /// Amplitude e comprimento da onda (unidades do viewBox de 24).
  static const amplitude = 1.5;
  static const wavelength = 12.0;

  /// O coração (o "favorite" de 24 × 24): o mesmo `d` do SVG do Ss::LikeButtonComponent.
  static Path heart() => Path()
    ..moveTo(12, 21.35)
    ..lineTo(10.55, 20.03)
    ..cubicTo(5.4, 15.36, 2, 12.28, 2, 8.5)
    ..cubicTo(2, 5.42, 4.42, 3, 7.5, 3)
    ..cubicTo(9.24, 3, 10.91, 3.81, 12, 5.09)
    ..cubicTo(13.09, 3.81, 14.76, 3, 16.5, 3)
    ..cubicTo(19.58, 3, 22, 5.42, 22, 8.5)
    ..cubicTo(22, 12.28, 18.6, 15.36, 13.45, 20.04)
    ..close();

  /// Altura da linha d'água no viewBox: abaixo do coração em 0 (a crista não aparece) e acima dele em 1.
  static double surfaceY(double level) => (21.35 + amplitude) - level * (21.35 - 3 + 2 * amplitude);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final path = heart();
    if (level > 0) {
      canvas.save();
      canvas.clipPath(path);
      // A mesma onda do web: `M-12 0 q3 -3 6 0 t6 0 …` (crista e vale de 1,5), deslocada de lado pela fase.
      final y = surfaceY(level);
      final x0 = -wavelength - phase * wavelength;
      final wave = Path()..moveTo(x0, y);
      var up = true;
      for (var x = x0; x < 36; x += wavelength / 2) {
        wave.quadraticBezierTo(x + wavelength / 4, y + (up ? -2 : 2) * amplitude, x + wavelength / 2, y);
        up = !up;
      }
      wave
        ..lineTo(36, 30)
        ..lineTo(x0, 30)
        ..close();
      canvas.drawPath(wave, Paint()..color = fill);
      canvas.restore();
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..color = Color.lerp(outline, fill, level.clamp(0.0, 1.0))!,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HeartPainter old) =>
      old.level != level || old.phase != phase || old.fill != fill || old.outline != outline;
}
