import 'package:material_ui/material_ui.dart';

import 'ss_auth_folhinha.dart';
import 'ss_strings.dart';
import 'v11030/titulo.dart';
import 'v170/auth_cartaz.dart';
import 'v11140/focus.dart';

// Tela de entrada padrão da suíte (o modelo é o login do meu-financeiro).
// Arquivo idêntico em todos os apps: só usa o ColorScheme, então não depende
// dos tokens de cada um. Ao mudar aqui, copie para os outros apps.

/// Halos da marca atrás do formulário, ícone do app, nome, frase e o formulário.
///
/// v1.11.0: [providers] é o lugar dos botões de entrar com outra conta, numa linha embaixo do formulário:
/// `providers: [SsGoogleButton(onTap: g), SsAppleButton.icon(onPressed: a)]` (os quadrados lado a lado)
/// ou um [SsAppleButton] inteiro sozinho. Vale também no [SsAuthLayout.cartaz] e no [SsAuthLayout.folhinha].
class SsAuthLayout extends StatelessWidget {
  const SsAuthLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.halo,
    required this.children,
    this.providers = const [],
    this.scrambleTitle = true,
  });

  /// v1.103.0: o [title] se decifra uma vez ao abrir ([SsScrambleText] na fonte do título; "Reduzir movimento"
  /// mostra pronto). Falso: o `Text` de antes. Vale também no [SsAuthLayout.folhinha] e no [SsAuthLayout.cartaz].
  final bool scrambleTitle;

  /// v1.11.0: os botões de entrar com o Google e com a Apple (ver acima).
  final List<Widget> providers;

  /// v0.22: a tela de entrada "Folhinha" (par do `Ss::AuthLayoutComponent`): folhinha de parede com a data
  /// de hoje, o formulário do app no bloco e a faixa do [product] na cor da marca. Três variações
  /// ([SsAuthVariant.sheet], [SsAuthVariant.wall], [SsAuthVariant.pad]). O construtor padrão (halos e ícone)
  /// continua igual: o app só muda quando escolher a folhinha.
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
    bool scrambleTitle = true,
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
  /// em cima. Uma passada de cor ao abrir; "reduzir movimento" desliga.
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
    bool scrambleTitle = true,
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

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Stack(
      children: [
        Positioned(top: -160, left: -120, child: _Halo(color: halo.$1)),
        Positioned(bottom: -180, right: -140, child: _Halo(color: halo.$2)),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      height: 72,
                      width: 72,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: halo.$1.withValues(alpha: .4),
                            offset: const Offset(0, 18),
                            blurRadius: 40,
                            spreadRadius: -14,
                          ),
                        ],
                      ),
                      child: Image.asset('assets/branding/icon.png', semanticLabel: title),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ssTituloQueDecifra(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: s.onSurface,
                      letterSpacing: -0.56,
                    ),
                    scramble: scrambleTitle,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: s.onSurfaceVariant, fontSize: 15),
                  ),
                  const SizedBox(height: 32),
                  ...children,
                  if (providers.isNotEmpty) SsAuthProviders(providers),
                ],
              ),
            ),
          ),
        ),
      ],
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
    padding: const EdgeInsets.only(top: 12),
    child: providers.length == 1
        ? providers.single
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 12,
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
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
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
              padding: const EdgeInsets.all(13),
              // O asset vem espelhado e de cabeça para baixo: girar 180° corrige.
              child: Transform.flip(flipX: true, flipY: true, child: Image.asset('assets/branding/google_g.png')),
            ),
          ),
        ),
      ),
    );
  }
}
