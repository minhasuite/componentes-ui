import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_theme.dart';
import 'motion.dart';
import 'safe_list_padding.dart';
import 'skeleton.dart';
import 'space.dart';
import 'ss_aurora.dart';
import 'ss_empty_state.dart';
import 'ss_error_view.dart';
import 'ss_list.dart' show SsGroupHeader;
import 'ss_screen_header.dart';
import 'ss_strings.dart';
import 'v19/movimento/skeleton_switch.dart';
import 'v19/transicoes/illustrations.dart';
import 'v1110/cupertino.dart';
import 'v1110/platform.dart';

String _mensagem(
  BuildContext context,
  Object e,
  bool Function(Object)? isOffline,
  String Function(Object)? errorMessage,
) {
  final s = SsStrings.of(context);
  return (isOffline?.call(e) ?? false) ? s.offlineError : (errorMessage?.call(e) ?? s.genericError);
}

/// Fio de 2 px no topo enquanto revalida com o dado anterior na tela.
Widget _fio() => const Positioned(
  top: 0,
  left: 0,
  right: 0,
  child: LinearProgressIndicator(minHeight: 2, backgroundColor: Colors.transparent),
);

/// Corpo de tela a partir de um `AsyncValue` (Riverpod):
/// carregando = [loading] ou [SkeletonList]; erro = [SsErrorView] com "Tentar
/// de novo" ([onRetry]), com texto de sem conexão quando [isOffline] diz que
/// é erro de rede; [isEmpty] + [empty] mostram o estado vazio (ex.
/// [SsEmptyState]). Revalidar com dado anterior não pisca: o dado fica e um
/// fio de progresso aparece no topo (erro com dado velho também mantém o dado).
///
/// `SsAsyncBody(value: ref.watch(pedidos), data: (l) => Lista(l), onRetry: () => ref.invalidate(pedidos))`
class SsAsyncBody<T> extends StatelessWidget {
  const SsAsyncBody({
    super.key,
    required this.value,
    required this.data,
    this.onRetry,
    this.loading,
    this.isEmpty,
    this.empty,
    this.isOffline,
    this.errorMessage,
    this.showRefreshing = true,
    this.reveal = SsSkeletonReveal.sweep,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;

  /// Falso em tela que se atualiza sozinha (a cada poucos segundos): sem o fio.
  final bool showRefreshing;
  final VoidCallback? onRetry;
  final Widget? loading;
  final bool Function(T data)? isEmpty;
  final Widget? empty;

  /// Diz se o erro é de rede (o app sabe o tipo da exceção dele).
  final bool Function(Object error)? isOffline;

  /// Texto do erro; sem ele, uma mensagem genérica.
  final String Function(Object error)? errorMessage;

  /// v1.95.0: como o dado (ou o vazio) aparece saindo do esqueleto: [SsSkeletonReveal.sweep] (varredura, o padrão) ou
  /// [SsSkeletonReveal.fade] (o crossfade com subida curta de antes). Repassado ao [SsSkeletonSwitch].
  final SsSkeletonReveal reveal;

  // v1.9: do skeleton (ou do erro) para o conteúdo sem trocar seco ([SsSkeletonSwitch]); revalidar com o dado na
  // tela não anima. v1.95.0: saindo do esqueleto ('carregando'), varredura; do erro, crossfade com subida curta.
  @override
  Widget build(BuildContext context) {
    final (Object estado, Widget corpo) = _corpo(context);
    return SsSkeletonSwitch(stateKey: estado, skeletonKey: 'carregando', reveal: reveal, child: corpo);
  }

  (Object, Widget) _corpo(BuildContext context) {
    if (value.hasValue) {
      final v = value.requireValue;
      final vazio = empty != null && (isEmpty?.call(v) ?? false);
      return (
        vazio ? 'vazio' : 'dado',
        Stack(
          children: [
            Positioned.fill(child: vazio ? empty! : data(v)),
            if (value.isLoading && showRefreshing) _fio(),
          ],
        ),
      );
    }
    if (value.hasError) {
      return (
        'erro',
        SsErrorView(message: _mensagem(context, value.error!, isOffline, errorMessage), onRetry: onRetry),
      );
    }
    return ('carregando', loading ?? const SkeletonList());
  }
}

/// O mesmo que [SsAsyncBody] para uma seção dentro de uma lista que já rola:
/// compacto e sem `Expanded`. Carregando = [SkeletonBox] de [loadingHeight];
/// erro = uma linha com o texto e "Tentar de novo"; vazio = [empty] (ou nada).
class SsInlineAsync<T> extends StatelessWidget {
  const SsInlineAsync({
    super.key,
    required this.value,
    required this.data,
    this.onRetry,
    this.loadingHeight = 72,
    this.isEmpty,
    this.empty,
    this.isOffline,
    this.errorMessage,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final VoidCallback? onRetry;
  final double loadingHeight;
  final bool Function(T data)? isEmpty;
  final Widget? empty;
  final bool Function(Object error)? isOffline;
  final String Function(Object error)? errorMessage;

  @override
  Widget build(BuildContext context) {
    if (value.hasValue) {
      final v = value.requireValue;
      final Widget corpo = (isEmpty?.call(v) ?? false) ? (empty ?? const SizedBox.shrink()) : data(v);
      return Stack(children: [corpo, if (value.isLoading) _fio()]);
    }
    if (value.hasError) {
      final c = SsColors.of(context);
      final offline = isOffline?.call(value.error!) ?? false;
      return Semantics(
        liveRegion: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: SsSpace.inGroup),
          child: Row(
            children: [
              Icon(offline ? Icons.cloud_off_rounded : Icons.error_outline, size: 20, color: c.muted),
              const SizedBox(width: SsSpace.betweenItems),
              Expanded(
                child: Text(
                  _mensagem(context, value.error!, isOffline, errorMessage),
                  style: TextStyle(color: c.ink2, fontSize: AppType.detail),
                ),
              ),
              if (onRetry != null) TextButton(onPressed: onRetry, child: Text(SsStrings.of(context).retry)),
            ],
          ),
        ),
      );
    }
    return SkeletonBox(height: loadingHeight);
  }
}

/// Marca uma peça que monta a própria rolagem (um `CustomScrollView` por
/// dentro): o [SsPullToRefresh] a usa como está, sem embrulhar num
/// `SingleChildScrollView` (que a deixaria sem altura limitada).
abstract interface class SsSelfScrolling {}

/// Puxar para atualizar que funciona com lista curta (força rolagem sempre,
/// inclusive em `ListView` sem `physics`), na cor da marca e com haptic ao
/// disparar. Enquanto puxa, um brilho de aurora acende no topo na medida do
/// arraste e pulsa leve enquanto atualiza (parado com menos movimento).
/// [child] pode ser uma lista ou qualquer widget (vira rolável).
///
/// O que já rola por dentro vai direto, sem embrulho: `ScrollView`
/// (ListView, CustomScrollView, GridView), `SingleChildScrollView`,
/// `NestedScrollView`, `Scrollable`, `PageView` e as peças marcadas com
/// [SsSelfScrolling] ([SsLogbook], [SsPagedList], [SsScreenHeader],
/// [SsMenuView]). Para um widget próprio que monta a sua rolagem (e precisa
/// de altura limitada), passe [scrollable] `true`; `false` força o embrulho.
///
/// v1.11.0: no iOS (com [adaptive]), o puxar do iOS (`CupertinoSliverRefreshControl`, a rodinha que
/// aparece no vão do elástico) com rolagem de elástico: a lista (`ListView`, `GridView`,
/// `CustomScrollView`) vira um `CustomScrollView` com o controle como 1ª fatia, e o conteúdo solto rola
/// por dentro. O que monta a própria rolagem (`SingleChildScrollView`, `NestedScrollView`, `PageView`, as
/// peças [SsSelfScrolling]) fica com o indicador da suíte, que também funciona no iOS; o [SsScreenHeader]
/// com `onRefresh:` põe o controle do iOS embaixo do cabeçalho.
class SsPullToRefresh extends StatefulWidget {
  const SsPullToRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.scrollable,
    this.adaptive = true,
  });

