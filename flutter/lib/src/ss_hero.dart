import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'density.dart';
import 'motion.dart';
import 'space.dart';
import 'v1140/mesh_background.dart';
import 'v11320/ambient_light.dart' show SsHalo;

/// Herói com o gradiente da marca: rótulo, o número grande (DM Mono), uma
/// legenda e selos. Texto sempre `onDark` (o gradiente é escuro nos dois temas).
///
/// v0.19.2: [SsHeroCard.custom] é o mesmo gradiente com conteúdo livre
/// (chamada principal "Para onde vamos?", abertura do login, faixa da rota,
/// o bloco "Foto do cupom"): texto e ícones já saem claros, [background]
/// fica atrás do conteúdo (desenho decorativo com `Positioned`) e [onTap]
/// o deixa tocável. No web é o `.ss-hero` com qualquer conteúdo dentro.
///
/// v1.14.0: [mesh] troca o gradiente parado pelo [SsMeshBackground] (manchas da marca andando devagar; paradas
/// com "reduzir movimento"). Use num herói por tela: é a animação contínua dela.
class SsHeroCard extends StatelessWidget {
  const SsHeroCard({
    super.key,
    required this.label,
    required this.value,
    this.caption,
    this.chips = const [],
    this.mesh = false,
    this.halo = false,
  }) : child = null,
       background = null,
       padding = null,
       radius = null,
       shadow = false,
       onTap = null,
       semanticLabel = null;

  /// Conteúdo livre no gradiente da marca (diagonal, da cor clara à funda).
  /// [radius] padrão `AppRadius.card` (o login usa `AppRadius.sheet`);
  /// [padding] padrão o do card da densidade + 2; [shadow] é a sombra da
  /// marca (`primaryShadow`); [semanticLabel] troca o que o leitor de tela lê
  /// (útil quando o card inteiro é um botão).
  const SsHeroCard.custom({
    super.key,
    required Widget this.child,
    this.background,
    this.padding,
    this.radius,
    this.shadow = true,
    this.onTap,
    this.semanticLabel,
    this.mesh = false,
  }) : halo = false,
       label = '',
       value = '',
       caption = null,
       chips = const [];

  final String label;
  final String value;
  final String? caption;
  final List<Widget> chips;

  /// v0.19.2: conteúdo do [SsHeroCard.custom].
  final Widget? child;

  /// v0.19.2: camada atrás do [child], no tamanho do card e recortada pelo
  /// raio (ex.: `Positioned(right: -10, top: 8, child: arco)`).
  final Widget? background;
  final EdgeInsetsGeometry? padding;
  final double? radius;
  final bool shadow;
  final VoidCallback? onTap;
  final String? semanticLabel;

  /// v1.14.0: fundo de manchas da marca em movimento ([SsMeshBackground]).
  final bool mesh;

  /// v1.132.0 (ui-design 6b): o halo discreto na cor do produto atrás do número grande ([SsHalo]), só no tema
  /// escuro; no claro nada muda. Use no número de destaque da tela, não em card de lista.
  final bool halo;

  @override
  Widget build(BuildContext context) => child == null ? _numero(context) : _custom(context);

  Widget _custom(BuildContext context) {
    final c = SsColors.of(context);
    final r = BorderRadius.circular(radius ?? AppRadius.card);
    Widget body = Padding(padding: padding ?? EdgeInsets.all(SsDensity.of(context).cardPad), child: child);
    body = DefaultTextStyle.merge(
      style: const TextStyle(color: AppColors.onDark),
      child: IconTheme.merge(
        data: const IconThemeData(color: AppColors.onDark),
        child: body,
      ),
    );
    Widget card = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: r,
        gradient: mesh
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [c.brandFrom, c.brandTo, c.brandDeep],
              ),
        boxShadow: shadow ? c.primaryShadow : null,
      ),
      child: mesh
          ? SsMeshBackground(child: background == null ? body : Stack(children: [background!, body]))
          : (background == null ? body : Stack(children: [background!, body])),
    );
    if (onTap != null) card = SsPressable(onTap: onTap, child: card);
    if (semanticLabel != null || onTap != null) {
      card = Semantics(
        button: onTap != null,
        label: semanticLabel,
        excludeSemantics: semanticLabel != null,
        child: card,
      );
    }
    return card;
  }

  Widget _numero(BuildContext context) {
    final conteudo = _conteudoNumero(context);
    if (mesh) {
      return SsMeshBackground(
        radius: AppRadius.card,
        child: Padding(padding: EdgeInsets.all(SsDensity.of(context).cardPad), child: conteudo),
      );
    }
    return Container(
      padding: EdgeInsets.all(SsDensity.of(context).cardPad),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [SsColors.of(context).brandFrom, SsColors.of(context).brandTo]),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: conteudo,
    );
  }

  Widget _conteudoNumero(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(color: AppColors.onDark, fontSize: AppType.detail, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: SsSpace.fine),
      if (halo)
        SsHalo(
          child: Text(
            value,
            style: AppTheme.number(context, size: AppType.statNum, color: AppColors.onDark),
          ),
        )
      else
        Text(
          value,
          style: AppTheme.number(context, size: AppType.statNum, color: AppColors.onDark),
        ),
      if (caption != null)
        Text(
          caption!,
          style: TextStyle(color: AppColors.onDark.withValues(alpha: 0.8), fontSize: AppType.detail),
        ),
      if (chips.isNotEmpty) ...[
        const SizedBox(height: SsSpace.betweenItems),
        Wrap(spacing: SsSpace.inGroup, runSpacing: SsSpace.inGroup, children: chips),
      ],
    ],
  );
}

/// Selo translúcido dentro do [SsHeroCard].
class SsHeroChip extends StatelessWidget {
  const SsHeroChip(this.icon, this.text, {super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: SsSpace.betweenItems, vertical: SsSpace.fine),
    decoration: BoxDecoration(
      color: AppColors.onDark.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(AppRadius.pill),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.onDark),
        const SizedBox(width: SsSpace.fine),
        Flexible(
          child: Text(
            text,
            style: const TextStyle(color: AppColors.onDark, fontSize: AppType.caption, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}
