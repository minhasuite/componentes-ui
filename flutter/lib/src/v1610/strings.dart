// v1.61.0 (minhasuite/issues#265): os textos da caixa da IA ([SsAiInbox]) e do cartão de aprovação
// ([SsApprovalCard]). As mesmas chaves, em snake_case, estão no `componentes_ui.agent.*` da gem. O idioma segue o do
// [SsStrings]. Nada aqui tem o nome de um assistente: ele entra por `%{assistant}` (padrão [assistant]).
import 'package:material_ui/material_ui.dart';

import '../ss_strings.dart';
import '../v1130/strings.dart';

/// Textos da v1.61: `SsAgentStrings.of(context)` (pt, en ou es pelo idioma do [SsStrings]). Moldes com `%{x}` passam
/// pelo [fill].
class SsAgentStrings {
  const SsAgentStrings({
    required this.assistant,
    required this.inboxLabel,
    required this.inboxAll,
    required this.inboxSuggestions,
    required this.inboxActions,
    required this.inboxReports,
    required this.kindSuggestion,
    required this.kindAction,
    required this.kindReport,
    required this.inboxNew,
    required this.inboxEmptyTitle,
    required this.inboxEmptyText,
    required this.inboxEmptySuggestions,
    required this.inboxEmptyActions,
    required this.inboxEmptyReports,
    required this.inboxEmptyFilterText,
    required this.inboxSeeAll,
    required this.inboxError,
    required this.approvalKicker,
    required this.approvalReason,
    required this.approve,
    required this.approving,
    required this.edit,
    required this.reject,
    required this.prepareAgain,
    required this.statePending,
    required this.stateSending,
    required this.stateExpired,
    required this.stateApproved,
    required this.stateRejected,
    required this.validUntil,
    required this.expiresIn,
    required this.expiredOn,
    required this.approvedBy,
    required this.rejectedBy,
    this.stateFailed = 'Falhou',
    this.failedResult = 'Não deu para executar',
    this.noticeTitle = 'O dado mudou',
    required this.hours,
    required this.minutes,
  });

  /// O nome padrão do assistente, quando o produto não passa o dele ("IA").
  final String assistant;

  /// O nome do grupo de filtros no leitor de tela ("Tipo").
  final String inboxLabel;
  final String inboxAll;
  final String inboxSuggestions;
  final String inboxActions;
  final String inboxReports;
  final String kindSuggestion;
  final String kindAction;
  final String kindReport;

  /// A marca do item não lido ("Novo").
  final String inboxNew;
  final String inboxEmptyTitle;

  /// "… de %{assistant} …".
  final String inboxEmptyText;
  final String inboxEmptySuggestions;
  final String inboxEmptyActions;
  final String inboxEmptyReports;
  final String inboxEmptyFilterText;
  final String inboxSeeAll;
  final String inboxError;

  final String approvalKicker;
  final String approvalReason;
  final String approve;
  final String approving;
  final String edit;
  final String reject;
  final String prepareAgain;
  final String statePending;
  final String stateSending;
  final String stateExpired;
  final String stateApproved;
  final String stateRejected;

  /// "Vale até %{date} às %{time}".
  final String validUntil;

  /// "Expira em %{left}".
  final String expiresIn;

  /// "Expirou em %{date} às %{time}".
  final String expiredOn;

  /// "Aprovado por %{name} em %{date} às %{time}".
  final String approvedBy;

  /// "Recusado por %{name} em %{date} às %{time}".
  final String rejectedBy;

  /// v1.62.0: o nome do estado falhou, o título da falha e o título padrão do aviso de mudança.
  final String stateFailed;
  final String failedResult;
  final String noticeTitle;

  /// "%{n} h" e "%{n} min" (o número e a unidade com espaço que não quebra).
  final String hours;
  final String minutes;

  static String fill(String template, Map<String, Object> values) => SsTrustStrings.fill(template, values);

  static SsAgentStrings of(BuildContext context) => forLocale(SsStrings.of(context).locale);

  static SsAgentStrings forLocale(Locale l) => switch (l.languageCode) {
    'en' => en,
    'es' => es,
    _ => pt,
  };

  static const pt = SsAgentStrings(
    assistant: 'IA',
    inboxLabel: 'Tipo',
    inboxAll: 'Todos',
    inboxSuggestions: 'Sugestões',
    inboxActions: 'Ações',
    inboxReports: 'Relatórios',
    kindSuggestion: 'Sugestão',
    kindAction: 'Ação preparada',
    kindReport: 'Relatório',
    inboxNew: 'Novo',
    inboxEmptyTitle: 'Nada por aqui ainda',
    inboxEmptyText: 'Quando houver sugestões, ações para aprovar ou relatórios de %{assistant}, eles aparecem aqui.',
    inboxEmptySuggestions: 'Nenhuma sugestão',
    inboxEmptyActions: 'Nenhuma ação preparada',
    inboxEmptyReports: 'Nenhum relatório',
    inboxEmptyFilterText: 'Nada deste tipo por enquanto. O resto está em Todos.',
    inboxSeeAll: 'Ver todos',
    inboxError: 'Não deu para carregar a caixa.',
    approvalKicker: 'Aprovação',
    approvalReason: 'Por quê',
    approve: 'Aprovar',
    approving: 'Aprovando…',
    edit: 'Editar',
    reject: 'Recusar',
    prepareAgain: 'Preparar de novo',
    statePending: 'Pendente',
    stateSending: 'Enviando',
    stateExpired: 'Expirado',
    stateApproved: 'Aprovado',
    stateRejected: 'Recusado',
    validUntil: 'Vale até %{date} às %{time}',
    expiresIn: 'Expira em %{left}',
    expiredOn: 'Expirou em %{date} às %{time}',
    approvedBy: 'Aprovado por %{name} em %{date} às %{time}',
    rejectedBy: 'Recusado por %{name} em %{date} às %{time}',
    stateFailed: 'Falhou',
    failedResult: 'Não deu para executar',
    noticeTitle: 'O dado mudou',
    hours: '%{n} h',
    minutes: '%{n} min',
  );