  /// v1.11.0: o puxar do iOS no iOS.
  final bool adaptive;

  final Future<void> Function() onRefresh;
  final Widget child;

  /// O [child] já rola sozinho? Nulo = descobre pelo tipo (ver acima).
  final bool? scrollable;

  /// O [child] já rola por dentro (não precisa de `SingleChildScrollView`).
  static bool selfScrolling(Widget child) =>
      child is ScrollView ||
      child is SingleChildScrollView ||
      child is NestedScrollView ||
      child is Scrollable ||
      child is PageView ||
      child is SsSelfScrolling;

  @override
  State<SsPullToRefresh> createState() => _SsPullToRefreshState();
}

class _SsPullToRefreshState extends State<SsPullToRefresh> with SingleTickerProviderStateMixin {
  static const _curso = 110.0; // arraste que acende o brilho por inteiro
  final _puxado = ValueNotifier<double>(0);
  late final _pulso = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  bool _atualizando = false;

  @override
  void dispose() {
    _puxado.dispose();
    _pulso.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || _atualizando) return false;
    if (n is OverscrollNotification && n.overscroll < 0 && n.dragDetails != null) {
      _puxado.value = math.min(1, _puxado.value - n.overscroll / _curso);
    } else if (n is ScrollUpdateNotification && n.metrics.pixels < n.metrics.minScrollExtent) {
      _puxado.value = math.min(1, (n.metrics.minScrollExtent - n.metrics.pixels) / _curso); // iOS (bounce)
    } else if (n is ScrollUpdateNotification && _puxado.value > 0 && n.metrics.pixels > n.metrics.minScrollExtent) {
      _puxado.value = 0;
    } else if (n is ScrollEndNotification) {
      _puxado.value = 0;
    }
    return false;
  }

  Future<void> _refresh() async {
    HapticFeedback.mediumImpact();
    setState(() => _atualizando = true);
    _puxado.value = 1;
    if (!reduceMotion(context)) _pulso.repeat(reverse: true);
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) {
        _pulso.stop();
        _puxado.value = 0;
        setState(() => _atualizando = false);
      }
    }
  }

  /// v1.11.0: o puxar do iOS, ou nulo quando o filho monta a própria rolagem (fica o da suíte).
  Widget? _cupertino(BuildContext context) {
    final w = widget.child;
    final controle = ssCupertinoRefresh(context, () async {
      SsHaptics.threshold();
      await widget.onRefresh();
    });
    if (w is ScrollView) {
      if (w.scrollDirection != Axis.vertical || w.reverse || w.shrinkWrap) return null;
      return CustomScrollView(
        controller: w.controller,
        primary: w.primary,
        physics: ssBouncingAlways,
        scrollCacheExtent: w.scrollCacheExtent,
        keyboardDismissBehavior: w.keyboardDismissBehavior,
        clipBehavior: w.clipBehavior,
        restorationId: w.restorationId,
        // ignore: invalid_use_of_protected_member
        slivers: [controle, ...w.buildSlivers(context)],
      );
    }
    if (widget.scrollable ?? SsPullToRefresh.selfScrolling(w)) return null;
    return LayoutBuilder(
      builder: (_, box) => CustomScrollView(
        physics: ssBouncingAlways,
        slivers: [
          controle,
          SliverToBoxAdapter(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: w,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    if (SsPlatform.cupertino(context, adaptive: widget.adaptive)) {
      final ios = _cupertino(context);
      if (ios != null) return ios;
    }
    final child = widget.scrollable ?? SsPullToRefresh.selfScrolling(widget.child)
        ? widget.child
        : LayoutBuilder(
            builder: (_, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: widget.child,
              ),
            ),
          );
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: Stack(
        children: [
          ScrollConfiguration(
            behavior: _SempreRola(ScrollConfiguration.of(context)),
            child: RefreshIndicator(onRefresh: _refresh, color: c.accent, backgroundColor: c.surface, child: child),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 140,
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _Brilho(Listenable.merge([_puxado, _pulso]), _puxado, _pulso, auroraColors(c), c.isDark),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Repassa tudo ao comportamento de rolagem do app, só força a rolagem sempre.
class _SempreRola extends ScrollBehavior {
  const _SempreRola(this.base);
  final ScrollBehavior base;

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      AlwaysScrollableScrollPhysics(parent: base.getScrollPhysics(context));

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) =>
      base.buildOverscrollIndicator(context, child, details);

  @override
  Widget buildScrollbar(BuildContext context, Widget child, ScrollableDetails details) =>
      base.buildScrollbar(context, child, details);

  @override
  Set<PointerDeviceKind> get dragDevices => base.dragDevices;
}

class _Brilho extends CustomPainter {
  _Brilho(Listenable repaint, this.puxado, this.pulso, this.cores, this.escuro) : super(repaint: repaint);
  final ValueNotifier<double> puxado;
  final AnimationController pulso;
  final List<Color> cores;
  final bool escuro;

  @override
  void paint(Canvas canvas, Size size) {
    final t = Curves.easeOut.transform(puxado.value) * (1 - .35 * pulso.value);
    if (t <= 0) return;
    final pos = [.18, .55, .9];
    for (var i = 0; i < cores.length; i++) {
      final centro = Offset(size.width * pos[i], 0);
      final r = size.width * .42 * (.7 + .3 * t);
      final cor = cores[i].withValues(alpha: (escuro ? .42 : .30) * t);
      canvas.drawCircle(
        centro,
        r,
        Paint()
          ..shader = RadialGradient(colors: [cor, cor.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: centro, radius: r)),
      );
    }
  }

  @override
  bool shouldRepaint(_Brilho old) => old.cores != cores || old.escuro != escuro;
}

/// Rodapé de lista paginada: carregando (spinner), "Carregar mais" (quando
/// [hasMore]) ou "Fim da lista" ([endLabel] troca o texto do fim:
/// "Início do registro", "Sem mais avisos"). v1.59.0: com [error], a página
/// seguinte falhou: o texto do erro e "Tentar de novo" ([onLoadMore]), sem
/// tirar o que já está na tela.
class SsLoadMore extends StatelessWidget {
  const SsLoadMore({
    super.key,
    required this.hasMore,
    this.loading = false,
    this.onLoadMore,
    this.endLabel,
    this.error,
  });

  final bool hasMore;
  final bool loading;
  final VoidCallback? onLoadMore;

  /// Texto do fim da lista. Padrão: [SsStrings.endOfList].
  final String? endLabel;

  /// v1.59.0: a página seguinte falhou (o texto do erro); o botão vira "Tentar de novo".
  final String? error;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final s = SsStrings.of(context);
    if (!loading && error != null) {
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: SsSpace.inGroup),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: c.ink2, fontSize: AppType.caption, fontWeight: FontWeight.w600),
              ),
              TextButton.icon(onPressed: onLoadMore, icon: const Icon(Icons.refresh), label: Text(s.retry)),
            ],
          ),
        ),
      );
    }
    final Widget w;
    if (loading) {
      w = Semantics(
        label: s.loadingMore,
        child: const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.4)),
      );
    } else if (hasMore) {
      w = TextButton.icon(onPressed: onLoadMore, icon: const Icon(Icons.expand_more_rounded), label: Text(s.loadMore));
    } else {
      w = Text(
        endLabel ?? s.endOfList,
        style: TextStyle(color: c.muted, fontSize: AppType.caption, fontWeight: FontWeight.w600),
      );
    }
    return SizedBox(height: 56, child: Center(child: w));
  }
}

