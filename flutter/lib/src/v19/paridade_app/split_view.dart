// v1.9 · paridade_app: lista + detalhe (par do Ss::SplitViewComponent) e a casca
// que troca a barra de baixo pelo trilho lateral em tela larga.
import '../../space.dart';

import 'dart:math' as math;

import 'package:flutter/services.dart' show KeyDownEvent, LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

import '../../app_theme.dart';
import '../../density.dart';
import '../../motion.dart';
import '../../ss_nav_bar.dart';
import '../../ss_strings.dart';
import '../../v09/a_nav.dart' show SsSideRail;
import '../../v10/tela_barra.dart' show SsIconButton;
import '../../v1140/shared_axis.dart' show SsSharedAxis;
import '../../v27/side_menu.dart' show SsNavScaffold, SsSideMenu, SsSideMenuHost;

/// Largura a partir da qual a tela é "larga" (o `expanded` do Material).
const ssWideBreakpoint = 840.0;

/// Lista e detalhe: em tela larga (≥ [breakpoint]) lado a lado, a lista num
/// cartão de [listWidth] e o detalhe ao lado (ou o [empty], "Escolha um item
/// da lista."); no celular empilha: sem [detail] mostra a lista, com
/// [detail] o detalhe vira a tela, com "Voltar" no topo e o voltar do sistema
/// chamando [onBack]. Quem escolhe o item é o app (guarda o selecionado e
/// monta o [detail]; nulo = nada escolhido). A troca do detalhe sobe suave.
/// Par do `Ss::SplitViewComponent` (lá o detalhe é um turbo-frame e a
/// quebra é 1024).
///
/// v1.119.0 (TV e teclado): lado a lado, a seta para a direita vai da lista ao detalhe e a esquerda volta (a
/// navegação por direção do Flutter); o Voltar (e o Esc) com o foco no detalhe devolve o foco à peça da lista que
/// o tinha (o cartão que abriu), sem fechar o detalhe. Com o foco na lista, o Voltar segue o caminho normal.
///
/// ```dart
/// SsSplitView(
///   list: ListView(children: [for (final p in pedidos) SsListRow(…, selected: p == atual, onTap: () => setState(() => atual = p))]),
///   detail: atual == null ? null : PedidoDetalhe(atual!),
///   onBack: () => setState(() => atual = null),
/// )
/// ```
class SsSplitView extends StatelessWidget {
  const SsSplitView({
    super.key,
    required this.list,
    required this.onBack,
    this.detail,
    this.empty,
    this.breakpoint = ssWideBreakpoint,
    this.listWidth = 352,
    this.backLabel,
    this.listLabel,
  });

  final Widget list;
  final Widget? detail;

  /// Sem item escolhido, em tela larga. Padrão: [SsStrings.splitEmpty].
  final Widget? empty;

  /// Voltar do detalhe para a lista no celular (limpe o selecionado).
  final VoidCallback onBack;
  final double breakpoint;
  final double listWidth;

  /// Padrão: [SsStrings.back].
  final String? backLabel;

  /// Nome da lista para o leitor de tela. Padrão: [SsStrings.splitList].
  final String? listLabel;

  // v1.119.0: o último foco da lista (lado a lado), para o Voltar do detalhe devolver.
  // Guardado pelo elemento (estável entre os builds).
  static final Expando<_Memo> _memos = Expando();

  /// Lado a lado nesta largura?
  static bool isWide(double width, [double breakpoint = ssWideBreakpoint]) => width >= breakpoint;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final s = SsStrings.of(context);
    final dur = reduceMotion(context) ? Duration.zero : SsMotion.base;

