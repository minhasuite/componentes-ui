import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'density.dart';
import 'space.dart';
import 'ss_async.dart';
import 'motion.dart';
import 'ss_strings.dart';
import 'v1110/cupertino.dart' show ssBouncingAlways, ssCupertinoRefresh;
import 'v1110/platform.dart';
import 'v11230/hierarquia.dart' show SsFabScope;

/// Tela com título grande que encolhe ao rolar: monta um `CustomScrollView`
/// com o [SsSliverHeader] e os seus [slivers]. Vai no `body` do Scaffold
/// (sem AppBar).
class SsScreenHeader extends StatelessWidget implements SsSelfScrolling {
  const SsScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.summary,
    this.bottom,
    this.bottomHeight = 52,
    this.controller,
    this.leading,
    this.onRefresh,
    required this.slivers,
    this.titleLeading,
    this.titleWidget,
    this.collapseTint = false,
  });

  /// v1.14.0 (par do `collapse_tint:` do Ss::PageComponent): ver [SsSliverHeader.collapseTint].
  final bool collapseTint;

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget? summary;
  final Widget? bottom;
  final double bottomHeight;
  final ScrollController? controller;

  /// Ver [SsSliverHeader.leading].
  final Widget? leading;

  /// Ver [SsSliverHeader.titleLeading].
  final Widget? titleLeading;

  /// Ver [SsSliverHeader.titleWidget].
  final Widget? titleWidget;

  /// Puxar para atualizar (o [SsPullToRefresh] por fora da rolagem).
  final Future<void> Function()? onRefresh;
  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) {
    // v1.123.0: dentro do SsFabScope (o SsFabScaffold), o fim da rolagem sobe pelo respiro do botão flutuante, e o
    // safeListPadding de dentro não soma de novo. Fora do escopo, nada muda.
    final fim = SsFabScope.sliverEnd(context);
    Widget marca(Widget w) => fim == null ? w : SsFabScope.consumed(child: w);
    // v1.11.0: no iOS, o puxar do iOS fica logo abaixo do cabeçalho preso (como na barra do sistema).
    if (onRefresh != null && SsPlatform.cupertino(context)) {
      return marca(_view(refresh: ssCupertinoRefresh(context, onRefresh!), physics: ssBouncingAlways, end: fim));
    }
    final view = _view(end: fim);
    return marca(onRefresh == null ? view : SsPullToRefresh(onRefresh: onRefresh!, child: view));
  }

  Widget _view({Widget? refresh, ScrollPhysics? physics, Widget? end}) => CustomScrollView(
    controller: controller,
    physics: physics,
    slivers: [
      SsSliverHeader(
        title: title,
        subtitle: subtitle,
        actions: actions,
        summary: summary,
        bottom: bottom,
        bottomHeight: bottomHeight,
        leading: leading,
        titleLeading: titleLeading,
        titleWidget: titleWidget,
        collapseTint: collapseTint,
      ),
      ?refresh,
      ...slivers,
      ?end,
    ],
  );
}

