import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderProxyBox;
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_theme.dart';
import 'space.dart';
import 'ss_strings.dart';
import 'v09/b_media.dart' show SsSnapCarousel;

// Tela de planos padrão da suíte, do pacote componentes_ui: os apps usam esta
// e sobem a tag para receber mudanças (não há cópia nos apps). Só usa o
// ColorScheme, então não depende dos tokens de cada um.
//
// Ordem (a do minhas-viagens): plano atual, Mensal/Anual, os planos num
// carrossel com profundidade (v1.111.0; antes, um cartão embaixo do outro),
// "Comparar os planos" (tabela, a do meu-cultivo), letras miúdas, restaurar e
// gerenciar. O Max leva a cor de destaque (a ideia do meu-personal).

enum SsTier { free, pro, max }

/// Laranja do Max: a cor que puxa o olho para o plano completo.
const ssMaxColor = Color(0xFFFF8A4C);

Color ssTierColor(BuildContext context, SsTier tier) => switch (tier) {
  SsTier.free => Theme.of(context).colorScheme.onSurfaceVariant,
  SsTier.pro => Theme.of(context).colorScheme.primary,
  SsTier.max => ssMaxColor,
};

/// Um plano da vitrine.
class SsPlanOffer {
  const SsPlanOffer({
    required this.tier,
    required this.name,
    required this.features,
    this.price,
    this.priceNote,
    this.current = false,
    this.badge,
    this.ctaLabel,
    this.onBuy,
    this.busy = false,
    this.note,
  });

  final SsTier tier;
  final String name;

  /// "R$ 19,90/mês", "Grátis". Nulo enquanto a loja não respondeu.
  final String? price;

  /// Embaixo do preço ("Economia de 17% sobre 12 meses no mensal").
  final String? priceNote;
  final List<String> features;

  /// Plano que a pessoa já tem: vira estado, sem botão de compra.
  final bool current;

  /// Selo ao lado do nome ("14 dias grátis"). No Max, sem selo próprio, vai
  /// "Mais completo".
  final String? badge;

  /// "Assinar Pro", "Testar 14 dias grátis". Nulo = sem botão (Grátis).
  final String? ctaLabel;

  /// Nulo com [ctaLabel] = botão desligado (loja carregando ou indisponível).
  final VoidCallback? onBuy;
  final bool busy;

  /// Embaixo do botão: por que não dá para comprar, o que acontece depois do teste.
  final String? note;
}

/// Uma linha do comparativo: o recurso e o que cada plano dá ("3/mês", "∞", "—").
typedef SsPlanCompareRow = ({String label, String free, String pro, String max});

class SsPlansView extends StatelessWidget {
  const SsPlansView({
    super.key,
    required this.currentName,
    required this.offers,
    required this.compare,
    this.currentTier = SsTier.free,
    this.currentLines = const [],
    this.currentWarning,
    this.currentExtra,
    this.yearly,
    this.onYearly,
    this.yearlySavings = 0,
    this.highlightCompare,
    this.compareNames,
    this.footnote,
    this.onRestore,
    this.onManage,
    this.busy = false,
  });

  /// "Plano Pro".
  final String currentName;
  final SsTier currentTier;

  /// Renovação, teste, uso dos limites.
  final List<String> currentLines;

  /// Pagamento com problema, assinatura vencida.
  final String? currentWarning;

  /// Medidores ou avisos próprios do app, embaixo das linhas.
  final Widget? currentExtra;

  /// Nulo = o app só vende mensal (sem a chave Mensal/Anual).
  final bool? yearly;
  final ValueChanged<bool>? onYearly;
  final int yearlySavings;

  final List<SsPlanOffer> offers;
  final List<SsPlanCompareRow> compare;

  /// Linha do comparativo marcada (o recurso que trouxe a pessoa até aqui).
  final String? highlightCompare;

