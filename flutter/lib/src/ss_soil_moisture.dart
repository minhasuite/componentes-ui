// v1.81.0 (minhasuite/issues#310): umidade do solo com planta, par do helper `ss_soil_moisture` da gem (.ss-soil).
// Vaso com terra, a água sobe até o valor e a planta fica viçosa (ok), meio caída (atenção) ou murcha e amarelada
// (seco); sem leitura = planta neutra e "—". O desenho (120×120) é o mesmo do SVG da gem: mesmas coordenadas,
// ângulos e cores (terra e vaso do âmbar de aquecimento com a tinta, água azul, folha verde/âmbar).
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'motion.dart';
import 'motion_view.dart';
import 'space.dart';
import 'ss_strings.dart';

/// Faixa da umidade do solo (a regra de qual faixa é do produto; a peça só desenha).
enum SsSoilBand {
  dry,
  warn,
  ok,
  unknown;

  /// `'dry'`/`'warn'`/`'ok'`; qualquer outra coisa (ou nulo) = [unknown].
  static SsSoilBand parse(String? s) => switch (s) {
    'dry' => dry,
    'warn' => warn,
    'ok' => ok,
    _ => unknown,
  };
}

/// Textos da v1.80: `SsSoilStrings.of(context)` (pt, en ou es pelo idioma do [SsStrings]). As mesmas chaves estão no
/// `componentes_ui.soil.*` da gem.
class SsSoilStrings {
  const SsSoilStrings({
    required this.dry,
    required this.warn,
    required this.ok,
    required this.unknown,
    required this.stale,
  });

  final String dry;
  final String warn;
  final String ok;

  /// Sem sinal (o sensor sem leitura válida).
  final String unknown;

  /// Vai no rótulo do leitor de tela quando o dado é velho.
  final String stale;

  String forBand(SsSoilBand b) => switch (b) {
    SsSoilBand.dry => dry,
    SsSoilBand.warn => warn,
    SsSoilBand.ok => ok,
    SsSoilBand.unknown => unknown,
  };

  static SsSoilStrings of(BuildContext context) => forLocale(SsStrings.of(context).locale);

  static SsSoilStrings forLocale(Locale l) => switch (l.languageCode) {
    'en' => en,
    'es' => es,
    _ => pt,
  };

  static const pt = SsSoilStrings(dry: 'Seco', warn: 'Atenção', ok: 'Ok', unknown: 'Sem sinal', stale: 'dado antigo');
  static const en = SsSoilStrings(dry: 'Dry', warn: 'Check', ok: 'OK', unknown: 'No signal', stale: 'old reading');
  static const es = SsSoilStrings(
    dry: 'Seco',
    warn: 'Atención',
    ok: 'Bien',
    unknown: 'Sin señal',
    stale: 'dato antiguo',
  );
}

/// Umidade do solo com planta: [value] de 0 a 1 (a água no vaso), [text] no vaso (padrão: a porcentagem; sem
/// leitura, "—"), [band] (a planta e a cor), [label] embaixo (o nome do sensor) e [stale] (dado velho: o desenho
/// esmaece). Mudou o valor ou a faixa: transição curta ([SsMotion.long]); entra na tela com a água subindo do zero.
/// Menos movimento ([reduceMotion]): estado final direto. Sem loop.
class SsSoilMoisture extends StatelessWidget {
  const SsSoilMoisture({
    super.key,
    required this.value,
    required this.band,
    this.text,
    this.label,
    this.stale = false,
    this.size = 120,
  });

  final double? value;
  final SsSoilBand band;
  final String? text;
  final String? label;
  final bool stale;

