// v1.61.0 (minhasuite/issues#265): o cartão de aprovação, que pede a autorização da pessoa antes de mudar dado do
// negócio (ação preparada pela IA ou aprovação humana: alçada, fluxo). Par do Ss::ApprovalCardComponent da gem.
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../density.dart';
import '../ss_badge.dart';
import '../ss_button.dart';
import '../ss_card.dart';
import '../ss_chat.dart';
import '../v1130/strings.dart';
import 'strings.dart';

/// A situação do [SsApprovalCard]. [sending] é o envio do Aprovar em curso.
///
/// v1.62.0: [failed] é a execução que deu erro (o produto passa a mensagem em [SsApprovalCard.failureMessage]).
enum SsApprovalState { pending, sending, expired, approved, rejected, failed }

/// O cartão de aprovação: o que muda em texto de negócio pronto ([summary], "Criar pedido de compra: Laticínios Serra
/// Azul, 3 itens, R$ 1.837,20"), os [details] opcionais (rótulo, valor; valor em DM Mono), o porquê ([reason], em
/// bloco rotulado) e a validade ([expiresAt], com fuso: "Vale até 15/12 às 14h" ou, faltando menos de 24 h, "Expira em
/// 3 h", no fuso do aparelho; [now] fixa o "agora" no teste).
///
/// Aprovar é o botão principal ([onApprove]); Editar só aparece com [onEdit]; Recusar ([onReject]) é secundário e não
/// é vermelho. "Ver alterações" ([onReview]) abre a prévia que já existe (`showSsAiActionPreview`), sem redesenhar o
/// antes/depois aqui. O cartão não executa nada: só mostra e devolve a escolha pelos callbacks.
///
/// Estados, cada um com o nome em texto no selo do topo (a cor nunca é o único sinal):
/// - [SsApprovalState.pending]: os botões. Passou do [expiresAt]? Vira expirado sozinho.
/// - [SsApprovalState.sending]: o carregando no Aprovar e Editar/Recusar travados (sem clique duplo).
/// - [SsApprovalState.expired]: "Expirou em …", sem os botões; "Preparar de novo" só com [onPrepareAgain].
/// - [SsApprovalState.approved]/[SsApprovalState.rejected]: "Aprovado por <[decidedBy]> em <[decidedAt]>", sem botões.
///
/// - [SsApprovalState.failed] (v1.62.0): "Não deu para executar" e o [failureMessage], sem Aprovar nem Recusar;
///   Editar fica (com [onEdit]) para abrir a origem.
///
/// [notice] (v1.62.0): o aviso de que o dado mudou desde a preparação, em bloco de alerta acima dos botões, só no
/// pendente/enviando (título padrão "O dado mudou", troque com [noticeTitle]).
///
/// [ai] põe o ✦ com o nome do assistente ([assistantName], padrão "IA"); sem ele, o rótulo é [kicker] ("Aprovação").
class SsApprovalCard extends StatelessWidget {
  const SsApprovalCard({
    super.key,
    required this.summary,
    this.details = const [],
    this.reason,
    this.expiresAt,
    this.now,
    this.state = SsApprovalState.pending,
    this.decidedBy,
    this.decidedAt,
    this.ai = false,
    this.assistantName,
    this.kicker,
    this.onApprove,
    this.onEdit,
    this.onReject,
    this.onReview,
    this.onPrepareAgain,
    this.approveLabel,
    this.editLabel,
    this.rejectLabel,
    this.reviewLabel,
    this.failureMessage,
    this.notice,
    this.noticeTitle,
  });

  final String summary;
  final List<(String, String)> details;
  final String? reason;
  final DateTime? expiresAt;
  final DateTime? now;
  final SsApprovalState state;
  final String? decidedBy;
  final DateTime? decidedAt;
  final bool ai;
  final String? assistantName;
  final String? kicker;
  final VoidCallback? onApprove;
  final VoidCallback? onEdit;
  final VoidCallback? onReject;
  final VoidCallback? onReview;
  final VoidCallback? onPrepareAgain;
  final String? approveLabel;
  final String? editLabel;
  final String? rejectLabel;
  final String? reviewLabel;
  final String? failureMessage;
  final String? notice;
  final String? noticeTitle;

