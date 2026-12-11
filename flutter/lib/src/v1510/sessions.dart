// v1.51.0: tela de Sessões igual em todo app (minhasuite/issues#243). O Vendas e o Gestor tinham cada um a sua
// SessionsScreen, quase iguais (o card do aparelho atual já divergia), e o Financeiro não tinha. O pacote não conhece
// a API: a lista e as ações vêm do app, por callback, como nas peças de conta da v1.48.0.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_theme.dart';
import '../format.dart' show date, dateTime;
import '../safe_list_padding.dart';
import '../ss_async.dart';
import '../ss_async_sliver.dart';
import '../ss_badge.dart';
import '../ss_button.dart';
import '../ss_card.dart';
import '../ss_dialogs.dart';
import '../ss_empty_state.dart';
import '../ss_list.dart';
import '../ss_strings.dart';
import '../ss_toast.dart';
import '../v10/tela_barra.dart' show SsIconButton, SsIconButtonVariant;

/// Um aparelho com a conta aberta (uma linha de `GET /api/v1/me/sessions`: `id`, `device_name`, `created_at`,
/// `last_used_at`, `current`). O app converte o modelo dele neste.
@immutable
class SsSession {
  const SsSession({required this.id, this.deviceName, this.createdAt, this.lastUsedAt, this.current = false});

  final String id;

  /// Nome que o app mandou no login (ex. "Motorola moto g54"); nulo vira [SsStrings.sessionsUnnamed].
  final String? deviceName;
  final DateTime? createdAt;
  final DateTime? lastUsedAt;

  /// A sessão deste aparelho: card ativo, selo "este aparelho" e sem botão de encerrar.
  final bool current;

  @override
  bool operator ==(Object other) =>
      other is SsSession &&
      other.id == id &&
      other.deviceName == deviceName &&
      other.createdAt == createdAt &&
      other.lastUsedAt == lastUsedAt &&
      other.current == current;

  @override
  int get hashCode => Object.hash(id, deviceName, createdAt, lastUsedAt, current);
}

/// Tela de Sessões: o texto de ajuda e um card por aparelho com a conta aberta. O aparelho atual fica destacado
/// ([SsCard] ativo, selo "este aparelho") e sem botão; nos outros, "Encerrar" confirma ([showSsConfirm] de perigo)
/// e só então chama [onRevoke]. Com 2 ou mais outras sessões aparece "Encerrar as outras sessões", que também
/// confirma antes de chamar [onRevokeOthers].
///
/// Carregando, erro com "Tentar de novo" ([onRetry]), sem conexão ([isOffline]) e vazio vêm do [SsAsyncBody] (ou do
/// [SsAsyncSliver] em [SsSessionsView.sliver]). Enquanto um callback roda, aparece o fio de progresso e os botões ficam
/// desligados (não aceita outro toque); se ele lançar, sai um aviso com [errorMessage] (ou [SsStrings.genericError]). Depois do
/// callback o app recarrega a lista (ex. `ref.invalidate(sessionsProvider)`).
///
/// Corpo comum, sob o `SsTopBar` (puxar para atualizar pelo [onRefresh]):
/// ```dart
/// Scaffold(
///   appBar: const SsTopBar(title: 'Sessões'),
///   body: SsSessionsView(
///     value: ref.watch(sessionsProvider).whenData((l) => [for (final s in l) s.toSs()]),
///     onRetry: () => ref.invalidate(sessionsProvider),
///     onRefresh: () => ref.refresh(sessionsProvider.future),
///     onRevoke: (s) async { await repo.revokeSession(s.id); ref.invalidate(sessionsProvider); },
///     onRevokeOthers: () async { await repo.revokeOtherSessions(); ref.invalidate(sessionsProvider); },
///   ),
/// )
/// ```
/// Dentro do `SsScreenHeader`: `slivers: [SsSessionsView.sliver(...)]` (o puxar para atualizar é o `onRefresh` do
/// cabeçalho).
class SsSessionsView extends StatefulWidget {
  const SsSessionsView({
    super.key,
    required this.value,
    required this.onRevoke,
    required this.onRevokeOthers,
    this.onRetry,
    this.onRefresh,
    this.isOffline,
    this.errorMessage,
    this.padding,
  }) : sliver = false;

  /// O mesmo, como sliver para os `slivers` do `SsScreenHeader`.
  const SsSessionsView.sliver({
    super.key,
    required this.value,
    required this.onRevoke,
    required this.onRevokeOthers,
    this.onRetry,
    this.isOffline,
    this.errorMessage,
    this.padding,
  }) : sliver = true,
       onRefresh = null;

  final AsyncValue<List<SsSession>> value;
  final Future<void> Function(SsSession session) onRevoke;
  final Future<void> Function() onRevokeOthers;
  final VoidCallback? onRetry;

  /// Puxar para atualizar no corpo comum. No [SsSessionsView.sliver] quem puxa é o cabeçalho.
  final Future<void> Function()? onRefresh;

  /// Diz se o erro é de rede (carregar a lista ou um callback que lançou).
  final bool Function(Object error)? isOffline;

  /// Texto do erro (da lista e do aviso de um callback que lançou); sem ele, [SsStrings.genericError].
  final String Function(Object error)? errorMessage;

  /// Margem da lista; padrão `safeListPadding` (16 dos lados, 24 embaixo).
  final EdgeInsetsGeometry? padding;

  /// Verdadeiro no [SsSessionsView.sliver].
  final bool sliver;

  @override
  State<SsSessionsView> createState() => _SsSessionsViewState();
}