/// v1.59.0: uma página do [SsPagedList.fetch]: os [items], se há outra depois
/// ([hasMore]) e o resto da resposta ([meta]: totais do filtro, a página do
/// servidor), que volta no `onFirstPage`. O app converte a paginação da API
/// dele nisto (`SsPage(p.items, hasMore: p.meta.hasNext, meta: p.meta)`).
class SsPage<T> {
  const SsPage(this.items, {required this.hasMore, this.meta});

  final List<T> items;
  final bool hasMore;
  final Object? meta;
}

/// Lista paginada: pede a próxima página ([onLoadMore]) sozinha quando a
/// rolagem chega perto do fim e mostra o [SsLoadMore] no rodapé. Com
/// [onRefresh], ganha o [SsPullToRefresh]. Se a página falhar, para de pedir
/// sozinha e deixa o "Carregar mais" para tentar de novo.
///
/// v1.59.0: [SsPagedList.fetch] busca as páginas ela mesma e monta a tela
/// inteira: o [SsScreenHeader] (com [title]), os estados (esqueleto, erro com
/// "Tentar de novo", sem conexão, vazio), grupos com [SsGroupHeader]
/// ([sectionOf]/[sectionTotal]), recarga por [reloadKey] e, pelo
/// `GlobalKey<SsPagedListState<T>>`, `refresh()` e a remoção local do "Desfazer".
class SsPagedList<T> extends StatefulWidget implements SsSelfScrolling {
  const SsPagedList({
    super.key,
    required this.items,
    required this.itemBuilder,
    required this.onLoadMore,
    required this.hasMore,
    this.onRefresh,
    this.padding,
    this.separator = 10,
  }) : fetch = null,
       emptyTitle = null,
       emptyIcon = Icons.inbox_outlined,
       emptyIllustration = null,
       emptySubtitle = null,
       emptyActionLabel = null,
       onEmptyAction = null,
       header = null,
       onFirstPage = null,
       reloadKey = null,
       sectionOf = null,
       sectionTotal = null,
       title = null,
       subtitle = null,
       actions = const [],
       headerBottom = null,
       headerBottomHeight = 52,
       errorMessage = null,
       isOffline = null,
       errorBuilder = null,
       hiddenWhere = null;