/// Cabeçalho para `CustomScrollView`: título grande (28) que, ao rolar, vai
/// para a barra compacta (some embaixo e aparece em cima, crescendo de leve).
/// [summary] (ex.: total do mês em SsAmount) fica sempre na barra; [bottom]
/// (ex.: SsChipBar, SsSegmented) fica preso embaixo, com [bottomHeight].
/// Respeita a área segura de cima.
///
/// v0.16: com [background] (capa com foto, herói do registro), a área grande
/// mostra esse widget (altura [backgroundHeight]) no lugar do título grande;
/// o título fica sempre na barra, a capa sobe e some ao rolar e o [bottom]
/// (abas) continua preso. Dentro de um `NestedScrollView`, vai num
/// `SliverOverlapAbsorber` como o `SliverAppBar`.
class SsSliverHeader extends StatelessWidget {
  const SsSliverHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.summary,
    this.bottom,
    this.bottomHeight = 52,
    this.leading,
    this.titleLeading,
    this.titleWidget,
    this.background,
    this.backgroundHeight = 180,
    this.collapseTint = false,
    this.ambient,
  });

  /// v1.132.0 (ui-design 6b): a luz ambiente da foto de destaque, normalmente um [SsAmbientLight] com o mesmo
  /// `ImageProvider` da capa. Pinta a faixa da barra de status e da barra (os 56 px acima da capa), aberta e
  /// recolhida, e acerta o estilo dos ícones da barra de status pela cor dela. Título, voltar e ações ficam por cima.
  /// Só em tela de detalhe com foto real; sem foto, não passe (o topo fica como sempre). Nulo: nada muda.
  final Widget? ambient;

  /// v1.14.0: aberto, o cabeçalho é transparente (o fundo da tela passa por trás); ao rolar, o título grande vira
  /// o pequeno e o fundo passa à superfície ([SsColors.surface]) com a sombra da barra, junto do dedo. Sem ele, o
  /// fundo é sempre o da tela, com o fio embaixo (como antes).
  final bool collapseTint;

  final String title;

  /// Capa entre a barra e o [bottom] (foto com gradiente, cartão do registro).
  final Widget? background;

  /// Altura da capa aberta (sem a barra e sem o [bottom]).
  final double backgroundHeight;

  /// Antes do título grande (ícone tonal, avatar, herói pequeno): até 40 px
  /// de altura, centrado no bloco do título. Some junto com o título ao rolar.
  final Widget? titleLeading;

  /// No lugar do título grande (ícone + texto, marca): ocupa a área do
  /// título (52 px; 74 com [subtitle], que então não aparece). A barra
  /// compacta e o leitor de tela continuam com [title].
  final Widget? titleWidget;
  final String? subtitle;

  /// À esquerda da barra. Sem ele, a tela aberta por cima de outra ganha o
  /// botão de voltar sozinha (como a AppBar).
  final Widget? leading;

  /// Normalmente [SsHeaderAction]s.
  final List<Widget> actions;
  final Widget? summary;
  final Widget? bottom;
  final double bottomHeight;

  @override
  Widget build(BuildContext context) => SliverPersistentHeader(
    pinned: true,
    delegate: _Delegate(
      header: this,
      leading:
          leading ??
          ((ModalRoute.of(context)?.canPop ?? false)
              ? SsHeaderAction(
                  icon: SsPlatform.backIcon(context),
                  tooltip: SsStrings.of(context).back,
                  onPressed: () => Navigator.maybePop(context),
                )
              : null),
      top: MediaQuery.paddingOf(context).top,
      scale: MediaQuery.textScalerOf(context).scale(100) / 100,
      reduce: reduceMotion(context),
      c: SsColors.of(context),
    ),
  );
}

const _bar = 56.0;

class _Delegate extends SliverPersistentHeaderDelegate {
  _Delegate({
    required this.header,
    required this.leading,
    required this.top,
    required this.scale,
    required this.reduce,
    required this.c,
  });

  final SsSliverHeader header;
  final Widget? leading;
  final double top;

  /// Escala da fonte: o título grande cresce junto (senão estoura em 1,6×).
  final double scale;
  final bool reduce;
  final SsColors c;

  double get _large =>
      header.background != null ? header.backgroundHeight : (header.subtitle == null ? 52 : 74) * math.max(1, scale);
  double get _bottom => header.bottom == null ? 0 : header.bottomHeight;

  @override
  double get maxExtent => top + _bar + _large + _bottom;

