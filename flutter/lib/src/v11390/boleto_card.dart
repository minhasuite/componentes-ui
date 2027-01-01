// v1.139.0: o cartão de uma guia ou boleto a pagar (par do Ss::BoletoCardComponent). Serve ao DAS do MEI (Meu
// Contador), às contas do Financeiro e aos títulos do Vendas. Só exibe: emitir a guia e saber que pagou é do app; o
// cartão recebe a linha digitável, o valor, o vencimento, a composição e o estado.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../density.dart';
import '../motion.dart';
import '../space.dart';
import '../ss_badge.dart';
import '../ss_button.dart';
import '../ss_card.dart';
import '../ss_stat.dart';
import '../ss_strings.dart';
import '../v1120/br.dart';
import '../v1120/strings.dart';
import '../v10/tela_lista.dart' show SsDivider;

/// Estado da guia ou boleto.
enum SsBoletoStatus {
  /// A pagar, dentro do prazo (selo de aviso).
  open,

  /// Passou do vencimento, mas ainda se paga (selo de perigo).
  overdue,

  /// Pago: o copiar sai e o valor continua.
  paid,

  /// Passou do prazo do código (selo neutro): o copiar sai; gerar outro é ação do app em [SsBoletoCard.actions].
  expired,
}

/// Uma linha da composição do valor (Principal, Multa, Juros...).
@immutable
class SsBoletoRow {
  const SsBoletoRow({required this.label, required this.amountCents});

  final String label;
  final int amountCents;
}

/// O cartão de uma guia ou boleto a pagar: título, selo do estado, o valor grande com os centavos menores, o
/// vencimento, a composição com o total, a linha digitável formatada em blocos (quebra entre blocos, nunca no meio)
/// e o "Copiar código" com retorno. As [actions] do app (Pagar no banco, Gerar outra guia, Ver detalhes) vão no pé.
///
/// ```dart
/// SsBoletoCard(
///   line: das.linhaDigitavel,
///   amountCents: das.totalCents,
///   dueDate: das.vencimento,
///   title: 'DAS de janeiro/2026',
///   rows: [SsBoletoRow(label: 'INSS', amountCents: 7590), SsBoletoRow(label: 'ISS', amountCents: 500)],
///   status: das.vencido ? SsBoletoStatus.overdue : SsBoletoStatus.open,
/// )
/// ```
///
/// Copia só os dígitos (o que o app do banco aceita colar). Aceita 47 dígitos (boleto bancário), 48 (arrecadação:
/// DAS, tributo, conta de consumo) ou o código de barras de 44 (vira a linha).
class SsBoletoCard extends StatefulWidget {
  const SsBoletoCard({
    super.key,
    required this.line,
    this.amountCents,
    this.dueDate,
    this.dueLabel,
    this.title,
    this.subtitle,
    this.rows = const [],
    this.totalLabel,
    this.status,
    this.statusLabel,
    this.hint,
    this.onCopy,
    this.actions = const [],
  });

  /// A linha digitável (com ou sem pontuação) ou o código de barras de 44 dígitos.
  final String line;
  final int? amountCents;

  /// O vencimento: "Vencimento 20/02/2026". [dueLabel] pronto ganha.
  final DateTime? dueDate;
  final String? dueLabel;

  /// O título (padrão "Boleto") e a linha de baixo dele (ex.: "Competência 01/2026 · CNPJ 12.345.678/0001-90").
  final String? title;
  final String? subtitle;

  /// A composição do valor. Com [rows] e [amountCents], uma linha de total ([totalLabel], padrão "Total") fecha.
  final List<SsBoletoRow> rows;
  final String? totalLabel;

  /// O estado (sem ele, não há selo e o copiar fica). [statusLabel] troca o texto do selo.
  final SsBoletoStatus? status;
  final String? statusLabel;

  /// A dica embaixo; `''` tira.
  final String? hint;

  /// Depois de copiar (os dígitos já estão na área de transferência).
  final VoidCallback? onCopy;

  /// Botões e links do app no pé do cartão.
  final List<Widget> actions;

  @override
  State<SsBoletoCard> createState() => _SsBoletoCardState();
}

class _SsBoletoCardState extends State<SsBoletoCard> {
  Timer? _copiedTimer;
  var _copied = false;

  String get _digits {
    final d = SsBr.digits(widget.line);
    return d.length == 44 ? (SsBr.boletoLineFromBarcode(d) ?? d) : d;
  }