  /// O estado que aparece: o pendente com a validade vencida é expirado.
  SsApprovalState effectiveState([DateTime? clock]) {
    final agora = now ?? clock ?? DateTime.now();
    if (state == SsApprovalState.pending && expiresAt != null && !expiresAt!.isAfter(agora)) {
      return SsApprovalState.expired;
    }
    return state;
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final s = SsAgentStrings.of(context);
    final agora = now ?? DateTime.now();
    final estado = effectiveState(agora);
    final aberto = estado == SsApprovalState.pending || estado == SsApprovalState.sending;
    final enviando = estado == SsApprovalState.sending;

    final (nomeEstado, variante, iconeEstado) = switch (estado) {
      SsApprovalState.pending => (s.statePending, SsBadgeVariant.accent, Icons.pending_outlined),
      SsApprovalState.sending => (s.stateSending, SsBadgeVariant.accent, Icons.upload_rounded),
      SsApprovalState.expired => (s.stateExpired, SsBadgeVariant.muted, Icons.timer_off_outlined),
      SsApprovalState.approved => (s.stateApproved, SsBadgeVariant.success, Icons.check_circle_outline_rounded),
      SsApprovalState.rejected => (s.stateRejected, SsBadgeVariant.muted, Icons.block_rounded),
      SsApprovalState.failed => (s.stateFailed, SsBadgeVariant.danger, Icons.error_outline_rounded),
    };

    Widget bloco(SsTone tom, IconData icone, String titulo, String? texto) {
      final cores = tom.colors(context);
      return Container(
        padding: EdgeInsets.symmetric(horizontal: d.space(12), vertical: d.space(10)),
        decoration: BoxDecoration(color: cores.soft, borderRadius: BorderRadius.circular(10)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icone, size: 18, color: cores.text),
            SizedBox(width: d.space(8)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: TextStyle(fontSize: d.font(AppType.detail), fontWeight: FontWeight.w800, color: c.ink),
                  ),
                  if (texto != null && texto.isNotEmpty) ...[
                    SizedBox(height: d.space(2)),
                    Text(
                      texto,
                      style: TextStyle(fontSize: d.font(AppType.detail), color: c.ink2, height: 1.4),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    final aviso = aberto && notice != null && notice!.isNotEmpty
        ? Semantics(
            liveRegion: true,
            child: bloco(SsTone.warning, Icons.warning_amber_rounded, noticeTitle ?? s.noticeTitle, notice),
          )
        : null;
    final falha = estado == SsApprovalState.failed
        ? Semantics(
            liveRegion: true,
            child: bloco(SsTone.danger, Icons.error_outline_rounded, s.failedResult, failureMessage),
          )
        : null;

    final base = TextStyle(fontSize: d.font(AppType.detail), color: c.ink2, fontWeight: FontWeight.w600);
    final mono = AppTheme.number(context, size: d.font(AppType.detail), color: c.ink2, weight: FontWeight.w500);

    Widget? linhaTempo;
    if (aberto && expiresAt != null) {
      final falta = expiresAt!.difference(agora);
      final perto = falta < const Duration(hours: 24);
      final cor = perto ? SsTone.warning.colors(context).text : c.ink2;
      linhaTempo = Row(
        children: [
          Icon(perto ? Icons.timer_outlined : Icons.event_outlined, size: 16, color: cor),
          SizedBox(width: d.space(6)),
          Expanded(
            child: _molde(
              perto ? s.expiresIn : s.validUntil,
              perto ? {'left': s.left(falta)} : s.when(context, expiresAt!),
              base.copyWith(color: cor),
              mono.copyWith(color: cor),
            ),
          ),
        ],
      );
    }

    Widget? resultado;
    if (estado == SsApprovalState.expired && expiresAt != null) {
      resultado = _molde(s.expiredOn, s.when(context, expiresAt!), base, mono);
    } else if (estado == SsApprovalState.approved || estado == SsApprovalState.rejected) {
      final molde = estado == SsApprovalState.approved ? s.approvedBy : s.rejectedBy;
      resultado = _molde(
        molde,
        {'name': decidedBy ?? '', if (decidedAt != null) ...s.when(context, decidedAt!)},
        base,
        mono,
      );
    }

    final rotulo = ai
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SsAiMark(),
              SizedBox(width: d.space(8)),
              Flexible(
                child: Text(
                  assistantName ?? s.assistant,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: d.font(AppType.detail), fontWeight: FontWeight.w800, color: c.accentText),
                ),
              ),
            ],
          )
        : Text(
            (kicker ?? s.approvalKicker).toUpperCase(),
            style: TextStyle(
              fontSize: AppType.caption,
              fontWeight: FontWeight.w800,
              letterSpacing: .8,
              color: c.accentText,
            ),
          );

    final botoes = <Widget>[
      if (onReject != null) SsButton.ghost(label: rejectLabel ?? s.reject, onPressed: enviando ? null : onReject),
      if (onEdit != null)
        SsButton.ghost(label: editLabel ?? s.edit, icon: Icons.edit_outlined, onPressed: enviando ? null : onEdit),
      if (onApprove != null)
        SsButton(
          label: approveLabel ?? s.approve,
          icon: Icons.check_rounded,
          loading: enviando,
          onPressed: enviando ? null : onApprove,
        ),
    ];

    return Semantics(
      container: true,
      child: SsCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Align(alignment: AlignmentDirectional.centerStart, child: rotulo),
                ),
                SizedBox(width: d.space(8)),
                SsBadge(nomeEstado, variant: variante, icon: iconeEstado),
              ],
            ),
            SizedBox(height: d.space(10)),
            Text(
              summary,
              style: TextStyle(fontSize: d.font(AppType.body), fontWeight: FontWeight.w800, color: c.ink, height: 1.35),
            ),
            if (details.isNotEmpty) ...[
              SizedBox(height: d.space(10)),
              SsCard(
                soft: true,
                padding: EdgeInsets.symmetric(horizontal: d.space(12), vertical: d.space(8)),
                child: Column(
                  children: [
                    for (final (k, v) in details)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: d.space(3)),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                k,
                                style: TextStyle(fontSize: d.font(AppType.detail), color: c.muted),
                              ),
                            ),
                            SizedBox(width: d.space(12)),
                            Expanded(
                              flex: 2,
                              child: Text(
                                v,
                                textAlign: TextAlign.end,
                                style: AppTheme.number(context, size: d.font(AppType.detail), color: c.ink),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
            if (reason != null && reason!.isNotEmpty) ...[
              SizedBox(height: d.space(12)),
              Text(
                s.approvalReason.toUpperCase(),
                style: TextStyle(
                  fontSize: AppType.caption,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .8,
                  color: c.muted,
                ),
              ),
              SizedBox(height: d.space(4)),
              Text(
                reason!,
                style: TextStyle(fontSize: d.font(AppType.detail), color: c.ink2, height: 1.4),
              ),
            ],
            if (linhaTempo != null) ...[SizedBox(height: d.space(12)), linhaTempo],
            if (aberto && onReview != null) ...[
              SizedBox(height: d.space(12)),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SsButton.text(
                  label: reviewLabel ?? SsTrustStrings.of(context).previewReview,
                  icon: Icons.compare_arrows_rounded,
                  onPressed: enviando ? null : onReview,
                ),
              ),
            ],
            if (aviso != null) ...[SizedBox(height: d.space(12)), aviso],
            if (falha != null) ...[SizedBox(height: d.space(12)), falha],
            if (falha != null && onEdit != null) ...[
              SizedBox(height: d.space(12)),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SsButton.ghost(
                  label: editLabel ?? s.edit,
                  icon: Icons.edit_outlined,
                  expand: false,
                  onPressed: onEdit,
                ),
              ),
            ],
            if (aberto && botoes.isNotEmpty) ...[
              SizedBox(height: d.space(14)),
              _Botoes(botoes: botoes, gap: d.space(8)),
            ],
            if (resultado != null) ...[SizedBox(height: d.space(12)), Semantics(liveRegion: true, child: resultado)],
            if (estado == SsApprovalState.expired && onPrepareAgain != null) ...[
              SizedBox(height: d.space(12)),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SsButton.ghost(
                  label: s.prepareAgain,
                  icon: Icons.refresh_rounded,
                  expand: false,
                  onPressed: onPrepareAgain,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// O molde com as datas, horas e prazos em DM Mono e o resto no texto comum.
  static Widget _molde(String template, Map<String, Object> values, TextStyle base, TextStyle mono) {
    final spans = <InlineSpan>[];
    var i = 0;
    for (final m in RegExp(r'%\{(\w+)\}').allMatches(template)) {
      if (m.start > i) spans.add(TextSpan(text: template.substring(i, m.start)));
      final k = m.group(1)!;
      final v = '${values[k] ?? ''}';
      spans.add(
        TextSpan(
          text: v,
          style: k == 'name' ? base.copyWith(fontWeight: FontWeight.w800) : mono,
        ),
      );
      i = m.end;
    }
    if (i < template.length) spans.add(TextSpan(text: template.substring(i)));
    return Text.rich(TextSpan(style: base, children: spans));
  }
}

/// Os botões numa linha (Recusar, Editar, Aprovar à direita) quando cabem; senão, um embaixo do outro com o Aprovar
/// em cima (celular estreito ou fonte grande).
class _Botoes extends StatelessWidget {
  const _Botoes({required this.botoes, required this.gap});

  final List<Widget> botoes;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final escala = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (context, box) {
        final cabe = box.maxWidth / botoes.length >= 128 * escala;
        if (cabe) {
          return Row(
            children: [
              for (var k = 0; k < botoes.length; k++) ...[if (k > 0) SizedBox(width: gap), Expanded(child: botoes[k])],
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var k = botoes.length - 1; k >= 0; k--) ...[botoes[k], if (k > 0) SizedBox(height: gap)],
          ],
        );
      },
    );
  }
}
