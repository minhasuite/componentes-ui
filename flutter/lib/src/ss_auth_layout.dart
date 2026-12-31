import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'space.dart';
import 'ss_auth_folhinha.dart';
import 'ss_strings.dart';
import 'ss_button.dart';
import 'app_theme.dart';
import 'density.dart';
import 'v11030/titulo.dart';
import 'v11200/auth_fit.dart';
import 'v20/pecas.dart';
import 'v170/auth_cartaz.dart';
import 'v11140/focus.dart';

// Tela de entrada padrão da suíte (o modelo é o login do meu-financeiro).
// Só usa o ColorScheme, então não depende dos tokens de cada app.

/// Halos da marca atrás do formulário, ícone do app, nome, frase, o formulário e o rodapé.
///
/// v1.11.0: [providers] é o lugar dos botões de entrar com outra conta, numa linha embaixo do formulário:
/// `providers: [SsGoogleButton(onTap: g), SsAppleButton.icon(onPressed: a)]` (os quadrados lado a lado)
/// ou um [SsAppleButton] inteiro sozinho. Vale também no [SsAuthLayout.cartaz] e no [SsAuthLayout.folhinha].
///
/// v1.120.0 (minhasuite/issues#428): é o login padrão dos apps, e **não rola**. Cabe numa tela só em 360×640 com
/// fonte 1,6: pela altura que sobra depois do formulário e do rodapé, o cabeçalho desce de degrau
/// (ícone 72 → 40, título 28 → 22, espaços 32/20 → 8); o formulário, os campos e os botões nunca
/// encolhem. Nada fica sob a barra de status nem sob a barra de navegação (`viewPadding`). Só quando nem o menor
/// degrau cabe (cadastro longo com fonte grande em aparelho pequeno) a tela rola, para nada ficar inalcançável.
/// Com o teclado aberto, a tela fica como estava e só sobe o necessário para mostrar o campo em foco e o botão
/// principal (o 1º [SsButton] primário do formulário, o Entrar); trocar de campo não salta (o deslocamento só
/// cresce se faltar espaço) e fechar o teclado volta ao lugar. [footer] (ex.: [SsAuthLegalLinks]) fica no pé da
/// tela, dentro da área segura.
class SsAuthLayout extends StatefulWidget {
  const SsAuthLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.halo,
    required this.children,
    this.providers = const [],
    this.footer = const [],
    this.scrambleTitle = false,
  });

  /// v1.103.0: com `true`, o [title] se decifra uma vez ao abrir ([SsScrambleText] na fonte do título; "Reduzir
  /// movimento" mostra pronto). v1.120.0: o padrão passou a `false` (o título pronto no 1º quadro) aqui, no
  /// [SsAuthLayout.folhinha] e no [SsAuthLayout.cartaz]; o parâmetro fica para quem passa `true`.
  final bool scrambleTitle;

  /// v1.11.0: os botões de entrar com o Google e com a Apple (ver acima).
  final List<Widget> providers;

  /// v1.120.0: o rodapé, depois dos [providers], no pé da tela e dentro da área segura (mesmo nome e forma do
  /// [SsAuthLayout.cartaz]). `footer: [SsAuthLegalLinks(termsUrl: t, privacyUrl: p, onOpen: abrir)]`. Vazio: nada.
  final List<Widget> footer;

  /// v0.22: a tela de entrada "Folhinha" (par do `Ss::AuthLayoutComponent`): folhinha de parede com a data
  /// de hoje, o formulário do app no bloco e a faixa do [product] na cor da marca. Três variações
  /// ([SsAuthVariant.sheet], [SsAuthVariant.wall], [SsAuthVariant.pad]). Nos apps, o login é o construtor padrão
  /// (v1.120.0); a folhinha fica para quem já usa.
  ///
  ///     SsAuthLayout.folhinha(product: 'Meu Gestor', tagline: 'A loja em dia, sem planilha.',
  ///       title: 'Entrar', subtitle: 'no Meu Gestor', children: [SsTextField(...), SsButton(...)])
  static Widget folhinha({
    Key? key,
    required String product,
    required String title,
    required List<Widget> children,
    String? subtitle,
    String? tagline,
    SsAuthVariant variant = SsAuthVariant.sheet,
    DateTime? date,
    String? note,
    (String, String) brand = const ('Minha', 'Suite'),
    List<Widget> footer = const [],
    List<Widget> providers = const [],
    bool scrambleTitle = false,
  }) => SsAuthFolhinha(
    key: key,
    scrambleTitle: scrambleTitle,
    product: product,
    title: title,
    subtitle: subtitle,
    tagline: tagline,
    variant: variant,
    date: date,
    note: note,
    brand: brand,
    footer: footer,
    children: [...children, if (providers.isNotEmpty) SsAuthProviders(providers)],
  );

  /// v1.7: a tela de entrada "Cartaz + papel" (par do `Ss::AuthLayoutComponent(variant: :cartaz, layout: :split)`):
  /// metade cartaz na cor funda da marca ([SsColors.brandDeep]) com o [product], o [tagline] grande, a linha de
  /// dados [facts] e a palavra gigante [word] (padrão: a última palavra do produto) cortada pela borda; metade papel
  /// com "Parte da MinhaSuite", o título e o formulário do app. Abaixo de 840 de largura, o cartaz vira uma faixa
  /// em cima. Uma passada de cor ao abrir; "reduzir movimento" desliga. Nos apps, o login é o construtor padrão
  /// (v1.120.0); o cartaz segue no web.
  ///
  ///     SsAuthLayout.cartaz(product: 'Minhas Vendas', tagline: 'A venda não para.', word: 'vendas',
  ///       facts: const ['Web', 'Windows', 'Caixa', 'App'], title: 'Entrar', subtitle: 'no Minhas Vendas',
  ///       children: [SsTextField(...), SsButton(...)])
  static Widget cartaz({
    Key? key,
    required String product,
    required String title,
    required List<Widget> children,
    String? subtitle,
    String? tagline,
    String? word,
    SsCartazLayout layout = SsCartazLayout.split,
    List<String> facts = const [],
    IconData? icon,
    (String, String) brand = const ('Minha', 'Suite'),
    List<Widget> footer = const [],
    List<Widget> providers = const [],
    bool scrambleTitle = false,
  }) => SsAuthCartaz(
    key: key,
    scrambleTitle: scrambleTitle,
    product: product,
    title: title,
    subtitle: subtitle,
    tagline: tagline,
    word: word,
    layout: layout,
    facts: facts,
    icon: icon,
    brand: brand,
    footer: footer,
    children: [...children, if (providers.isNotEmpty) SsAuthProviders(providers)],
  );

  final String title;
  final String subtitle;

  /// Cores dos dois halos (canto de cima e canto de baixo).
  final (Color, Color) halo;
  final List<Widget> children;

  /// Margem dos lados e entre o conteúdo e a área segura em cima e embaixo (esta encolhe até 0 quando aperta).
  static const double sidePadding = 24;
  static const double edgePadding = 16;

  @override
  State<SsAuthLayout> createState() => _SsAuthLayoutState();
}

