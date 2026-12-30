import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'space.dart';
import 'ss_async.dart';
import 'v19/movimento/skeleton_switch.dart';

/// O [SsAsyncBody] como sliver, para os `slivers` do `SsScreenHeader`: com
/// dado, os filhos de [data] numa lista com [padding] (revalidar mostra o fio
/// no topo, sem piscar); carregando, erro ou vazio ocupam o resto da tela
/// abaixo do cabeçalho (o título continua lá, e o puxar para atualizar também).
///
/// `SsScreenHeader(title: 'Pedidos', slivers: [SsAsyncSliver(value: v, data: (l) => [for (p in l) Linha(p)])])`
///
/// v1.9: quando o dado chega depois do skeleton (ou do erro), a lista entra esmaecendo
/// ([SsSliverEntrance]); dado que já estava (revalidar, cache) não anima.
///
/// v1.58: paginação em sliver. Com [onLoadMore], a lista é paginada como o
/// [SsPagedList], mas debaixo do cabeçalho: pede a próxima página sozinha quando a
/// rolagem chega a 400 px do fim (enquanto [hasMore]), mostra o [SsLoadMore] no
/// rodapé e, se a página falhar ([onLoadMore] lança), para de pedir sozinha e deixa
/// o "Carregar mais" para tentar de novo (o aviso do erro é do app). Lista vazia e
/// sem mais páginas não tem rodapé. Puxar para atualizar ou um dado novo carregando
/// voltam a pedir sozinho.
class SsAsyncSliver<T> extends StatefulWidget {
  const SsAsyncSliver({
    super.key,
    required this.value,
    required this.data,
    this.onRetry,
    this.padding = const EdgeInsets.fromLTRB(SsSpace.standard, SsSpace.fine, SsSpace.standard, SsSpace.betweenGroups),
    this.loading,
    this.isEmpty,
    this.empty,
    this.isOffline,
    this.errorMessage,
    this.hasMore = false,
    this.onLoadMore,
    this.endLabel,
  });

  final AsyncValue<T> value;

  /// Os itens da lista (cada um vira um filho do `SliverList`).
  final List<Widget> Function(T data) data;
  final VoidCallback? onRetry;
  final EdgeInsetsGeometry padding;
  final Widget? loading;
  final bool Function(T data)? isEmpty;
  final Widget? empty;
  final bool Function(Object error)? isOffline;
  final String Function(Object error)? errorMessage;

  /// Há mais páginas no servidor (ex.: `meta.next != null`). Só vale com [onLoadMore].
  final bool hasMore;

  /// Pede a próxima página. Sem ele a lista não é paginada (nem rodapé).
  final Future<void> Function()? onLoadMore;

  /// Texto do fim da lista no [SsLoadMore]. Padrão: [SsStrings.endOfList].
  final String? endLabel;

  @override
  State<SsAsyncSliver<T>> createState() => _SsAsyncSliverState<T>();
}

class _SsAsyncSliverState<T> extends State<SsAsyncSliver<T>> {
  /// Já mostrou o skeleton ou o erro: o próximo dado entra animado.
  bool _semDado = false;

  bool _carregando = false;
  bool _falhou = false;
  ScrollPosition? _pos;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final pos = Scrollable.maybeOf(context)?.position;
    if (pos == _pos) return;
    _pos?.removeListener(_rolou);
    _pos = pos?..addListener(_rolou);
  }

  @override
  void didUpdateWidget(SsAsyncSliver<T> old) {
    super.didUpdateWidget(old);
    // Recarregou do começo (puxar para atualizar, filtro novo): volta a pedir sozinho.
    if (widget.value.isLoading && !old.value.isLoading) _falhou = false;
  }

  @override
  void dispose() {
    _pos?.removeListener(_rolou);
    super.dispose();
  }

  void _rolou() {
    final pos = _pos;
    if (pos == null || !pos.hasContentDimensions || _falhou || !widget.value.hasValue) return;
    // Fora da fase de layout: o ouvinte da rolagem pode disparar no meio do quadro.
    if (pos.extentAfter < 400) scheduleMicrotask(_mais);
  }

  Future<void> _mais() async {
    if (!mounted || _carregando || !widget.hasMore || widget.onLoadMore == null) return;
    setState(() {
      _carregando = true;
      _falhou = false;
    });
    try {
      await widget.onLoadMore!();
    } catch (_) {
      _falhou = true; // o app mostra o erro; aqui só não insiste sozinho
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final SsAsyncSliver<T>(:value, :data, :onRetry, :padding, :loading, :isEmpty, :empty, :isOffline, :errorMessage) =
        widget;
    final v = value.valueOrNull;
    final vazio = value.hasValue && empty != null && (isEmpty?.call(value.requireValue) ?? false);
    if (!value.hasValue || vazio) {
      if (!value.hasValue) _semDado = true;
      return SliverFillRemaining(
        child: SsAsyncBody<T>(
          value: value,
          data: (_) => const SizedBox.shrink(),
          onRetry: onRetry,
          loading: loading,
          isEmpty: isEmpty,
          empty: empty,
          isOffline: isOffline,
          errorMessage: errorMessage,
        ),
      );
    }
    final itens = data(v as T);
    final paginada = widget.onLoadMore != null && (itens.isNotEmpty || widget.hasMore);
    final anima = _semDado;
    _semDado = false;
    return SsSliverEntrance(
      play: anima,
      sliver: SliverMainAxisGroup(
        slivers: [
          if (value.isLoading)
            const SliverToBoxAdapter(child: LinearProgressIndicator(minHeight: 2, backgroundColor: Colors.transparent)),
          SliverPadding(
            padding: padding,
            sliver: SliverList.list(
              children: [
                ...itens,
                if (paginada)
                  SsLoadMore(
                    hasMore: widget.hasMore,
                    loading: _carregando,
                    onLoadMore: _mais,
                    endLabel: widget.endLabel,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
