import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';

// v1.120.0 (minhasuite/issues#428): o encaixe do login padrão pela altura. Interno: quem usa é o SsAuthLayout.

/// Um degrau do cabeçalho do login (ícone, espaço até o título, tamanho do título e espaço até o formulário).
/// O 0 é o de sempre (72/20/28/32); o último é o menor que o login aceita (40/4/20/4), na grade de 8 (4 só no último); o título só usa
/// os degraus AppType.screenTitle e AppType.title (v1.131.0). Nos dois
/// últimos, as linhas do título e da frase ficam mais justas ([lineHeight]); nos outros, a altura herdada de antes.
class SsAuthHeaderStep {
  const SsAuthHeaderStep(this.icon, this.gapTitle, this.titleSize, this.gapForm, {this.lineHeight});
  final double icon;
  final double gapTitle;
  final double titleSize;
  final double gapForm;
  final double? lineHeight;

  static const steps = [
    SsAuthHeaderStep(72, 20, AppType.screenTitle, 32),
    SsAuthHeaderStep(64, 16, AppType.screenTitle, 24),
    SsAuthHeaderStep(56, 16, AppType.title, 16),
    SsAuthHeaderStep(48, 8, AppType.title, 16, lineHeight: 1.2),
    SsAuthHeaderStep(40, 8, AppType.title, 8, lineHeight: 1.2),
    // v1.131.0: com o corpo em 16 (era 15), a 1,6× em 360×640 o login rolava 1 px; este degrau aperta os respiros.
    SsAuthHeaderStep(40, 4, AppType.title, 4, lineHeight: 1.2),
  ];
}

/// As restrições que levam ao cabeçalho a altura que sobra para ele ([budget]), sem limitar a altura dele: se
/// nem o menor degrau cabe, ele usa o menor e a tela rola (último recurso).
class SsAuthBudgetConstraints extends BoxConstraints {
  const SsAuthBudgetConstraints({required double width, required this.budget})
    : super(minWidth: width, maxWidth: width);

  final double budget;

  @override
  bool operator ==(Object other) =>
      other is SsAuthBudgetConstraints && other.budget == budget && other.minWidth == minWidth;

  @override
  int get hashCode => Object.hash(minWidth, budget);
}

/// Cabeçalho, formulário e rodapé: o formulário e o rodapé no tamanho deles (nada encolhe ali), o cabeçalho com
/// a altura que sobra ([available] menos os dois e as margens [edge] em cima e embaixo) e o rodapé no pé da área.
/// Se tudo cabe, ocupa [available] (cabeçalho e formulário no centro do espaço acima do rodapé); apertado, as
/// margens encolhem até 0; se nem assim, fica do tamanho do conteúdo e quem está em volta rola.
class SsAuthFit extends MultiChildRenderObjectWidget {
  SsAuthFit({
    super.key,
    required this.available,
    required Widget header,
    required Widget body,
    Widget? footer,
    this.edge = 16,
  }) : super(children: [header, body, ?footer]);

  final double available;
  final double edge;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderAuthFit(available, edge);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderAuthFit)
      ..available = available
      ..edge = edge;
  }
}

class _FitParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderAuthFit extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _FitParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _FitParentData> {
  _RenderAuthFit(this._available, this._edge);

  double _available;
  set available(double v) {
    if (v == _available) return;
    _available = v;
    markNeedsLayout();
  }

  double _edge;
  set edge(double v) {
    if (v == _edge) return;
    _edge = v;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _FitParentData) child.parentData = _FitParentData();
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final header = firstChild!;
    final body = childAfter(header)!;
    final footer = childAfter(body);
    final tight = BoxConstraints.tightFor(width: width);
    body.layout(tight, parentUsesSize: true);
    var footerH = 0.0;
    if (footer != null) {
      footer.layout(tight, parentUsesSize: true);
      footerH = footer.size.height;
    }
    final budget = _available - 2 * _edge - body.size.height - footerH;
    header.layout(SsAuthBudgetConstraints(width: width, budget: math.max(0, budget)), parentUsesSize: true);
    final block = header.size.height + body.size.height;
    final natural = block + footerH;
    final edge = (_available - natural).clamp(0.0, 2 * _edge) / 2;
    final height = math.max(natural + 2 * edge, _available);
    final top = edge + math.max(0.0, (height - 2 * edge - footerH - block) / 2);
    (header.parentData! as _FitParentData).offset = Offset(0, top);
    (body.parentData! as _FitParentData).offset = Offset(0, top + header.size.height);
    if (footer != null) {
      (footer.parentData! as _FitParentData).offset = Offset(0, height - edge - footer.size.height);
    }
    size = constraints.constrain(Size(width, height));
  }

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// Altura de um texto como o `Text` o desenharia ali (fonte herdada, [TextScaler] do aparelho).
double ssAuthTextHeight(BuildContext context, String text, TextStyle style, double width, TextAlign align) {
  final base = DefaultTextStyle.of(context);
  final p = TextPainter(
    text: TextSpan(text: text, style: base.style.merge(style)),
    textAlign: align,
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    textHeightBehavior: base.textHeightBehavior,
    locale: Localizations.maybeLocaleOf(context),
  )..layout(maxWidth: width);
  final h = p.height;
  p.dispose();
  return h;
}

/// Largura de um texto numa linha só, com o [scaler] dado (a fonte herdada).
double ssAuthTextWidth(BuildContext context, String text, TextStyle style, TextScaler scaler) {
  final p = TextPainter(
    text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
    textDirection: Directionality.of(context),
    textScaler: scaler,
    maxLines: 1,
  )..layout();
  final w = p.width;
  p.dispose();
  return w;
}