class _SsAuthLayoutState extends State<SsAuthLayout> {
  final _scroll = ScrollController();
  final _viewport = GlobalKey();
  final _content = GlobalKey();

  /// Altura da área sem o teclado (o Scaffold encolhe o corpo quando ele abre): o login fica como estava.
  double? _restHeight;
  double? _restWidth;
  double _insets = 0;

  /// O pedaço do teclado que cobre o login (Scaffold que não encolhe o corpo).
  double _covered = 0;
  int _tries = 0;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_focusChanged);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_focusChanged);
    _scroll.dispose();
    super.dispose();
  }

  void _focusChanged() {
    if (_insets > 0) _schedule();
  }

  void _schedule() {
    _tries = 0;
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
  }

  /// Sobe o mínimo para o campo em foco e o botão principal ficarem inteiros acima do teclado; nunca desce (sem
  /// salto do e-mail para a senha), salvo se o campo ficou acima da tela.
  void _reveal() {
    if (!mounted || !_scroll.hasClients || _insets == 0) return;
    final focused = FocusManager.instance.primaryFocus?.context?.findRenderObject();
    final viewport = _viewport.currentContext?.findRenderObject();
    final content = _content.currentContext?.findRenderObject();
    if (focused is! RenderBox || viewport is! RenderBox || content is! RenderBox || !focused.attached) return;
    if (!content.paintBounds.isFinite || !_isAncestor(content, focused)) return;
    final field = MatrixUtils.transformRect(focused.getTransformTo(viewport), Offset.zero & focused.size);
    var bottom = field.bottom;
    final button = _primaryButton();
    if (button != null && button.attached) {
      final b = MatrixUtils.transformRect(button.getTransformTo(viewport), Offset.zero & button.size);
      if (b.top >= field.top) bottom = math.max(bottom, b.bottom);
    }
    final pos = _scroll.position;
    final visibleTop = MediaQuery.paddingOf(context).top;
    final visibleBottom = pos.viewportDimension - _covered;
    const gap = 8.0;
    var target = pos.pixels;
    if (bottom + gap > visibleBottom) target += bottom + gap - visibleBottom;
    if (field.top - gap < visibleTop) target -= visibleTop - (field.top - gap);
    target = target.clamp(pos.minScrollExtent, pos.maxScrollExtent);
    if ((target - pos.pixels).abs() < .5) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(target);
      return;
    }
    // O campo também pede para aparecer (showOnScreen) e pode interromper esta animação: confere de novo no fim.
    _scroll.animateTo(target, duration: const Duration(milliseconds: 200), curve: Curves.easeOutCubic).then((_) {
      if (mounted && _tries++ < 3) WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
    });
  }

  static bool _isAncestor(RenderObject ancestor, RenderObject child) {
    RenderObject? r = child;
    while (r != null) {
      if (r == ancestor) return true;
      r = r.parent;
    }
    return false;
  }

  /// O 1º [SsButton] primário do formulário (o Entrar / Criar conta).
  RenderBox? _primaryButton() {
    RenderBox? found;
    void visit(Element e) {
      if (found != null) return;
      final w = e.widget;
      if (w is SsButton && w.variant == SsButtonVariant.primary) {
        final r = e.findRenderObject();
        if (r is RenderBox) found = r;
        return;
      }
      e.visitChildElements(visit);
    }

    _content.currentContext?.visitChildElements(visit);
    return found;
  }

  @override
  Widget build(BuildContext context) {
    final halo = widget.halo;
    final vp = MediaQuery.viewPaddingOf(context);
    // Sem o Scaffold encolher o corpo, é o viewInsets daqui que muda quando o teclado abre: reconstrói junto.
    MediaQuery.viewInsetsOf(context);
    return Stack(
      children: [
        Positioned(top: -160, left: -120, child: _Halo(color: halo.$1)),
        Positioned(bottom: -180, right: -140, child: _Halo(color: halo.$2)),
        Positioned.fill(
          child: LayoutBuilder(
            key: _viewport,
            builder: (context, c) {
              // O teclado vem da View: o Scaffold que encolhe o corpo tira o viewInsets do MediaQuery dele.
              final view = View.of(context);
              final insets = view.viewInsets.bottom / view.devicePixelRatio;
              if (insets != _insets) {
                _insets = insets;
                if (insets > 0) _schedule();
              }
              if (insets == 0 || _restHeight == null || _restWidth != c.maxWidth) {
                _restHeight = insets == 0
                    ? c.maxHeight
                    : math.min(c.maxHeight + insets, MediaQuery.sizeOf(context).height);
                _restWidth = c.maxWidth;
              }
              final rest = math.max(_restHeight!, c.maxHeight);
              // Sem o Scaffold encolher o corpo, o teclado cobre o pé: a rolagem ganha esse pedaço.
              final covered = math.max(0.0, insets - (rest - c.maxHeight));
              _covered = covered;
              final available = math.max(0.0, rest - vp.top - vp.bottom);
              return SingleChildScrollView(
                controller: _scroll,
                padding: EdgeInsets.fromLTRB(
                  vp.left + SsAuthLayout.sidePadding,
                  vp.top,
                  vp.right + SsAuthLayout.sidePadding,
                  vp.bottom + covered,
                ),
                child: SsAuthFit(
                  key: _content,
                  available: available,
                  edge: SsAuthLayout.edgePadding,
                  header: LayoutBuilder(builder: _header),
                  body: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [...widget.children, if (widget.providers.isNotEmpty) SsAuthProviders(widget.providers)],
                  ),
                  footer: widget.footer.isEmpty
                      ? null
                      : Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: widget.footer,
                        ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  TextStyle _titleStyle(ColorScheme s, SsAuthHeaderStep st) => TextStyle(
    fontSize: st.titleSize,
    fontWeight: FontWeight.w800,
    color: s.onSurface,
    letterSpacing: -0.02 * st.titleSize,
    height: st.lineHeight,
  );

  TextStyle _subtitleStyle(ColorScheme s, SsAuthHeaderStep st) => TextStyle(
    color: s.onSurfaceVariant,
    fontSize: AppType.detail, // v1.130.0: a frase sob o título é texto secundário (era 15)
    height: st.lineHeight == null ? null : st.lineHeight! + .1,
  );

  /// O maior degrau que cabe na altura que sobrou para o cabeçalho.
  Widget _header(BuildContext context, BoxConstraints c) {
    final s = Theme.of(context).colorScheme;
    final budget = c is SsAuthBudgetConstraints ? c.budget : double.infinity;
    final w = c.maxWidth;
    var step = SsAuthHeaderStep.steps.last;
    for (final st in SsAuthHeaderStep.steps) {
      final sub = ssAuthTextHeight(context, widget.subtitle, _subtitleStyle(s, st), w, TextAlign.center);
      final title = ssAuthTextHeight(context, widget.title, _titleStyle(s, st), w, TextAlign.center);
      // 2 de folga para o arredondamento da medida.
      if (st.icon + st.gapTitle + title + 4 + sub + st.gapForm + 2 <= budget) {
        step = st;
        break;
      }
    }
    final halo = widget.halo;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            height: step.icon,
            width: step.icon,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(step.icon * 22 / 72),
              boxShadow: [
                BoxShadow(
                  color: halo.$1.withValues(alpha: .4),
                  offset: Offset(0, step.icon / 4),
                  blurRadius: 40,
                  spreadRadius: -14,
                ),
              ],
            ),
            child: Image.asset('assets/branding/icon.png', semanticLabel: widget.title),
          ),
        ),
        SizedBox(height: step.gapTitle),
        ssTituloQueDecifra(
          widget.title,
          textAlign: TextAlign.center,
          style: _titleStyle(s, step),
          scramble: widget.scrambleTitle,
        ),
        const SizedBox(height: SsSpace.fine),
        Text(widget.subtitle, textAlign: TextAlign.center, style: _subtitleStyle(s, step)),
        SizedBox(height: step.gapForm),
      ],
    );
  }
}

/// v1.120.0 (minhasuite/issues#428): a linha "Termos de uso | Política de privacidade" do rodapé do login
/// ([SsAuthLayout.footer]), com os textos do [SsStrings] (pt/en/es). Cada link é um [SsTextLink] externo (lido
/// "abre fora do app") com alvo de toque de 48 no mínimo; o app abre a URL em [onOpen] (o pacote não depende do
/// url_launcher). Sem espaço numa linha, a privacidade desce para a de baixo.
///
///     footer: [SsAuthLegalLinks(termsUrl: Env.termsUrl, privacyUrl: Env.privacyUrl, onOpen: abrir)]
class SsAuthLegalLinks extends StatelessWidget {
  const SsAuthLegalLinks({super.key, required this.termsUrl, required this.privacyUrl, required this.onOpen});

  final String termsUrl;
  final String privacyUrl;
  final ValueChanged<String> onOpen;

  /// Folga de cada lado do link (o alvo cresce para fora do texto).
  static const double _pad = SsSpace.inGroup;

  /// Até onde a fonte do rodapé desce para os dois links caberem numa linha (com fonte grande em tela estreita).
  static const double minScale = 1.2;

  @override
  Widget build(BuildContext context) {
    final s = SsStrings.of(context);
    final c = SsColors.of(context);
    final size = SsDensity.of(context).font(AppType.caption);
    Widget link(String text, String url) {
      void open() => onOpen(url);
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: open,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: _pad),
            child: Center(
              widthFactor: 1,
              child: SsLinkText([SsTextLink(text, external: true, onTap: open)], textAlign: TextAlign.center),
            ),
          ),
        ),
      );
    }

    final row = Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        link(s.termsOfUse, termsUrl),
        ExcludeSemantics(
          child: Text(
            '|',
            style: TextStyle(color: c.muted2, fontSize: size),
          ),
        ),
        link(s.privacyPolicy, privacyUrl),
      ],
    );
    return LayoutBuilder(
      builder: (context, box) {
        final scaler = MediaQuery.textScalerOf(context);
        final factor = scaler.scale(size) / size;
        if (factor <= minScale || !box.hasBoundedWidth) return row;
        final style = TextStyle(fontSize: size, fontWeight: FontWeight.w700);
        double width(double f) =>
            ssAuthTextWidth(context, '${s.termsOfUse}|${s.privacyPolicy}', style, TextScaler.linear(f)) + 4 * _pad + 4;
        if (width(factor) <= box.maxWidth) return row;
        // Numa linha só, a fonte desce o mínimo (até [minScale]); se nem assim, a privacidade desce de linha.
        var f = factor;
        while (f > minScale && width(f) > box.maxWidth) {
          f = math.max(minScale, f - .05);
        }
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(f)),
          child: row,
        );
      },
    );
  }
}

