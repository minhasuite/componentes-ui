import 'package:flutter/services.dart' show KeyUpEvent, LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'density.dart';
import 'motion.dart';
import 'v11140/focus.dart' show ssFocusVisible;

/// Card do design system: superfície, raio 18 (22 quando ativo; os dois da
/// [SsDensity]), respiro 16 (o `cardPad`), sombra suave
/// (glow roxo quando ativo) e borda accent no estado ativo. Espelha `.ss-card`.
/// Com [onTap], afunda de leve no toque e volta com mola ([SsPressable]).
class SsCard extends StatelessWidget {
  const SsCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.active = false,
    this.done = false,
    this.tint,
    this.soft = false,
    this.stripe,
    this.outline,
    this.dimmed = false,
    this.autofocus = false,
  });

  /// v1.118.0 (TV e teclado): com [onTap], o foco começa neste cartão (o primeiro de uma lista).
  final bool autofocus;

  final Widget child;

  /// Respiro interno. Nulo: `cardPad` da [SsDensity] (16 no padrão).
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final bool active;
  final bool done;

  /// Cor de um tom ([SsTone], categoria): fundo a 8% sobre a superfície.
  final Color? tint;

  /// v0.14.1: painel rebaixado (fundo do campo, sem sombra), para um bloco
  /// dentro de outro card ou de um passo. O web é o `.ss-card.is-soft`.
  final bool soft;

  /// v0.19.2: faixa de cor na borda esquerda, por dentro do raio (5 px):
  /// o tipo ou a urgência do card (aviso, recall, conselho). O [padding]
  /// continua valendo a partir da faixa. O web é o `.ss-card.has-stripe`
  /// com `--ss-card-stripe`. Ex.: `SsCard(stripe: SsTone.danger.colors(context).solid)`.
  final Color? stripe;

  /// v0.19.2: contorno de 2 px na cor (sem trocar o fundo nem a sombra):
  /// "no alvo" em verde, conflito em vermelho. O [active] (contorno da marca
  /// com brilho) ganha dele. O web é o `.ss-card.has-outline` com
  /// `--ss-card-outline`.
  final Color? outline;

  /// v1.42.0: card apagado (inativo, concluído, arquivado), sem [Opacity]: o card
  /// afunda na página (fundo [SsColors.page], borda [SsColors.line], sem sombra),
  /// texto padrão em [SsColors.ink2] e ícone em [SsColors.muted] (≥ 4,5:1 sobre a
  /// página no claro, no escuro e no OLED). Texto com cor própria (tom de estado) fica como está.
  /// Ponha um selo de estado junto ("Inativo", "Concluída"): a cor sozinha não
  /// diz o motivo. O web é o `.ss-card.is-dimmed`.
  final bool dimmed;

  /// Largura da faixa do [stripe].
  static const stripeWidth = 5.0;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final radius = BorderRadius.circular(active ? d.radiusCard + 4 : d.radiusCard);
    final pad = padding ?? EdgeInsets.all(d.cardPad);
    // Material transparente: ListTile/InkWell dentro do card pintam aqui,
    // e não por baixo da decoração (o que esconderia o splash).
    Widget inner = Material(
      type: MaterialType.transparency,
      // O Material põe o DefaultTextStyle dele: o texto do apagado vem por dentro.
      child: Opacity(
        opacity: done ? 0.7 : 1,
        child: dimmed
            ? DefaultTextStyle.merge(
                style: TextStyle(color: c.ink2),
                child: IconTheme.merge(
                  data: IconThemeData(color: c.muted),
                  child: child,
                ),
              )
            : child,
      ),
    );
    if (stripe != null) {
      inner = Stack(
        children: [
          Padding(
            padding: pad.add(const EdgeInsets.only(left: stripeWidth)),
            child: inner,
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: stripeWidth,
            child: ColoredBox(color: stripe!),
          ),
        ],
      );
    }
    final border = active
        ? Border.all(color: c.accentBright, width: 2)
        : (outline != null ? Border.all(color: outline!, width: 2) : (dimmed ? Border.all(color: c.line) : null));
    final content = AnimatedContainer(
      duration: SsMotion.short,
      curve: Curves.easeOut,
      padding: stripe != null ? EdgeInsets.zero : pad,
      // A faixa fica por dentro do raio: recorta o conteúdo (a sombra fica de fora).
      clipBehavior: stripe != null ? Clip.antiAlias : Clip.none,
      decoration: BoxDecoration(
        color: dimmed
            ? c.page
            : (soft ? c.field : (tint == null ? c.surface : Color.alphaBlend(tint!.withValues(alpha: .08), c.surface))),
        borderRadius: radius,
        border: border,
        boxShadow: active ? c.activeShadow : (soft || dimmed ? null : AppShadows.card),
      ),
      child: inner,
    );
    if (onTap == null) return content;
    // Tocável: afunda de leve no toque e volta com mola ao soltar.
    // v1.118.0 (TV e teclado): com o foco no cartão, a seta para o fim da linha (direita) entra no 1º controle de
    // dentro dele (o interruptor de uma linha); a navegação por direção do Flutter não entra num nó que contém o
    // outro. Da peça de dentro, a seta para o começo volta ao cartão.
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onKeyEvent: _entra,
      child: SsPressable(
        scale: .98,
        focusRadius: radius,
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(onTap: onTap, autofocus: autofocus, borderRadius: radius, child: content),
        ),
      ),
    );
  }

  static KeyEventResult _entra(FocusNode _, KeyEvent e) {
    final f = FocusManager.instance.primaryFocus;
    final ctx = f?.context;
    if (e is KeyUpEvent || f == null || ctx == null || !ssFocusVisible()) return KeyEventResult.ignored;
    final rtl = Directionality.maybeOf(ctx) == TextDirection.rtl;
    if (e.logicalKey != (rtl ? LogicalKeyboardKey.arrowLeft : LogicalKeyboardKey.arrowRight)) {
      return KeyEventResult.ignored;
    }
    final dentro = f.traversalDescendants.where((n) => n.canRequestFocus).firstOrNull;
    if (dentro == null) return KeyEventResult.ignored;
    dentro.requestFocus();
    return KeyEventResult.handled;
  }
}