  /// Cabeçalho das colunas do comparativo (ex.: "Basic" no lugar de "Grátis").
  final List<String>? compareNames;
  final String? footnote;
  final VoidCallback? onRestore;
  final VoidCallback? onManage;

  /// Confirmando a compra no servidor: bloqueia a tela.
  final bool busy;

  /// v1.111.0: fração da largura que o cartão do centro ocupa no carrossel.
  static const double carouselFraction = .84;

  /// v1.111.0: o plano em que o carrossel abre: (1) o atual pago; (2) senão, o
  /// Max; (3) senão, o primeiro pago; (4) senão, o primeiro.
  static int initialOffer(List<SsPlanOffer> offers) {
    final atual = offers.indexWhere((o) => o.current && o.tier != SsTier.free);
    if (atual >= 0) return atual;
    final max = offers.indexWhere((o) => o.tier == SsTier.max);
    if (max >= 0) return max;
    final pago = offers.indexWhere((o) => o.tier != SsTier.free);
    return pago >= 0 ? pago : 0;
  }

  static const _listPad = EdgeInsets.fromLTRB(
    SsSpace.standard,
    SsSpace.inGroup,
    SsSpace.standard,
    SsSpace.betweenSections,
  );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final alto = box.hasBoundedHeight ? box.maxHeight : MediaQuery.sizeOf(context).height;
        return _build(context, box.maxWidth, alto);
      },
    );
  }

  Widget _build(BuildContext context, double largura, double alto) {
    final s = Theme.of(context).colorScheme;
    final str = SsStrings.of(context);
    final tierColor = ssTierColor(context, currentTier);
    // O carrossel vai de borda a borda (os vizinhos aparecem até a beira da
    // tela); o resto da lista segue com o respiro lateral de sempre.
    Widget lado(Widget w) => Padding(
      padding: EdgeInsets.symmetric(horizontal: _listPad.left),
      child: w,
    );
    return Stack(
      children: [
        ListView(
          padding: EdgeInsets.only(top: _listPad.top, bottom: _listPad.bottom),
          children: [
            for (final w in <Widget>[
              _box(
                context,
                border: currentWarning != null ? s.error : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      str.yourPlan,
                      style: TextStyle(
                        color: s.onSurfaceVariant,
                        fontSize: AppType.caption,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .6,
                      ),
                    ),
                    const SizedBox(height: SsSpace.fine),
                    Row(
                      children: [
                        Icon(Icons.workspace_premium, color: tierColor),
                        const SizedBox(width: SsSpace.inGroup),
                        Expanded(
                          child: Text(
                            currentName,
                            style: TextStyle(color: s.onSurface, fontSize: AppType.title, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                    if (currentWarning != null)
                      Padding(
                        padding: const EdgeInsets.only(top: SsSpace.inGroup),
                        child: Text(
                          currentWarning!,
                          style: TextStyle(color: s.error, fontWeight: FontWeight.w700),
                        ),
                      ),
                    for (final l in currentLines)
                      Padding(
                        padding: const EdgeInsets.only(top: SsSpace.fine),
                        child: Text(
                          l,
                          style: TextStyle(color: s.onSurfaceVariant, fontSize: AppType.detail),
                        ),
                      ),
                    if (currentExtra != null) ...[const SizedBox(height: SsSpace.betweenItems), currentExtra!],
                  ],
                ),
              ),
              const SizedBox(height: SsSpace.standard),
              if (yearly != null && onYearly != null) ...[
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(value: false, label: Text(str.monthly)),
                      ButtonSegment(
                        value: true,
                        label: Text(yearlySavings > 0 ? str.yearlySavings(yearlySavings) : str.yearly),
                      ),
                    ],
                    selected: {yearly!},
                    showSelectedIcon: false,
                    onSelectionChanged: (v) => onYearly!(v.first),
                  ),
                ),
                const SizedBox(height: SsSpace.betweenItems),
              ],
            ])
              lado(w),
            if (offers.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: SsSpace.standard),
                child: _PlansCarousel(
                  // Chave estável: trocar Mensal/Anual não recria o carrossel
                  // (ele fica no plano em que estava).
                  key: const ValueKey('ss-plans-carousel'),
                  offers: offers,
                  width: largura,
                  // O cartão nunca passa da altura visível da tela de planos.
                  maxHeight: alto - _listPad.vertical - _PlansCarousel.indicatorExtent,
                ),
              ),
            for (final w in <Widget>[
              if (compare.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () => showSsPlanCompare(
                    context,
                    compare,
                    current: currentTier,
                    highlight: highlightCompare,
                    names: compareNames,
                  ),
                  icon: const Icon(Icons.table_chart_outlined),
                  label: Text(str.comparePlans),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              if (footnote != null) ...[
                const SizedBox(height: SsSpace.standard),
                Text(
                  footnote!,
                  style: TextStyle(color: s.onSurfaceVariant, fontSize: AppType.caption),
                ),
              ],
              if (onRestore != null || onManage != null) ...[
                const SizedBox(height: SsSpace.inGroup),
                Wrap(
                  spacing: SsSpace.inGroup,
                  runSpacing: SsSpace.fine,
                  children: [
                    if (onRestore != null)
                      TextButton.icon(
                        onPressed: onRestore,
                        icon: const Icon(Icons.restore),
                        label: Text(str.restorePurchases),
                      ),
                    if (onManage != null)
                      TextButton.icon(
                        onPressed: onManage,
                        icon: const Icon(Icons.open_in_new),
                        label: Text(str.manageSubscription),
                      ),
                  ],
                ),
              ],
            ])
              lado(w),
          ],
        ),
        if (busy)
          Positioned.fill(
            child: ColoredBox(
              color: Colors.black54,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: SsSpace.standard),
                  Text(
                    str.confirmingSubscription,
                    style: const TextStyle(color: Colors.white, fontSize: AppType.detail),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Cartão de um plano: nome na cor do plano, preço, o que inclui e a ação.
class SsPlanCard extends StatelessWidget {
  const SsPlanCard(this.offer, {super.key, this.fill = false});
  final SsPlanOffer offer;

  /// v1.111.0: ocupa a altura que recebe (o carrossel do [SsPlansView]): a
  /// lista de recursos rola dentro do cartão quando falta espaço, e o botão de
  /// assinar (ou o "Plano atual") fica sempre embaixo, à vista.
  final bool fill;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final o = offer;
    final color = ssTierColor(context, o.tier);
    final max = o.tier == SsTier.max;
    final badge = o.badge ?? (max && !o.current ? SsStrings.of(context).mostComplete : null);
    return _box(
      context,
      border: max || o.current ? color : null,
      width: max || o.current ? 2 : 1,
      padding: const EdgeInsets.all(SsSpace.standard),
      child: _corpo(context, s, o, color, badge),
    );
  }

  Widget _corpo(BuildContext context, ColorScheme s, SsPlanOffer o, Color color, String? badge) {
    final topo = <Widget>[
      Wrap(
        spacing: SsSpace.inGroup,
        runSpacing: SsSpace.inGroup,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            o.name,
            style: TextStyle(fontSize: AppType.title, fontWeight: FontWeight.w800, color: color),
          ),
          if (badge != null) _pill(badge, color),
        ],
      ),
      if (o.price != null) ...[
        const SizedBox(height: SsSpace.fine),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            o.price!,
            style: TextStyle(fontSize: AppType.title, fontWeight: FontWeight.w800, color: s.onSurface),
          ),
        ),
      ],
      if (o.priceNote != null)
        Text(
          o.priceNote!,
          style: TextStyle(color: s.onSurfaceVariant, fontSize: AppType.caption),
        ),
      const SizedBox(height: SsSpace.standard),
    ];
    final recursos = <Widget>[
      for (final f in o.features)
        Padding(
          padding: const EdgeInsets.only(bottom: SsSpace.inGroup),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.check_circle, color: color, size: 19),
              const SizedBox(width: SsSpace.inGroup),
              Expanded(
                child: Text(
                  f,
                  style: TextStyle(fontSize: AppType.detail, height: 1.3, color: s.onSurface),
                ),
              ),
            ],
          ),
        ),
    ];
    final pe = <Widget>[
      if (o.current) ...[
        const SizedBox(height: SsSpace.inGroup),
        Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: color.withValues(alpha: .14), borderRadius: BorderRadius.circular(12)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle, color: color, size: 19),
              const SizedBox(width: SsSpace.inGroup),
              Text(
                SsStrings.of(context).currentPlan,
                style: TextStyle(color: color, fontSize: AppType.body, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ] else if (o.ctaLabel != null) ...[
        const SizedBox(height: SsSpace.inGroup),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton(
            onPressed: o.busy ? null : o.onBuy,
            style: FilledButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              textStyle: GoogleFonts.manrope(fontSize: AppType.body, fontWeight: FontWeight.w700),
            ),
            child: o.busy
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text(o.ctaLabel!),
          ),
        ),
      ],
      if (o.note != null)
        Padding(
          padding: const EdgeInsets.only(top: SsSpace.inGroup),
          child: Text(
            o.note!,
            style: TextStyle(color: s.onSurfaceVariant, fontSize: AppType.caption),
          ),
        ),
    ];
    if (!fill) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [...topo, ...recursos, ...pe]);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...topo,
        Expanded(
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: recursos),
          ),
        ),
        ...pe,
      ],
    );
  }
}

