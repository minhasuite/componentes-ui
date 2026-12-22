// v1.14.0 "interface e animação": o check que se desenha no fim de uma ação que deu certo. Par do
// Ss::SuccessCheckComponent (e do `ss:sound` do web, para o som).
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../motion.dart';
import '../ss_strings.dart';
import 'strings.dart';

/// Os sons curtos da suíte (o pacote não toca nada: só chama o [SsSounds.player] do app).
enum SsSound { success }

/// O gancho do som curto: o app liga o player dele (`audioplayers`, `just_audio`, o som do sistema) e o pacote
/// chama na hora certa (o [SsSuccessCheck] com `sound: true`). Sem [player], nada toca. [enabled] falso desliga
/// (a preferência "Sons" do app; nos testes também). No web, o par é o evento `ss:sound` ({ name: "success" }).
///
/// `SsSounds.player = (s) => player.play(AssetSource('sons/${s.name}.mp3'));`
class SsSounds {
  const SsSounds._();

  static void Function(SsSound sound)? player;
  static bool enabled = true;

  static void play(SsSound sound) {
    if (enabled) player?.call(sound);
  }
}

/// Check de sucesso que se desenha: o círculo corre em volta (de cima, no sentido do relógio) e o traço do ✓ vem
/// logo depois, com um pulinho de mola no fim ([SsMotion.long] + [SsMotion.medium]); com [haptic], a vibração
/// de sucesso ([SsHaptics.success]) e, com [sound], o som curto do app ([SsSounds]). Com "reduzir movimento",
/// aparece pronto (e ainda vibra). O leitor de tela ouve [label] (padrão "Concluído") como região viva.
///
/// [filled]: disco cheio na cor com o ✓ em [checkColor] (o fim do [SsMorphButton] e do [SsSwipeToConfirm]);
/// sem ele, só o contorno e o traço na [color] (padrão o sucesso da suíte).
/// [play] falso mostra parado no começo; ao virar `true`, desenha (o [SsPixCard] liga quando o Pix é pago).
///
/// v1.92.0, carregando que vira check: com [loading] `true`, um arco gira no lugar do círculo (mesmo raio e mesmo
/// traço; [progress] de 0 a 1 deixa o arco determinado, sobre um trilho apagado). Quando [loading] vira `false`
/// (com [play]), o próprio arco fecha o círculo de onde parou ([SsMotion.medium]) e só depois o ✓ se desenha; com
/// [filled], o disco se enche depois que o arco fecha. Vibração e som disparam uma vez, na conclusão, e [onDone] uma
/// vez, no fim do desenho; enquanto carrega, nada disso. [loading] de volta a `true` recomeça o carregando.
/// [loadingColor] é a cor do arco enquanto carrega (padrão [color]); no fechamento ela passa para [color].
/// Reduzir movimento: o carregando fica parado (30% do círculo, ou o [progress]) e o check aparece pronto.
/// O leitor de tela ouve "Carregando" ([SsStrings.loading]) enquanto carrega.
///
/// v1.105.0, check pronto: [done] `true` mostra o ✓ já desenhado, parado, sem animar, sem vibrar, sem som e sem
/// [onDone] (vale mais que [play] e [loading]); é o fim do desenho, igual ao de quem acabou de animar. Para o que já
/// estava feito quando a tela abriu (o cartão já confirmado do [SsChatActionCard] com `successCheck`). Não é região
/// viva: não anuncia nada.
class SsSuccessCheck extends StatefulWidget {
  const SsSuccessCheck({
    super.key,
    this.size = 56,
    this.color,
    this.checkColor,
    this.filled = false,
    this.play = true,
    this.haptic = true,
    this.sound = false,
    this.label,
    this.onDone,
    this.loading = false,
    this.progress,
    this.loadingColor,
    this.done = false,
  });

  final double size;
  final Color? color;
  final Color? checkColor;
  final bool filled;
  final bool play;
  final bool haptic;
  final bool sound;
  final String? label;
  final VoidCallback? onDone;

  /// v1.92.0: arco girando no lugar do círculo até a ação acabar.
  final bool loading;

  /// v1.92.0: progresso real (0 a 1) do arco enquanto carrega; nulo gira.
  final double? progress;

  /// v1.92.0: cor do arco enquanto carrega (o [SsMorphButton] usa a marca); padrão [color].
  final Color? loadingColor;

  /// v1.105.0: o ✓ pronto, parado, sem animar nem vibrar (o que já estava feito ao abrir).
  final bool done;

  @override
  State<SsSuccessCheck> createState() => _SsSuccessCheckState();
}

/// Parte do círculo que o arco girando cobre (a mesma do anel do web: 28%).
const double _arcoGirando = .28;

/// Parte do círculo parado no carregando com reduzir movimento.
const double _arcoParado = .3;

