// v0.9 (lote b): mídia — anexos, carrossel e trilho de miniaturas.
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/gestures.dart' show Drag;
import 'package:flutter/services.dart' show KeyUpEvent, LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../density.dart';
import '../space.dart';
import '../motion.dart';
import '../ss_strings.dart';
import '../v11140/focus.dart' show ssFocusVisible;

/// Um botão do [SsAttachBar].
class SsAttachItem {
  const SsAttachItem(this.icon, this.label, {this.onTap, this.color});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  /// Padrão: a paleta da suíte, na ordem.
  final Color? color;
}

/// Fileira de botões quadrados coloridos com ícone para anexar (foto,
/// documento, contato, local). Entram em cascata, crescendo com mola. O
/// ícone fica escuro quando a cor de fundo é clara (amarelo), para contrastar.
class SsAttachBar extends StatelessWidget {
  const SsAttachBar({super.key, required this.items, this.size});

  final List<SsAttachItem> items;

  /// Lado do quadrado (padrão: o botão da [SsDensity] + 8, 56 no padrão).
  final double? size;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final reduzir = reduceMotion(context);
    final size = this.size ?? SsDensity.of(context).controlHeight + 8;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++)
          Flexible(
            child: _Entra(
              index: i,
              off: reduzir,
              child: Semantics(
                button: true,
                label: items[i].label,
                excludeSemantics: true,
                child: SsPressable(
                  onTap: items[i].onTap,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Builder(
                        builder: (context) {
                          final cor = items[i].color ?? c.series[i % c.series.length];
                          final claro = ThemeData.estimateBrightnessForColor(cor) == Brightness.light;
                          return Container(
                            width: size,
                            height: size,
                            decoration: BoxDecoration(
                              color: cor,
                              borderRadius: BorderRadius.circular(size * .32),
                              boxShadow: [
                                BoxShadow(
                                  color: cor.withValues(alpha: .35),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                  spreadRadius: -6,
                                ),
                              ],
                            ),
                            child: Icon(
                              items[i].icon,
                              color: claro ? AppColors.inkLight : AppColors.onDark,
                              size: size * .44,
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: SsSpace.inGroup),
                      Text(
                        items[i].label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: c.ink2, fontSize: AppType.caption, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Entra extends StatelessWidget {
  const _Entra({required this.index, required this.off, required this.child});
  final int index;
  final bool off;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (off) return child;
    final delay = math.min(index, 8) * 50;
    final total = SsMotion.slow.inMilliseconds + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      builder: (_, t, child) {
        final k = ((t * total - delay) / SsMotion.slow.inMilliseconds).clamp(0.0, 1.0);
        return Opacity(
          opacity: Curves.easeOut.transform(k),
          child: Transform.scale(scale: .6 + .4 * SsMotion.spring.transform(k), child: child),
        );
      },
      child: child,
    );
  }
}

/// Indicador do [SsSnapCarousel].
enum SsCarouselIndicator { dots, counter, none }

/// Carrossel que para em cada item: o do meio maior, os vizinhos cortados nas
/// bordas e encolhidos. Ao soltar, assenta no item com mola (passa um pouco e
/// volta). Indicador de bolinhas (a ativa vira pílula com mola) ou "2/5".
///
/// v1.91.0: com [depth], o carrossel ganha profundidade: o cartão do centro fica
/// à frente, em tamanho cheio, e os vizinhos (até 2 de cada lado) ficam menores
/// (~0,82), desfocados (até 6 px) e por trás dele, puxados para o meio. Ao
/// arrastar, o próximo vem para a frente. O toque e o leitor de tela vão ao
/// cartão do centro na área em que ele cobre o vizinho. Com Reduzir movimento
/// o estado final aparece direto, sem interpolar pelo arrasto.
///
/// v1.111.0: no modo profundidade, só o cartão do centro recebe toque nos
/// filhos; tocar na parte visível de um vizinho só o traz para o centro (sem
/// animar com Reduzir movimento). Com um item só, o indicador não aparece.
///
/// v1.119.0 (TV e teclado): com o foco num cartão, as setas para os lados trocam de item (sem animar com Reduzir
/// movimento) e o foco segue no cartão do centro; nas pontas a seta não prende (o foco sai do carrossel). Só o
/// cartão do centro recebe foco.
class SsSnapCarousel extends StatefulWidget {
  const SsSnapCarousel({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.height = 220,
    this.viewportFraction = .78,
    this.indicator = SsCarouselIndicator.dots,
    this.initialPage = 0,
    this.onPageChanged,
    this.depth = false,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double height;
  final double viewportFraction;
  final SsCarouselIndicator indicator;
  final int initialPage;
  final ValueChanged<int>? onPageChanged;

  /// v1.91.0: modo profundidade (centro à frente, vizinhos menores, desfocados e
  /// por trás). Falso (padrão): os vizinhos só encolhem e apagam, como antes.
  final bool depth;

  /// v1.91.0: desfoque máximo dos vizinhos no modo profundidade.
  static const double maxBlur = 6;

  @override
  State<SsSnapCarousel> createState() => _SsSnapCarouselState();
}

class _SsSnapCarouselState extends State<SsSnapCarousel> {
  late final _pc = PageController(viewportFraction: widget.viewportFraction, initialPage: widget.initialPage);
  late int _atual = widget.initialPage;

  // v1.119.0: um nó (sem foco próprio) por cartão, para levar o foco ao novo centro depois da seta.
  final Map<int, FocusNode> _nos = {};
  bool _seguir = false;

  FocusNode _no(int i) => _nos.putIfAbsent(
    i,
    () => FocusNode(debugLabel: 'SsSnapCarousel $i', canRequestFocus: false, skipTraversal: true),
  );

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_modo);
    _pc.dispose();
    for (final n in _nos.values) {
      n.dispose();
    }
    super.dispose();
  }

  void _modo(FocusHighlightMode _) {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_modo);
  }

  void _mudou(int i) {
    SsHaptics.tick();
    setState(() => _atual = i);
    widget.onPageChanged?.call(i);
    if (!_seguir) return;
    _seguir = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final alvo = _no(i).traversalDescendants.where((n) => n.canRequestFocus).firstOrNull;
      alvo?.requestFocus();
    });
  }

  KeyEventResult _tecla(FocusNode _, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k != LogicalKeyboardKey.arrowLeft && k != LogicalKeyboardKey.arrowRight) return KeyEventResult.ignored;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final passo = (k == LogicalKeyboardKey.arrowRight) != rtl ? 1 : -1;
    final alvo = _atual + passo;
    if (alvo < 0 || alvo >= widget.itemCount) return KeyEventResult.ignored;
    _seguir = true;
    _ir(alvo);
    return KeyEventResult.handled;
  }

  /// O cartão [i] com o nó dele; fora do centro, sem foco.
  Widget _focavel(int i, Widget card) => Focus(
    focusNode: _no(i),
    includeSemantics: false,
    child: ExcludeFocus(excluding: i != _atual, child: card),
  );

  double get _page =>
      _pc.hasClients && _pc.position.haveDimensions ? (_pc.page ?? _atual.toDouble()) : _atual.toDouble();

  // ---- modo profundidade (v1.91.0) ------------------------------------------
  // O PageView pinta em ordem de índice (o seguinte por cima do central), então
  // no modo profundidade ele fica por baixo, invisível e sem toque, só dono da
  // posição (mola, snap, onPageChanged). Os cartões são um Stack ordenado pela
  // distância ao centro (o central por último, à frente), e o arrasto sobre eles
  // move a posição do PageView pelo mesmo caminho do Scrollable (hold/drag).
  Drag? _drag;
  ScrollHoldController? _hold;

  void _down(DragDownDetails d) {
    if (!_pc.hasClients) return;
    _hold = _pc.position.hold(() => _hold = null);
  }

  void _start(DragStartDetails d) {
    if (!_pc.hasClients) return;
    _drag = _pc.position.drag(d, () => _drag = null);
  }

  void _update(DragUpdateDetails d) => _drag?.update(d);

  void _end(DragEndDetails d) => _drag?.end(d);

  void _cancel() {
    _hold?.cancel();
    _drag?.cancel();
  }

  void _ir(int i) {
    if (i < 0 || i >= widget.itemCount || !_pc.hasClients) return;
    if (reduceMotion(context)) {
      _pc.jumpToPage(i);
    } else {
      _pc.animateToPage(i, duration: SsMotion.medium, curve: SsMotion.standard);
    }
  }

  Widget _profundidade(BuildContext context) {
    final reduzir = reduceMotion(context);
    final strings = SsStrings.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth * widget.viewportFraction;
        return Stack(
          fit: StackFit.expand,
          children: [
            // Dono da posição: sem pintura, sem toque e fora da semântica.
            IgnorePointer(
              child: ExcludeSemantics(
                child: Opacity(
                  opacity: 0,
                  child: PageView.builder(
                    controller: _pc,
                    physics: reduzir
                        ? null
                        : _MolaPagina(parent: ScrollConfiguration.of(context).getScrollPhysics(context)),
                    itemCount: widget.itemCount,
                    onPageChanged: _mudou,
                    itemBuilder: (_, _) => const SizedBox.expand(),
                  ),
                ),
              ),
            ),
            Semantics(
              container: true,
              explicitChildNodes: true,
              onScrollLeft: _atual < widget.itemCount - 1 ? () => _ir(_atual + 1) : null,
              onScrollRight: _atual > 0 ? () => _ir(_atual - 1) : null,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragDown: _down,
                onHorizontalDragStart: _start,
                onHorizontalDragUpdate: _update,
                onHorizontalDragEnd: _end,
                onHorizontalDragCancel: _cancel,
                // v1.119.0: pelo D-pad o recorte abre na vertical (o anel do cartão do centro aparece inteiro); no
                // toque, o recorte de sempre.
                child: ClipRect(
                  clipper: ssFocusVisible() ? const _SoLados() : null,
                  child: AnimatedBuilder(
                    animation: _pc,
                    builder: (context, _) {
                      // Com Reduzir movimento, o estado final vem do item atual,
                      // sem interpolar pelo arrasto.
                      final pagina = reduzir ? _atual.toDouble() : _page;
                      final perto = pagina.round();
                      final visiveis = [
                        for (var i = math.max(0, perto - 2); i <= math.min(widget.itemCount - 1, perto + 2); i++)
                          if ((i - pagina).abs() < 2.5) i,
                      ]..sort((a, b) => (b - pagina).abs().compareTo((a - pagina).abs()));
                      return Stack(
                        alignment: Alignment.center,
                        children: [for (final i in visiveis) _cartaoProfundo(context, i, i - pagina, w, strings)],
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _cartaoProfundo(BuildContext context, int i, double t, double w, SsStrings strings) {
    final a = t.abs();
    final p = _profundidadeEm(a);
    Widget card = Padding(
      padding: const EdgeInsets.symmetric(horizontal: SsSpace.inGroup),
      child: _focavel(i, widget.itemBuilder(context, i)),
    );
    // Sem filtro no central (d≈0): o desfoque só entra quando há o que desfocar.
    // v1.119.0: o filtro fica sempre na árvore e só liga com desfoque (sem recriar o cartão, que perderia o foco).
    card = ImageFiltered(
      enabled: p.blur > .05,
      imageFilter: ImageFilter.blur(sigmaX: p.blur, sigmaY: p.blur, tileMode: TileMode.decal),
      child: card,
    );
    final centro = a < .5;
    return Transform.translate(
      key: ValueKey<int>(i),
      offset: Offset(t.sign * p.shift * w, 0),
      child: Transform.scale(
        scale: p.scale,
        child: Opacity(
          opacity: p.opacity,
          child: SizedBox(
            width: w,
            // Só o cartão do centro entra na semântica; os vizinhos se alcançam
            // pelas ações de rolar do carrossel.
            // v1.111.0: o vizinho não repassa o toque aos filhos (o botão dele
            // não dispara): tocar nele só o traz para o centro.
            child: centro
                ? Semantics(label: strings.itemOf(i + 1, widget.itemCount), child: card)
                : ExcludeSemantics(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _ir(i),
                      child: IgnorePointer(child: card),
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  // v1.111.0: com um item só não há para onde ir; o indicador some.
  SsCarouselIndicator get _indicador => widget.itemCount > 1 ? widget.indicator : SsCarouselIndicator.none;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.depth)
          Focus(
            canRequestFocus: false,
            skipTraversal: true,
            includeSemantics: false,
            onKeyEvent: _tecla,
            child: SizedBox(height: widget.height, child: _profundidade(context)),
          )
        else
          Focus(
            canRequestFocus: false,
            skipTraversal: true,
            includeSemantics: false,
            onKeyEvent: _tecla,
            child: SizedBox(
              height: widget.height,
              child: PageView.builder(
                controller: _pc,
                // Assenta na página com mola (passa um tiquinho e volta).
                physics: reduceMotion(context)
                    ? null
                    : _MolaPagina(parent: ScrollConfiguration.of(context).getScrollPhysics(context)),
                itemCount: widget.itemCount,
                onPageChanged: _mudou,
                itemBuilder: (context, i) => AnimatedBuilder(
                  animation: _pc,
                  builder: (context, child) {
                    final d = (_page - i).abs().clamp(0.0, 1.0);
                    return Transform.scale(
                      scale: 1 - .1 * d,
                      child: Opacity(opacity: 1 - .35 * d, child: child),
                    );
                  },
                  child: Semantics(
                    label: SsStrings.of(context).itemOf(i + 1, widget.itemCount),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: SsSpace.inGroup),
                      child: _focavel(i, widget.itemBuilder(context, i)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (_indicador != SsCarouselIndicator.none) const SizedBox(height: SsSpace.betweenItems),
        switch (_indicador) {
          SsCarouselIndicator.none => const SizedBox.shrink(),
          SsCarouselIndicator.counter => Container(
            padding: const EdgeInsets.symmetric(horizontal: SsSpace.betweenItems, vertical: SsSpace.inGroup),
            decoration: BoxDecoration(color: c.field, borderRadius: BorderRadius.circular(AppRadius.pill)),
            child: Text(
              '${_atual + 1}/${widget.itemCount}',
              semanticsLabel: SsStrings.of(context).nOfTotal(_atual + 1, widget.itemCount),
              style: AppTheme.number(context, size: AppType.caption, color: c.ink2),
            ),
          ),
          SsCarouselIndicator.dots => ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: SsSpace.inGroup,
              children: [
                for (var i = 0; i < widget.itemCount; i++)
                  AnimatedContainer(
                    duration: reduceMotion(context) ? Duration.zero : SsMotion.indicator,
                    curve: SsMotion.bounce,
                    width: i == _atual ? 20 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: i == _atual ? c.accent : c.muted2,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
              ],
            ),
          ),
        },
      ],
    );
  }
}

/// Escala, deslocamento (em larguras de item, a partir do centro), desfoque e
/// opacidade de um cartão do modo profundidade a uma distância [a] (0 no
/// centro, 1 no vizinho, 2 no seguinte).
({double scale, double shift, double blur, double opacity}) _profundidadeEm(double a) {
  final perto = a.clamp(0.0, 1.0);
  final longe = (a - 1).clamp(0.0, 1.0);
  return (
    scale: 1 - .18 * perto - .14 * longe,
    // O vizinho fica com o centro na borda do central (meia largura), parcialmente
    // por baixo dele; o seguinte, um pouco mais para fora e atrás do vizinho.
    shift: .5 * perto + .3 * longe,
    blur: SsSnapCarousel.maxBlur * perto,
    // A queda de opacidade só começa depois do meio do caminho: o cartão da frente
    // fica sempre opaco e não deixa ver o de trás na troca.
    opacity: 1 - .24 * (a - .5).clamp(0.0, .5) - .38 * longe,
  );
}

/// v1.119.0: recorta só os lados (o anel do foco passa um pouco em cima e embaixo).
class _SoLados extends CustomClipper<Rect> {
  const _SoLados();

  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, -8, size.width, size.height + 8);

  @override
  bool shouldReclip(_SoLados old) => false;
}

/// Física de página com mola subamortecida: o snap passa ~4% e assenta.
class _MolaPagina extends ScrollPhysics {
  const _MolaPagina({super.parent});

  @override
  _MolaPagina applyTo(ScrollPhysics? ancestor) => _MolaPagina(parent: buildParent(ancestor));

  @override
  SpringDescription get spring => SpringDescription.withDampingRatio(mass: .5, stiffness: 140, ratio: .7);
}

/// Miniaturas em coluna (ao lado da foto grande do produto, da planta): a
/// ativa ganha borda na cor da marca e as outras ficam apagadas. Setas em
/// cima e embaixo rolam uma miniatura; somem nas pontas.
class SsThumbRail extends StatefulWidget {
  const SsThumbRail({
    super.key,
    required this.count,
    required this.thumbBuilder,
    required this.selected,
    required this.onSelect,
    this.thumbSize = 64,
  });

  final int count;
  final IndexedWidgetBuilder thumbBuilder;
  final int selected;
  final ValueChanged<int> onSelect;
  final double thumbSize;

  @override
  State<SsThumbRail> createState() => _SsThumbRailState();
}

class _SsThumbRailState extends State<SsThumbRail> {
  final _s = ScrollController();
  bool _podeSubir = false;
  bool _podeDescer = false;

  double get _passo => widget.thumbSize + 10;

  @override
  void initState() {
    super.initState();
    _s.addListener(_atualiza);
    WidgetsBinding.instance.addPostFrameCallback((_) => _atualiza());
  }

  void _atualiza() {
    if (!mounted || !_s.hasClients) return;
    final p = _s.position;
    final sobe = p.pixels > 1;
    final desce = p.pixels < p.maxScrollExtent - 1;
    if (sobe != _podeSubir || desce != _podeDescer) {
      setState(() {
        _podeSubir = sobe;
        _podeDescer = desce;
      });
    }
  }

  void _rola(int dir) {
    final alvo = (_s.offset + dir * _passo).clamp(0.0, _s.position.maxScrollExtent);
    _s.animateTo(alvo, duration: reduceMotion(context) ? Duration.zero : SsMotion.base, curve: Curves.easeOutCubic);
  }

  @override
  void didUpdateWidget(SsThumbRail old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected && _s.hasClients) {
      final vp = _s.position.viewportDimension;
      final top = widget.selected * _passo;
      if (top < _s.offset || top + _passo > _s.offset + vp) {
        final alvo = (top - (vp - _passo) / 2).clamp(0.0, _s.position.maxScrollExtent);
        _s.animateTo(alvo, duration: SsMotion.base, curve: Curves.easeOutCubic);
      }
    }
  }

  @override
  void dispose() {
    _s.dispose();
    super.dispose();
  }

  Widget _seta(IconData icon, bool on, int dir, String label) {
    final c = SsColors.of(context);
    return AnimatedOpacity(
      opacity: on ? 1 : 0,
      duration: SsMotion.fast,
      child: IgnorePointer(
        ignoring: !on,
        child: Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          child: SsPressable(
            onTap: () => _rola(dir),
            child: SizedBox(
              width: math.max(48, widget.thumbSize),
              height: 36,
              child: Icon(icon, color: c.ink2),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    return SizedBox(
      width: math.max(48, widget.thumbSize + 8),
      child: Column(
        children: [
          _seta(Icons.keyboard_arrow_up_rounded, _podeSubir, -1, SsStrings.of(context).previousThumbs),
          Expanded(
            child: ListView.separated(
              controller: _s,
              padding: const EdgeInsets.symmetric(vertical: SsSpace.fine),
              itemCount: widget.count,
              separatorBuilder: (_, _) => const SizedBox(height: SsSpace.betweenItems),
              itemBuilder: (context, i) {
                final on = i == widget.selected;
                return Center(
                  child: Semantics(
                    button: true,
                    selected: on,
                    label: SsStrings.of(context).imageOf(i + 1, widget.count),
                    child: SsPressable(
                      onTap: () {
                        if (!on) widget.onSelect(i);
                      },
                      child: AnimatedOpacity(
                        opacity: on ? 1 : .55,
                        duration: SsMotion.fast,
                        child: AnimatedContainer(
                          duration: reduceMotion(context) ? Duration.zero : SsMotion.base,
                          curve: SsMotion.spring,
                          width: widget.thumbSize,
                          height: widget.thumbSize,
                          // ss-space: ok anel de seleção de 3 px em volta da miniatura
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(AppRadius.field + 3),
                            border: Border.all(color: on ? c.accent : Colors.transparent, width: 2),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.field - 2),
                            child: widget.thumbBuilder(context, i),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          _seta(Icons.keyboard_arrow_down_rounded, _podeDescer, 1, SsStrings.of(context).nextThumbs),
        ],
      ),
    );
  }
}
