// v1.61.0 (minhasuite/issues#265): a caixa da IA, a lista do que o assistente produziu (sugestões, ações preparadas e
// relatórios), com o filtro por tipo e os estados. Par do Ss::AiInboxComponent da gem.
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../density.dart';
import '../format.dart';
import '../space.dart';
import '../ss_badge.dart';
import '../ss_card.dart';
import '../ss_controls.dart';
import '../ss_empty_state.dart';
import '../ss_error_view.dart';
import '../ss_list.dart';
import '../ss_strings.dart';
import '../v19/paridade_app/skeleton.dart';
import 'strings.dart';

/// O tipo de um item da [SsAiInbox].
enum SsAiInboxKind {
  /// Ideia do assistente, que não muda nada sozinha.
  suggestion,

  /// Mudança preparada que espera a aprovação (o [SsApprovalCard] abre ao tocar).
  action,

  /// Relatório pronto para ler.
  report,
}

/// O filtro da [SsAiInbox]: todos ou um tipo.
enum SsAiInboxFilter {
  all,
  suggestion,
  action,
  report;

  /// O tipo do filtro (nulo em [all]).
  SsAiInboxKind? get kind => switch (this) {
    all => null,
    suggestion => SsAiInboxKind.suggestion,
    action => SsAiInboxKind.action,
    report => SsAiInboxKind.report,
  };
}

/// Um item da [SsAiInbox]. [at] é a data/hora com fuso (sai relativa e no fuso do aparelho: "há 2 h", "ontem");
/// [atText] é o texto pronto no lugar dela. [status] é o selo opcional de situação ("Expira em 3 h", "Aprovado"), no
/// [statusVariant]. Par do hash `{ id:, kind:, title:, summary:, at:, unread:, href:, status:, status_tone: }` do web.
class SsAiInboxItem {
  const SsAiInboxItem({
    required this.id,
    required this.kind,
    required this.title,
    this.summary,
    this.at,
    this.atText,
    this.unread = false,
    this.status,
    this.statusVariant = SsBadgeVariant.muted,
    this.footer,
  });

  final Object id;
  final SsAiInboxKind kind;
  final String title;

  /// Uma linha; o que passa termina em "…".
  final String? summary;
  final DateTime? at;
  final String? atText;
  final bool unread;
  final String? status;
  final SsBadgeVariant statusVariant;

  /// v1.72.0 (meu-financeiro#172): o que vai embaixo da linha, alinhado ao título (ex. o [SsFeedbackVote]). Fica fora
  /// do toque e da semântica da linha: os botões dele têm o toque e o nome próprios. Par do `footer:` do web.
  final Widget? footer;
}

/// A caixa da IA: recebe a lista inteira ([items]) e filtra sozinha por tipo (Todos, Sugestões, Ações, Relatórios,
/// com a contagem de cada um no filtro). Cada item mostra o tipo com ícone e nome em texto, o título, o resumo numa
/// linha, a data relativa e, se novo, a marca "Novo" (o leitor de tela começa por ela). Tocar chama [onOpen].
///
/// O filtro é interno, ou controlado com [filter] + [onFilterChanged]. Estados: [loading] (esqueleto da lista),
/// [error] (o [SsErrorView] com "Tentar de novo" pelo [onRetry]; texto vazio usa o padrão), o vazio geral (com o nome
/// do assistente, [assistantName]) e o vazio do filtro ("Nenhuma ação preparada", com "Ver todos").
///
/// Não rola sozinha: vai num `ListView`/`SliverToBoxAdapter` da tela. O nome do assistente e os textos vêm por
/// parâmetro ([assistantName], [emptyTitle], [emptyText]); [now] fixa o "agora" (teste).
///
/// O badge do menu com os itens novos é o `SsNavItem(badge:)` que a barra já tem (0 some).
///
/// ```dart
/// SsAiInbox(items: itens, assistantName: 'Eva', onOpen: (i) => context.push('/caixa/${i.id}'))
/// ```
class SsAiInbox extends StatefulWidget {
  const SsAiInbox({
    super.key,
    this.items = const [],
    this.onOpen,
    this.filter,
    this.onFilterChanged,
    this.loading = false,
    this.error,
    this.onRetry,
    this.assistantName,
    this.emptyTitle,
    this.emptyText,
    this.now,
  });