class _SsSessionsViewState extends State<SsSessionsView> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) {
        final s = SsStrings.of(context);
        final offline = widget.isOffline?.call(e) ?? false;
        showSsToast(
          context,
          offline ? s.offlineError : (widget.errorMessage?.call(e) ?? s.genericError),
          icon: Icons.error_outline,
          tone: AppColors.danger,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _revoke(SsSession session) async {
    if (_busy) return;
    final s = SsStrings.of(context);
    final ok = await showSsConfirm(
      context,
      danger: true,
      icon: Icons.logout,
      title: s.sessionsRevokeTitle,
      message: s.sessionsRevokeMessage(session.deviceName ?? s.sessionsUnnamed),
      confirmLabel: s.sessionsRevoke,
    );
    if (!ok || !mounted) return;
    await _run(() => widget.onRevoke(session));
  }

  Future<void> _revokeOthers() async {
    if (_busy) return;
    final s = SsStrings.of(context);
    final ok = await showSsConfirm(
      context,
      danger: true,
      icon: Icons.logout,
      title: s.sessionsRevokeOthersTitle,
      message: s.sessionsRevokeOthersMessage,
      confirmLabel: s.sessionsRevoke,
    );
    if (!ok || !mounted) return;
    await _run(widget.onRevokeOthers);
  }

  List<Widget> _items(BuildContext context, List<SsSession> list) {
    final s = SsStrings.of(context);
    final c = SsColors.of(context);
    final others = list.where((x) => !x.current).length;
    return [
      Text(s.sessionsHelp, style: TextStyle(color: c.muted)),
      const SizedBox(height: 12),
      for (final x in list)
        Padding(
          key: ValueKey('ss-session-${x.id}'),
          padding: const EdgeInsets.only(bottom: 8),
          child: SsCard(
            active: x.current,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: SsListItem(
              icon: x.current ? Icons.smartphone : Icons.devices_other,
              title: x.deviceName ?? s.sessionsUnnamed,
              subtitle: [
                if (x.lastUsedAt != null) s.sessionsLastUsed(dateTime(x.lastUsedAt!.toLocal(), s)),
                if (x.createdAt != null) s.sessionsSince(date(x.createdAt!.toLocal(), s)),
              ].join('\n'),
              // Com texto 1,6× o nome e as datas quebram em vez de sumir atrás de "…" (o selo do atual aperta a coluna).
              maxLines: 3,
              subtitleMaxLines: 6,
              trailing: x.current
                  // Respiro à direita: o botão dos outros cards já tem a área de toque de 44 px.
                  ? Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: SsBadge(s.sessionsCurrent, variant: SsBadgeVariant.success, micro: true),
                    )
                  : SsIconButton(
                      tooltip: s.sessionsRevoke,
                      icon: Icons.logout,
                      variant: SsIconButtonVariant.danger,
                      onPressed: _busy ? null : () => unawaited(_revoke(x)),
                    ),
            ),
          ),
        ),
      if (others >= 2) ...[
        const SizedBox(height: 8),
        SsButton(
          label: s.sessionsRevokeOthers,
          variant: SsButtonVariant.ghost,
          icon: Icons.logout,
          loading: _busy,
          onPressed: _busy ? null : () => unawaited(_revokeOthers()),
        ),
      ],
    ];
  }

  Widget _empty(BuildContext context) {
    final s = SsStrings.of(context);
    return SsEmptyState(icon: Icons.devices_other, title: s.sessionsEmpty, subtitle: s.sessionsEmptyHint);
  }

  /// "Tentar de novo" depois de um erro: o Riverpod recarrega guardando o erro anterior, e o [SsAsyncBody] seguiria
  /// mostrando o erro sem retorno nenhum até a resposta. Sem dado na tela, recarregar mostra o carregando.
  AsyncValue<List<SsSession>> get _value {
    final v = widget.value;
    return v.isLoading && v.hasError && !v.hasValue ? const AsyncLoading() : v;
  }

  @override
  Widget build(BuildContext context) {
    final padding = widget.padding ?? safeListPadding(context, top: widget.sliver ? 4 : 16, bottom: 24);
    if (widget.sliver) {
      return SliverMainAxisGroup(
        slivers: [
          if (_busy) const SliverToBoxAdapter(child: _Busy()),
          SsAsyncSliver<List<SsSession>>(
            value: _value,
            onRetry: widget.onRetry,
            isOffline: widget.isOffline,
            errorMessage: widget.errorMessage,
            padding: padding,
            isEmpty: (l) => l.isEmpty,
            empty: _empty(context),
            data: (l) => _items(context, l),
          ),
        ],
      );
    }
    return SsAsyncBody<List<SsSession>>(
      value: _value,
      onRetry: widget.onRetry,
      isOffline: widget.isOffline,
      errorMessage: widget.errorMessage,
      isEmpty: (l) => l.isEmpty,
      empty: _empty(context),
      data: (l) {
        final list = ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: padding,
          children: _items(context, l),
        );
        return Stack(
          children: [
            Positioned.fill(
              child: widget.onRefresh == null ? list : SsPullToRefresh(onRefresh: widget.onRefresh!, child: list),
            ),
            if (_busy) const Positioned(top: 0, left: 0, right: 0, child: _Busy()),
          ],
        );
      },
    );
  }
}

/// Fio de 2 px enquanto um callback roda (o mesmo do revalidar do [SsAsyncBody]).
class _Busy extends StatelessWidget {
  const _Busy();

  @override
  Widget build(BuildContext context) => const LinearProgressIndicator(
    key: ValueKey('ss-sessions-busy'),
    minHeight: 2,
    backgroundColor: Colors.transparent,
  );
}
