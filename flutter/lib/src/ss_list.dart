import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'density.dart';
import 'motion.dart';
import 'ss_badge.dart' show SsTone;
import 'space.dart';
import 'ss_context_menu.dart';
import 'ss_strings.dart';
import 'ss_swipe.dart';

/// Item de lista: ícone num quadrado no tom da categoria (14%), título e
/// subtítulo, e o valor à direita em DM Mono. Sem [tone], usa a cor da marca.
/// Com [onTap], afunda de leve no toque e volta com mola ([SsPressable]).
class SsListItem extends StatelessWidget {
  const SsListItem({
    super.key,
    required this.title,
    this.icon,
    this.leading,
    this.subtitle,
    this.value,
    this.valueColor,
    this.valueCaption,
    this.tone,
    this.onTap,
    this.onLongPress,
    this.trailing,
    this.dimmed = false,
    this.maxLines = 1,
    this.subtitleMaxLines,
    this.subtitleTone,
    this.valueTone,
    this.contextActions = const [],
    this.swipeStart,
    this.swipeEnd,
    this.swipeEndActions,
    this.autofocus = false,
  }) : assert(swipeEnd == null || swipeEndActions == null, 'SsListItem: use swipeEnd: ou swipeEndActions:');

  /// v1.9: o toque longo abre o [SsContextMenu] com estas ações (o item levanta e as ações aparecem
  /// ancoradas); no leitor de tela viram ações personalizadas do item. Ganha do [onLongPress]. Par do menu ⋮
  /// do web (`Ss::RowActionsComponent`).
  final List<SsContextAction> contextActions;

  /// v1.114.0: a linha já abre com o foco (a primeira parada do D-pad da TV ou do teclado). OK aciona o
  /// [onTap]; segurar o OK, o [onLongPress].
  final bool autofocus;

  /// v1.9: deslizar para a direita ([swipeStart]) ou para a esquerda ([swipeEnd]) faz a ação rápida
  /// ([SsSwipeAction]; destrutiva encolhe o item). Use com `key:` estável na lista. No web as mesmas
  /// ações vão no menu ⋮.
  final SsSwipeSide? swipeStart;
  final SsSwipeSide? swipeEnd;

  /// v1.85.0: arrastar para a esquerda revela estes botões (Arquivar, Apagar) e a linha fica aberta; a ação é
  /// no toque no botão ([SsSwipeAction.endActions]). Não combina com [swipeEnd]. Par web:
  /// `Ss::RowActionsComponent(swipe: true)`, que faz o mesmo no toque.
  final List<SsSwipeSide>? swipeEndActions;

  /// v0.20: pinta o subtítulo no tom ("Vence hoje" em [SsTone.danger],
  /// "Pago" em [SsTone.success]); par do `.ss-item-sub[data-tone]` /
  /// `Ss::ListItemComponent(subtitle_tone:)` do web.
  final SsTone? subtitleTone;

  /// v0.20: pinta o valor no tom (o [valueColor], se houver, ganha).
  final SsTone? valueTone;

  /// v1.143.0: escala de texto a partir da qual [value] e [valueCaption] descem para baixo do título e do
  /// subtítulo, alinhados à esquerda; abaixo dela, o valor fica à direita, como sempre.
  static const double bigTextScale = 1.3;

  final String title;
  final IconData? icon;

  /// No lugar do ícone (ex.: [SsAvatar]).
  final Widget? leading;
  final String? subtitle;
  final String? value;
  final Color? valueColor;

  /// Linha pequena embaixo do valor (data, situação).
  final String? valueCaption;
  final Color? tone;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Depois do valor (chevron, [SsOverflowMenu], checkbox).
  final Widget? trailing;

  /// Item apagado (concluído, arquivado, fora de estoque): opacidade 0,5.
  final bool dimmed;

  /// Linhas do título e do subtítulo antes da reticência.
  final int maxLines;