  /// v1.59.0: a lista que busca as páginas sozinha (página 1, 2, 3…) por [fetch].
  ///
  /// - **Estados:** a 1ª página carregando mostra o [SkeletonList]; o erro, o [SsErrorView] com "Tentar de
  ///   novo" (texto por [errorMessage]); sem conexão ([isOffline]), a ilustração de sem rede com "Tentar de
  ///   novo"; [errorBuilder] troca o erro por uma tela do app (plano exigido) quando devolve um widget. Lista
  ///   vazia: o [SsEmptyState] com [emptyTitle], [emptySubtitle] e a ação ([emptyActionLabel]/[onEmptyAction]).
  ///   Erro ao carregar mais deixa o que já veio e põe o erro com "Tentar de novo" no rodapé.
  /// - **Recarga:** mudou [reloadKey] (filtro, busca)? Recarrega do zero sem recriar o [header] nem o
  ///   [headerBottom] (o campo de busca não perde o foco). A resposta de um filtro antigo que chega depois é
  ///   descartada. `refresh()` no estado recarrega sem perder a rolagem; o puxar para atualizar também.
  /// - **Grupos:** com [sectionOf], um [SsGroupHeader] sai quando o grupo muda; [sectionTotal] recebe os itens
  ///   do grupo já carregados (o total se completa quando a página seguinte traz mais do mesmo grupo).
  /// - **Cabeçalho:** com [title], a lista vai dentro do [SsScreenHeader] (que encolhe ao rolar), com
  ///   [subtitle], [actions] e [headerBottom] (chips, busca); sem ele, só a lista com o puxar para atualizar.
  /// - [onFirstPage] recebe a 1ª página de cada carga (os totais do filtro em [SsPage.meta]).
  /// - [hiddenWhere] esconde da tela, sem ir ao servidor, o que o app marcou (a exclusão com "Desfazer" que
  ///   ainda espera o aviso sumir); o vazio, os grupos e os totais contam só o que aparece.
  const SsPagedList.fetch({
    super.key,
    required Future<SsPage<T>> Function(int page) this.fetch,
    required this.itemBuilder,
    required String this.emptyTitle,
    this.emptyIcon = Icons.inbox_outlined,
    this.emptyIllustration,
    this.emptySubtitle,
    this.emptyActionLabel,
    this.onEmptyAction,
    this.header,
    this.padding,
    this.separator = 0,
    this.onFirstPage,
    this.reloadKey,
    this.sectionOf,
    this.sectionTotal,
    this.title,
    this.subtitle,
    this.actions = const [],
    this.headerBottom,
    this.headerBottomHeight = 52,
    this.errorMessage,
    this.isOffline,
    this.errorBuilder,
    this.hiddenWhere,
  }) : items = const <Never>[],
       onLoadMore = _semPedido,
       hasMore = false,
       onRefresh = null;