/// v1.111.0: os planos no [SsSnapCarousel] com profundidade. A altura vem do
/// cartão mais alto, medido fora da tela na largura do cartão do centro, e
/// para em [maxHeight] (aí a lista de recursos rola dentro do cartão).
class _PlansCarousel extends StatefulWidget {
  const _PlansCarousel({super.key, required this.offers, required this.width, required this.maxHeight});

  final List<SsPlanOffer> offers;
  final double width;
  final double maxHeight;

  /// O que o indicador de bolinhas ocupa embaixo dos cartões (respiro + bolinha).
  static const double indicatorExtent = 12 + 7;

  /// O respiro lateral que o [SsSnapCarousel] põe em cada cartão.
  static const double _slidePad = 6;

  @override
  State<_PlansCarousel> createState() => _PlansCarouselState();
}

class _PlansCarouselState extends State<_PlansCarousel> {
  double? _altura;

  // Só na criação: trocar Mensal/Anual não volta o carrossel.
  late final int _inicial = SsPlansView.initialOffer(widget.offers);

  void _medido(double h) {
    if (!mounted || h == _altura) return;
    setState(() => _altura = h);
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.offers;
    final cartao = widget.width * SsPlansView.carouselFraction - 2 * _PlansCarousel._slidePad;
    final altura = _altura;
    return Stack(
      children: [
        // Medida: todos os cartões na largura do central, sem pintura, toque
        // nem semântica (e fora dos finders dos testes).
        Offstage(
          child: _Medida(
            onHeight: _medido,
            child: Stack(
              children: [for (final x in o) SizedBox(width: cartao, child: SsPlanCard(x))],
            ),
          ),
        ),
        if (altura != null)
          SsSnapCarousel(
            depth: true,
            viewportFraction: SsPlansView.carouselFraction,
            height: math.max(0, math.min(altura, widget.maxHeight)),
            initialPage: _inicial.clamp(0, o.length - 1),
            itemCount: o.length,
            itemBuilder: (_, i) => SsPlanCard(o[i.clamp(0, o.length - 1)], fill: true),
          ),
      ],
    );
  }
}

