import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import 'app_theme.dart';
import 'motion.dart';
import 'space.dart';

/// Um lado do [SsSwipeAction]: o fundo [color] com [icon] e [label] que
/// aparece ao deslizar, e o que acontece ao soltar depois do limite.
/// [destructive]: o item sai encolhendo (excluir, arquivar).
///
/// v1.85.0: também é um botão do modo de botões ([SsSwipeAction.endActions]):
/// [onTrigger] roda no toque no botão. O fundo do botão é [color] escurecido até
/// o branco ter contraste AA (passe a cor do tema: `SsColors.of(context).accentSolid`
/// para o neutro, `AppColors.danger` para o destrutivo).
class SsSwipeSide {
  const SsSwipeSide({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTrigger,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTrigger;
  final bool destructive;
}

/// Deslizar o item para os lados para uma ação rápida. [start] é o lado que
/// aparece ao puxar para a direita; [end], para a esquerda. Até o limite (35%
/// da largura) o fundo cresce com o ícone; depois dele o item resiste
/// (elástico), dá um tique e o ícone dá um "pop". Soltar depois do limite
/// chama `onTrigger`; antes, o item volta com mola.
///
/// No lado destrutivo o item encolhe a altura e então `onTrigger` é chamado:
/// remova o item da lista ali mesmo (otimista, com "desfazer"). Se ele não
/// sair, volta ao lugar. O leitor de tela aciona os lados pelas ações
/// personalizadas, com o [SsSwipeSide.label].
///
/// `SsSwipeAction(key: ValueKey(i.id), end: SsSwipeSide(icon: Icons.delete_outline, label: 'Excluir', color: AppColors.danger, destructive: true, onTrigger: () => remover(i)), child: ...)`
///
/// **v1.85.0, modo de botões ([endActions]):** arrastar para a esquerda revela
/// 2 ou mais botões (ícone + rótulo, [actionWidth] cada) e a linha fica aberta
/// ao soltar da metade da largura aberta em diante; antes disso, volta com
/// mola. Passar da largura aberta é elástico e nunca dispara ação: a ação é só
/// no toque no botão, que fecha a linha (o destrutivo encolhe como no modo de
/// ação única e volta se o app não tirar o item). Tocar fora, tocar na própria
/// linha, rolar a lista ou começar a arrastar outra linha fecha a aberta: só uma
/// fica aberta por tela (grupo por rota, sem o app passar nada). Com a linha
/// aberta os botões são focáveis e têm rótulo; fechada, o leitor de tela aciona
/// cada um pelas ações personalizadas. Não combina com [end] (assert); o [start]
/// continua com a ação única. Par web: `Ss::RowActionsComponent(swipe: true)`.
///
/// `SsSwipeAction(key: ValueKey(i.id), endActions: [SsSwipeSide(icon: Icons.archive_outlined, label: 'Arquivar', color: c.accentSolid, onTrigger: ...), SsSwipeSide(icon: Icons.delete_outline, label: 'Apagar', color: AppColors.danger, destructive: true, onTrigger: ...)], child: ...)`
class SsSwipeAction extends StatefulWidget {
  const SsSwipeAction({super.key, required this.child, this.start, this.end, this.endActions})
    : assert(end == null || endActions == null, 'SsSwipeAction: use end: ou endActions:, não os dois'),
      assert(endActions == null || endActions.length > 0, 'SsSwipeAction: endActions precisa de ao menos um botão');

  final Widget child;
  final SsSwipeSide? start;
  final SsSwipeSide? end;

  /// v1.85.0: os botões que aparecem ao arrastar para a esquerda (da esquerda
  /// para a direita: o último fica na borda). A linha para aberta; nada
  /// dispara pelo gesto.
  final List<SsSwipeSide>? endActions;

  /// Fração da largura que arma a ação.
  static const threshold = .35;

  /// v1.85.0: largura de cada botão do modo de botões.
  static const actionWidth = 80.0;

  /// Deslocamento mostrado para um arrasto [raw] numa largura [width]: igual
  /// até o limite (o [limit], ou 35% da largura), depois cresce cada vez menos
  /// (no máximo +25% da largura).
  static double rubber(double raw, double width, {double? limit}) {
    limit ??= width * threshold;
    final a = raw.abs();
    if (a <= limit) return raw;
    final over = a - limit;
    final cap = width * .25;
    return raw.sign * (limit + over * cap / (over + cap));
  }

  @override
  State<SsSwipeAction> createState() => _SsSwipeActionState();
}

class _SsSwipeActionState extends State<SsSwipeAction> with TickerProviderStateMixin {
  late final _dx = AnimationController.unbounded(vsync: this);
  late final _size = AnimationController(vsync: this, value: 1, duration: SsMotion.medium);
  double _raw = 0;
  double _width = 1;
  bool _armed = false;
  bool _busy = false;

  // v1.85.0: modo de botões.
  bool _open = false;
  bool _fromOpen = false;
  bool _half = false;
  Object _group = _noGroup;
  ScrollPosition? _scroll;

  static const _spring = SpringDescription(mass: 1, stiffness: 520, damping: 30);

  /// A linha aberta de cada tela (rota): abrir outra fecha esta.
  static final _openByGroup = <Object, _SsSwipeActionState>{};
  static final _noGroup = Object();

  List<SsSwipeSide>? get _actions => widget.endActions;

  double get _openWidth => math.min(_actions!.length * SsSwipeAction.actionWidth, _width * .9);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final group = ModalRoute.of(context) ?? _noGroup;
    if (!identical(group, _group)) {
      if (identical(_openByGroup[_group], this)) _openByGroup.remove(_group);
      _group = group;
      if (_open) _openByGroup[_group] = this;
    }
    final scroll = Scrollable.maybeOf(context)?.position;
    if (!identical(scroll, _scroll)) {
      _scroll?.removeListener(_onScroll);
      _scroll = scroll?..addListener(_onScroll);
    }
  }

  @override
  void dispose() {
    _scroll?.removeListener(_onScroll);
    if (identical(_openByGroup[_group], this)) _openByGroup.remove(_group);
    _dx.dispose();
    _size.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_open || _busy) return;
    // A rolagem pode avisar no meio do layout: fecha no fim do quadro.
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted && _open && !_busy) _close();
      });
    } else {
      _close();
    }
  }

  void _setOpen(bool open) {
    if (open) {
      final other = _openByGroup[_group];
      if (other != null && !identical(other, this)) other._close();
      _openByGroup[_group] = this;
    } else if (identical(_openByGroup[_group], this)) {
      _openByGroup.remove(_group);
    }
    if (open != _open && mounted) setState(() => _open = open);
  }

  void _close() => _back(0);

  SsSwipeSide? _sideFor(double dx) => dx > 0 ? widget.start : (dx < 0 ? widget.end : null);

  void _onStart(DragStartDetails _) {
    if (_busy) return;
    final other = _openByGroup[_group];
    if (other != null && !identical(other, this)) other._close();
    _dx.stop();
    _raw = _dx.value;
    _fromOpen = _open;
    _half = _open;
  }

  void _onUpdate(DragUpdateDetails d) {
    if (_busy) return;
    _raw += d.primaryDelta ?? 0;
    if (_actions != null && _raw < 0) {
      final open = _openWidth;
      _dx.value = SsSwipeAction.rubber(_raw, _width, limit: open);
      final half = -_raw >= open / 2;
      if (half != _half) {
        if (half) HapticFeedback.selectionClick();
        _half = half;
      }
      return;
    }
    // Arrastar a linha aberta para a direita só a fecha.
    if (_fromOpen && _raw > 0) _raw = 0;
    if (_sideFor(_raw) == null) _raw = 0;
    _dx.value = SsSwipeAction.rubber(_raw, _width);
    final armed = _raw.abs() >= _width * SsSwipeAction.threshold;
    if (armed != _armed) {
      if (armed) HapticFeedback.mediumImpact();
      setState(() => _armed = armed);
    }
  }

  void _onEnd(DragEndDetails d) {
    if (_busy) return;
    if (_actions != null && _raw < 0) {
      if (-_raw >= _openWidth / 2) {
        _settleOpen(d.primaryVelocity ?? 0);
      } else {
        _back(d.primaryVelocity ?? 0);
      }
      return;
    }
    final side = _sideFor(_raw);
    if (_armed && side != null) {
      _trigger(side, d.primaryVelocity ?? 0);
    } else {
      _back(d.primaryVelocity ?? 0);
    }
  }

  void _back(double velocity) {
    _raw = 0;
    if (_armed) setState(() => _armed = false);
    _setOpen(false);
    if (reduceMotion(context)) {
      _dx.value = 0;
    } else {
      _dx.animateWith(SpringSimulation(_spring, _dx.value, 0, velocity));
    }
  }

  /// v1.85.0: para aberta na largura dos botões (direto com Reduzir movimento).
  void _settleOpen(double velocity) {
    final target = -_openWidth;
    _raw = target;
    _setOpen(true);
    if (reduceMotion(context)) {
      _dx.value = target;
    } else {
      // A mola para a ~0,001 px do alvo: crava o alvo ao terminar.
      _dx.animateWith(SpringSimulation(_spring, _dx.value, target, velocity)).then((_) {
        if (mounted && _open) _dx.value = target;
      });
    }
  }

  Future<void> _trigger(SsSwipeSide side, [double velocity = 0]) async {
    if (!side.destructive) {
      side.onTrigger();
      _back(velocity);
      return;
    }
    _busy = true;
    final reduce = reduceMotion(context);
    final sign = identical(side, widget.start) ? 1.0 : -1.0;
    if (reduce) {
      _dx.value = sign * _width;
      _size.value = 0;
    } else {
      await _dx.animateTo(sign * _width, duration: SsMotion.short, curve: Curves.easeIn);
      await _size.animateTo(0, curve: Curves.easeInOut);
    }
    if (!mounted) return;
    side.onTrigger();
    // O app não tirou o item (cancelou, deu erro): ele volta. O setState
    // garante o quadro em que a checagem roda.
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _busy = false;
      _raw = 0;
      _dx.value = 0;
      _size.value = 1;
      _setOpen(false);
      setState(() => _armed = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final start = widget.start;
    final end = widget.end;
    final actions = _actions;
    // Com a linha aberta, tocar nela fecha (e não chega ao toque do item).
    final row = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _open ? _close : null,
      child: IgnorePointer(ignoring: _open, child: widget.child),
    );
    return TapRegion(
      onTapOutside: _open ? (_) => _close() : null,
      child: Semantics(
        customSemanticsActions: {
          if (start != null) CustomSemanticsAction(label: start.label): () => _trigger(start),
          if (end != null) CustomSemanticsAction(label: end.label): () => _trigger(end),
          if (actions != null)
            for (final a in actions) CustomSemanticsAction(label: a.label): () => _trigger(a),
        },
        child: SizeTransition(
          sizeFactor: _size,
          alignment: AlignmentDirectional.topStart,
          child: LayoutBuilder(
            builder: (context, box) {
              _width = box.maxWidth.isFinite && box.maxWidth > 0 ? box.maxWidth : 1;
              return GestureDetector(
                onHorizontalDragStart: _onStart,
                onHorizontalDragUpdate: _onUpdate,
                onHorizontalDragEnd: _onEnd,
                child: ClipRect(
                  child: AnimatedBuilder(
                    animation: _dx,
                    child: row,
                    builder: (context, child) {
                      // A mola para a ~0,001 px do zero: crava o zero.
                      final dx = _dx.value.abs() < .5 ? 0.0 : _dx.value;
                      final side = _sideFor(dx);
                      final buttons = actions != null && dx < 0;
                      return SizedBox(
                        width: box.maxWidth.isFinite ? box.maxWidth : null,
                        child: Stack(
                          fit: StackFit.passthrough,
                          children: [
                            if (buttons)
                              Positioned(top: 0, bottom: 0, right: 0, width: -dx, child: _buttons(actions, -dx))
                            else if (side != null)
                              Positioned.fill(child: _background(side, dx)),
                            Transform.translate(offset: Offset(dx, 0), child: child),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// v1.85.0: os botões atrás da linha, dividindo a largura revelada [shown].
  Widget _buttons(List<SsSwipeSide> actions, double shown) {
    final progress = (shown / _openWidth).clamp(0.0, 1.0);
    final row = Row(
      children: [
        for (final a in actions)
          Expanded(
            child: _SwipeButton(side: a, progress: progress, enabled: _open && !_busy, onTap: () => _trigger(a)),
          ),
      ],
    );
    // Fechada ou a meio caminho, o leitor de tela usa as ações personalizadas.
    return _open ? row : ExcludeSemantics(child: row);
  }

  Widget _background(SsSwipeSide side, double dx) {
    final progress = (dx.abs() / (_width * SsSwipeAction.threshold)).clamp(0.0, 1.0);
    final reduce = reduceMotion(context);
    return ExcludeSemantics(
      child: ColoredBox(
        color: side.color.withValues(alpha: .55 + .45 * progress),
        child: Align(
          alignment: dx > 0 ? Alignment.centerLeft : Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: SsSpace.betweenGroups),
            child: Opacity(
              opacity: progress < .25 ? progress * 4 : 1,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Pop ao armar/desarmar: a chave nova reinicia o tween.
                  TweenAnimationBuilder<double>(
                    key: ValueKey(_armed),
                    tween: Tween(begin: _armed && !reduce ? 1.35 : 1, end: 1),
                    duration: reduce ? Duration.zero : SsMotion.medium,
                    curve: Curves.easeOutBack,
                    builder: (_, pop, _) => Transform.scale(
                      scale: (.7 + .3 * progress) * pop,
                      child: Icon(side.icon, color: AppColors.onDark, size: 24),
                    ),
                  ),
                  const SizedBox(height: SsSpace.fine),
                  Text(
                    side.label,
                    style: const TextStyle(
                      color: AppColors.onDark,
                      fontSize: AppType.caption,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// v1.85.0: um botão do modo de botões do [SsSwipeAction]: fundo na cor do
/// lado (escurecida até AA com o branco), ícone e rótulo; focável com a linha
/// aberta (Enter/Espaço aciona) e com anel de foco.
class _SwipeButton extends StatefulWidget {
  const _SwipeButton({required this.side, required this.progress, required this.enabled, required this.onTap});

  final SsSwipeSide side;
  final double progress;
  final bool enabled;
  final VoidCallback onTap;

  @override
  State<_SwipeButton> createState() => _SwipeButtonState();
}

class _SwipeButtonState extends State<_SwipeButton> {
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    final side = widget.side;
    final bg = ssUntilContrast(side.color, AppColors.scrim, const [AppColors.onDark], 4.5);
    final p = widget.progress;
    return FocusableActionDetector(
      enabled: widget.enabled,
      onShowFocusHighlight: (v) => setState(() => _focus = v),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onTap();
            return null;
          },
        ),
      },
      child: Semantics(
        button: true,
        label: side.label,
        onTap: widget.enabled ? widget.onTap : null,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.enabled ? widget.onTap : null,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: bg,
              border: _focus ? Border.all(color: AppColors.onDark, width: 2) : null,
            ),
            child: ClipRect(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: SsSpace.fine),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Opacity(
                        opacity: p < .4 ? p * 2.5 : 1,
                        child: Transform.scale(
                          scale: .7 + .3 * p,
                          child: Icon(side.icon, color: AppColors.onDark, size: 22),
                        ),
                      ),
                      // Sem vão: ícone de 22 + rótulo de até duas linhas cabem nos 56 px da linha (o desenho do ícone já tem folga).
                      // O rótulo só entra quando o botão já tem largura para ele (nada de texto cortado no meio).
                      // v1.106.0: até duas linhas, quebrando no espaço ("Calar / assunto" cabe nos 80 px).
                      Opacity(
                        opacity: ((p - .6) / .3).clamp(0.0, 1.0),
                        child: Text(
                          side.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.onDark,
                            fontSize: AppType.caption,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