  bool get _payable => widget.status != SsBoletoStatus.paid && widget.status != SsBoletoStatus.expired;

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _digits));
    SsHaptics.selection();
    if (!mounted) return;
    setState(() => _copied = true);
    _copiedTimer?.cancel();
    _copiedTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
    widget.onCopy?.call();
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final br = SsBrStrings.of(context);
    final s = SsStrings.of(context);
    final f = SsFormats.of(context);
    final st = widget.status;
    final amount = widget.amountCents;

    final badge = switch (st) {
      null => null,
      SsBoletoStatus.open => SsBadgeVariant.warning,
      SsBoletoStatus.overdue => SsBadgeVariant.danger,
      SsBoletoStatus.paid => SsBadgeVariant.success,
      SsBoletoStatus.expired => SsBadgeVariant.muted,
    };
    final badgeLabel = st == null ? null : (widget.statusLabel ?? br.boletoCardStatus[st.name] ?? st.name);

    final due =
        widget.dueLabel ??
        (widget.dueDate == null ? null : SsBrStrings.fill(br.boletoCardDue, {'date': s.formatDate(widget.dueDate!)}));

    final hint =
        widget.hint ??
        switch (st) {
          SsBoletoStatus.paid => br.boletoCardPaidHint,
          SsBoletoStatus.expired => br.boletoCardExpiredHint,
          _ => br.boletoCardHint,
        };

    final formatted = SsBr.formatBoleto(_digits);
    final blocks = formatted.split(' ').where((b) => b.isNotEmpty).toList();
    final lineStyle = AppTheme.number(context, size: d.font(AppType.detail), weight: FontWeight.w500, color: c.ink);

    final rowStyle = TextStyle(color: c.muted, fontSize: d.font(AppType.detail));
    Widget row(String label, int cents, {bool total = false}) => Semantics(
      label: '$label: ${f.money(cents)}',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(
              label,
              style: total
                  ? TextStyle(color: c.ink, fontSize: d.font(AppType.body), fontWeight: FontWeight.w700)
                  : rowStyle,
            ),
          ),
          const SizedBox(width: SsSpace.betweenItems),
          Text(
            f.money(cents),
            textAlign: TextAlign.right,
            style: AppTheme.number(
              context,
              size: d.font(total ? AppType.body : AppType.detail),
              weight: total ? FontWeight.w700 : FontWeight.w500,
              color: c.ink,
            ),
          ),
        ],
      ),
    );

    return SsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    widget.title ?? br.boletoCardTitle,
                    style: TextStyle(color: c.ink, fontSize: d.font(AppType.body), fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              if (badge != null && badgeLabel != null) ...[
                const SizedBox(width: SsSpace.betweenItems),
                SsBadge(badgeLabel, variant: badge, dot: true),
              ],
            ],
          ),
          if (widget.subtitle != null && widget.subtitle!.isNotEmpty) ...[
            const SizedBox(height: SsSpace.fine),
            Text(
              widget.subtitle!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: c.muted, fontSize: d.font(AppType.detail)),
            ),
          ],
          if (amount != null) ...[
            const SizedBox(height: SsSpace.betweenItems),
            Semantics(
              label: '${br.boletoCardAmount}: ${f.money(amount)}',
              excludeSemantics: true,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: SsAmount(
                  f.money(amount),
                  size: d.font(AppType.screenTitle),
                  weight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
            ),
          ],
          if (due != null && due.isNotEmpty) ...[
            const SizedBox(height: SsSpace.fine),
            Text(
              due,
              style: TextStyle(color: c.ink2, fontSize: d.font(AppType.detail), fontWeight: FontWeight.w600),
            ),
          ],
          if (widget.rows.isNotEmpty) ...[
            const SizedBox(height: SsSpace.standard),
            for (final (i, r) in widget.rows.indexed) ...[
              if (i > 0) const SizedBox(height: SsSpace.inGroup),
              row(r.label, r.amountCents),
            ],
            if (amount != null) ...[
              const SsDivider(height: SsSpace.betweenGroups),
              row(widget.totalLabel ?? br.boletoCardTotal, amount, total: true),
            ],
          ],
          if (_payable) ...[
            const SizedBox(height: SsSpace.standard),
            Container(
              padding: EdgeInsets.symmetric(horizontal: d.padX, vertical: SsSpace.betweenItems),
              decoration: BoxDecoration(color: c.field, borderRadius: BorderRadius.circular(d.radiusField)),
              child: Semantics(
                label: br.boleto,
                value: formatted,
                excludeSemantics: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      br.boleto.toUpperCase(),
                      style: TextStyle(
                        color: c.muted,
                        fontSize: d.font(AppType.caption),
                        fontWeight: FontWeight.w800,
                        letterSpacing: AppType.trackingCaps,
                      ),
                    ),
                    const SizedBox(height: SsSpace.fine),
                    // Um Text por bloco: a linha quebra entre os blocos, nunca no meio de um (cabe em 360 sem rolar).
                    Wrap(
                      spacing: SsSpace.inGroup,
                      runSpacing: SsSpace.fine,
                      children: [for (final b in blocks) Text(b, style: lineStyle)],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: SsSpace.betweenItems),
            Semantics(
              liveRegion: true,
              child: SsButton(
                label: _copied ? br.boletoCardCopied : br.boletoCardCopy,
                icon: _copied ? Icons.check_rounded : Icons.copy_rounded,
                variant: _copied ? SsButtonVariant.success : SsButtonVariant.primary,
                onPressed: _copy,
              ),
            ),
          ],
          if (hint.isNotEmpty) ...[
            const SizedBox(height: SsSpace.betweenItems),
            Text(
              hint,
              style: TextStyle(color: c.muted, fontSize: d.font(AppType.caption)),
            ),
          ],
          if (widget.actions.isNotEmpty) ...[
            const SizedBox(height: SsSpace.standard),
            Wrap(spacing: SsSpace.inGroup, runSpacing: SsSpace.inGroup, children: widget.actions),
          ],
        ],
      ),
    );
  }
}