class _SsSuccessCheckState extends State<SsSuccessCheck> with TickerProviderStateMixin {
  // O desenho de sempre (sem loading): círculo e ✓.
  late final _c = AnimationController(vsync: this, duration: SsMotion.long + SsMotion.medium);
  // v1.92.0: o giro do arco (uma volta) e a passagem: fechar o arco (medium) e o ✓ (long).
  late final _giro = AnimationController(vsync: this, duration: SsMotion.long * 2.25);
  late final _fim = AnimationController(vsync: this, duration: SsMotion.medium + SsMotion.long);
  bool _feito = false;
  // Fase da passagem: null = desenho de sempre; true = carregando; false = concluindo (ou concluído).
  bool? _passagem;
  double _inicio = -math.pi / 2, _varredura = 2 * math.pi * _arcoGirando;

  @override
  void initState() {
    super.initState();
    if (widget.done) {
      _pronto();
    } else if (widget.loading) {
      _passagem = true;
    }
  }

  // v1.105.0: o desenho de sempre no fim, sem animar, sem vibrar e sem onDone.
  void _pronto() {
    _giro.stop();
    _fim.stop();
    _passagem = null;
    _feito = true;
    _c.value = 1;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_passagem == true) {
      _girar();
    } else if (_passagem == null && widget.play && !_feito) {
      _start();
    }
  }

  @override
  void didUpdateWidget(SsSuccessCheck old) {
    super.didUpdateWidget(old);
    if (widget.done) {
      if (!old.done) _pronto();
      return;
    }
    if (widget.loading && _passagem != true) {
      // Começa (ou recomeça) o carregando, sem chamar onDone de novo.
      _passagem = true;
      _feito = false;
      _c.stop();
      _fim
        ..stop()
        ..value = 0;
      _girar();
    } else if (widget.loading && (widget.progress == null) != (old.progress == null)) {
      // Passou de indeterminado a determinado (ou o contrário) no meio do carregando.
      _girar();
    } else if (!widget.loading && _passagem == true) {
      if (widget.play) _concluir();
    } else if (_passagem == false && widget.play && !old.play && !_feito) {
      _concluir();
    } else if (_passagem == null && widget.play && !old.play) {
      _feito = false;
      _c.value = 0;
      _start();
    }
  }

  void _girar() {
    if (widget.progress == null && !reduceMotion(context)) {
      if (!_giro.isAnimating) _giro.repeat();
    } else {
      _giro.stop();
    }
  }

  // O arco de agora: início (de cima) e quanto do círculo ele cobre.
  (double, double) _arco() {
    final p = widget.progress;
    if (p != null) return (-math.pi / 2, 2 * math.pi * p.clamp(0.0, 1.0));
    if (reduceMotion(context)) return (-math.pi / 2, 2 * math.pi * _arcoParado);
    return (-math.pi / 2 + 2 * math.pi * _giro.value, 2 * math.pi * _arcoGirando);
  }

  void _concluir() {
    if (_feito) return;
    // Congela o arco onde está e fecha dali.
    final (inicio, varredura) = _arco();
    _inicio = inicio;
    _varredura = varredura;
    _giro.stop();
    _passagem = false;
    _feito = true;
    if (widget.haptic) SsHaptics.success();
    if (widget.sound) SsSounds.play(SsSound.success);
    if (reduceMotion(context)) {
      _fim.value = 1;
      widget.onDone?.call();
      return;
    }
    _fim.forward(from: 0).whenComplete(() {
      if (mounted && _passagem == false && _fim.value == 1) widget.onDone?.call();
    });
  }

  void _start() {
    _feito = true;
    if (widget.haptic) SsHaptics.success();
    if (widget.sound) SsSounds.play(SsSound.success);
    if (reduceMotion(context)) {
      _c.value = 1;
      widget.onDone?.call();
      return;
    }
    _c.forward(from: 0).whenComplete(() {
      if (mounted) widget.onDone?.call();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    _giro.dispose();
    _fim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cor = widget.color ?? AppColors.success;
    final check = widget.checkColor ?? (widget.filled ? AppColors.onDark : cor);
    final carregando = _passagem == true;
    return Semantics(
      liveRegion: widget.play && !carregando && !widget.done,
      label: carregando ? SsStrings.of(context).loading : widget.label ?? SsInterfaceStrings.of(context).success,
      image: true,
      child: SizedBox.square(
        dimension: widget.size,
        child: _passagem == null
            ? AnimatedBuilder(
                animation: _c,
                builder: (_, _) => CustomPaint(
                  painter: _CheckPainter(t: _c.value, color: cor, check: check, filled: widget.filled),
                ),
              )
            : AnimatedBuilder(
                animation: Listenable.merge([_giro, _fim]),
                builder: (_, _) {
                  final arcoCor = widget.loadingColor ?? cor;
                  if (carregando) {
                    final (inicio, varredura) = _arco();
                    return CustomPaint(
                      painter: _PassagemPainter(
                        inicio: inicio,
                        varredura: varredura,
                        fecha: 0,
                        tique: 0,
                        enche: 0,
                        pulo: 1,
                        color: arcoCor,
                        trilho: widget.progress != null,
                        check: check,
                        filled: widget.filled,
                      ),
                    );
                  }
                  // 0–.4 (medium): o arco fecha; .4–1 (long): disco (filled), ✓ e o pulinho.
                  final t = _fim.value;
                  final fecha = SsMotion.standard.transform((t / .4).clamp(0.0, 1.0));
                  final resto = ((t - .4) / .6).clamp(0.0, 1.0);
                  final enche = widget.filled ? SsMotion.enter.transform((resto / .4).clamp(0.0, 1.0)) : 0.0;
                  final tique = SsMotion.standard.transform(((resto - (widget.filled ? .2 : 0)) / .6).clamp(0.0, 1.0));
                  final pulo = resto <= .7 ? 1.0 : 1 + .08 * math.sin(((resto - .7) / .3) * math.pi);
                  return CustomPaint(
                    painter: _PassagemPainter(
                      inicio: _inicio,
                      varredura: _varredura + (2 * math.pi - _varredura) * fecha,
                      fecha: fecha,
                      tique: tique,
                      enche: enche,
                      pulo: pulo,
                      color: Color.lerp(arcoCor, cor, fecha)!,
                      trilho: false,
                      check: check,
                      filled: widget.filled,
                    ),
                  );
                },
              ),
      ),
    );
  }
}

// O traço do ✓ (o mesmo nos dois desenhos).
void _pintarTique(Canvas canvas, Size size, double tique, Color check) {
  if (tique <= 0) return;
  final s = size.shortestSide;
  final centro = size.center(Offset.zero);
  final traco = math.max(2.0, s * .08);
  final a = Offset(centro.dx - s * .2, centro.dy + s * .01);
  final b = Offset(centro.dx - s * .05, centro.dy + s * .16);
  final c = Offset(centro.dx + s * .22, centro.dy - s * .14);
  final path = Path()
    ..moveTo(a.dx, a.dy)
    ..lineTo(b.dx, b.dy)
    ..lineTo(c.dx, c.dy);
  final m = path.computeMetrics().first;
  canvas.drawPath(
    m.extractPath(0, m.length * tique),
    Paint()
      ..color = check
      ..style = PaintingStyle.stroke
      ..strokeWidth = traco * 1.15
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );
}

class _CheckPainter extends CustomPainter {
  _CheckPainter({required this.t, required this.color, required this.check, required this.filled});

  final double t;
  final Color color, check;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final centro = size.center(Offset.zero);
    final traco = math.max(2.0, s * .08);
    // 0–.55: o círculo; .45–.85: o ✓; .8–1: o pulinho (escala com mola).
    final circ = SsMotion.enter.transform((t / .55).clamp(0.0, 1.0));
    final tique = SsMotion.standard.transform(((t - .45) / .4).clamp(0.0, 1.0));
    final pulo = t <= .8 ? 1.0 : 1 + .08 * math.sin(((t - .8) / .2) * math.pi);
    canvas.translate(centro.dx, centro.dy);
    canvas.scale(pulo);
    canvas.translate(-centro.dx, -centro.dy);
    final r = s / 2 - traco / 2;
    final rect = Rect.fromCircle(center: centro, radius: r);
    if (filled) {
      canvas.drawCircle(centro, r * circ + (traco / 2) * circ, Paint()..color = color.withValues(alpha: circ));
    } else {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * circ,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = traco
          ..strokeCap = StrokeCap.round,
      );
    }
    _pintarTique(canvas, size, tique, check);
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.t != t || old.color != color || old.check != check;
}