  /// Lado do desenho (o vaso com a planta); o texto vai embaixo.
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final s = SsSoilStrings.of(context);
    final unknown = band == SsSoilBand.unknown || value == null;
    final b = unknown ? SsSoilBand.unknown : band;
    final v = unknown ? 0.0 : value!.clamp(0.0, 1.0);
    final numero = unknown ? '—' : (text ?? '${(v * 100).round()}%');
    final folha = leafColor(c, b);
    final alvo = _Pose.of(b, v, folha);
    final reduz = reduceMotion(context);
    final aria = [
      '${label ?? ''}: $numero'.replaceFirst(RegExp(r'^: '), ''),
      if (!unknown) s.forBand(b),
      if (stale) s.stale,
    ].join(', ');
    return Semantics(
      label: aria,
      excludeSemantics: true,
      // Peça estreita (o menor card da grade, < 88 px como o @container 5.5rem da gem): faixa e nome menores para
      // caberem inteiros.
      child: LayoutBuilder(
        builder: (context, box) =>
            _corpo(context, c, s, b, unknown, numero, folha, alvo, reduz, compacto: math.min(size, box.maxWidth) < 88),
      ),
    );
  }

  Widget _corpo(
    BuildContext context,
    SsColors c,
    SsSoilStrings s,
    SsSoilBand b,
    bool unknown,
    String numero,
    Color folha,
    _Pose alvo,
    bool reduz, {
    required bool compacto,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: size,
          child: Stack(
            children: [
              Positioned.fill(
                child: Opacity(
                  opacity: stale ? .5 : 1,
                  child: SsInView.visible(
                    builder: (context, visible) => TweenAnimationBuilder<_Pose>(
                      tween: _PoseTween(begin: alvo.withWater(0), end: visible ? alvo : alvo.withWater(0)),
                      duration: reduz ? Duration.zero : SsMotion.long,
                      curve: SsMotion.standard,
                      builder: (context, p, _) => CustomPaint(painter: _SoilPainter(p, _Paints.of(c))),
                    ),
                  ),
                ),
              ),
              Align(
                alignment: const Alignment(0, .54),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: size * .9),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: c.line),
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: size * .07, vertical: size * .012),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          numero,
                          maxLines: 1,
                          style: AppTheme.number(
                            context,
                            size: math.max(AppType.caption, size * .13),
                            weight: FontWeight.w500,
                            color: c.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: SsSpace.fine),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!unknown) ...[
              Container(
                width: compacto ? 6 : 8,
                height: compacto ? 6 : 8,
                decoration: BoxDecoration(color: folha, shape: BoxShape.circle),
              ),
              SizedBox(width: compacto ? SsSpace.fine : SsSpace.inGroup),
            ],
            Flexible(
              child: Text(
                s.forBand(b),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: compacto ? AppType.caption : AppType.detail,
                  fontWeight: unknown ? FontWeight.w600 : FontWeight.w800,
                  color: unknown ? c.muted : c.ink,
                ),
              ),
            ),
          ],
        ),
        if (label != null && label!.isNotEmpty)
          Text(
            label!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: AppType.caption, fontWeight: FontWeight.w600, color: c.muted),
          ),
      ],
    );
  }

  /// A cor da folha (e do pontinho da faixa): a mesma do `--leaf` do `.ss-soil` na gem.
  static Color leafColor(SsColors c, SsSoilBand b) => switch (b) {
    SsSoilBand.ok => c.successText,
    SsSoilBand.warn => ssMix(c.successText, c.aquecText, .5),
    SsSoilBand.dry => c.aquecText,
    SsSoilBand.unknown => c.muted,
  };
}

/// Pose da planta: água (0 a 1), giro do caule de baixo (a1) e do de cima (a2), folhas de baixo (lf) e de cima
/// (lt), em graus como no CSS (horário positivo), e a cor da folha.
class _Pose {
  const _Pose(this.water, this.a1, this.a2, this.lf, this.lt, this.leaf);

  final double water;
  final double a1;
  final double a2;
  final double lf;
  final double lt;
  final Color leaf;

  // Os mesmos ângulos do data-band no v1810_soil_web.css.
  static _Pose of(SsSoilBand b, double v, Color leaf) => switch (b) {
    SsSoilBand.ok => _Pose(v, 0, 0, -30, -45, leaf),
    SsSoilBand.warn => _Pose(v, 5, 20, 15, 30, leaf),
    SsSoilBand.dry => _Pose(v, 12, 45, 55, 75, leaf),
    SsSoilBand.unknown => _Pose(0, 0, 0, 0, -25, leaf),
  };

  _Pose withWater(double w) => _Pose(w, a1, a2, lf, lt, leaf);

  static double _l(double a, double b, double t) => a + (b - a) * t;

  static _Pose lerp(_Pose a, _Pose b, double t) => _Pose(
    _l(a.water, b.water, t),
    _l(a.a1, b.a1, t),
    _l(a.a2, b.a2, t),
    _l(a.lf, b.lf, t),
    _l(a.lt, b.lt, t),
    Color.lerp(a.leaf, b.leaf, t.clamp(0.0, 1.0))!,
  );

