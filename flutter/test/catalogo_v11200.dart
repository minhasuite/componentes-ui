// v1.120.0 o login padrão dos apps ([comV11200], minhasuite/issues#428): o SsAuthLayout (ícone no centro) que cabe
// numa tela só, sem rolar, com o rodapé (footer:) e a peça SsAuthLegalLinks ("Termos de uso | Política de
// privacidade"); em 360×640 com fonte 1,6 o cabeçalho desce de degrau e o formulário fica inteiro.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV11200(List<Componente> base) => [...base, _login, _legal];

void _nada() {}

void _abrir(String _) {}

/// O modo Entrar dos apps: campos, Entrar (primário) com o Google ao lado, Criar conta e Esqueci minha senha.
List<Widget> _entrar() => [
  const SsTextField(label: 'E-mail', icon: Icons.mail_outline, hint: 'voce@exemplo.com'),
  const SizedBox(height: 12),
  const SsTextField(label: 'Senha', icon: Icons.lock_outline, obscureText: true),
  const SizedBox(height: 24),
  Row(
    children: [
      Expanded(
        child: SsButton(label: 'Entrar', onPressed: _nada),
      ),
      const SizedBox(width: 12),
      SsGoogleButton(onTap: _nada),
    ],
  ),
  const SizedBox(height: 8),
  SsButton(label: 'Criar conta', variant: SsButtonVariant.ghost, onPressed: _nada),
  SsButton.text(label: 'Esqueci minha senha', onPressed: _nada),
];

/// O celular: barra de status de 24 e de navegação de 48 (3 botões), com a fonte do sistema em [scale].
Widget _celular(BuildContext context, Widget child, {double scale = 1}) => MediaQuery(
  data: MediaQuery.of(context).copyWith(
    textScaler: TextScaler.linear(scale),
    padding: const EdgeInsets.only(top: 24, bottom: 48),
    viewPadding: const EdgeInsets.only(top: 24, bottom: 48),
  ),
  child: child,
);

Widget _tela(BuildContext context, {double scale = 1}) => _celular(
  context,
  scale: scale,
  Scaffold(
    body: SsAuthLayout(
      title: 'Entrar',
      subtitle: 'no Meu Financeiro',
      halo: (SsColors.of(context).brandFrom, SsColors.of(context).brandTo),
      footer: const [SsAuthLegalLinks(termsUrl: 'https://t', privacyUrl: 'https://p', onOpen: _abrir)],
      children: _entrar(),
    ),
  ),
);

const _pequeno = Size(360, 640);

final _login = Componente(
  'ss-auth-login',
  'SsAuthLayout(footer:) · o login padrão dos apps',
  'O login dos apps (v1.120.0): ícone no centro, título, frase, o formulário e o rodapé numa tela só, sem rolar; o '
      'cabeçalho desce de degrau pela altura que sobra e o formulário nunca encolhe.',
  comportamentos: const [
    'Cabe numa tela só em 360×640 e 412×915 com fonte 1,0 e 1,6 e a barra de navegação de 3 botões ou de gestos: nada rola.',
    'Pela altura que sobra depois do formulário e do rodapé, o ícone vai de 72 a 40, o título de 28 a 22 e os espaços de 32/20 a 8; os campos e os botões ficam do tamanho de sempre.',
    'Área segura: nada sob a barra de status nem sob a de navegação; a margem de 16 encolhe até 0 quando aperta.',
    'Teclado aberto: sobe só o necessário para o campo em foco e o Entrar (o 1º SsButton primário); do e-mail para a senha não salta; fechar volta ao lugar.',
    'Último recurso, fora das referências (cadastro com fonte 1,6 em 360×640): rola até o fim, sem nada inalcançável.',
    'footer: no pé da tela, dentro da área segura; sem footer, nada a mais. O título não se decifra (scrambleTitle: false por padrão).',
  ],
  estados: [
    Estado('entrar', 'Entrar em 412×915', (c) => _tela(c), tamanho: const Size(412, 915)),
    Estado('pequeno', 'Entrar em 360×640', (c) => _tela(c), tamanho: _pequeno),
    Estado('fonte-1-6', 'Entrar em 360×640 com fonte 1,6', (c) => _tela(c, scale: 1.6), tamanho: _pequeno),
  ],
);

final _legal = Componente(
  'ss-auth-legal-links',
  'SsAuthLegalLinks',
  'A linha "Termos de uso | Política de privacidade" do rodapé do login (v1.120.0), com os textos do SsStrings.',
  comportamentos: const [
    'Dois SsTextLink externos (lidos "abre fora do app"); o app abre a URL em onOpen.',
    'Alvo de toque de 48 no mínimo em cada link, também fora do texto.',
    'Com fonte grande em tela estreita, a fonte desce o mínimo (até 1,2) para caber numa linha; se nem assim, a privacidade desce.',
  ],
  estados: [
    Estado(
      'padrao',
      'numa linha',
      (_) => const Center(
        child: SsAuthLegalLinks(termsUrl: 't', privacyUrl: 'p', onOpen: _abrir),
      ),
    ),
    Estado(
      'fonte-1-6',
      'fonte 1,6 em 312 de largura',
      (c) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.6)),
        child: const Center(
          child: SizedBox(
            width: 312,
            child: SsAuthLegalLinks(termsUrl: 't', privacyUrl: 'p', onOpen: _abrir),
          ),
        ),
      ),
      tamanho: const Size(360, 96),
    ),
  ],
);