/// Avisa a altura do filho depois do quadro em que ela mudou.
class _Medida extends SingleChildRenderObjectWidget {
  const _Medida({required this.onHeight, super.child});
  final ValueChanged<double> onHeight;

  @override
  _RenderMedida createRenderObject(BuildContext context) => _RenderMedida(onHeight);

  @override
  void updateRenderObject(BuildContext context, _RenderMedida r) => r.onHeight = onHeight;
}

class _RenderMedida extends RenderProxyBox {
  _RenderMedida(this.onHeight);
  ValueChanged<double> onHeight;
  double? _ultima;

  @override
  void performLayout() {
    super.performLayout();
    final h = size.height;
    if (h == _ultima) return;
    _ultima = h;
    SchedulerBinding.instance.addPostFrameCallback((_) => onHeight(h));
  }
}

/// Tabela Grátis × Pro × Max numa folha de baixo.
Future<void> showSsPlanCompare(
  BuildContext context,
  List<SsPlanCompareRow> rows, {
  SsTier current = SsTier.free,
  String? highlight,
  List<String>? names,
}) => showModalBottomSheet<void>(
  context: context,
  // v1.14.3: por cima da barra de abas (ver [showSsSheet]).
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (ctx) => SafeArea(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .85),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(SsSpace.standard, 0, SsSpace.standard, SsSpace.standard),
        child: SsPlanCompareTable(rows, current: current, highlight: highlight, names: names),
      ),
    ),
  ),
);