  static Future<void> _semPedido() async {}

  final List<T> items;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final Future<void> Function() onLoadMore;
  final bool hasMore;
  final Future<void> Function()? onRefresh;

  /// Sem ele, [safeListPadding] (no `.fetch`, 16 dos lados, 12 em cima e 96 embaixo, livre do FAB).
  final EdgeInsets? padding;
  final double separator;

  /// v1.59.0: devolve a página pedida (começa em 1). Só no [SsPagedList.fetch].
  final Future<SsPage<T>> Function(int page)? fetch;

  /// v1.59.0: o vazio. O título nomeia o que falta ("Nenhuma categoria"), não "Nada por aqui".
  final String? emptyTitle;
  final IconData emptyIcon;

  /// v1.59.0: a arte do vazio ([SsIllustration.empty]; [SsIllustration.noResults] no filtro sem resultado).
  final SsIllustration? emptyIllustration;

  /// v1.59.0: a frase do que aparece ali ou de como aparece.
  final String? emptySubtitle;

  /// v1.59.0: a ação do vazio ("Nova categoria", "Limpar filtros"), com [onEmptyAction].
  final String? emptyActionLabel;
  final VoidCallback? onEmptyAction;

  /// v1.59.0: acima dos itens, rolando com eles (chips, resumo do filtro, dica).
  final Widget? header;

