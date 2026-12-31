import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'format.dart';
import 'motion.dart';
import 'motion_view.dart';
import 'space.dart';
import 'ss_strings.dart';
import 'v1140/scrub.dart';
import 'v19/transicoes/chart_transition.dart';
import 'v27/chart_markers.dart';
import 'v1147/chart_scale.dart';

/// Uma série do [SsLineChart]: os valores (um por rótulo), o nome que vai no
/// balão e a cor (sem cor: a paleta da suíte, começando na marca).
///
/// v0.27: [dashed] desenha a série tracejada e fina no [SsLineChart] (a
/// referência, ex. o período anterior); [colors] dá uma cor por valor no
/// [SsBarChart] (nulo = a da série; ex. a categoria "Outros" apagada).
class SsSeries {
  const SsSeries(this.values, {this.name, this.color, this.dashed = false, this.colors});

  final List<double> values;
  final String? name;
  final Color? color;
  final bool dashed;
  final List<Color?>? colors;
}

/// Gráfico de linhas (até 3 séries) com eixo discreto: 3 linhas guia com o
/// valor em DM Mono e poucos rótulos embaixo. Arrastar o dedo mostra a linha
/// vertical, os pontos e um balão com o rótulo e os valores (tique de haptic a
/// cada ponto); soltou, some. [target] desenha uma linha tracejada de alvo
/// com [targetLabel]. Desenha-se da esquerda para a direita quando entra na tela.
///
/// `SsLineChart(series: [SsSeries(precos, name: 'Preço')], labels: datas, format: (v) => money(v.round()))`
///
/// v0.27 (par do Ss::LineChartComponent): [curved] falso liga os pontos em
/// linha reta (série diária: a curva inventa valor entre dois dias); série com
/// `dashed: true` sai tracejada e fina; [markers] desenha marcas verticais
/// (deploy, incidente, nota) por rótulo; [empty] mostra o texto no lugar do
/// gráfico quando não há ponto (sem [empty], como antes).
///
/// v1.14.0 (par do `scrub:` do web): o marcador segue o dedo e também o mouse ([SsScrubDetector]), vibra a cada
/// ponto ([SsHaptics.selection]) e [onScrub] avisa o índice (nulo quando some), para a tela inteira acompanhar.
/// [scrub] falso deixa o gráfico parado.
///
/// v1.14.7: tudo zero também é vazio ([SsChartEmpty] com [empty], ou [SsStrings.chartEmpty]); [treatZeroAsEmpty]
/// falso desenha a linha no chão. As guias são as marcas redondas do [SsChartScale], sem texto repetido.
class SsLineChart extends StatefulWidget {
  const SsLineChart({
    super.key,
    required this.series,
    required this.labels,
    this.target,
    this.targetLabel,
    this.format,
    this.height = 180,
    this.curved = true,
    this.markers = const [],
    this.empty,
    this.max,
    this.scrub = true,
    this.onScrub,
    this.treatZeroAsEmpty = true,
  });

  /// v1.14.7: tudo zero (ou nulo) conta como vazio; falso desenha a linha no chão.
  final bool treatZeroAsEmpty;

  /// v1.14.0: arrastar o dedo (ou passar o mouse) mostra o marcador e o balão.
  final bool scrub;

  /// v1.14.0: o ponto sob o dedo (nulo quando o balão some).
  final ValueChanged<int?>? onScrub;

  /// Topo fixo da escala (v0.28, par do `max:` do Ss::LineChartComponent): com ele o eixo vai de 0
  /// (ou do menor valor negativo) até [max], para pequenos múltiplos na mesma escala.
  final double? max;

  final List<SsSeries> series;

  /// Linha suave (padrão) ou reta de ponto a ponto (v0.27).
  final bool curved;

  /// Marcas verticais por rótulo (v0.27).
  final List<SsChartMarker> markers;

  /// Texto do vazio (v0.27): sem rótulo ou sem valor.
  final String? empty;

  /// Um por ponto (datas: "01/10"). Só alguns aparecem no eixo; todos no balão.
  final List<String> labels;
  final double? target;

  /// Padrão: [SsStrings.target].
  final String? targetLabel;

  /// Texto de um valor (padrão: [qty]).
  final String Function(double value)? format;
  final double height;

  @override
  State<SsLineChart> createState() => _SsLineChartState();
}

