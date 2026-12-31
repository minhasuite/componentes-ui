import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'space.dart';
import 'v1110/cupertino.dart';
import 'v1110/platform.dart';
import 'density.dart';
import 'motion.dart';
import 'motion_view.dart';
import 'ss_strings.dart';
import 'v1990/nasce_do_botao.dart';

/// Uma ação do [SsOverflowMenu]. [destructive] pinta de vermelho (excluir);
/// [checked] põe um ✓ no fim (ordem, filtro ativo); [subtitle] é uma linha menor.
/// v0.19.1: [leading] troca o ícone por um widget (logo da loja, avatar,
/// bandeira) do tamanho do ícone.
class SsMenuAction {
  const SsMenuAction(
    this.icon,
    this.label,
    this.onTap, {
    this.destructive = false,
    this.checked = false,
    this.subtitle,
    this.leading,
  });

  /// O ícone da linha; com [leading], fica só para o atalho de uma ação só
  /// (o botão de ícone) e o leitor não o usa.
  final IconData icon;

  /// v0.19.1: no lugar do ícone (logo da loja, avatar), numa caixa da
  /// largura do ícone da densidade.
  final Widget? leading;
  final String label;
  final VoidCallback onTap;
  final bool destructive;
  final bool checked;
  final String? subtitle;
}

/// Ações secundárias num ⋮ que abre um menu ancorado embaixo dele (raio,
/// ícone + texto, destrutivo em vermelho). Com uma ação só, vira o ícone
/// dela com tooltip; sem ações, não mostra nada. O menu abre da âncora e as
/// linhas descem em cascata com mola.
///
/// v0.19.1: [child] troca o ⋮ por outra âncora (ex. "↗ No app" em texto);
/// aí o menu abre mesmo com uma ação só.
///
/// v1.11.0: no iOS (com [adaptive]), tocar no ⋯ abre a folha de ação do iOS (`CupertinoActionSheet`): as
/// ações, a destrutiva em vermelho, o ✓ das marcadas e o Cancelar separado. O ícone vira o ⋯ do iOS.
///
/// v1.99.0: o menu nasce do botão (o centro do ⋮/+ ou do [child]) crescendo com a mola e o fade juntos e, ao fechar
/// (escolha, toque fora, voltar ou Esc), encolhe de volta para ele. Embaixo do botão, alinhado pelo começo ou, na
/// metade direita da tela, pelo fim; sem espaço embaixo, abre para cima. Reduzir movimento: aparece e some direto.
class SsOverflowMenu extends StatelessWidget {
  const SsOverflowMenu({
    super.key,
    required this.items,
    this.tooltip,
    this.icon = Icons.more_vert_rounded,
    this.child,
    this.adaptive = true,
  });

  /// v1.11.0: a folha de ação no iOS.
  final bool adaptive;

  final List<SsMenuAction> items;

  /// Padrão: [SsStrings.moreOptions].
  final String? tooltip;

  /// Ícone do botão (ex.: `Icons.sort_rounded` num menu de ordem).
  final IconData icon;

  /// v0.19.1: a âncora do menu no lugar do botão de [icon].
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    if (items.length == 1 && !items.single.checked && child == null) {
      final a = items.single;
      return IconButton(
        tooltip: a.label,
        icon: Icon(a.icon, color: a.destructive ? AppColors.danger : null),
        onPressed: a.onTap,
      );
    }
    if (SsPlatform.cupertino(context, adaptive: adaptive)) {
      Future<void> abrir() async {
        final i = await ssActionSheet<int>(
          context,
          choices: [
            for (final (i, a) in items.indexed)
              (label: a.label, value: i, destructive: a.destructive, checked: a.checked, icon: null),
          ],
        );
        if (i != null) items[i].onTap();
      }

      final tip = tooltip ?? SsStrings.of(context).moreOptions;
      if (child != null) {
        return Semantics(
          button: true,
          label: tip,
          child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: abrir, child: child),
        );
      }
      return IconButton(
        tooltip: tip,
        icon: Icon(icon == Icons.more_vert_rounded ? Icons.more_horiz_rounded : icon),
        onPressed: abrir,
      );
    }
    final tip = tooltip ?? SsStrings.of(context).moreOptions;
    return Builder(
      builder: (ctx) {
        void abrir() => _abrir(ctx);
        if (child == null) return IconButton(tooltip: tip, icon: Icon(icon), onPressed: abrir);
        return Tooltip(
          message: tip,
          child: InkWell(onTap: abrir, child: child),
        );
      },
    );
  }

  Future<void> _abrir(BuildContext anchor) async {
    final box = anchor.findRenderObject()! as RenderBox;
    final nav = Navigator.of(anchor);
    final overlay = nav.overlay!.context.findRenderObject()! as RenderBox;
    final alvo = MatrixUtils.transformRect(box.getTransformTo(overlay), Offset.zero & box.size);
    SsHaptics.tick();
    final i = await nav.push<int>(
      _MenuRoute(
        anchor: alvo,
        end: alvo.center.dx > overlay.size.width / 2,
        items: items,
        reduce: reduceMotion(anchor),
        barrierLabel: SsStrings.of(anchor).close,
        label: tooltip ?? SsStrings.of(anchor).moreOptions,
      ),
    );
    if (i != null) items[i].onTap();
  }
}