  @override
  bool operator ==(Object o) =>
      o is _Pose && o.water == water && o.a1 == a1 && o.a2 == a2 && o.lf == lf && o.lt == lt && o.leaf == leaf;

  @override
  int get hashCode => Object.hash(water, a1, a2, lf, lt, leaf);
}

class _PoseTween extends Tween<_Pose> {
  _PoseTween({required _Pose begin, required _Pose end}) : super(begin: begin, end: end);

  @override
  _Pose lerp(double t) => _Pose.lerp(begin!, end!, t);
}

/// As cores fixas do desenho (as mesmas do CSS da gem).
class _Paints {
  const _Paints(this.earth, this.top, this.water, this.pot, this.rim);

  final Color earth;
  final Color top;
  final Color water;
  final Color pot;
  final Color rim;

  static _Paints of(SsColors c) => _Paints(
    ssMix(AppColors.aquecFg, AppColors.inkLight, .62),
    ssMix(AppColors.aquecFg, AppColors.inkLight, .70),
    AppColors.series[1].withValues(alpha: .8),
    ssMix(AppColors.aquecFg, c.surface, .30),
    ssMix(AppColors.aquecFg, c.surface, .20),
  );

  @override
  bool operator ==(Object o) =>
      o is _Paints && o.earth == earth && o.top == top && o.water == water && o.pot == pot && o.rim == rim;

  @override
  int get hashCode => Object.hash(earth, top, water, pot, rim);
}

class _SoilPainter extends CustomPainter {
  _SoilPainter(this.p, this.k);

  final _Pose p;
  final _Paints k;

  // O vaso: M30 68H90L83 113Q82.5 115 80.5 115H39.5Q37.5 115 37 113Z (o mesmo path do SVG).
  static Path get _pot => Path()
    ..moveTo(30, 68)
    ..lineTo(90, 68)
    ..lineTo(83, 113)
    ..quadraticBezierTo(82.5, 115, 80.5, 115)
    ..lineTo(39.5, 115)
    ..quadraticBezierTo(37.5, 115, 37, 113)
    ..close();

  // Folha em amêndoa de (x0, y) até (x0 + len, y), largura w (len negativo = para a esquerda).
  static Path _leaf(double x0, double y, double len, double w) => Path()
    ..moveTo(x0, y)
    ..quadraticBezierTo(x0 + len / 2, y - w, x0 + len, y)
    ..quadraticBezierTo(x0 + len / 2, y + w, x0, y)
    ..close();

  static void _rotate(Canvas canvas, double cx, double cy, double deg) {
    canvas
      ..translate(cx, cy)
      ..rotate(deg * math.pi / 180)
      ..translate(-cx, -cy);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 120, size.height / 120);
    final pot = _pot;
    canvas.drawPath(pot, Paint()..color = k.earth);
    if (p.water > 0) {
      canvas.save();
      canvas.clipPath(pot);
      final h = 47 * p.water.clamp(0.0, 1.0);
      canvas.drawRect(Rect.fromLTWH(28, 115 - h, 64, h), Paint()..color = k.water);
      canvas.restore();
    }
    canvas.drawPath(
      pot,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeJoin = StrokeJoin.round
        ..color = k.pot,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(25, 60, 70, 10), const Radius.circular(3)),
      Paint()..color = k.rim,
    );
    canvas.drawOval(Rect.fromCenter(center: const Offset(60, 60), width: 60, height: 7), Paint()..color = k.top);

    final caule = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..color = p.leaf;
    final folha = Paint()..color = p.leaf;
    void leaf(double cx, double cy, double deg, double len, double w) {
      canvas.save();
      _rotate(canvas, cx, cy, deg);
      canvas.drawPath(_leaf(cx, cy, len, w), folha);
      canvas.restore();
    }

    // Caule de baixo (gira no pé) com as folhas de baixo; dentro dele o de cima (gira no meio) com as de cima.
    canvas.save();
    _rotate(canvas, 60, 60, p.a1);
    canvas.drawLine(const Offset(60, 60), const Offset(60, 42), caule);
    leaf(60, 50, p.lf, 20, 8);
    leaf(60, 50, -p.lf, -20, 8);
    _rotate(canvas, 60, 42, p.a2);
    canvas.drawLine(const Offset(60, 42), const Offset(60, 22), caule);
    leaf(60, 22, p.lt, 16, 7);
    leaf(60, 22, -p.lt, -16, 7);
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SoilPainter old) => old.p != p || old.k != k;
}