  /// v1.59.0: a 1ª página de cada carga (totais do filtro em [SsPage.meta]).
  final ValueChanged<SsPage<T>>? onFirstPage;

  /// v1.59.0: mudou? Recarrega do zero (filtro, busca).
  final Object? reloadKey;

  /// v1.59.0: o grupo do item (ex.: o dia); um [SsGroupHeader] sai quando muda.
  final String Function(T item)? sectionOf;

  /// v1.59.0: lado direito do cabeçalho do grupo (ex.: total do dia), com os itens do grupo já carregados.
  final String Function(List<T> items)? sectionTotal;

  /// v1.59.0: com título, a lista vem dentro do [SsScreenHeader].
  final String? title;
  final String? subtitle;
  final List<Widget> actions;

  /// v1.59.0: preso embaixo do título ([SsScreenHeader.bottom]: chips, busca).
  final Widget? headerBottom;
  final double headerBottomHeight;

  /// v1.59.0: o texto do erro (a mensagem da API); sem ele, [SsStrings.genericError].
  final String Function(Object error)? errorMessage;

  /// v1.59.0: diz se o erro é de rede (sem conexão).
  final bool Function(Object error)? isOffline;

  /// v1.59.0: troca o erro da 1ª página por uma tela do app (ex.: plano exigido); `null` = o erro padrão.
  final Widget? Function(BuildContext context, Object error)? errorBuilder;

  /// v1.59.0: `true` = o item fica fora da tela (ex.: excluído com "Desfazer", esperando o aviso sumir).
  final bool Function(T item)? hiddenWhere;

  @override
  State<SsPagedList<T>> createState() => SsPagedListState<T>();
}

/// Estado do [SsPagedList]. No `.fetch`, pela `GlobalKey<SsPagedListState<T>>`: [refresh] e a remoção local
/// do "Desfazer" ([removeLocal], [removeWhereLocal], [insertLocal], [indexOf]).
class SsPagedListState<T> extends State<SsPagedList<T>> {
  bool _carregando = false;
  bool _falhou = false;

  // Só no `.fetch`.
  final _itens = <T>[];
  SsPage<T>? _ultima;
  int _pagina = 0;
  Object? _erro;
  int? _paginaQueFalhou;
  int _seq = 0;

  /// Por grupo ([SsPagedList.sectionOf]), os itens visíveis dele; refeito a cada build (o total do dia).
  Map<Object?, List<T>> _porGrupo = const {};

  bool get _buscando => widget.fetch != null;

  /// Os itens na tela agora (no `.fetch`, sem os escondidos por [SsPagedList.hiddenWhere]).
  List<T> get items => List.unmodifiable(_buscando ? _visiveis : widget.items);

  /// O carregado menos o que o [SsPagedList.hiddenWhere] esconde; refeito a cada build.
  List<T> _visiveis = const [];

  List<T> _filtrar() {
    final oculto = widget.hiddenWhere;
    return oculto == null
        ? _itens
        : [
            for (final x in _itens)
              if (!oculto(x)) x,
          ];
  }

  @override
  void initState() {
    super.initState();
    if (_buscando) _carregar(1);
  }