/// v1.99.0: a rota do menu do [SsOverflowMenu] (no lugar do `PopupMenuButton`, que não deixa escolher a origem da
/// animação). Fecha no toque fora, no voltar do Android e no Esc; as linhas são botões que o Tab e as setas percorrem
/// e o Enter escolhe.
class _MenuRoute extends PopupRoute<int> {
  _MenuRoute({
    required this.anchor,
    required this.end,
    required this.items,
    required this.reduce,
    required this.barrierLabel,
    required this.label,
  });

  final Rect anchor;
  final bool end;
  final List<SsMenuAction> items;
  final bool reduce;
  final String label;

  @override
  final String barrierLabel;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration => reduce ? Duration.zero : SsMotion.medium;

  @override
  Duration get reverseTransitionDuration => reduce ? Duration.zero : SsMotion.short;

  final _lugar = ValueNotifier(const LugarAncora(up: false, arrowX: 0, end: false));

  @override
  void dispose() {
    _lugar.dispose();
    super.dispose();
  }

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final raio = BorderRadius.circular(AppRadius.field);
    // A mesma moldura do SsPopover: fundo, linha no escuro e a sombra pelo canvas.drawShadow.
    final painel = CustomPaint(
      painter: _Fundo(
        fill: c.surface,
        line: c.isDark ? c.line : null,
        radius: AppRadius.field,
        shadow: c.isDark ? Colors.black.withValues(alpha: .5) : c.ink.withValues(alpha: .16),
      ),
      child: ClipRRect(
        borderRadius: raio,
        child: Material(
          type: MaterialType.transparency,
          // Mesma largura do menu do Material: de 112 a 280, em passos de 56.
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 112, maxWidth: 280),
            child: IntrinsicWidth(
              stepWidth: 56,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: SsSpace.inGroup),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, a) in items.indexed)
                      MergeSemantics(
                        child: Semantics(
                          button: true,
                          child: InkWell(
                            onTap: () => Navigator.of(context).pop(i),
                            child: Container(
                              // 48 (o alvo mínimo) até no compacto; 52 no confortável.
                              constraints: BoxConstraints(minHeight: d.target(d.controlHeight)),
                              padding: const EdgeInsets.symmetric(horizontal: SsSpace.betweenItems),
                              alignment: AlignmentDirectional.centerStart,
                              child: SsRouteStagger(index: i, child: SsMenuActionRow(a)),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return CustomSingleChildLayout(
      delegate: AncoraLayout(
        anchor: anchor,
        end: end,
        padding: MediaQuery.paddingOf(context),
        gap: 4,
        margin: 8,
        onPlace: _lugar,
      ),
      child: Semantics(
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        label: label,
        child: ValueListenableBuilder<LugarAncora>(
          valueListenable: _lugar,
          builder: (context, l, child) => NasceDoPonto(animation: animation, origin: l.center, child: child!),
          child: painel,
        ),
      ),
    );
  }
}

/// O fundo do menu: preenchido, com a linha fina no escuro e a sombra.
class _Fundo extends CustomPainter {
  _Fundo({required this.fill, required this.line, required this.radius, required this.shadow});
  final Color fill;
  final Color? line;
  final double radius;
  final Color shadow;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    canvas.drawShadow(p, shadow, 10, false);
    canvas.drawPath(p, Paint()..color = fill);
    if (line case final l?) {
      canvas.drawPath(
        p,
        Paint()
          ..color = l
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(_Fundo old) =>
      old.fill != fill || old.line != line || old.radius != radius || old.shadow != shadow;
}

/// A linha de uma ação (ícone + texto) como aparece no [SsOverflowMenu];
/// pública para montar o mesmo visual em outro menu.
class SsMenuActionRow extends StatelessWidget {
  const SsMenuActionRow(this.action, {super.key});

  final SsMenuAction action;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final cor = action.destructive ? c.dangerText : c.ink;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (action.leading case final w?)
          SizedBox(
            width: d.iconSize,
            height: d.iconSize,
            child: Center(child: w),
          )
        else
          Icon(action.icon, size: d.iconSize, color: action.destructive ? AppColors.danger : c.ink2),
        SizedBox(width: d.gap),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                action.label,
                style: TextStyle(color: cor, fontSize: d.font(AppType.detail), fontWeight: FontWeight.w600),
              ),
              if (action.subtitle != null)
                Text(
                  action.subtitle!,
                  style: TextStyle(color: c.muted, fontSize: d.font(AppType.caption)),
                ),
            ],
          ),
        ),
        if (action.checked) ...[
          SizedBox(width: d.gap),
          Icon(
            Icons.check_rounded,
            size: d.iconSize,
            color: c.accentText,
            semanticLabel: SsStrings.of(context).checked,
          ),
        ],
      ],
    );
  }
}