// v1.92.0: o arco do carregando, o fechamento dele e o ✓ (sem troca de widget).
class _PassagemPainter extends CustomPainter {
  _PassagemPainter({
    required this.inicio,
    required this.varredura,
    required this.fecha,
    required this.tique,
    required this.enche,
    required this.pulo,
    required this.color,
    required this.trilho,
    required this.check,
    required this.filled,
  });

  final double inicio, varredura, fecha, tique, enche, pulo;
  final Color color, check;
  final bool trilho, filled;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final centro = size.center(Offset.zero);
    final traco = math.max(2.0, s * .08);
    canvas.translate(centro.dx, centro.dy);
    canvas.scale(pulo);
    canvas.translate(-centro.dx, -centro.dy);
    final r = s / 2 - traco / 2;
    final rect = Rect.fromCircle(center: centro, radius: r);
    final linha = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = traco
      ..strokeCap = StrokeCap.round;
    if (trilho) canvas.drawCircle(centro, r, linha..color = color.withValues(alpha: .18));
    if (varredura > 0) canvas.drawArc(rect, inicio, math.min(varredura, 2 * math.pi), false, linha..color = color);
    if (filled && enche > 0) {
      canvas.drawCircle(centro, (r + traco / 2) * enche, Paint()..color = color.withValues(alpha: enche));
    }
    _pintarTique(canvas, size, tique, check);
  }

  @override
  bool shouldRepaint(_PassagemPainter old) =>
      old.inicio != inicio ||
      old.varredura != varredura ||
      old.tique != tique ||
      old.enche != enche ||
      old.pulo != pulo ||
      old.color != color ||
      old.check != check ||
      old.trilho != trilho;
}