  final List<SsAiInboxItem> items;
  final ValueChanged<SsAiInboxItem>? onOpen;

  /// O filtro atual, quando a tela controla (com [onFilterChanged]). Nulo: a caixa guarda o dela.
  final SsAiInboxFilter? filter;
  final ValueChanged<SsAiInboxFilter>? onFilterChanged;
  final bool loading;

  /// Mensagem do erro ao carregar ('' usa "Não deu para carregar a caixa.").
  final String? error;
  final VoidCallback? onRetry;

  /// O nome do assistente no vazio ("Eva"); padrão "IA".
  final String? assistantName;
  final String? emptyTitle;
  final String? emptyText;
  final DateTime? now;

  /// Quantos itens de cada tipo (nulo = todos).
  static int count(List<SsAiInboxItem> items, SsAiInboxKind? kind) =>
      kind == null ? items.length : items.where((i) => i.kind == kind).length;

  /// O ícone de cada tipo (o mesmo do web).
  static IconData iconOf(SsAiInboxKind kind) => switch (kind) {
    SsAiInboxKind.suggestion => Icons.lightbulb_outline_rounded,
    SsAiInboxKind.action => Icons.task_alt_rounded,
    SsAiInboxKind.report => Icons.insert_chart_outlined_rounded,
  };

  /// O tom de cada tipo (o ícone; o nome em texto vai junto).
  static SsTone toneOf(SsAiInboxKind kind) => switch (kind) {
    SsAiInboxKind.suggestion => SsTone.info,
    SsAiInboxKind.action => SsTone.accent,
    SsAiInboxKind.report => SsTone.success,
  };

  /// O nome do tipo em texto ("Ação preparada").
  static String kindName(SsAgentStrings s, SsAiInboxKind kind) => switch (kind) {
    SsAiInboxKind.suggestion => s.kindSuggestion,
    SsAiInboxKind.action => s.kindAction,
    SsAiInboxKind.report => s.kindReport,
  };

  @override
  State<SsAiInbox> createState() => _SsAiInboxState();
}

class _SsAiInboxState extends State<SsAiInbox> {
  SsAiInboxFilter _filtro = SsAiInboxFilter.all;

  SsAiInboxFilter get _atual => widget.filter ?? _filtro;

  void _escolher(SsAiInboxFilter f) {
    if (widget.filter == null) setState(() => _filtro = f);
    widget.onFilterChanged?.call(f);
  }