// Respiros do desenho (o balão usa a mesma conta do pintor).
const _side = 4.0;
const _top = 16.0;
const _bottom = 22.0;

class _SsLineChartState extends State<SsLineChart> with SingleTickerProviderStateMixin, SsChartTransition<SsLineChart> {
  // v1.9: troca de dados animada (cada ponto vai do valor anterior ao novo).
  @override
  List<List<double>> chartValues(SsLineChart w) => [for (final s in w.series) s.values];

  int? _sel;

  int get _n => widget.labels.length;

  SsFormats _formats = SsFormats.brl;

  String _fmt(double v) => widget.format?.call(v) ?? qty(v, _formats);

  void _scrub(double dx, double width) {
    if (_n < 2) return;
    final i = SsScrubDetector.indexAt(dx, width, _n, side: _side);
    if (i == _sel) return;
    SsHaptics.selection();
    setState(() => _sel = i);
    widget.onScrub?.call(i);
  }

  void _solta() {
    if (_sel == null) return;
    setState(() => _sel = null);
    widget.onScrub?.call(null);
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final vazio = widget.labels.isEmpty || widget.series.every((x) => x.values.isEmpty);
    if (vazio && widget.empty != null) return SsChartEmpty(widget.empty!, height: widget.height);
    if (!vazio && widget.treatZeroAsEmpty && widget.series.every((x) => SsChartScale.allZero(x.values))) {
      return SsChartEmpty(widget.empty ?? SsStrings.of(context).chartEmpty, height: widget.height);
    }
    final marcas = ssResolveMarkers(widget.markers, widget.labels);
    final topo = ssMarkerRows(marcas) * ssMarkerLine;
    final paleta = c.series;
    final mostra = chartShown;
    final series = [
      for (var i = 0; i < widget.series.length; i++)
        (
          i < mostra.length ? mostra[i] : widget.series[i].values,
          widget.series[i].color ?? paleta[i % paleta.length],
          widget.series[i].dashed,
        ),
    ];
    final todos = [for (final (v, _, _) in series) ...v, ?widget.target];
    _formats = SsFormats.of(context);
    // v1.14.7: escala redonda (com max:, de 0 até pelo menos o max), sem rótulo repetido.
    final escala = SsChartScale.of(
      todos.isEmpty ? 0.0 : todos.reduce(math.min),
      todos.isEmpty ? 1.0 : todos.reduce(math.max),
      zero: widget.max != null,
      top: widget.max,
      format: _fmt,
    );
    final (lo, hi) = (escala.lo, escala.hi);
    final primeira = widget.series.isEmpty ? const <double>[] : widget.series.first.values;
    final s = SsStrings.of(context);
    _formats = SsFormats.of(context);
    final resumo = primeira.isEmpty
        ? s.noData
        : s.chartSummary(_fmt(primeira.reduce(math.min)), _fmt(primeira.reduce(math.max)), _fmt(primeira.last));

    final notas = [for (final (i, _, m) in marcas) '${widget.labels[i]}: ${m.label}'].join('; ');
    return Semantics(
      label:
          '${s.chartOf(widget.series.isEmpty ? null : widget.series.first.name)}: $resumo${notas.isEmpty ? '' : '. $notas'}',
      excludeSemantics: true,
      child: SizedBox(
        height: widget.height,
        child: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth;
            final sel = _sel;
            final xSel = sel == null ? 0.0 : _side + (w - _side * 2) * sel / math.max(_n - 1, 1);
            return SsScrubDetector(
              enabled: widget.scrub,
              onScrub: (p) => _scrub(p.dx, w),
              onEnd: _solta,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    // Desenha-se quando entra na tela (não ao montar, fora dela).
                    child: SsTweenInView(
                      end: 1,
                      duration: SsMotion.long * 2,
                      builder: (_, t, _) => CustomPaint(
                        painter: _LinePainter(
                          series: series,
                          labels: widget.labels,
                          lo: lo,
                          hi: hi,
                          ticks: escala.ticks,
                          target: widget.target,
                          targetLabel: widget.targetLabel ?? s.target,
                          t: t,
                          sel: sel,
                          format: _fmt,
                          curved: widget.curved,
                          markers: marcas,
                          markerTop: topo,
                          markerColors: {for (final k in SsChartMarkerKind.values) k: ssMarkerColor(context, k)},
                          guide: c.line,
                          ink: c.ink,
                          surface: c.surface,
                          axis: AppTheme.number(context, size: AppType.caption, color: c.muted),
                        ),
                      ),
                    ),
                  ),
                  if (sel != null)
                    Positioned(
                      top: topo,
                      left: (xSel - 64).clamp(0.0, math.max(0.0, w - 128)),
                      width: 128,
                      child: IgnorePointer(child: _Balao(widget.labels[sel], widget.series, series, sel, _fmt)),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Balao extends StatelessWidget {
  const _Balao(this.label, this.series, this.cores, this.i, this.fmt);

  final String label;
  final List<SsSeries> series;
  final List<(List<double>, Color, bool)> cores;
  final int i;
  final String Function(double) fmt;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: SsSpace.betweenItems, vertical: SsSpace.inGroup),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.thumb),
        border: Border.all(color: c.line),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: AppType.caption, fontWeight: FontWeight.w700, color: c.muted),
          ),
          for (var s = 0; s < series.length; s++)
            if (i < series[s].values.length)
              Padding(
                padding: const EdgeInsets.only(top: SsSpace.fine),
                child: Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(color: cores[s].$2, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: SsSpace.fine),
                    if (series[s].name != null)
                      Flexible(
                        child: Text(
                          series[s].name!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: AppType.caption, color: c.muted),
                        ),
                      ),
                    const Spacer(),
                    // v1.14.0: com o texto grande o valor encolhe em vez de estourar o balão.
                    Flexible(
                      flex: 3,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          fmt(series[s].values[i]),
                          style: AppTheme.number(context, size: AppType.caption, color: c.ink),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

/// Reta de ponto a ponto (v0.27).
Path _reta(List<Offset> pts) {
  final p = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (final o in pts.skip(1)) {
    p.lineTo(o.dx, o.dy);
  }
  return p;
}

/// O vazio dos gráficos (v0.27): o texto numa caixa tracejada da altura do
/// gráfico (par do `.ss-chart-empty`).
class SsChartEmpty extends StatelessWidget {
  const SsChartEmpty(this.text, {super.key, this.height = 180});

  final String text;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    return SizedBox(
      height: height,
      child: CustomPaint(
        painter: _Tracejado(c.line),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(SsSpace.standard),
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: AppType.caption, color: c.muted),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tracejado extends CustomPainter {
  _Tracejado(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(AppRadius.thumb)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 8) {
        canvas.drawPath(m.extractPath(d, math.min(d + 4, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Tracejado old) => old.color != color;
}

/// Curva suave por Catmull-Rom em cúbicas (a mesma do SsSparkline).
Path _curva(List<Offset> pts) {
  final p = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (var i = 0; i < pts.length - 1; i++) {
    final p0 = pts[math.max(i - 1, 0)];
    final p1 = pts[i];
    final p2 = pts[i + 1];
    final p3 = pts[math.min(i + 2, pts.length - 1)];
    final c1 = p1 + (p2 - p0) / 6;
    final c2 = p2 - (p3 - p1) / 6;
    p.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
  }
  return p;
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.series,
    required this.labels,
    required this.lo,
    required this.hi,
    this.ticks = const [],
    required this.target,
    required this.targetLabel,
    required this.t,
    required this.sel,
    required this.format,
    this.curved = true,
    this.markers = const [],
    this.markerTop = 0,
    this.markerColors = const {},
    required this.guide,
    required this.ink,
    required this.surface,
    required this.axis,
  });

  final List<(List<double>, Color, bool)> series;
  final bool curved;
  final List<(int, int, SsChartMarker)> markers;
  final double markerTop;
  final Map<SsChartMarkerKind, Color> markerColors;
  final List<String> labels;
  final double lo, hi;

  /// v1.14.7: as guias (as marcas redondas do [SsChartScale]).
  final List<double> ticks;
  final double? target;
  final String targetLabel;
  final double t;
  final int? sel;
  final String Function(double) format;
  final Color guide, ink, surface;
  final TextStyle axis;

  void _text(Canvas canvas, String s, Offset at, {TextStyle? style, double alignX = 0, bool chip = false}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: style ?? axis),
      textDirection: TextDirection.ltr,
    )..layout();
    final o = at - Offset(tp.width * alignX, 0);
    // Rótulo sobre as linhas: pílula da cor da superfície para não se misturar com elas.
    if (chip) {
      canvas.drawRRect(
        RRect.fromRectAndRadius((o & tp.size).inflate(3), const Radius.circular(6)),
        Paint()..color = surface.withValues(alpha: .88),
      );
    }
    tp.paint(canvas, o);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final n = labels.length;
    final w = size.width - _side * 2;
    final top = _top + markerTop;
    final h = size.height - top - _bottom;
    double y(double v) => top + h * (1 - (v - lo) / (hi - lo));
    double x(int i) => _side + w * i / math.max(n - 1, 1);

    // Eixo Y discreto: as guias redondas (v1.14.7), valor em cima de cada uma.
    final fina = Paint()
      ..color = guide
      ..strokeWidth = 1;
    for (final v in ticks) {
      canvas.drawLine(Offset(0, y(v)), Offset(size.width, y(v)), fina);
    }
    // Eixo X: até 4 rótulos espaçados (primeiro e último sempre).
    if (n > 0) {
      final passos = math.min(3, n - 1);
      for (var k = 0; k <= passos; k++) {
        final i = passos == 0 ? 0 : (k * (n - 1) / passos).round();
        _text(canvas, labels[i], Offset(x(i), size.height - 13), alignX: k == 0 ? 0 : (k == passos ? 1 : .5));
      }
    }
    // Alvo: tracejado com rótulo à direita.
    if (target != null) {
      final ty = y(target!);
      final tr = Paint()
        ..color = ink.withValues(alpha: .45)
        ..strokeWidth = 1.2;
      for (var dx = 0.0; dx < size.width; dx += 8) {
        canvas.drawLine(Offset(dx, ty), Offset(math.min(dx + 4, size.width), ty), tr);
      }
    }
    // Linhas, reveladas da esquerda para a direita.
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * t, size.height));
    for (final (values, color, dashed) in series) {
      if (values.length < 2) continue;
      final pts = [for (var i = 0; i < values.length; i++) Offset(x(i), y(values[i]))];
      final line = curved ? _curva(pts) : _reta(pts);
      if (series.length == 1 && !dashed) {
        final area = Path.from(line)
          ..lineTo(pts.last.dx, _top + h)
          ..lineTo(pts.first.dx, _top + h)
          ..close();
        canvas.drawPath(
          area,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [color.withValues(alpha: .2), color.withValues(alpha: 0)],
            ).createShader(Rect.fromLTWH(0, top, size.width, h)),
        );
      }
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = dashed ? 1.25 : 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      if (dashed) {
        for (final m in line.computeMetrics()) {
          for (var d = 0.0; d < m.length; d += 7) {
            canvas.drawPath(m.extractPath(d, math.min(d + 4, m.length)), paint);
          }
        }
      } else {
        canvas.drawPath(line, paint);
      }
    }
    canvas.restore();
    if (markers.isNotEmpty) {
      ssPaintMarkers(canvas, size, markers, x, markerColors, top: top - 6, bottom: top + h, style: axis);
    }
    // Rótulos por cima das linhas (valor de cada guia e o alvo).
    for (final v in ticks) {
      _text(canvas, format(v), Offset(_side, y(v) - 13), chip: true);
    }
    if (target != null) {
      _text(
        canvas,
        '$targetLabel ${format(target!)}',
        Offset(size.width - _side, y(target!) - 15),
        style: axis.copyWith(color: ink),
        alignX: 1,
        chip: true,
      );
    }
    // Scrub: linha vertical e um ponto em cada série.
    final s = sel;
    if (s != null) {
      canvas.drawLine(
        Offset(x(s), top - 4),
        Offset(x(s), top + h),
        Paint()
          ..color = ink.withValues(alpha: .35)
          ..strokeWidth = 1,
      );
      for (final (values, color, _) in series) {
        if (s >= values.length) continue;
        final p = Offset(x(s), y(values[s]));
        canvas.drawCircle(p, 5.5, Paint()..color = surface);
        canvas.drawCircle(p, 4, Paint()..color = color);
      }
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.t != t ||
      old.sel != sel ||
      old.series != series ||
      old.target != target ||
      old.guide != guide ||
      old.curved != curved ||
      old.markers != markers;
}
