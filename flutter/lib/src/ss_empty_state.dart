import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'illustrations.dart';
import 'space.dart';
import 'ss_button.dart';
import 'ss_card.dart';
import 'v19/transicoes/illustrations.dart';

/// Estado vazio padronizado (ilustração animada + título + subtítulo + ação
/// opcional), dentro de um SsCard. Substitui as ~4 variantes espalhadas.
class SsEmptyState extends StatelessWidget {
  const SsEmptyState({
    super.key,
    this.icon = Icons.inbox_outlined,
    this.art,
    this.illustration,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  /// Dentro de folha ou seção que já rola: sem card, sem rolagem própria e
  /// com a ilustração menor.
  final bool compact;

  final IconData icon;

  /// Arte própria do produto no lugar da ilustração com [icon].
  final Widget? art;

  /// v1.9: ilustração pronta (vazio, sem conexão, sem resultado, tudo feito,
  /// erro), par do `illustration:` do web; no lugar da de [icon].
  final SsIllustration? illustration;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final corpo = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        art ??
            (illustration != null
                ? SsIllustrationArt(illustration!, size: compact ? 80 : 120)
                : EmptyIllustration(icon: icon, size: compact ? 72 : 112)),
        const SizedBox(height: SsSpace.standard),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: AppType.title, color: c.ink),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: SsSpace.inGroup),
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: TextStyle(color: c.muted, height: 1.35),
          ),
        ],
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: SsSpace.standard),
          SsButton(label: actionLabel!, expand: false, onPressed: onAction),
        ],
      ],
    );
    if (compact) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: SsSpace.standard),
        child: Center(child: corpo),
      );
    }
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(SsSpace.betweenGroups),
        child: SsCard(child: corpo),
      ),
    );
  }
}