  /// Linhas do subtítulo (v0.28, par do `subtitle_wrap:` do web): sem ele, vale [maxLines].
  final int? subtitleMaxLines;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final cor = tone ?? c.accent;
    final lead = leading ?? (icon == null ? null : SsIconTile(icon!, tone: cor));
    // v1.143.0: a partir de 1,3× de texto o valor e a legenda vão para a coluna do título (ver [bigTextScale]).
    final valorEmbaixo = value != null && MediaQuery.textScalerOf(context).scale(1) >= bigTextScale;
    List<Widget> valor() => [
      Text(
        value!,
        style: AppTheme.number(
          context,
          size: d.font(AppType.body),
          color: valueColor ?? valueTone?.colors(context).text ?? c.ink,
        ),
      ),
      if (valueCaption != null) ...[
        const SizedBox(height: SsSpace.fine),
        Text(
          valueCaption!,
          style: TextStyle(color: c.muted, fontSize: d.font(AppType.caption)),
        ),
      ],
    ];
    final item = InkWell(
      onTap: onTap,
      onLongPress: contextActions.isEmpty ? onLongPress : null,
      autofocus: autofocus,
      borderRadius: BorderRadius.circular(d.radiusField),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: SsSpace.fine, vertical: d.rowPadV),
        child: Row(
          children: [
            if (lead != null) ...[lead, SizedBox(width: d.gap)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: maxLines,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: c.ink, fontSize: d.font(AppType.body), fontWeight: FontWeight.w700),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: SsSpace.fine),
                    Text(
                      subtitle!,
                      maxLines: subtitleMaxLines ?? maxLines,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: subtitleTone?.colors(context).text ?? c.muted,
                        fontSize: d.font(AppType.detail),
                        fontWeight: subtitleTone == null ? null : FontWeight.w600,
                      ),
                    ),
                  ],
                  // v1.143.0: com fonte grande (escala ≥ 1,3×) o valor desce para baixo do título, alinhado à
                  // esquerda, e nunca é cortado (dinheiro); ao lado, espremia o título em 360 dp.
                  if (valorEmbaixo) ...[const SizedBox(height: SsSpace.fine), ...valor()],
                ],
              ),
            ),
            if (value != null && !valorEmbaixo) ...[
              SizedBox(width: d.gap),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: valor()),
            ],
            if (trailing != null) ...[SizedBox(width: d.gap - SsSpace.fine), trailing!],
          ],
        ),
      ),
    );
    final toca = onTap != null || onLongPress != null || contextActions.isNotEmpty;
    // Tocável: afunda de leve no toque e volta com mola ao soltar.
    Widget tocavel = SsPressable(
      enabled: toca,
      scale: .98,
      focusRadius: BorderRadius.circular(d.radiusField),
      // v1.119.0: com [contextActions], segurar o OK (D-pad/teclado) abre o mesmo menu do toque longo.
      onKeyLongPress: contextActions.isEmpty ? onLongPress : SsContextMenu.openFromFocus,
      child: item,
    );
    // v1.9.2: linha de uma linha só com `leading:` desenha 44 (32 + respiro no compacto; avatar pequeno no
    // padrão). Com [trailing] (que pode ter botão próprio, que não pode se fundir com a linha), a linha cresce
    // até 48; sem ele, o alvo cresce por fora (abaixo, no fim).
    if (toca && trailing != null) {
      tocavel = ConstrainedBox(
        constraints: BoxConstraints(minHeight: d.minTarget),
        child: tocavel,
      );
    }
    Widget out = dimmed ? Opacity(opacity: .5, child: tocavel) : tocavel;
    // v1.9: toque longo com o menu de contexto e deslizar, padronizados.
    if (contextActions.isNotEmpty) {
      out = SsContextMenu(
        actions: contextActions,
        child: ColoredBox(color: c.surface, child: out),
      );
    }
    if (swipeStart != null || swipeEnd != null || swipeEndActions != null) {
      out = SsSwipeAction(
        start: swipeStart,
        end: swipeEnd,
        endActions: swipeEndActions,
        child: ColoredBox(color: c.surface, child: out),
      );
    }
    // v1.9.2: sem botão dentro, o toque e o nó do leitor de tela ganham os 48 por fora, sem mudar o desenho
    // (por fora de tudo: as ações do toque longo e do deslizar ficam no mesmo nó da linha).
    if (toca && trailing == null) out = SsTapTarget(minSize: Size(0, d.minTarget), semantics: true, child: out);
    return out;
  }
}