class _Halo extends StatelessWidget {
  const _Halo({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: 420,
      height: 420,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color.withValues(alpha: .28), color.withValues(alpha: 0)]),
      ),
    ),
  );
}

/// v1.11.0: a linha dos botões de entrar com outra conta ([SsGoogleButton], [SsAppleButton]) do
/// `providers:` do [SsAuthLayout]: um botão sozinho ocupa a largura; vários ficam lado a lado, centrados,
/// com 12 entre eles. Pública para a tela de entrada própria do app.
class SsAuthProviders extends StatelessWidget {
  const SsAuthProviders(this.providers, {super.key});

  final List<Widget> providers;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: SsSpace.betweenItems),
    child: providers.length == 1
        ? providers.single
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: SsSpace.betweenItems,
            children: [for (final p in providers) Flexible(child: p)],
          ),
  );
}

/// Caixa de erro do formulário.
///
/// v1.27.1: é região viva (`Semantics(liveRegion: true)`): o leitor de tela lê o erro assim que ele aparece,
/// sem tirar o foco do campo ou do botão (antes, só quem passasse o dedo nela ouvia).
class SsAuthError extends StatelessWidget {
  const SsAuthError(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    return Semantics(liveRegion: true, container: true, child: _caixa(error));
  }

  Widget _caixa(Color error) {
    return Container(
      margin: const EdgeInsets.only(top: SsSpace.betweenItems),
      padding: const EdgeInsets.all(SsSpace.betweenItems),
      decoration: BoxDecoration(
        color: error.withValues(alpha: .08),
        border: Border.all(color: error.withValues(alpha: .3)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        message,
        style: TextStyle(color: error),
        textAlign: TextAlign.center,
      ),
    );
  }
}

/// Botão quadrado "G" do Google, ao lado do botão de entrar.
class SsGoogleButton extends StatelessWidget {
  const SsGoogleButton({super.key, required this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(14);
    return Tooltip(
      message: SsStrings.of(context).signInWithGoogle,
      // v1.114.0: o anel do D-pad e do teclado.
      child: SsFocusRing(
        radius: radius,
        child: Material(
          color: s.surface,
          borderRadius: radius,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Container(
              height: 50,
              width: 50,
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: s.outlineVariant),
              ),
              padding: const EdgeInsets.all(SsSpace.betweenItems),
              // O asset vem espelhado e de cabeça para baixo: girar 180° corrige.
              child: Transform.flip(flipX: true, flipY: true, child: Image.asset('assets/branding/google_g.png')),
            ),
          ),
        ),
      ),
    );
  }
}