    Widget cartao(Widget child) => Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(d.radiusCard),
        border: Border.all(color: c.line),
        boxShadow: AppShadows.card,
      ),
      child: child,
    );

    Widget sobe(Widget child, Animation<double> a) => FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, .03), end: Offset.zero).animate(a),
        child: child,
      ),
    );

    final lista = Semantics(container: true, label: listLabel ?? s.splitList, child: list);

    return LayoutBuilder(
      builder: (context, k) {
        if (isWide(k.maxWidth, breakpoint)) {
          final vazio =
              empty ??
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    s.splitEmpty,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: AppType.detail, color: c.muted),
                  ),
                ),
              );
          return Padding(
            padding: EdgeInsets.all(d.gap),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: math.min(listWidth, k.maxWidth * .4),
                  child: _LembraFoco(memo: _memos[context] ??= _Memo(), child: cartao(lista)),
                ),
                SizedBox(width: d.cardPad),
                Expanded(
                  child: _VoltaFoco(
                    memo: _memos[context] ??= _Memo(),
                    child: cartao(
                      Semantics(
                        liveRegion: true,
                        child: AnimatedSwitcher(
                          duration: dur,
                          transitionBuilder: sobe,
                          child: KeyedSubtree(key: ValueKey(detail?.key ?? detail.runtimeType), child: detail ?? vazio),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }
        final det = detail;
        return PopScope(
          canPop: det == null,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && det != null) onBack();
          },
          child: AnimatedSwitcher(
            duration: dur,
            transitionBuilder: sobe,
            child: det == null
                ? KeyedSubtree(key: const ValueKey('lista'), child: lista)
                : Column(
                    key: const ValueKey('detalhe'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(d.padX - SsSpace.betweenItems, SsSpace.fine, 0, 0),
                          child: TextButton.icon(
                            onPressed: onBack,
                            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                            icon: Icon(Icons.chevron_left_rounded, color: c.accentText),
                            label: Text(
                              backLabel ?? s.back,
                              style: TextStyle(color: c.accentText, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ),
                      Expanded(child: Semantics(liveRegion: true, child: det)),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

/// Casca adaptável das abas: no celular é o [SsNavScaffold] com a
/// [SsNavBar] embaixo (e o menu lateral, se houver); a partir de
/// [breakpoint] (840) a barra de baixo vira o [SsSideRail] à esquerda, com
/// as mesmas abas, o mesmo [currentIndex] e o voltar do sistema levando à 1ª
/// aba. Use com [SsSplitView] no corpo para lista + detalhe no tablet.
///
/// `SsAdaptiveScaffold(items: abas, currentIndex: i, onTap: (v) => setState(() => i = v), body: telas[i])`
///
/// v1.43.0 · **trilho igual em todo app**: com [sideMenu], o modo largo também tem o menu lateral (o
/// pacote monta o [SsSideMenuHost]) e o topo do trilho é sempre o mesmo: o botão "Abrir o menu"
/// ([SsStrings.sideMenuOpen], com [menuBadge] e [menuButtonKey]) e, logo abaixo, a ação principal
/// opcional [railAction]. O pé fica vazio (a conta está no fim do menu). Nesse caso [railHeader] e
/// [railFooter] são ignorados: o [sideMenu] vale. Sem [sideMenu], o trilho é o de antes.
///
/// ```dart
/// SsAdaptiveScaffold(items: abas, currentIndex: i, onTap: ir, body: corpo, sideMenu: menu,
///   menuBadge: recusados > 0 ? '$recusados' : null, menuButtonKey: passeioMenu,
///   railAction: SsIconButton(icon: Icons.add_rounded, tooltip: 'Novo pedido', color: AppColors.onDark, onPressed: novo))
/// ```
class SsAdaptiveScaffold extends StatelessWidget {
  const SsAdaptiveScaffold({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    required this.body,
    this.sideMenu,
    this.floatingActionButton,
    @Deprecated('v1.43.0: passe sideMenu (o botão do menu vem do pacote) e railAction') this.railHeader,
    @Deprecated('v1.43.0: passe sideMenu (a conta fica no fim do menu)') this.railFooter,
    this.menuBadge,
    this.menuButtonKey,
    this.railAction,
    this.breakpoint = ssWideBreakpoint,
    this.backToFirstTab = true,
    this.tabTransition = SsSharedAxis.fadeThrough,
  });

  /// v1.14.1: a troca de aba no celular, repassada ao [SsNavScaffold] (`null` volta ao corte seco, como
  /// `SsNavScaffold(tabTransition: null)`). No trilho a troca continua seca.
  final SsSharedAxis? tabTransition;

  final List<SsNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final Widget body;

  /// O menu lateral, nas duas larguras: no celular abre pela alça e pelo arraste da borda; no modo largo
  /// (v1.43.0) também pelo botão "Abrir o menu" no topo do trilho. Ctrl+K abre a busca dele nos dois.
  final SsSideMenu? sideMenu;
  final Widget? floatingActionButton;

  /// Topo e rodapé do trilho montados à mão (logo, menu, conta). Obsoletos desde a v1.43.0: com
  /// [sideMenu] eles são ignorados; sem ele continuam valendo, como antes.
  @Deprecated('v1.43.0: passe sideMenu (o botão do menu vem do pacote) e railAction')
  final Widget? railHeader;
  @Deprecated('v1.43.0: passe sideMenu (a conta fica no fim do menu)')
  final Widget? railFooter;

  /// v1.43.0: selo do botão do menu no trilho (ex. `'3'` recusados; `''` só o ponto). Só com [sideMenu].
  final String? menuBadge;

  /// v1.43.0: chave posta no botão do menu do trilho, o alvo do passo "o menu fica aqui" do [SsTour] no
  /// modo largo (no celular o alvo é a alça: `SsNavScaffold(handleKey:)`). Só com [sideMenu].
  final GlobalKey? menuButtonKey;

  /// v1.43.0: a ação principal do app, logo abaixo do botão do menu no trilho (ex. um [SsIconButton]
  /// "Novo pedido" com `color: AppColors.onDark`). Nula: só o botão do menu. Só com [sideMenu].
  final Widget? railAction;
  final double breakpoint;
  final bool backToFirstTab;

  @override
  Widget build(BuildContext context) {
    final largo = MediaQuery.sizeOf(context).width >= breakpoint;
    if (!largo) {
      return SsNavScaffold(
        body: body,
        navBar: SsNavBar(items: items, currentIndex: currentIndex, onTap: onTap),
        sideMenu: sideMenu,
        backToFirstTab: backToFirstTab,
        floatingActionButton: floatingActionButton,
        tabTransition: tabTransition,
      );
    }
    final primeira = !backToFirstTab || currentIndex == 0;
    final menu = sideMenu;
    // v1.43.0: com o menu, o topo do trilho é o botão dele e a ação principal logo abaixo; o pé fica vazio.
    // ignore: deprecated_member_use_from_same_package
    final Widget? header = menu == null
        ? railHeader
        : _RailMenu(badge: menuBadge, buttonKey: menuButtonKey, action: railAction);
    // ignore: deprecated_member_use_from_same_package
    final Widget? footer = menu == null ? railFooter : null;
    final Widget casca = PopScope(
      canPop: primeira,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !primeira) onTap(0);
      },
      child: Scaffold(
        floatingActionButton: floatingActionButton,
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // v1.9.3: o trilho pinta até o topo (sem a faixa clara do SafeArea sob a barra de status).
            SsSideRail(
              items: items,
              currentIndex: currentIndex,
              onTap: onTap,
              header: header,
              footer: footer,
              edgeToEdge: true,
            ),
            // v1.125.0: o trilho já cobre a esquerda (a faixa dele vai sob o recorte/os botões), então o corpo não
            // recua de novo; a direita (3 botões no modo paisagem) recua aqui, uma vez, e sai do MediaQuery para
            // um SafeArea de dentro não dobrar a folga.
            Expanded(
              child: Builder(
                builder: (context) => Padding(
                  padding: EdgeInsets.only(right: MediaQuery.paddingOf(context).right),
                  child: MediaQuery.removePadding(context: context, removeLeft: true, removeRight: true, child: body),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return menu == null ? casca : SsSideMenuHost(menu: menu, child: casca);
  }
}

/// v1.43.0: o topo do trilho com o menu: o botão "Abrir o menu" (48 de toque, selo opcional) e a ação
/// principal logo abaixo. O botão abre o [SsSideMenuHost] que o [SsAdaptiveScaffold] monta em volta.
class _RailMenu extends StatelessWidget {
  const _RailMenu({this.badge, this.buttonKey, this.action});

  final String? badge;
  final GlobalKey? buttonKey;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final botao = SsIconButton(
      key: buttonKey,
      icon: Icons.menu_rounded,
      tooltip: SsStrings.of(context).sideMenuOpen,
      color: AppColors.onDark,
      badge: badge,
      onPressed: () => SsSideMenuHost.maybeOf(context)?.open(),
    );
    final acao = action;
    if (acao == null) return botao;
    return Column(mainAxisSize: MainAxisSize.min, children: [botao, const SizedBox(height: 8), acao]);
  }
}

/// v1.119.0: a peça da lista que teve o foco por último.
class _Memo {
  FocusNode? node;
}

class _LembraFoco extends StatefulWidget {
  const _LembraFoco({required this.memo, required this.child});

  final _Memo memo;
  final Widget child;

  @override
  State<_LembraFoco> createState() => _LembraFocoState();
}

class _LembraFocoState extends State<_LembraFoco> {
  final _area = FocusNode(debugLabel: 'SsSplitView lista', canRequestFocus: false, skipTraversal: true);

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_viu);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_viu);
    _area.dispose();
    super.dispose();
  }

  void _viu() {
    final f = FocusManager.instance.primaryFocus;
    if (f != null && f != _area && _area.hasFocus) widget.memo.node = f;
  }

  @override
  Widget build(BuildContext context) => Focus(focusNode: _area, includeSemantics: false, child: widget.child);
}

class _VoltaFoco extends StatelessWidget {
  const _VoltaFoco({required this.memo, required this.child});

  final _Memo memo;
  final Widget child;

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    includeSemantics: false,
    onKeyEvent: (_, e) {
      if (e.logicalKey != LogicalKeyboardKey.goBack && e.logicalKey != LogicalKeyboardKey.escape) {
        return KeyEventResult.ignored;
      }
      final n = memo.node;
      if (n == null || n.context == null || !n.canRequestFocus) return KeyEventResult.ignored;
      if (e is KeyDownEvent) n.requestFocus();
      return KeyEventResult.handled;
    },
    child: child,
  );
}
