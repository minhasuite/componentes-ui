import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart' show KeyDownEvent, KeyUpEvent, LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'density.dart';
import 'motion.dart';
import 'space.dart';
import 'ss_strings.dart';
import 'v11140/focus.dart' show SsFocusTarget, ssFocusVisible, ssOkKeys;

/// Seletor de 2 a 4 opções (período, abas de uma tela): trilha afundada e uma
/// pílula que desliza com mola até a opção escolhida, esticando no caminho
/// ([SsSlidingIndicator]). [icons] (um por opção,
/// `null` sem ícone) vai antes do texto; opção em [disabled] fica apagada.
/// [onDark]: variante "embutida" para dentro de cabeçalho escuro
/// (`SsCurvedHeader`): trilha clara translúcida e texto claro.
class SsSegmented<T> extends StatelessWidget {
  const SsSegmented({
    super.key,
    required this.segments,
    required this.value,
    required this.onChanged,
    this.icons,
    this.disabled = const {},
    this.onDark = false,
  }) : assert(segments.length >= 2),
       assert(icons == null || icons.length == segments.length);

  final List<(T, String)> segments;
  final T value;
  final ValueChanged<T> onChanged;
  final List<IconData?>? icons;
  final Set<T> disabled;

  /// Sobre fundo escuro (cabeçalho em `brandDeep`/`headerBg`).
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final n = segments.length;
    final i = segments.indexWhere((s) => s.$1 == value).clamp(0, n - 1);
    final seg = Container(
      height: d.segmentHeight,
      padding: const EdgeInsets.all(SsSpace.fine),
      decoration: BoxDecoration(
        color: onDark ? AppColors.onDark.withValues(alpha: .1) : c.field,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: onDark ? Border.all(color: AppColors.onDark.withValues(alpha: .08)) : null,
      ),
      child: Stack(
        children: [
          // A pílula desliza com mola até a opção nova, esticando no caminho.
          Positioned.fill(
            child: SsSlidingIndicator(
              index: i,
              count: n,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  // No escuro a pílula precisa ser mais clara que a trilha.
                  color: onDark
                      ? AppColors.onDark
                      : c.isDark
                      ? Color.lerp(c.field, Colors.white, .1)
                      : c.surface,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  boxShadow: onDark
                      ? const []
                      : const [BoxShadow(color: Color(0x1F141628), offset: Offset(0, 1), blurRadius: 3)],
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (var k = 0; k < n; k++)
                Expanded(
                  // v1.9.1: cada segmento é um alvo de 48 também para o leitor de tela (desenho igual).
                  child: SsTapTarget(
                    semantics: true,
                    minSize: Size(0, d.minTarget),
                    child: Semantics(
                      button: true,
                      selected: k == i,
                      enabled: !disabled.contains(segments[k].$1),
                      // v1.119.0 (TV e teclado): cada segmento recebe foco, com o anel, e o OK escolhe.
                      child: SsFocusTarget(
                        enabled: !disabled.contains(segments[k].$1),
                        radius: BorderRadius.circular(AppRadius.pill),
                        onActivate: () {
                          if (k == i) return;
                          SsHaptics.selection();
                          onChanged(segments[k].$1);
                        },
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (k == i || disabled.contains(segments[k].$1)) return;
                            SsHaptics.selection();
                            onChanged(segments[k].$1);
                          },
                          child: Center(
                            child: AnimatedDefaultTextStyle(
                              duration: SsMotion.short,
                              style: TextStyle(
                                fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
                                color: k == i
                                    ? (onDark ? c.brand.accentHoverLight : c.accentText)
                                    : (onDark ? AppColors.onDarkSoft : c.muted).withValues(
                                        alpha: disabled.contains(segments[k].$1) ? .45 : 1,
                                      ),
                                fontSize: d.font(AppType.detail),
                                fontWeight: k == i ? FontWeight.w800 : FontWeight.w600,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (icons?[k] case final ic?) ...[
                                    Builder(
                                      builder: (ctx) =>
                                          Icon(ic, size: d.iconSize - 4, color: DefaultTextStyle.of(ctx).style.color),
                                    ),
                                    SizedBox(width: d.space(5)),
                                  ],
                                  Flexible(child: Text(segments[k].$2, maxLines: 1, overflow: TextOverflow.ellipsis)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
    // Compacto: desenha 36 e o toque continua com 48.
    return SsTapTarget(minSize: Size(0, d.minTarget), child: seg);
  }
}

/// Filtro em pílula: marcado fica na cor da marca a 12%, dá um pulinho com
/// mola e o ✓ se desenha no lugar do ícone; [count] aparece em DM Mono.
class SsFilterChip extends StatelessWidget {
  const SsFilterChip(
    this.label, {
    super.key,
    required this.selected,
    required this.onTap,
    this.count,
    this.icon,
    this.color,
    this.swatch = false,
    this.solid = false,
  });

  final String label;
  final bool selected;

  /// Marcado em cor sólida da marca com texto branco (em vez da marca a 12%):
  /// o filtro "atual" das abas de categoria. O `.ss-chip.is-solid` do web.
  final bool solid;

  /// Nulo desabilita: o chip apaga e não responde ao toque.
  final VoidCallback? onTap;
  final int? count;

  /// Ícone antes do texto; marcado, dá lugar ao ✓.
  final IconData? icon;

  /// Amostra de cor (escolher cor de luz, etiqueta): uma bolinha antes do
  /// texto, com borda para a cor clara não sumir no fundo. Marcado, o ✓
  /// aparece dentro da bolinha.
  final Color? color;

  /// Com [color], pinta o chip inteiro com a cor (texto claro ou escuro
  /// conforme a cor) em vez da bolinha; marcado ganha o anel da marca.
  final bool swatch;

  bool get _enabled => onTap != null;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final dur = reduceMotion(context) ? Duration.zero : SsMotion.short;
    final cor = color;
    final cheio = swatch && cor != null;
    // Texto sobre a cor cheia: escuro em cor clara, branco em cor escura.
    final sobreCor = cor == null
        ? null
        : (ThemeData.estimateBrightnessForColor(cor) == Brightness.light ? const Color(0xFF1A1A2E) : Colors.white);
    final macico = solid && selected && !cheio && cor == null;
    final fg = cheio ? sobreCor! : (macico ? AppColors.onDark : (selected ? c.accentText : c.ink2));
    final temIcone = cor == null && (selected || icon != null);
    // Borda que separa a cor do fundo (cor clara no claro, escura no escuro).
    final bordaCor = c.isDark ? Colors.white.withValues(alpha: .28) : Colors.black.withValues(alpha: .22);

    Widget marca;
    if (cor != null && !cheio) {
      // Bolinha da cor, com o ✓ dentro quando marcada.
      marca = Padding(
        padding: const EdgeInsets.only(right: SsSpace.inGroup),
        child: Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: cor,
            shape: BoxShape.circle,
            border: Border.all(color: bordaCor),
          ),
          alignment: Alignment.center,
          child: SsCheckMark(value: selected, size: 12, color: sobreCor!, strokeWidth: 2.2),
        ),
      );
    } else if (cheio) {
      marca = ClipRect(
        child: AnimatedContainer(
          duration: dur,
          curve: Curves.easeOutCubic,
          width: selected ? 21 : 0,
          child: OverflowBox(
            minWidth: 21,
            maxWidth: 21,
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(right: SsSpace.fine),
              child: SsCheckMark(value: selected, size: 16, color: fg, strokeWidth: 2.2),
            ),
          ),
        ),
      );
    } else {
      // A vaga do ícone abre (sem ícone) e o ✓ toma o lugar dele.
      marca = ClipRect(
        child: AnimatedContainer(
          duration: dur,
          curve: Curves.easeOutCubic,
          width: temIcone ? 21 : 0,
          child: OverflowBox(
            minWidth: 21,
            maxWidth: 21,
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(right: SsSpace.fine),
              child: SizedBox.square(
                dimension: 16,
                child: Stack(
                  children: [
                    if (icon != null)
                      AnimatedScale(
                        duration: dur,
                        scale: selected ? 0 : 1,
                        child: Icon(icon, size: 16, color: fg),
                      ),
                    SsCheckMark(value: selected, size: 16, color: fg, strokeWidth: 2.2),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final Color fundo;
    final Border borda;
    if (cheio) {
      fundo = cor;
      // Marcado: anel da marca por fora; senão, a borda que separa a cor clara.
      borda = selected ? Border.all(color: c.accent, width: 2) : Border.all(color: bordaCor);
    } else {
      fundo = macico ? c.accentSolid : (selected ? c.accent.withValues(alpha: c.isDark ? .2 : .12) : c.surface);
      borda = Border.all(color: macico ? c.accentSolid : (selected ? c.accent.withValues(alpha: .35) : c.line));
    }

    // Por fora de tudo: o toque na sobra (alvo 48) passa pelo Semantics.
    // v1.9.3: 48 de largura também (o rótulo curto, "Pix", dava 41); o desenho não muda.
    return SsTapTarget(
      semantics: true,
      minSize: Size(d.minTarget, d.minTarget),
      child: Semantics(
        button: true,
        selected: selected,
        enabled: _enabled,
        child: SsPressable(
          onTap: onTap,
          enabled: _enabled,
          focusRadius: BorderRadius.circular(AppRadius.pill),
          // Marcou: o chip dá um pulinho com mola e o ✓ se desenha.
          child: AnimatedOpacity(
            duration: dur,
            opacity: _enabled ? 1 : .45,
            child: SsPop(
              active: selected,
              from: .9,
              child: AnimatedContainer(
                duration: dur,
                height: d.chipHeight,
                padding: EdgeInsets.symmetric(horizontal: d.gap),
                decoration: BoxDecoration(
                  color: fundo,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: borda,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    marca,
                    // v0.16: rótulo longo termina em "…" (estourava a 1,3× num Wrap estreito).
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        softWrap: false,
                        style: TextStyle(color: fg, fontSize: d.font(AppType.detail), fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (count != null) ...[
                      SizedBox(width: d.space(6)),
                      Text(
                        '$count',
                        style: AppTheme.number(
                          context,
                          size: d.font(AppType.caption),
                          color: cheio || macico ? fg.withValues(alpha: .8) : (selected ? fg : c.muted),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Faixa de filtros numa linha só, que rola na horizontal (sem quebrar).
///
/// v0.10.2: [fade] apaga a borda direita enquanto há mais chips para rolar
/// (mostra que tem mais; o `.ss-chips` do web no celular). [wrapAbove] quebra
/// em várias linhas, sem rolar, quando a largura passa disso (tablet).
///
/// v0.10.3: [currentIndex] é o chip atual: ao abrir e quando muda, a faixa rola
/// (só ela) até ele ficar à vista, perto do meio; sem animação com "reduzir
/// movimento" (o `ss-scroll-current` do web).
class SsChipBar extends StatefulWidget {
  const SsChipBar({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.symmetric(horizontal: SsSpace.standard),
    this.fade = false,
    this.wrapAbove,
    this.currentIndex,
  });

  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  final bool fade;
  final double? wrapAbove;
  final int? currentIndex;

  @override
  State<SsChipBar> createState() => _SsChipBarState();
}

class _SsChipBarState extends State<SsChipBar> {
  final _chaves = <int, GlobalKey>{};

  GlobalKey _chave(int i) => _chaves.putIfAbsent(i, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    _revelar(animar: false);
  }

  @override
  void didUpdateWidget(SsChipBar old) {
    super.didUpdateWidget(old);
    if (old.currentIndex != widget.currentIndex) _revelar(animar: true);
  }

  void _revelar({required bool animar}) {
    final i = widget.currentIndex;
    if (i == null || i < 0 || i >= widget.children.length) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _chaves[i]?.currentContext;
      final faixa = ctx == null ? null : Scrollable.maybeOf(ctx);
      final alvo = ctx?.findRenderObject();
      if (!mounted || faixa == null || alvo == null || axisDirectionToAxis(faixa.axisDirection) != Axis.horizontal) {
        return;
      }
      // Só a faixa (o Scrollable.ensureVisible rolaria também a página).
      faixa.position.ensureVisible(
        alvo,
        alignment: .5,
        duration: animar && !reduceMotion(context) ? SsMotion.base : Duration.zero,
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final children = widget.children;
      final gap = SsDensity.of(context).gap - 4;
      if (widget.wrapAbove != null && box.maxWidth >= widget.wrapAbove!) {
        return Padding(
          padding: widget.padding,
          child: Wrap(spacing: gap, runSpacing: gap, children: children),
        );
      }
      final faixa = SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: widget.fade ? widget.padding.add(const EdgeInsetsDirectional.only(end: 32)) : widget.padding,
        child: Row(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) SizedBox(width: gap),
              widget.currentIndex == null ? children[i] : KeyedSubtree(key: _chave(i), child: children[i]),
            ],
          ],
        ),
      );
      if (!widget.fade) return faixa;
      return _FaixaEsmaecida(child: faixa);
    },
  );
}

/// Some a borda do fim enquanto ainda dá para rolar.
class _FaixaEsmaecida extends StatefulWidget {
  const _FaixaEsmaecida({required this.child});
  final SingleChildScrollView child;

  @override
  State<_FaixaEsmaecida> createState() => _FaixaEsmaecidaState();
}

class _FaixaEsmaecidaState extends State<_FaixaEsmaecida> {
  bool _temMais = true;

  bool _ouvir(ScrollMetrics m) {
    final mais = m.extentAfter > 1;
    if (mais != _temMais) setState(() => _temMais = mais);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) => _ouvir(n.metrics),
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) => _ouvir(n.metrics),
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (r) => LinearGradient(
            begin: rtl ? Alignment.centerRight : Alignment.centerLeft,
            end: rtl ? Alignment.centerLeft : Alignment.centerRight,
            colors: [
              const Color(0xFF000000),
              const Color(0xFF000000),
              _temMais ? const Color(0x00000000) : const Color(0xFF000000),
            ],
            stops: [0, r.width <= 40 ? 0 : (r.width - 40) / r.width, 1],
          ).createShader(r),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Busca "afundada": sem borda, fundo de campo; no foco ganha anel e halo na
/// cor da marca. Botão de limpar quando há texto. Com [debounce], o
/// [onChanged] só dispara depois que a pessoa para de digitar (busca no
/// servidor); limpar dispara na hora. [suffix] fica no fim (filtro, leitor de código).
///
/// v1.101.0: [collapsible] (busca secundária, ao lado das ações): fechada, aparece só a lupa, num quadrado
/// da altura do campo (`d.fieldHeight - 4`, alvo de toque de 48). Ao tocar (ou Enter/Espaço com o foco
/// nela), a caixa se alarga até a largura que o pai dá, já com o cursor e o teclado; volta a ser só a lupa
/// quando perde o foco com o texto vazio (com texto, fica aberta; o ✕ limpa e mantém o foco). Cresce para o
/// lado oposto ao [collapsedAlignment] (padrão: lupa no fim, cresce para o início; o RTL segue a direção).
/// Sem largura limitada (numa `Row` sem `Expanded`), abre até [collapsibleMaxWidth]. Começa aberta com
/// texto no [controller] ou [autofocus]. "Reduzir movimento" abre e fecha sem animar.
class SsSearchField extends StatefulWidget {
  const SsSearchField({
    super.key,
    this.controller,
    this.hint,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.debounce,
    this.suffix,
    this.collapsible = false,
    this.collapsedAlignment = AlignmentDirectional.centerEnd,
  });

  /// v1.101.0: teto da largura aberta do [collapsible] quando o pai não limita a largura (`Row` sem
  /// `Expanded`); com largura limitada, abre até a largura que o pai dá.
  static const double collapsibleMaxWidth = 320;

  final Duration? debounce;

  /// Com [collapsible], só aparece com a busca aberta.
  final Widget? suffix;

  final TextEditingController? controller;

  /// Padrão: [SsStrings.search].
  final String? hint;
  final ValueChanged<String>? onChanged;

  /// Enter do teclado (busca que vai ao servidor só ao confirmar).
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  /// v1.101.0: só a lupa até tocar (busca secundária). Padrão `false`: o campo sempre aberto de antes.
  final bool collapsible;

  /// v1.101.0: onde a lupa fica encaixada com o [collapsible] (`centerEnd` ou `centerStart`); o campo
  /// cresce para o lado oposto.
  final AlignmentDirectional collapsedAlignment;

  @override
  State<SsSearchField> createState() => _SsSearchFieldState();
}

class _SsSearchFieldState extends State<SsSearchField> {
  final _focus = FocusNode();
  late final _ctrl = widget.controller ?? TextEditingController();
  bool _lupaFocada = false;

  /// Tocou na lupa e o foco ainda não chegou ao campo.
  late bool _abrindo = widget.autofocus;

  bool get _aberto => !widget.collapsible || _abrindo || _focus.hasFocus || _ctrl.text.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) {
        _typing = false;
        _okDown = false;
      }
      setState(() => _abrindo = false);
    });
    _ctrl.addListener(() => setState(() {}));
  }

  Timer? _timer;

  void _changed(String v) {
    _timer?.cancel();
    final d = widget.debounce;
    if (d == null || v.isEmpty) return widget.onChanged?.call(v);
    _timer = Timer(d, () => widget.onChanged?.call(v));
  }

  void _abrir() {
    setState(() {
      _abrindo = true;
      _lupaFocada = false;
    });
    _focus.skipTraversal = false;
    _focus.requestFocus();
  }

  // v1.119.0 (TV e teclado), como o SsTextField da v1.114.0: no foco pelo D-pad a busca só para ali (sem abrir o
  // teclado da tela), o OK entra na edição e as setas saem do campo (para cima e para baixo, sempre; para os lados,
  // parado pelo foco).
  var _typing = false;
  var _okDown = false;
  bool get _dpadOnly => !_typing && ssFocusVisible();

  KeyEventResult _key(FocusNode _, KeyEvent e) {
    if (!_focus.hasFocus || !ssOkKeys.contains(e.logicalKey)) {
      final ch = e.character;
      if (e is KeyDownEvent && _dpadOnly && ch != null && ch.trim().isNotEmpty && ch.codeUnitAt(0) >= 32) {
        setState(() => _typing = true);
      }
      return KeyEventResult.ignored;
    }
    if (e is KeyDownEvent && _dpadOnly) {
      _okDown = true;
      setState(() => _typing = true);
      return KeyEventResult.handled;
    }
    if (_okDown) {
      if (e is KeyUpEvent) _okDown = false;
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Map<ShortcutActivator, Intent> get _arrows => {
    const SingleActivator(LogicalKeyboardKey.arrowUp): const DirectionalFocusIntent(
      TraversalDirection.up,
      ignoreTextFields: false,
    ),
    const SingleActivator(LogicalKeyboardKey.arrowDown): const DirectionalFocusIntent(
      TraversalDirection.down,
      ignoreTextFields: false,
    ),
    if (_dpadOnly) ...{
      const SingleActivator(LogicalKeyboardKey.arrowLeft): const DirectionalFocusIntent(
        TraversalDirection.left,
        ignoreTextFields: false,
      ),
      const SingleActivator(LogicalKeyboardKey.arrowRight): const DirectionalFocusIntent(
        TraversalDirection.right,
        ignoreTextFields: false,
      ),
    },
  };

  @override
  void dispose() {
    _timer?.cancel();
    _focus.dispose();
    if (widget.controller == null) _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final on = _focus.hasFocus;
    final recolhe = widget.collapsible;
    final aberto = _aberto;
    // Fechada, o campo sai do Tab e do leitor de tela: quem recebe é a lupa.
    if (recolhe) _focus.skipTraversal = !aberto;
    final destaque = on || (recolhe && !aberto && _lupaFocada);
    // Padrão 48 (campo de 52 menos 4: a busca é mais baixa que o campo).
    final altura = d.fieldHeight - 4;
    final icone = Icon(Icons.search_rounded, size: d.iconSize + 2, color: destaque ? c.accent : c.muted);

    Widget lupa = icone;
    if (recolhe) {
      // Quadrado da altura do campo (menos a borda de 2 de cada lado), a lupa no meio.
      lupa = SizedBox(
        width: altura - 4,
        child: Center(child: icone),
      );
      if (!aberto) {
        // v1.107.0: o nó "Buscar" do leitor de tela fica na caixa de fora (o SsTapTarget de 48 no fim do build);
        // aqui dentro o recorte da caixa (48 menos a borda) o deixava com 44.
        lupa = FocusableActionDetector(
          onShowFocusHighlight: (v) => setState(() => _lupaFocada = v),
          actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => _abrir())},
          child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _abrir, child: lupa),
        );
      } else {
        lupa = GestureDetector(behavior: HitTestBehavior.opaque, onTap: _focus.requestFocus, child: lupa);
      }
    }

    Widget campo = SsTapTarget(
      minSize: Size(0, d.minTarget),
      semantics: true,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        onKeyEvent: _key,
        child: Shortcuts(
          shortcuts: _arrows,
          child: TextField(
            controller: _ctrl,
            focusNode: _focus,
            autofocus: widget.autofocus,
            readOnly: _dpadOnly,
            onTap: () {
              if (_dpadOnly) setState(() => _typing = true);
            },
            onChanged: _changed,
            onSubmitted: (v) {
              _timer?.cancel();
              widget.onSubmitted?.call(v);
            },
            textInputAction: TextInputAction.search,
            style: TextStyle(color: c.ink, fontSize: d.font(AppType.body), fontWeight: FontWeight.w600),
            // Sem borda nenhuma: o `collapsed` herdava o focusedBorder do tema e
            // desenhava um contorno dentro da caixa (a caixa já tem o seu).
            decoration: InputDecoration(
              isCollapsed: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              hintText: widget.hint ?? SsStrings.of(context).search,
              hintStyle: TextStyle(color: c.muted, fontSize: d.font(AppType.body), fontWeight: FontWeight.w500),
            ),
          ),
        ),
      ),
    );
    if (recolhe) campo = ExcludeSemantics(excluding: !aberto, child: campo);

    final linha = Row(
      children: [
        if (recolhe) lupa else ...[SizedBox(width: d.gap), lupa, SizedBox(width: d.gap - SsSpace.fine)],
        // v1.9.2: o nó do campo no leitor de tela (e no ssA11yAudit) tem 48, não a altura de dentro da
        // caixa (44; 36 no compacto).
        Expanded(child: campo),
        if (_ctrl.text.isNotEmpty)
          SsTapTarget(
            semantics: true,
            child: IconButton(
              tooltip: SsStrings.of(context).clear,
              icon: Icon(Icons.close_rounded, size: 20, color: c.muted),
              onPressed: () {
                _ctrl.clear();
                _changed('');
                // v1.101.0: limpar não fecha a busca recolhível (o foco fica no campo).
                if (recolhe) _focus.requestFocus();
              },
            ),
          )
        else if (widget.suffix == null || (recolhe && !aberto))
          SizedBox(width: d.gap),
        if (!recolhe || aberto) ?widget.suffix,
      ],
    );

    BoxDecoration caixaDe() => BoxDecoration(
      color: on ? c.surface : c.field,
      borderRadius: BorderRadius.circular(d.radiusField),
      border: Border.all(color: destaque ? c.accent.withValues(alpha: .45) : Colors.transparent, width: 2),
      boxShadow: destaque ? [BoxShadow(color: c.accent.withValues(alpha: .12), spreadRadius: 4)] : const [],
    );

    if (!recolhe) {
      final caixa = AnimatedContainer(duration: SsMotion.short, height: altura, decoration: caixaDe(), child: linha);
      return SsTapTarget(minSize: Size(0, d.minTarget), child: caixa);
    }

    return LayoutBuilder(
      builder: (context, cons) {
        final cheia = cons.hasBoundedWidth ? cons.maxWidth : SsSearchField.collapsibleMaxWidth;
        final largura = aberto ? cheia : math.min(altura, cheia);
        final caixa = AnimatedContainer(
          duration: reduceMotion(context) ? Duration.zero : SsMotion.medium,
          curve: SsMotion.standard,
          width: largura,
          height: altura,
          decoration: caixaDe(),
          // O conteúdo fica sempre na largura aberta, ancorado no início, e a caixa que anima o recorta: nada
          // se espreme no meio da animação.
          child: ClipRect(
            child: OverflowBox(
              alignment: AlignmentDirectional.centerStart,
              minWidth: math.max(0, cheia - 4),
              maxWidth: math.max(0, cheia - 4),
              child: linha,
            ),
          ),
        );
        return Align(
          alignment: widget.collapsedAlignment,
          // Fechada no compacto a caixa tem 40 de largura: o alvo de 48 vale também na horizontal.
          // v1.107.0: fechada, o botão "Buscar" do leitor de tela é este nó, com os 48 × 48 do alvo (antes ficava na
          // lupa, recortado em 44). Os mesmos widgets abertos e fechados: o campo não perde o estado nem o foco.
          child: SsTapTarget(
            minSize: Size(aberto ? 0 : d.minTarget, d.minTarget),
            semantics: !aberto,
            child: Semantics(
              button: aberto ? null : true,
              label: aberto ? null : SsStrings.of(context).search,
              focusable: aberto ? null : true,
              onTap: aberto ? null : _abrir,
              excludeSemantics: !aberto,
              child: caixa,
            ),
          ),
        );
      },
    );
  }
}