  @override
  double get minExtent => top + _bar + _bottom;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final t = (shrinkOffset / _large).clamp(0.0, 1.0);
    // O título pequeno só entra quando o grande já quase saiu.
    final h = header;
    final capa = h.background != null;
    final small = capa ? 1.0 : ((t - .6) / .4).clamp(0.0, 1.0);
    final tint = h.collapseTint;
    final fundo = Theme.of(context).scaffoldBackgroundColor;
    return Material(
      color: tint ? Color.lerp(fundo.withValues(alpha: 0), c.surface, t) : fundo,
      shape: Border(
        bottom: BorderSide(color: c.line.withValues(alpha: c.line.a * t * (tint && !c.isDark ? .5 : 1))),
      ),
      // A sombra da barra chega junto com a cor (no escuro o fio basta).
      elevation: tint && !c.isDark ? 3 * t : 0,
      shadowColor: c.ink.withValues(alpha: .18),
      child: Stack(
        children: [
          // v1.132.0: a luz ambiente na faixa da barra de status e da barra, por baixo do título e das ações.
          if (h.ambient != null) Positioned(left: 0, right: 0, top: 0, height: top + _bar, child: h.ambient!),
          if (capa)
            // A capa sobe por baixo da barra (recortada embaixo dela) e apaga no fim.
            Positioned(
              left: 0,
              right: 0,
              top: top + _bar,
              height: math.max(0.0, _large - shrinkOffset),
              child: ClipRect(
                child: OverflowBox(
                  minHeight: _large,
                  maxHeight: _large,
                  alignment: Alignment.bottomCenter,
                  child: Opacity(opacity: reduce ? (t < 1 ? 1 : 0) : 1 - t * t, child: h.background),
                ),
              ),
            )
          else
            Positioned(
              left: 20,
              right: 20,
              top: top + _bar - shrinkOffset.clamp(0, _large),
              height: _large,
              child: Opacity(
                opacity: 1 - t,
                child: Semantics(
                  header: true,
                  label: h.titleWidget == null ? null : h.title,
                  child: h.titleWidget != null
                      ? Align(alignment: Alignment.centerLeft, child: h.titleWidget)
                      : _comLeading(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                h.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: c.ink,
                                  fontSize: AppType.screenTitle,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.01 * AppType.screenTitle,
                                  height: 1.2,
                                ),
                              ),
                              if (h.subtitle != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: SsSpace.fine),
                                  child: Text(
                                    h.subtitle!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: c.muted,
                                      fontSize: AppType.detail,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                ),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            top: top,
            height: _bar,
            child: Padding(
              padding: EdgeInsets.only(
                left: leading == null ? SsSpace.standard : SsSpace.inGroup,
                right: SsSpace.betweenItems,
              ),
              child: Row(
                children: [
                  if (leading != null)
                    Padding(
                      padding: const EdgeInsets.only(right: SsSpace.fine),
                      child: leading,
                    ),
                  Expanded(
                    child: ExcludeSemantics(
                      excluding: small == 0,
                      child: Opacity(
                        opacity: small,
                        child: Transform.scale(
                          scale: reduce ? 1 : .92 + .08 * small,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            h.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: c.ink, fontSize: AppType.title, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (h.summary != null)
                    Padding(
                      padding: const EdgeInsets.only(right: SsSpace.inGroup),
                      child: h.summary,
                    ),
                  for (final a in h.actions)
                    Padding(
                      padding: const EdgeInsets.only(left: SsSpace.fine),
                      child: a,
                    ),
                ],
              ),
            ),
          ),
          if (h.bottom != null) Positioned(left: 0, right: 0, bottom: 0, height: _bottom, child: h.bottom!),
        ],
      ),
    );
  }

  /// Título grande com o [SsSliverHeader.titleLeading] na frente.
  Widget _comLeading(Widget titulo) {
    final l = header.titleLeading;
    if (l == null) return titulo;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: SsSpace.betweenItems),
          child: ConstrainedBox(constraints: const BoxConstraints(maxHeight: 40, maxWidth: 56), child: l),
        ),
        Expanded(child: titulo),
      ],
    );
  }

  @override
  bool shouldRebuild(_Delegate old) => true;
}

/// Botão redondo de ação do cabeçalho (40 px no padrão, o `iconButton` da
/// [SsDensity]; alvo de 48), com tooltip e
/// [badge] opcional ("3"; texto vazio vira só um ponto).
class SsHeaderAction extends StatelessWidget {
  const SsHeaderAction({super.key, required this.icon, required this.tooltip, this.onPressed, this.badge});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    Widget i = Icon(icon, size: d.iconSize + 1);
    if (badge != null) {
      i = Badge(
        label: badge!.isEmpty ? null : Text(badge!),
        backgroundColor: AppColors.danger,
        textColor: AppColors.onDark,
        child: i,
      );
    }
    // O nome do botão para o leitor de tela é o tooltip, uma vez só: o número do selo é só visual (com ele o
    // leitor lia "7" e o botão ficava sem nome). O balão do toque longo continua.
    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: IconButton(
        onPressed: onPressed,
        icon: Semantics(
          label: tooltip,
          child: ExcludeSemantics(child: i),
        ),
        style: IconButton.styleFrom(
          backgroundColor: c.field,
          foregroundColor: c.ink2,
          fixedSize: Size.square(d.iconButton),
          minimumSize: Size.square(d.iconButton),
          // O alvo de toque segue 48 mesmo com o desenho menor (compacto).
          tapTargetSize: MaterialTapTargetSize.padded,
          shape: const CircleBorder(),
        ),
      ),
    );
  }
}
