// v0.15: cartão de ação a confirmar no chat (par do Ss::ChatActionComponent da gem).
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../density.dart';
import '../motion.dart';
import '../motion_view.dart';
import '../ss_button.dart';
import '../ss_strings.dart';
import '../v1130/strings.dart';
import '../v1780/strings.dart';

/// Situação do [SsChatActionCard]. v1.78.0: [expired] (passou da validade sem resposta, "Venceu") e [replaced] (um
/// cartão novo, o ajuste pedido, tomou o lugar: "Substituído").
enum SsChatActionState { pending, confirmed, cancelled, failed, expired, replaced }

/// O que o assistente propõe fazer ("Lançar despesa de R$ 45 no Nubank"), com
/// os dados em linhas e Confirmar/Cancelar. Vai dentro de um [SsChatBubble]
/// (`child:`) ou sozinho na lista. Pendente, mostra os botões; [busy] trava os
/// dois e põe o carregando no Confirmar (não confirma duas vezes). Resolvido,
/// os botões dão lugar à frase do resultado ([result], ou "Feito", "Cancelado",
/// "Não deu certo"). [danger] pinta o Confirmar de vermelho (excluir). Entra
/// com a mola. O web é o `Ss::ChatActionComponent`.
///
/// v1.78.0 (cartão de aprovação da Minha Eva): [onEdit] põe Editar ao lado do Cancelar, com o Confirmar inteiro na
/// linha de baixo (o ajuste antes de confirmar); [source] junta o nome do produto ao rótulo de cima ("Ação proposta · Meu Gestor"); [expiresLabel] mostra
/// a validade no pendente ("Vale até 19/12, 14:30", o produto formata). Os estados [SsChatActionState.expired] e
/// [SsChatActionState.replaced] ficam sem botões, como os resolvidos.
///
/// `SsChatActionCard(title: 'Lançar despesa', icon: Icons.credit_card, rows: [('Valor', 'R$ 45,00'), ('Cartão', 'Nubank')], onConfirm: confirmar, onCancel: cancelar)`
class SsChatActionCard extends StatelessWidget {
  const SsChatActionCard({
    super.key,
    required this.title,
    this.rows = const [],
    this.description,
    this.icon,
    this.state = SsChatActionState.pending,
    this.result,
    this.onConfirm,
    this.onCancel,
    this.confirmLabel,
    this.cancelLabel,
    this.busy = false,
    this.danger = false,
    this.onReview,
    this.reviewLabel,
    this.onEdit,
    this.editLabel,
    this.source,
    this.expiresLabel,
  });

  /// v1.78.0: Editar no pendente, ao lado do Cancelar, com o Confirmar inteiro embaixo (pede o ajuste antes de confirmar).
  final VoidCallback? onEdit;
  final String? editLabel;

  /// v1.78.0: o nome do produto que vai executar ("Meu Gestor"), junto do rótulo de cima.
  final String? source;

  /// v1.78.0: a validade do pendente, já formatada ("Vale até 19/12, 14:30").
  final String? expiresLabel;

  /// v1.13.0: "Ver alterações" no pendente, para abrir a prévia campo a campo ([showSsAiActionPreview]) antes de
  /// confirmar.
  final VoidCallback? onReview;
  final String? reviewLabel;