/// Cabeçalho de grupo de lista: "HOJE" à esquerda e o total em DM Mono à direita.
class SsGroupHeader extends StatelessWidget {
  const SsGroupHeader(this.title, {super.key, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(SsSpace.fine, d.space(18), SsSpace.fine, d.space(6)),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title.toUpperCase(),
              style: TextStyle(
                color: c.muted,
                fontSize: AppType.caption,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
          ),
          if (trailing != null)
            Text(
              trailing!,
              style: AppTheme.number(context, size: AppType.caption, color: c.muted),
            ),
        ],
      ),
    );
  }
}

/// Avatar com iniciais sobre um gradiente que sai do nome (o mesmo nome dá
/// sempre a mesma cor, na família de cores da marca). Anel da cor da página,
/// para empilhar; [status] = ponto no canto (visitado, pendente...);
/// [unread] = contagem de não lidas no canto de cima; [ring] = anel colorido
/// em volta (selecionado, conversa nova).
class SsAvatar extends StatelessWidget {
  const SsAvatar(this.name, {super.key, this.size = 42, this.status, this.unread, this.ring});

  final String name;
  final double size;
  final Color? status;

  /// Não lidas (0 ou nulo: nada; acima de 99 mostra "99+").
  final int? unread;

  /// Cor do anel em volta (o avatar encolhe um pouco por dentro).
  final Color? ring;

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final first = parts.first.characters.first;
    return parts.length == 1 ? first.toUpperCase() : (first + parts.last.characters.first).toUpperCase();
  }

  /// Hash estável do nome (o `hashCode` de String muda entre execuções na web).
  static int seed(String name) => name.trim().toLowerCase().codeUnits.fold(7, (h, u) => (h * 31 + u) & 0x7fffffff);

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final base = HSLColor.fromColor(c.brandTo);
    // Cinco vizinhos de matiz da marca (−48° a +48°), luz e saturação fixas.
    final hue = (base.hue + (seed(name) % 5 - 2) * 24) % 360;
    final de = HSLColor.fromAHSL(1, hue, .62, .56).toColor();
    final ate = HSLColor.fromAHSL(1, (hue + 20) % 360, .58, .4).toColor();
    final n = unread ?? 0;
    final inner = ring == null ? size : size - 6;
    Widget face = Container(
      width: inner,
      height: inner,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [de, ate]),
        border: Border.all(color: c.page, width: 2),
      ),
      child: ExcludeSemantics(
        child: Text(
          initials(name),
          style: TextStyle(color: Colors.white, fontSize: inner * .36, fontWeight: FontWeight.w800, height: 1),
        ),
      ),
    );
    if (ring != null) {
      face = Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: ring!, width: 2.2),
        ),
        child: face,
      );
    }
    return Semantics(
      label: n > 0 ? SsStrings.of(context).unreadCount(name, n) : name,
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            face,
            if (status != null)
              Positioned(
                right: -1,
                bottom: -1,
                child: Container(
                  width: size * .3,
                  height: size * .3,
                  decoration: BoxDecoration(
                    color: status,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.page, width: 2),
                  ),
                ),
              ),
            if (n > 0)
              Positioned(
                right: -4,
                top: -3,
                child: ExcludeSemantics(
                  child: Container(
                    constraints: BoxConstraints(minWidth: math.max(18, size * .4)),
                    height: math.max(18, size * .4),
                    padding: const EdgeInsets.symmetric(horizontal: SsSpace.fine),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.accent,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(color: c.page, width: 2),
                    ),
                    child: Text(
                      n > 99 ? '99+' : '$n',
                      textScaler: TextScaler.noScaling,
                      style: AppTheme.number(
                        context,
                        size: math.max(AppType.caption, size * .22),
                        weight: FontWeight.w600,
                        color: AppColors.onDark,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Avatares sobrepostos (−8) com "+N" no fim quando passa de [max]. Com
/// [onAdd], um botão "+" fecha a fileira (convidar, dividir com mais alguém).
///
/// v1.90.0: com [fan], a pilha abre em leque (passo `size + 4`) com o mouse em
/// cima ou num toque e volta ao sair, a outro toque nela ou a um toque fora; com
/// o mouse, o avatar sob o cursor sobe 4 e passa à frente. O lugar que a pilha
/// ocupa no layout é o da pilha fechada: o leque cresce para o lado do fim (à
/// esquerda em RTL) por cima do vizinho, sem empurrá-lo, então deixe esse espaço
/// livre e sem corte. [open] força o leque aberto ou fechado (catálogo, ou quem
/// controla por fora). Reduzir movimento abre e fecha na hora.
class SsAvatarStack extends StatelessWidget {
  const SsAvatarStack(
    this.names, {
    super.key,
    this.max = 3,
    this.size = 34,
    this.onAdd,
    this.addLabel,
    this.fan = false,
    this.open,
  });

  final List<String> names;
  final int max;
  final double size;

  /// Toque no "+" do fim. Nulo: sem botão.
  final VoidCallback? onAdd;

  /// Rótulo do "+" para o leitor de tela. Padrão: [SsStrings.addPerson].
  final String? addLabel;

  /// v1.90.0: abre em leque com o mouse em cima ou num toque. Falso (padrão):
  /// a pilha de sempre, parada.
  final bool fan;

  /// v1.90.0: com [fan], força o leque aberto (`true`) ou fechado (`false`);
  /// nulo, quem decide é o mouse e o toque.
  final bool? open;

  /// Passo entre os avatares com o leque fechado (−8 de sobreposição).
  double get _closedStep => size - 8;

  /// Passo com o leque aberto (4 de folga entre eles).
  double get _openStep => size + 4;

  int get _extra => names.length - math.min(names.length, max);

  int get _count => math.min(names.length, max) + (_extra > 0 ? 1 : 0) + (onAdd != null ? 1 : 0);

  /// Os rostos e o "+N", na ordem (sem o "+" do onAdd).
  List<Widget> _faces(BuildContext context) {
    final c = SsColors.of(context);
    final extra = _extra;
    return [
      for (final n in names.take(max)) SsAvatar(n, size: size),
      if (extra > 0)
        Semantics(
          label: SsStrings.of(context).morePeople(extra),
          child: ExcludeSemantics(
            child: Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.field,
                shape: BoxShape.circle,
                border: Border.all(color: c.page, width: 2),
              ),
              child: Text(
                '+$extra',
                style: AppTheme.number(context, size: size * .32, color: c.ink2),
              ),
            ),
          ),
        ),
    ];
  }

  Widget _addButton(BuildContext context, double height) {
    final c = SsColors.of(context);
    return Semantics(
      button: true,
      label: addLabel ?? SsStrings.of(context).addPerson,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          SsHaptics.tick();
          onAdd!();
        },
        child: Center(
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: c.accentSoft,
              shape: BoxShape.circle,
              border: Border.all(color: c.page, width: 2),
            ),
            child: Icon(Icons.add_rounded, size: size * .5, color: c.accentText),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (fan) return _SsAvatarFan(stack: this);
    final step = _closedStep;
    final count = _count;
    final faces = _faces(context);
    // Com o "+", a linha ganha altura de alvo de toque (48) e o avatar fica no meio.
    final height = onAdd == null ? size : math.max(size, 48.0);
    final top = (height - size) / 2;
    final width = count == 0 ? 0.0 : step * (count - 1) + size;
    return SizedBox(
      height: height,
      width: onAdd == null ? width : width + (48 - size).clamp(0.0, 48.0) / 2,
      child: Stack(
        children: [
          for (var i = 0; i < faces.length; i++) Positioned(left: step * i, top: top, child: faces[i]),
          if (onAdd != null)
            Positioned(
              left: step * (count - 1) - (48 - size).clamp(0.0, 48.0) / 2,
              top: 0,
              width: math.max(size, 48),
              height: height,
              child: _addButton(context, height),
            ),
        ],
      ),
    );
  }
}

/// O [SsAvatarStack] com `fan: true`. No layout ocupa a pilha fechada; aberto
/// (ou abrindo e fechando), o leque é pintado no [Overlay] ([OverlayPortal]),
/// preso à pilha por um [LayerLink]: fica por cima do vizinho, sem empurrá-lo
/// nem ser cortado, e recebe o mouse e o toque em toda a área aberta (o mouse em
/// cima do último avatar, já longe, mantém o leque). A pilha do lugar continua
/// na árvore de semântica (invisível enquanto o leque está no overlay, que fica
/// fora da semântica): abrir e fechar não muda o que o leitor de tela lê. Com
/// [SsAvatarStack.open] (controlado) ou sem [Overlay] acima, o leque é
/// desenhado no lugar, e quem controla deixa o espaço do lado do fim livre.
/// Abre com o mouse (só ponteiro de mouse, pelo [MouseRegion]) e com o toque (o
/// clique do mouse não alterna, para não abrir e fechar na mesma batida); toque
/// fora fecha ([TapRegion]).
class _SsAvatarFan extends StatefulWidget {
  const _SsAvatarFan({required this.stack});

  final SsAvatarStack stack;

  @override
  State<_SsAvatarFan> createState() => _SsAvatarFanState();
}

class _SsAvatarFanState extends State<_SsAvatarFan> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: SsMotion.medium,
    value: widget.stack.open == true ? 1 : 0,
  )..addStatusListener(_status);
  final _portal = OverlayPortalController();
  final _link = LayerLink();
  final _group = Object();
  bool _hoverBase = false;
  bool _hoverLayer = false;
  bool _touched = false;

  /// Índice do rosto sob o cursor (só com o leque aberto e com mouse).
  int? _hot;

  bool get _open => widget.stack.open ?? (_hoverBase || _hoverLayer || _touched);

  @override
  void initState() {
    super.initState();
    if (_c.value > 0 && widget.stack.open == null) _portal.show();
  }

  @override
  void didUpdateWidget(_SsAvatarFan old) {
    super.didUpdateWidget(old);
    if (widget.stack.open != null && _portal.isShowing) _portal.hide();
    if (old.stack.open != widget.stack.open) _sync();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _status(AnimationStatus s) {
    if (s == AnimationStatus.dismissed && _portal.isShowing) {
      _portal.hide();
      if (mounted) setState(() {});
    }
  }

  /// Leva a animação (e o overlay) ao estado de [_open]. Reduzir movimento: na hora.
  void _sync() {
    final open = _open;
    if (open && widget.stack.open == null && !_portal.isShowing) _portal.show();
    if (reduceMotion(context)) {
      _c.value = open ? 1 : 0;
    } else if (open) {
      _c.forward();
    } else {
      _c.reverse();
    }
  }

  void _set(VoidCallback f) {
    setState(f);
    _sync();
  }

  void _tapUp(TapUpDetails d) {
    // Só toque e caneta alternam: com o mouse quem abre é o hover.
    if (d.kind == PointerDeviceKind.mouse) return;
    _set(() => _touched = !_touched);
  }

  /// Rosto sob [x] (na caixa aberta, já sem o espelho do RTL), ou nulo no vão.
  int? _faceAt(double x, int faces) {
    final s = widget.stack;
    final i = (x / s._openStep).floor();
    if (i < 0 || i >= faces) return null;
    return x - i * s._openStep <= s.size ? i : null;
  }

  /// Mouse em [local] numa caixa de largura [width] cujos rostos começam na borda do início (a direita em RTL).
  void _pointer(Offset local, double width, bool rtl, int faces, {required bool layer}) {
    final hot = _faceAt(rtl ? width - local.dx : local.dx, faces);
    if ((layer ? !_hoverLayer : !_hoverBase) || hot != _hot) {
      _set(() {
        if (layer) {
          _hoverLayer = true;
        } else {
          _hoverBase = true;
        }
        _hot = hot;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.stack;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final faces = s._faces(context);
    final count = s._count;
    final pad = s.onAdd == null ? 0.0 : (48 - s.size).clamp(0.0, 48.0) / 2;
    final height = s.onAdd == null ? s.size : math.max(s.size, 48.0);
    const lift = SsMotion.distSmall;
    final top = (height - s.size) / 2;
    final closedWidth = (count == 0 ? 0.0 : s._closedStep * (count - 1) + s.size) + pad;
    final spread = count < 2 ? 0.0 : (s._openStep - s._closedStep) * (count - 1);
    final innerWidth = closedWidth + spread;
    final still = reduceMotion(context);
    // Controlado por [open] (ou sem Overlay acima), o leque é desenhado no lugar: quem controla deixa o espaço livre.
    final inPlace = s.open != null || Overlay.maybeOf(context) == null;

    // Os filhos na posição do leque em [t] (0 fechado, 1 aberto); [hot] sobe e é pintado por último.
    Widget stackAt(double t, int? hot, double y0, {required bool layer}) {
      final step = s._closedStep + (s._openStep - s._closedStep) * t;
      Widget place(int i, Widget child, {double? width, double? h, double? y}) {
        final x = step * i - (width == null ? 0 : pad);
        return Positioned(
          key: ValueKey(i),
          left: rtl ? null : x,
          right: rtl ? x : null,
          top: y ?? y0,
          width: width,
          height: h,
          child: child,
        );
      }

      final children = <Widget>[
        for (var i = 0; i < faces.length; i++)
          place(
            i,
            !layer
                ? faces[i]
                : TweenAnimationBuilder<double>(
                    tween: Tween(end: hot == i ? -lift : 0),
                    duration: still ? Duration.zero : SsMotion.short,
                    curve: SsMotion.standard,
                    builder: (context, dy, child) => Transform.translate(offset: Offset(0, dy), child: child),
                    child: faces[i],
                  ),
          ),
        if (s.onAdd != null)
          place(count - 1, s._addButton(context, height), width: math.max(s.size, 48), h: height, y: y0 - top),
      ];
      if (hot != null && hot < children.length) children.add(children.removeAt(hot));
      return Stack(clipBehavior: Clip.none, children: children);
    }

    double eased() => SsMotion.standard.transform(_c.value);

    if (inPlace) {
      return TapRegion(
        onTapOutside: (_) {
          if (_touched) _set(() => _touched = false);
        },
        child: SizedBox(
          width: closedWidth,
          height: height,
          child: MouseRegion(
            onEnter: (e) => _pointer(e.localPosition, closedWidth, rtl, faces.length, layer: false),
            onHover: (e) => _pointer(e.localPosition, closedWidth, rtl, faces.length, layer: false),
            onExit: (_) => _set(() {
              _hoverBase = false;
              _hot = null;
            }),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: _tapUp,
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) => stackAt(eased(), _open ? _hot : null, top, layer: true),
              ),
            ),
          ),
        ),
      );
    }

    final layered = _portal.isShowing;
    return OverlayPortal(
      controller: _portal,
      overlayChildBuilder: (context) => Align(
        alignment: Alignment.topLeft,
        child: CompositedTransformFollower(
          link: _link,
          showWhenUnlinked: false,
          targetAnchor: rtl ? Alignment.topRight : Alignment.topLeft,
          followerAnchor: rtl ? Alignment.topRight : Alignment.topLeft,
          offset: const Offset(0, -lift),
          child: TapRegion(
            groupId: _group,
            child: ExcludeSemantics(
              child: SizedBox(
                width: innerWidth,
                height: height + lift,
                child: MouseRegion(
                  onEnter: (e) => _pointer(e.localPosition, innerWidth, rtl, faces.length, layer: true),
                  onHover: (e) => _pointer(e.localPosition, innerWidth, rtl, faces.length, layer: true),
                  onExit: (_) => _set(() {
                    _hoverLayer = false;
                    _hot = null;
                  }),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: _tapUp,
                    child: AnimatedBuilder(
                      animation: _c,
                      builder: (context, _) => stackAt(eased(), _open ? _hot : null, top + lift, layer: true),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      child: TapRegion(
        groupId: _group,
        onTapOutside: (_) {
          if (_touched) _set(() => _touched = false);
        },
        child: CompositedTransformTarget(
          link: _link,
          child: SizedBox(
            width: closedWidth,
            height: height,
            child: MouseRegion(
              onEnter: (_) => _set(() => _hoverBase = true),
              onExit: (_) => _set(() => _hoverBase = false),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: _tapUp,
                // A pilha do lugar fica na semântica sempre; some da tela enquanto o leque está no overlay.
                child: Opacity(
                  opacity: layered ? 0 : 1,
                  alwaysIncludeSemantics: true,
                  child: stackAt(0, null, top, layer: false),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ícone num quadrado (ou círculo) no tom da cor a 14% (20% no escuro): o
/// "ícone tonal" dos itens, cabeçalhos e estados. Sem [tone], a cor da marca.
class SsIconTile extends StatelessWidget {
  const SsIconTile(
    this.icon, {
    super.key,
    this.size,
    this.tone,
    this.circle = false,
    this.filled = false,
    this.gradient = false,
    this.onGradient = false,
    this.image,
  });

  final IconData icon;

  /// Foto no lugar do [icon] (v0.14; o `<img>` dentro do `.ss-icon-tile` do
  /// web): cobre o quadrado; o [icon] aparece enquanto carrega ou se falhar.
  /// Com [onGradient] (v1.14.8), a imagem fica contida num fundo claro: a
  /// logo da empresa no cabeçalho do [SsSideMenu] (`leading:`).
  final ImageProvider? image;

  /// Lado do quadrado. Nulo: o `iconTile` da [SsDensity] (42 no padrão).
  final double? size;
  final Color? tone;
  final bool circle;

  /// Fundo cheio na cor e ícone claro (ex.: concluído em verde).
  final bool filled;

  /// Fundo no gradiente da marca e ícone claro: o "ligado" (o
  /// `.ss-icon-tile.is-grad` do web). Ganha de [filled] e de [tone].
  final bool gradient;

  /// Para pôr sobre o gradiente da marca (herói, [SsAuroraCard]): branco
  /// translúcido com fio claro e ícone branco (v0.10.3; o
  /// `.ss-icon-tile.is-on-grad` do web). Ganha dos outros.
  final bool onGradient;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final size = this.size ?? SsDensity.of(context).iconTile;
    final cor = tone ?? c.accent;
    if (onGradient) {
      final fallback = Icon(icon, size: size * .5, color: AppColors.onDark);
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          // v1.14.8: com [image] (a logo da empresa no cabeçalho do menu) o fundo é claro e a imagem fica
          // contida, sem cortar a logo larga; o ícone claro aparece enquanto carrega ou se falhar.
          color: image == null ? AppColors.onDark.withValues(alpha: .18) : AppColors.onDark,
          border: Border.all(color: AppColors.onDark.withValues(alpha: .22)),
          shape: circle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: circle ? null : BorderRadius.circular(size * .31),
        ),
        clipBehavior: image == null ? Clip.none : Clip.antiAlias,
        child: image == null
            ? fallback
            : Image(
                image: image!,
                width: size,
                height: size,
                fit: BoxFit.contain,
                frameBuilder: (_, child, frame, sync) => sync || frame != null
                    ? child
                    : ColoredBox(
                        color: c.accent,
                        child: Center(child: fallback),
                      ),
                errorBuilder: (_, _, _) => ColoredBox(
                  color: c.accent,
                  child: Center(child: fallback),
                ),
              ),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: gradient ? null : (filled ? cor : cor.withValues(alpha: c.isDark ? .2 : .14)),
        gradient: gradient
            ? LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [c.brandFrom, c.brandTo])
            : null,
        boxShadow: gradient ? c.primaryShadow : null,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(size * .31),
      ),
      clipBehavior: image == null ? Clip.none : Clip.antiAlias,
      child: image == null
          ? Icon(icon, size: size * .5, color: filled || gradient ? AppColors.onDark : cor)
          : Image(
              image: image!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Icon(icon, size: size * .5, color: cor),
            ),
    );
  }
}