  @override
  void didUpdateWidget(SsPagedList<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_buscando && oldWidget.reloadKey != widget.reloadKey) _carregar(1, forcar: true, filtroNovo: true);
  }

  /// Recarrega do zero sem perder a rolagem (depois de salvar). Na lista pronta, o [SsPagedList.onRefresh].
  Future<void> refresh() => _buscando ? _carregar(1, forcar: true) : (widget.onRefresh?.call() ?? Future.value());

  /// Tira o item da tela sem ir ao servidor (exclusão com "Desfazer").
  void removeLocal(T item) => setState(() => _itens.remove(item));

  /// Tira da tela pelo critério (o item pode ter sido recarregado: outro objeto, mesmo id).
  void removeWhereLocal(bool Function(T item) test) => setState(() => _itens.removeWhere(test));

  /// Devolve o item à tela (o "Desfazer").
  void insertLocal(int index, T item) => setState(() => _itens.insert(index.clamp(0, _itens.length), item));

  int indexOf(T item) => _itens.indexOf(item);

  /// [filtroNovo]: a recarga veio da troca de [SsPagedList.reloadKey]. Se ela falhar, os itens do filtro
  /// antigo saem da tela (não ficam sob os chips novos) e o erro ocupa a lista inteira.
  Future<void> _carregar(int pagina, {bool forcar = false, bool filtroNovo = false}) async {
    if (_carregando && !forcar) return;
    final seq = ++_seq;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final r = await widget.fetch!(pagina);
      // Resposta de um filtro antigo que chegou depois da do novo: descarta.
      if (!mounted || seq != _seq) return;
      setState(() {
        if (pagina == 1) _itens.clear();
        _itens.addAll(r.items);
        _ultima = r;
        _pagina = pagina;
        _paginaQueFalhou = null;
      });
      if (pagina == 1) widget.onFirstPage?.call(r);
    } catch (e) {
      if (mounted && seq == _seq) {
        setState(() {
          _erro = e;
          _paginaQueFalhou = pagina;
          if (filtroNovo) {
            _itens.clear();
            _ultima = null;
            _pagina = 0;
          }
        });
      }
    } finally {
      if (mounted && seq == _seq) setState(() => _carregando = false);
    }
  }

  void _proxima() {
    if (_ultima?.hasMore ?? false) _carregar(_pagina + 1);
  }

  /// O "Tentar de novo" do rodapé: refaz a página que falhou. Se foi a 1ª (puxar para atualizar ou
  /// [refresh] sem rede com a lista na tela), recarrega do zero; nunca emenda a página seguinte.
  void _tentarDeNovo() {
    final p = _paginaQueFalhou;
    if (p == null || p == 1) {
      refresh();
    } else {
      _carregar(p, forcar: true);
    }
  }

  Future<void> _mais() async {
    if (_carregando || !widget.hasMore) return;
    setState(() {
      _carregando = true;
      _falhou = false;
    });
    try {
      await widget.onLoadMore();
    } catch (_) {
      _falhou = true; // o app mostra o erro; aqui só não insiste sozinho
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  @override
  Widget build(BuildContext context) => _buscando ? _comBusca(context) : _pronta(context);

  Widget _pronta(BuildContext context) {
    final n = widget.items.length;
    Widget lista = NotificationListener<ScrollNotification>(
      onNotification: (s) {
        if (s.depth == 0 && s.metrics.extentAfter < 400 && !_falhou) _mais();
        return false;
      },
      child: ListView.separated(
        padding: widget.padding ?? safeListPadding(context),
        itemCount: n + 1,
        separatorBuilder: (_, _) => SizedBox(height: widget.separator),
        itemBuilder: (context, i) => i < n
            ? widget.itemBuilder(context, widget.items[i])
            : (n == 0 && !widget.hasMore
                  ? const SizedBox.shrink()
                  : SsLoadMore(hasMore: widget.hasMore, loading: _carregando, onLoadMore: _mais)),
      ),
    );
    // v1.9: a lista já rola (o NotificationListener por fora esconde isso do tipo): sem
    // `scrollable: true` o SsPullToRefresh a embrulhava num SingleChildScrollView e a
    // ListView ficava sem altura ("Vertical viewport was given unbounded height").
    if (widget.onRefresh != null) lista = SsPullToRefresh(onRefresh: widget.onRefresh!, scrollable: true, child: lista);
    return lista;
  }

  /// O erro da 1ª página: o do app ([SsPagedList.errorBuilder]), sem conexão ou o [SsErrorView].
  Widget _erroInteiro(BuildContext context, Object e) {
    final doApp = widget.errorBuilder?.call(context, e);
    if (doApp != null) return doApp;
    final s = SsStrings.of(context);
    if (widget.isOffline?.call(e) ?? false) {
      return SsEmptyState(
        illustration: SsIllustration.offline,
        title: s.offlineError,
        actionLabel: s.retry,
        onAction: refresh,
      );
    }
    return SsErrorView(message: _mensagem(context, e, widget.isOffline, widget.errorMessage), onRetry: refresh);
  }

  Widget _linha(BuildContext context, int i) {
    final w = widget;
    final item = w.itemBuilder(context, _visiveis[i]);
    final grupo = w.sectionOf?.call(_visiveis[i]);
    final novo = grupo != null && (i == 0 || w.sectionOf!(_visiveis[i - 1]) != grupo);
    // O total do grupo soma só o que já carregou; um grupo partido entre páginas completa quando a próxima chega.
    final total = novo && w.sectionTotal != null ? w.sectionTotal!(_porGrupo[grupo] ?? const []) : null;
    Widget linha = novo
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SsGroupHeader(grupo, trailing: total),
              item,
            ],
          )
        : item;
    if (w.separator > 0 && i > 0) {
      linha = Padding(
        padding: EdgeInsets.only(top: w.separator),
        child: linha,
      );
    }
    return i < 10 ? SsReveal(index: i, child: linha) : linha;
  }

  List<Widget> _slivers(BuildContext context) {
    final w = widget;
    final header = w.header;
    final padding =
        w.padding ??
        const EdgeInsets.fromLTRB(SsSpace.standard, SsSpace.betweenItems, SsSpace.standard, SsSpace.block * 2);
    if (_ultima == null) {
      return [
        if (header != null)
          SliverPadding(
            padding: padding.copyWith(bottom: 0),
            sliver: SliverToBoxAdapter(child: header),
          ),
        SliverFillRemaining(child: _erro != null ? _erroInteiro(context, _erro!) : const SkeletonList()),
      ];
    }
    final n = _visiveis.length;
    final rodape = _ultima!.hasMore || _erro != null;
    return [
      SliverPadding(
        padding: padding,
        sliver: SliverList.builder(
          itemCount: (header == null ? 0 : 1) + n + (n == 0 ? 1 : 0) + (rodape ? 1 : 0),
          itemBuilder: (context, i) {
            if (header != null) {
              if (i == 0) return header;
              i--;
            }
            if (n == 0 && i == 0) {
              return ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 360),
                child: Center(
                  child: SsEmptyState(
                    icon: w.emptyIcon,
                    illustration: w.emptyIllustration,
                    title: w.emptyTitle!,
                    subtitle: w.emptySubtitle,
                    actionLabel: w.emptyActionLabel,
                    onAction: w.onEmptyAction,
                  ),
                ),
              );
            }
            if (i < n) return _linha(context, i);
            return SsLoadMore(
              hasMore: _ultima!.hasMore,
              loading: _carregando,
              onLoadMore: _erro == null ? _proxima : _tentarDeNovo,
              error: _erro == null ? null : _mensagem(context, _erro!, w.isOffline, w.errorMessage),
            );
          },
        ),
      ),
    ];
  }

  Widget _comBusca(BuildContext context) {
    final w = widget;
    _visiveis = _filtrar();
    final secao = w.sectionOf;
    _porGrupo = {};
    if (secao != null && w.sectionTotal != null) {
      for (final x in _visiveis) {
        (_porGrupo[secao(x)] ??= []).add(x);
      }
    }
    final slivers = _slivers(context);
    final view = w.title == null
        ? SsPullToRefresh(
            onRefresh: refresh,
            child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(), slivers: slivers),
          )
        : SsScreenHeader(
            title: w.title!,
            subtitle: w.subtitle,
            actions: w.actions,
            bottom: w.headerBottom,
            bottomHeight: w.headerBottomHeight,
            onRefresh: refresh,
            slivers: slivers,
          );
    return NotificationListener<ScrollNotification>(
      onNotification: (s) {
        if (s.depth == 0 &&
            s.metrics.axis == Axis.vertical &&
            s.metrics.extentAfter < 400 &&
            (_ultima?.hasMore ?? false) &&
            !_carregando &&
            _erro == null) {
          _proxima();
        }
        return false;
      },
      child: view,
    );
  }
}