  final String title;
  final List<(String, String)> rows;
  final String? description;
  final IconData? icon;
  final SsChatActionState state;
  final String? result;
  final VoidCallback? onConfirm;
  final VoidCallback? onCancel;
  final String? confirmLabel;
  final String? cancelLabel;
  final bool busy;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final s = SsStrings.of(context);
    final a = SsChatApprovalStrings.of(context);
    final pendente = state == SsChatActionState.pending;
    final (frase, corFrase) = switch (state) {
      SsChatActionState.confirmed => (result ?? s.chatConfirmed, c.successText),
      SsChatActionState.cancelled => (result ?? s.chatCancelled, c.muted),
      SsChatActionState.failed => (result ?? s.chatFailed, c.dangerText),
      SsChatActionState.expired => (result ?? a.expired, c.aquecText),
      SsChatActionState.replaced => (result ?? a.replaced, c.muted),
      SsChatActionState.pending => ('', c.muted),
    };
    final card = Container(
      padding: EdgeInsets.all(d.space(14)),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.field + 4),
        border: Border.all(color: pendente ? Color.alphaBlend(c.accent.withValues(alpha: .4), c.line) : c.line),
        boxShadow: pendente ? AppShadows.card : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(AppRadius.thumb)),
                  child: Icon(icon, size: 18, color: c.accentText),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (source == null ? s.chatAction : '${s.chatAction} · $source').toUpperCase(),
                      style: TextStyle(
                        fontSize: AppType.micro,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .8,
                        color: c.accentText,
                      ),
                    ),
                    Text(
                      title,
                      style: TextStyle(fontSize: d.font(AppType.body), fontWeight: FontWeight.w800, color: c.ink),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (description != null) ...[
            const SizedBox(height: 6),
            Text(
              description!,
              style: TextStyle(fontSize: AppType.sub, color: c.ink2),
            ),
          ],
          if (rows.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(color: c.field, borderRadius: BorderRadius.circular(AppRadius.thumb)),
              child: Column(
                children: [
                  for (final (k, v) in rows)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            k,
                            style: TextStyle(fontSize: AppType.sub, color: c.muted),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              v,
                              textAlign: TextAlign.right,
                              style: TextStyle(fontSize: AppType.sub, fontWeight: FontWeight.w700, color: c.ink),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (pendente && expiresLabel != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.schedule_rounded, size: 14, color: c.muted),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    expiresLabel!,
                    style: TextStyle(fontSize: AppType.sub, color: c.muted),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          if (pendente && onReview != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SsButton.ghost(
                label: reviewLabel ?? SsTrustStrings.of(context).previewReview,
                icon: Icons.compare_arrows_rounded,
                small: true,
                onPressed: busy ? null : onReview,
              ),
            ),
          if (pendente && onEdit != null)
            // v1.78.0: com Editar são três botões, que na largura de uma bolha de chat cortavam o rótulo
            // ("Confir…"). Cancelar e Editar dividem a linha de cima e o Confirmar (a primária) fica inteiro embaixo.
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (onCancel != null) ...[
                      Expanded(
                        child: SsButton(
                          label: cancelLabel ?? s.cancel,
                          variant: SsButtonVariant.ghost,
                          small: true,
                          onPressed: busy ? null : onCancel,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: SsButton(
                        label: editLabel ?? a.edit,
                        variant: SsButtonVariant.ghost,
                        icon: Icons.edit_outlined,
                        small: true,
                        onPressed: busy ? null : onEdit,
                      ),
                    ),
                  ],
                ),
                if (onConfirm != null) ...[
                  const SizedBox(height: 8),
                  SsButton(
                    label: confirmLabel ?? s.confirm,
                    variant: danger ? SsButtonVariant.danger : SsButtonVariant.primary,
                    small: true,
                    loading: busy,
                    onPressed: busy ? null : onConfirm,
                  ),
                ],
              ],
            )
          else if (pendente)
            Row(
              children: [
                if (onCancel != null)
                  Expanded(
                    child: SsButton(
                      label: cancelLabel ?? s.cancel,
                      variant: SsButtonVariant.ghost,
                      small: true,
                      onPressed: busy ? null : onCancel,
                    ),
                  ),
                if (onCancel != null && onConfirm != null) const SizedBox(width: 8),
                if (onConfirm != null)
                  Expanded(
                    child: SsButton(
                      label: confirmLabel ?? s.confirm,
                      variant: danger ? SsButtonVariant.danger : SsButtonVariant.primary,
                      small: true,
                      loading: busy,
                      onPressed: busy ? null : onConfirm,
                    ),
                  ),
              ],
            )
          else
            Semantics(
              liveRegion: true,
              child: Text(
                frase,
                style: TextStyle(fontSize: AppType.sub, fontWeight: FontWeight.w700, color: corFrase),
              ),
            ),
        ],
      ),
    );
    return Semantics(
      container: true,
      label: title,
      child: SsTweenInView(
        end: 1,
        duration: const Duration(milliseconds: 350),
        curve: SsMotion.bounce,
        builder: (_, t, child) => Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(offset: Offset(0, 8 * (1 - t)), child: child),
        ),
        child: card,
      ),
    );
  }
}