  @override
  Widget build(BuildContext context) {
    final s = SsAgentStrings.of(context);
    final d = SsDensity.of(context);
    if (widget.loading) return const SsSkeleton(shape: SsSkeletonShape.list);
    if (widget.error != null) {
      return SsErrorView(message: widget.error!.isEmpty ? s.inboxError : widget.error!, onRetry: widget.onRetry);
    }
    final nome = widget.assistantName ?? s.assistant;
    if (widget.items.isEmpty) {
      return SsEmptyState(
        icon: Icons.auto_awesome_outlined,
        title: widget.emptyTitle ?? s.inboxEmptyTitle,
        subtitle: widget.emptyText ?? SsAgentStrings.fill(s.inboxEmptyText, {'assistant': nome}),
      );
    }
    final kind = _atual.kind;
    final visiveis = kind == null ? widget.items : widget.items.where((i) => i.kind == kind).toList();
    final rotulos = {
      SsAiInboxFilter.all: s.inboxAll,
      SsAiInboxFilter.suggestion: s.inboxSuggestions,
      SsAiInboxFilter.action: s.inboxActions,
      SsAiInboxFilter.report: s.inboxReports,
    };
    final filtros = Semantics(
      container: true,
      label: s.inboxLabel,
      child: SsChipBar(
        padding: EdgeInsets.zero,
        fade: true,
        currentIndex: SsAiInboxFilter.values.indexOf(_atual),
        children: [
          for (final f in SsAiInboxFilter.values)
            SsFilterChip(
              rotulos[f]!,
              selected: f == _atual,
              count: SsAiInbox.count(widget.items, f.kind),
              onTap: () => _escolher(f),
            ),
        ],
      ),
    );
    final corpo = visiveis.isEmpty
        ? SsEmptyState(
            compact: true,
            icon: kind == null ? Icons.inbox_outlined : SsAiInbox.iconOf(kind),
            title: switch (kind) {
              SsAiInboxKind.suggestion => s.inboxEmptySuggestions,
              SsAiInboxKind.action => s.inboxEmptyActions,
              SsAiInboxKind.report => s.inboxEmptyReports,
              null => s.inboxEmptyTitle,
            },
            subtitle: s.inboxEmptyFilterText,
            actionLabel: s.inboxSeeAll,
            onAction: () => _escolher(SsAiInboxFilter.all),
          )
        : SsCard(
            padding: EdgeInsets.symmetric(horizontal: d.space(8), vertical: d.space(4)),
            child: Column(
              children: [
                for (final i in visiveis) _Linha(key: ValueKey(i.id), item: i, now: widget.now, onOpen: widget.onOpen),
              ],
            ),
          );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        filtros,
        SizedBox(height: d.space(12)),
        corpo,
      ],
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha({super.key, required this.item, required this.now, required this.onOpen});

  final SsAiInboxItem item;
  final DateTime? now;
  final ValueChanged<SsAiInboxItem>? onOpen;

  @override
  Widget build(BuildContext context) {
    final s = SsAgentStrings.of(context);
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final tipo = SsAiInbox.kindName(s, item.kind);
    final quando = item.atText ?? (item.at == null ? null : timeAgo(item.at, now: now, strings: SsStrings.of(context)));
    final resumo = item.summary == null || item.summary!.isEmpty ? tipo : '$tipo · ${item.summary}';
    final icone = SsIconTile(SsAiInbox.iconOf(item.kind), tone: SsAiInbox.toneOf(item.kind).colors(context).solid);
    final leitor = [
      if (item.unread) s.inboxNew,
      '$tipo: ${item.title}',
      if (item.summary != null && item.summary!.isNotEmpty) item.summary!,
      ?quando,
      ?item.status,
    ].join('. ');
    final toque = onOpen == null ? null : () => onOpen!(item);
    final linha = Semantics(
      container: true,
      button: toque != null,
      label: leitor,
      onTap: toque,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SsListItem(
            title: item.title,
            subtitle: resumo,
            subtitleMaxLines: 1,
            leading: item.unread
                ? Stack(
                    clipBehavior: Clip.none,
                    children: [
                      icone,
                      // A marca do novo: o ponto na cor da marca (o "Novo" em texto vai embaixo da data).
                      PositionedDirectional(
                        top: -3,
                        end: -3,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: c.accent,
                            shape: BoxShape.circle,
                            border: Border.all(color: c.surface, width: 2),
                          ),
                        ),
                      ),
                    ],
                  )
                : icone,
            value: quando,
            valueColor: c.muted,
            valueCaption: item.unread ? s.inboxNew : null,
            onTap: toque,
          ),
          // O selo de situação desce para baixo do título (na linha, espremia o título no celular).
          if (item.status != null)
            Padding(
              padding: EdgeInsetsDirectional.only(start: SsSpace.fine + d.iconTile + d.gap, bottom: d.rowPadV),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: SsBadge(item.status!, variant: item.statusVariant),
              ),
            ),
        ],
      ),
    );
    final footer = item.footer;
    if (footer == null) return linha;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        linha,
        Padding(
          padding: EdgeInsetsDirectional.only(start: SsSpace.fine + d.iconTile + d.gap, bottom: d.rowPadV),
          child: Align(alignment: AlignmentDirectional.centerStart, child: footer),
        ),
      ],
    );
  }
}
