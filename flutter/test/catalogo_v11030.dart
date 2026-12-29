// v1.103.0 o título que se decifra na entrada e no onboarding ([comV11030], minhasuite/issues#354): SsAuthLayout.folhinha
// (sheet, wall, pad), SsAuthLayout.cartaz e SsOnboarding com o SsScrambleText(mono: false) no título, par do
// Ss::AuthLayoutComponent(scramble_title:) e do Ss::ScrambleTextComponent(mono: false, tag: :h2) no .ss-onboarding.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV11030(List<Componente> base) => [...base, _titulo];

void _nada() {}

final _dia = DateTime(2026, 12, 22);

List<Widget> _form() => [
  const SsTextField(label: 'E-mail', hint: 'voce@exemplo.com'),
  const SizedBox(height: 12),
  const SsTextField(label: 'Senha', obscureText: true),
  const SizedBox(height: 16),
  SsButton(label: 'Entrar', onPressed: _nada),
];

Widget _folhinha(SsAuthVariant v, {bool scramble = true, String title = 'Entrar'}) => SsAuthLayout.folhinha(
  product: 'Meu Gestor',
  tagline: 'A loja em dia, sem planilha.',
  title: title,
  subtitle: 'no Meu Gestor',
  variant: v,
  date: _dia,
  scrambleTitle: scramble,
  children: _form(),
);

Widget _cartaz() => SsAuthLayout.cartaz(
  product: 'Minhas Vendas',
  tagline: 'A venda não para.',
  word: 'vendas',
  facts: const ['Web', 'Windows', 'Caixa', 'App'],
  title: 'Entrar',
  subtitle: 'no Minhas Vendas',
  scrambleTitle: true,
  children: _form(),
);

const _paginas = [
  SsOnboardingPage(
    title: 'Venda na rua, mesmo sem sinal',
    text: 'O pedido fica na fila e sobe quando a conexão voltar.',
  ),
  SsOnboardingPage(title: 'Carteira na mão', text: 'Clientes, títulos e preços do dia, no bolso.'),
];

const _celular = Size(390, 844);

final _titulo = Componente(
  'ss-scramble-title',
  'SsAuthLayout(scrambleTitle:) · SsOnboarding(scrambleTitles:)',
  'Título que se decifra na entrada e no onboarding (v1.103.0, par do Ss::AuthLayoutComponent(scramble_title:) e do '
      '.ss-onboarding com o Ss::ScrambleTextComponent(mono: false, tag: :h2)): mesma fonte, tamanho e cor do título; '
      'só a animação é nova.',
  comportamentos: const [
    'Nos três construtores (SsAuthLayout, .folhinha nas variantes sheet/wall/pad, .cartaz) com scrambleTitle: true; desde a v1.120.0 o padrão no Flutter é false (o Text de antes, pronto no 1º quadro).',
    'SsScrambleText(mono: false, textAlign:): herda a fonte do título (Big Shoulders na folhinha e no cartaz, 28/w800 no padrão); a frase medida na mesma fonte reserva o espaço e a camada animada quebra nas linhas da frase final: tamanho igual do 1º quadro ao fim.',
    'Toca uma vez ao abrir; reconstruir com o mesmo título (senha errada) não recomeça. Não mexe no foco nem no envio.',
    'SsOnboarding(scrambleTitles: true): a página inicial ao abrir e cada outra quando fica atual pela primeira vez; voltar mostra pronto. 24/w800 de antes.',
    'Leitor de tela: um cabeçalho só (Semantics(header: true)) com o texto final; os glifos ficam fora.',
    'Reduzir movimento: o título pronto no 1º quadro.',
  ],
  estados: [
    Estado(
      'entrada-decifrando',
      'folhinha sheet: no meio da resolução',
      (_) => _folhinha(SsAuthVariant.sheet),
      tamanho: const Size(420, 860),
      aguarde: 650,
    ),
    Estado(
      'entrada',
      'folhinha sheet: pronto',
      (_) => _folhinha(SsAuthVariant.sheet),
      tamanho: const Size(420, 860),
      aguarde: 1400,
    ),
    Estado(
      'wall-decifrando',
      'folhinha wall: no meio (largo)',
      (_) => _folhinha(SsAuthVariant.wall),
      tamanho: const Size(1100, 760),
      aguarde: 700,
    ),
    Estado(
      'pad-decifrando',
      'folhinha pad: no meio',
      (_) => _folhinha(SsAuthVariant.pad, title: 'Confira seu e-mail'),
      tamanho: const Size(420, 860),
      aguarde: 800,
    ),
    Estado(
      'cartaz-decifrando',
      'cartaz: no meio, no papel (celular)',
      (_) => _cartaz(),
      tamanho: _celular,
      aguarde: 650,
    ),
    Estado(
      'desligado',
      'scrambleTitle: false: o título de antes',
      (_) => _folhinha(SsAuthVariant.sheet, scramble: false),
      tamanho: const Size(420, 860),
      aguarde: 0,
    ),
    Estado(
      'onboarding-decifrando',
      'onboarding: título da 1ª página no meio (duas linhas)',
      (_) => SsOnboarding(pages: _paginas, onDone: _nada),
      tamanho: _celular,
      aguarde: 750,
    ),
    Estado(
      'onboarding',
      'onboarding: pronto',
      (_) => SsOnboarding(pages: _paginas, onDone: _nada),
      tamanho: _celular,
      aguarde: 1400,
    ),
    Estado(
      'reduzido',
      'Reduzir movimento: pronto no 1º quadro',
      (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: _folhinha(SsAuthVariant.sheet),
      ),
      tamanho: const Size(420, 860),
      aguarde: 0,
    ),
  ],
);