class SsPlanCompareTable extends StatelessWidget {
  const SsPlanCompareTable(this.rows, {super.key, this.current = SsTier.free, this.highlight, this.names});

  final List<SsPlanCompareRow> rows;
  final SsTier current;
  final String? highlight;

  /// Padrão: [SsStrings.planNames].
  final List<String>? names;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final str = SsStrings.of(context);
    final names = this.names ?? str.planNames;
    Widget cell(String t, SsTier tier, {bool head = false}) {
      final on = tier == current;
      final color = head || on ? ssTierColor(context, tier) : (t == '—' ? s.onSurfaceVariant : s.onSurface);
      return Expanded(
        child: Text(
          t,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: color,
            fontSize: head ? 13 : 13.5,
            fontWeight: head || on ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          str.comparePlans,
          style: TextStyle(color: s.onSurface, fontSize: AppType.title, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: SsSpace.betweenItems),
        _box(
          context,
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  SsSpace.standard,
                  SsSpace.betweenItems,
                  SsSpace.standard,
                  SsSpace.inGroup,
                ),
                child: Row(
                  children: [
                    const Expanded(flex: 3, child: SizedBox.shrink()),
                    cell(names[0], SsTier.free, head: true),
                    cell(names[1], SsTier.pro, head: true),
                    cell(names[2], SsTier.max, head: true),
                  ],
                ),
              ),
              for (final r in rows)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: SsSpace.standard, vertical: SsSpace.betweenItems),
                  decoration: BoxDecoration(
                    color: r.label == highlight ? s.primaryContainer : null,
                    border: Border(top: BorderSide(color: s.outlineVariant)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(
                          r.label,
                          style: TextStyle(color: s.onSurface, fontSize: AppType.detail, fontWeight: FontWeight.w700),
                        ),
                      ),
                      cell(r.free, SsTier.free),
                      cell(r.pro, SsTier.pro),
                      cell(r.max, SsTier.max),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

Widget _pill(String text, Color color) => Container(
  padding: const EdgeInsets.symmetric(horizontal: SsSpace.inGroup, vertical: SsSpace.fine),
  decoration: BoxDecoration(color: color.withValues(alpha: .14), borderRadius: BorderRadius.circular(999)),
  child: Text(
    text,
    style: TextStyle(color: color, fontSize: AppType.caption, fontWeight: FontWeight.w700),
  ),
);

Widget _box(
  BuildContext context, {
  required Widget child,
  Color? border,
  double width = 1,
  EdgeInsetsGeometry padding = const EdgeInsets.all(SsSpace.standard),
}) {
  final s = Theme.of(context).colorScheme;
  return Container(
    padding: padding,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: s.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: border ?? s.outlineVariant.withValues(alpha: .6), width: width),
    ),
    child: child,
  );
}