  static const en = SsAgentStrings(
    assistant: 'AI',
    inboxLabel: 'Type',
    inboxAll: 'All',
    inboxSuggestions: 'Suggestions',
    inboxActions: 'Actions',
    inboxReports: 'Reports',
    kindSuggestion: 'Suggestion',
    kindAction: 'Prepared action',
    kindReport: 'Report',
    inboxNew: 'New',
    inboxEmptyTitle: 'Nothing here yet',
    inboxEmptyText: 'When %{assistant} has suggestions, actions to approve or reports, they show up here.',
    inboxEmptySuggestions: 'No suggestions',
    inboxEmptyActions: 'No prepared actions',
    inboxEmptyReports: 'No reports',
    inboxEmptyFilterText: 'Nothing of this type for now. Everything else is under All.',
    inboxSeeAll: 'See all',
    inboxError: "Couldn't load the inbox.",
    approvalKicker: 'Approval',
    approvalReason: 'Why',
    approve: 'Approve',
    approving: 'Approving…',
    edit: 'Edit',
    reject: 'Decline',
    prepareAgain: 'Prepare again',
    statePending: 'Pending',
    stateSending: 'Sending',
    stateExpired: 'Expired',
    stateApproved: 'Approved',
    stateRejected: 'Declined',
    validUntil: 'Valid until %{date} at %{time}',
    expiresIn: 'Expires in %{left}',
    expiredOn: 'Expired on %{date} at %{time}',
    approvedBy: 'Approved by %{name} on %{date} at %{time}',
    rejectedBy: 'Declined by %{name} on %{date} at %{time}',
    stateFailed: 'Failed',
    failedResult: 'Could not run it',
    noticeTitle: 'The data changed',
    hours: '%{n} h',
    minutes: '%{n} min',
  );

  static const es = SsAgentStrings(
    assistant: 'IA',
    inboxLabel: 'Tipo',
    inboxAll: 'Todos',
    inboxSuggestions: 'Sugerencias',
    inboxActions: 'Acciones',
    inboxReports: 'Informes',
    kindSuggestion: 'Sugerencia',
    kindAction: 'Acción preparada',
    kindReport: 'Informe',
    inboxNew: 'Nuevo',
    inboxEmptyTitle: 'Nada por aquí todavía',
    inboxEmptyText: 'Cuando haya sugerencias, acciones para aprobar o informes de %{assistant}, aparecerán aquí.',
    inboxEmptySuggestions: 'Ninguna sugerencia',
    inboxEmptyActions: 'Ninguna acción preparada',
    inboxEmptyReports: 'Ningún informe',
    inboxEmptyFilterText: 'Nada de este tipo por ahora. El resto está en Todos.',
    inboxSeeAll: 'Ver todos',
    inboxError: 'No se pudo cargar la bandeja.',
    approvalKicker: 'Aprobación',
    approvalReason: 'Por qué',
    approve: 'Aprobar',
    approving: 'Aprobando…',
    edit: 'Editar',
    reject: 'Rechazar',
    prepareAgain: 'Preparar de nuevo',
    statePending: 'Pendiente',
    stateSending: 'Enviando',
    stateExpired: 'Vencido',
    stateApproved: 'Aprobado',
    stateRejected: 'Rechazado',
    validUntil: 'Válido hasta el %{date} a las %{time}',
    expiresIn: 'Vence en %{left}',
    expiredOn: 'Venció el %{date} a las %{time}',
    approvedBy: 'Aprobado por %{name} el %{date} a las %{time}',
    rejectedBy: 'Rechazado por %{name} el %{date} a las %{time}',
    stateFailed: 'Falló',
    failedResult: 'No se pudo ejecutar',
    noticeTitle: 'El dato cambió',
    hours: '%{n} h',
    minutes: '%{n} min',
  );

  /// "15/12 às 14h" no idioma: a data curta do [SsStrings] e a hora do [SsTrustStrings.clock], no fuso do aparelho.
  Map<String, Object> when(BuildContext context, DateTime at) {
    final local = at.toLocal();
    final s = SsStrings.of(context);
    return {'date': s.formatDayMonth(local), 'time': SsTrustStrings.forLocale(s.locale).clock(local)};
  }

  /// "3 h" (de 1 h para cima, para baixo) ou "25 min" (no mínimo 1).
  String left(Duration d) =>
      d.inHours >= 1 ? fill(hours, {'n': d.inHours}) : fill(minutes, {'n': d.inMinutes < 1 ? 1 : d.inMinutes});
}
