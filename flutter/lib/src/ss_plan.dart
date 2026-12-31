import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'space.dart';
import 'ss_button.dart';
import 'ss_sheet.dart';
import 'ss_strings.dart';

/// Abre a folha "chegou no limite do plano" ([SsPlanLimit]). "Ver planos"
/// fecha a folha e chama [onUpgrade]; "Agora não" só fecha. Com
/// [secondaryLabel] e [onSecondary], o segundo botão vira essa ação (ex.:
/// "Apagar um antigo") e também fecha a folha.
Future<void> showSsPlanLimit(
  BuildContext context, {
  required String title,
  required String message,
  required VoidCallback onUpgrade,
  String? upgradeLabel,
  String? secondaryLabel,
  VoidCallback? onSecondary,
}) => showSsSheet<void>(
  context,
  child: SsPlanLimit(
    title: title,
    message: message,
    onUpgrade: onUpgrade,
    upgradeLabel: upgradeLabel,
    secondaryLabel: secondaryLabel,
    onSecondary: onSecondary,
  ),
);

/// Corpo da folha de limite do plano (o que o [showSsPlanLimit] mostra).
class SsPlanLimit extends StatelessWidget {
  const SsPlanLimit({
    super.key,
    required this.title,
    required this.message,
    required this.onUpgrade,
    this.upgradeLabel,
    this.secondaryLabel,
    this.onSecondary,
  });

  final String title;
  final String message;
  final VoidCallback onUpgrade;

  /// Padrão: [SsStrings.seePlans].
  final String? upgradeLabel;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: SsSpace.inGroup),
        const _Cadeado(size: 64),
        const SizedBox(height: SsSpace.standard),
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(color: c.ink, fontSize: AppType.title, fontWeight: FontWeight.w800, height: 1.25),
          ),
        ),
        const SizedBox(height: SsSpace.inGroup),
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: c.muted, fontSize: AppType.detail, height: 1.45),
        ),
        const SizedBox(height: SsSpace.betweenGroups),
        SsButton(
          label: upgradeLabel ?? SsStrings.of(context).seePlans,
          icon: Icons.workspace_premium_outlined,
          onPressed: () {
            Navigator.maybePop(context);
            onUpgrade();
          },
        ),
        const SizedBox(height: SsSpace.fine),
        TextButton(
          onPressed: () {
            Navigator.maybePop(context);
            onSecondary?.call();
          },
          child: Text(
            onSecondary == null ? SsStrings.of(context).notNow : secondaryLabel ?? SsStrings.of(context).notNow,
          ),
        ),
      ],
    );
  }
}

/// Cadeado num círculo com o gradiente da marca.
class _Cadeado extends StatelessWidget {
  const _Cadeado({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.brandFrom, c.brandDeep],
        ),
        boxShadow: c.primaryShadow,
      ),
      child: Icon(Icons.lock_rounded, color: AppColors.onDark, size: size * .45),
    );
  }
}

/// Card de recurso bloqueado no plano atual, no lugar do recurso: cadeado,
/// nome ([feature]), o que ganha ([text]) e "Ver planos".
class SsPlanLocked extends StatelessWidget {
  const SsPlanLocked({
    super.key,
    required this.feature,
    required this.text,
    required this.onUpgrade,
    this.upgradeLabel,
  });

  final String feature;
  final String text;
  final VoidCallback onUpgrade;

  /// Padrão: [SsStrings.seePlans].
  final String? upgradeLabel;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    return Container(
      padding: const EdgeInsets.all(SsSpace.standard),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: c.accent.withValues(alpha: .35), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _Cadeado(size: 36),
              const SizedBox(width: SsSpace.betweenItems),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      feature,
                      style: TextStyle(color: c.ink, fontSize: AppType.body, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      SsStrings.of(context).paidPlanOnly,
                      style: TextStyle(color: c.accentText, fontSize: AppType.caption, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: SsSpace.betweenItems),
          Text(
            text,
            style: TextStyle(color: c.ink2, fontSize: AppType.detail, height: 1.45),
          ),
          const SizedBox(height: SsSpace.betweenItems),
          SsButton(
            label: upgradeLabel ?? SsStrings.of(context).seePlans,
            small: true,
            expand: false,
            onPressed: onUpgrade,
          ),
        ],
      ),
    );
  }
}

/// Cota de uso: gomos + "2 de 3 este mês". Fica no tom da marca, vira aviso
/// (aquecimento) quando falta 1 e erro quando acabou. Com [limit] acima de 10,
/// barra contínua no lugar dos gomos.
class SsQuota extends StatelessWidget {
  const SsQuota({super.key, required this.used, required this.limit, this.label});

  final int used;
  final int limit;

  /// Período depois do "2 de 3". Padrão: [SsStrings.thisMonth].
  final String? label;

  /// v1.9.3: o [SsStrings.quotaUsed] com os números a partir de 1.000 no milhar de [f] ("36 de 1.500";
  /// "36 of 1,500" com [SsFormats.usd]).
  static String quotaText(SsStrings s, SsFormats f, int used, int limit, String period) {
    var t = s.quotaUsed(used, limit, period);
    for (final n in {used, limit}) {
      if (n.abs() < 1000) continue;
      t = t.replaceAll(RegExp('(?<![0-9])$n(?![0-9])'), f.integer(n));
    }
    return t;
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final resta = limit - used;
    final (cor, texto, icone) = resta <= 0
        ? (AppColors.danger, c.dangerText, Icons.block_rounded)
        : resta == 1
        ? (AppColors.aquecFg, c.aquecText, Icons.warning_amber_rounded)
        : (c.accent, c.muted, null);
    final s = SsStrings.of(context);
    // v1.9.3: números de 4 dígitos ou mais com o milhar do SsFormats ("36 de 1.500").
    final frase = quotaText(s, SsFormats.of(context), used.clamp(0, limit), limit, label ?? s.thisMonth);
    return Semantics(
      label: resta <= 0 ? s.limitReached(frase) : frase,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 84,
              height: 6,
              child: limit > 10
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: LinearProgressIndicator(
                        value: limit == 0 ? 1 : (used / limit).clamp(0.0, 1.0),
                        backgroundColor: c.field,
                        color: cor,
                      ),
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < limit; i++) ...[
                          if (i > 0) const SizedBox(width: SsSpace.fine),
                          Expanded(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: i < used ? cor : c.field,
                                borderRadius: BorderRadius.circular(AppRadius.pill),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
            const SizedBox(width: SsSpace.inGroup),
            if (icone != null) ...[Icon(icone, size: 14, color: cor), const SizedBox(width: SsSpace.fine)],
            // v1.9.1: rótulo longo ou texto grande quebra em até 2 linhas e termina em "…" (estourava).
            Flexible(
              child: Text(
                frase,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: texto, fontSize: AppType.caption, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
