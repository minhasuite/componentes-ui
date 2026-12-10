// v1.50.0 ([comV1500], minhasuite/issues#244): "Esqueci a senha" (pedir o link e a senha nova) e escolher/entrar em
// empresa, iguais no Financeiro, no Vendas e no Gestor.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1500(List<Componente> base) => [...base, _esqueci, _senhaNova, _empresa, _codigo];

Future<Map<String, String>?> _ok(String _) async => null;
Future<Map<String, String>?> _okReset(String _, String _) async => null;
Future<Map<String, String>?> _okCompany(SsCompanyOption _) async => null;
Future<Map<String, String>?> _okInvite(SsCompanyInvite _) async => null;

const _tela = Size(390, 640);

final _esqueci = Componente(
  'ss-forgot-password',
  'SsForgotPasswordScreen',
  '"Esqueci a senha" (v1.50.0), aberta por showSsForgotPassword: o e-mail (pré-preenchido pelo app) e "Enviar link"; '
      'depois "Confira seu e-mail" com "Colar o link aqui no app" e "Reenviar". O pacote não conhece a API: pedir o link '
      'e trocar a senha são callbacks do app. No web cada produto tem as páginas próprias de senha.',
  comportamentos: const [
    'E-mail vazio ou sem @ vira erro embaixo do campo, sem chamar o app.',
    'onRequest(email) devolve null (enviou), {email: …} (erro no campo) ou outra chave (aviso acima do botão); exceção '
        'mostra o genericError.',
    'linkValidity (opcional) acrescenta "Ele vale por 30 minutos." / "6 horas"; sem ele a frase não aparece.',
    '"Colar o link aqui no app" abre a Senha nova; quando ela salva, as duas telas fecham, sai "Senha alterada. Entre '
        'com a senha nova." e showSsForgotPassword devolve true.',
    '"Reenviar" chama onRequest de novo; erro no reenvio volta ao formulário com a mensagem.',
  ],
  estados: [
    Estado(
      'vazio',
      'sem validade',
      (_) => SsForgotPasswordScreen(onRequest: _ok, onReset: _okReset),
      tamanho: _tela,
    ),
    Estado(
      'vazio-validade',
      'e-mail do login e link de 30 min',
      (_) => SsForgotPasswordScreen(
        email: 'ana@email.com',
        linkValidity: const Duration(minutes: 30),
        onRequest: _ok,
        onReset: _okReset,
      ),
      tamanho: _tela,
    ),
    Estado(
      'enviando',
      'enviando',
      (_) => SsForgotPasswordScreen(email: 'ana@email.com', initialSending: true, onRequest: _ok, onReset: _okReset),
      tamanho: _tela,
    ),
    Estado(
      'enviado',
      'confira seu e-mail (link de 6 h)',
      (_) => SsForgotPasswordScreen(
        email: 'ana@email.com',
        linkValidity: const Duration(hours: 6),
        initialSent: true,
        onRequest: _ok,
        onReset: _okReset,
      ),
      tamanho: _tela,
    ),
    Estado(
      'erro-campo',
      'erro do servidor no campo',
      (_) => SsForgotPasswordScreen(
        email: 'ana@email',
        initialErrors: const {SsPasswordResetFields.email: 'Esse e-mail não é válido.'},
        onRequest: _ok,
        onReset: _okReset,
      ),
      tamanho: _tela,
    ),
    Estado(
      'erro-generico',
      'erro genérico acima do botão',
      (ctx) => SsForgotPasswordScreen(
        email: 'ana@email.com',
        initialErrors: {'base': SsStrings.of(ctx).genericError},
        onRequest: _ok,
        onReset: _okReset,
      ),
      tamanho: _tela,
    ),
  ],
);

final _senhaNova = Componente(
  'ss-reset-password',
  'SsResetPasswordScreen',
  '"Senha nova" (v1.50.0): o link (ou só o token) do e-mail, a senha nova e a confirmação. Aberta pelo "Colar o link" '
      'do Esqueci a senha ou direto por showSsResetPassword (o app abriu pelo link).',
  comportamentos: const [
    'Valida no aparelho: link preenchido, senha com 8 ou mais (minLength) e confirmação igual.',
    'O token sai do link colado (ssResetToken: ?token=… ou só o token) antes de ir ao onReset(token, password).',
    'Erro do servidor em token, password ou password_confirmation fica no campo; outra chave vira aviso acima do botão.',
    'Digitar no campo apaga o erro do servidor dele; "Salvar senha" mostra o carregando e não envia duas vezes.',
  ],
  estados: [
    Estado('vazio', 'link, senha e confirmação', (_) => SsResetPasswordScreen(onReset: _okReset), tamanho: _tela),
    Estado(
      'link-vencido',
      'link vencido (erro no campo)',
      (_) => SsResetPasswordScreen(
        token: 'https://meugestor.minhasuite.com/redefinir-senha?token=abc123',
        initialErrors: const {SsPasswordResetFields.token: 'Esse link venceu ou já foi usado. Peça outro.'},
        onReset: _okReset,
      ),
      tamanho: _tela,
    ),
  ],
);

final _empresas = [
  SsCompanyOption(
    id: '1',
    name: 'Atacado Bom Preço Ltda',
    tradeName: 'Atacado Bom Preço',
    document: '35437276000116',
    detail: 'CNPJ 35.437.276/0001-16 · Gestor',
    lastUsedAt: DateTime(2026, 12, 9),
  ),
  const SsCompanyOption(id: '2', name: 'Mercadinho da Vila', detail: 'CNPJ 12.345.678/0001-90 · Vendedor'),
];

final _muitas = [
  ..._empresas,
  for (var i = 3; i <= 10; i++)
    SsCompanyOption(id: '$i', name: 'Distribuidora $i', document: '1111111100010$i', detail: 'Vendedor'),
];

const _convite = SsCompanyInvite(
  id: 'c1',
  company: SsCompanyOption(id: '9', name: 'Loja Central'),
  title: 'Loja Central convidou você',
  detail: 'Como vendedor · por Ana',
);

Widget _escolha({
  List<SsCompanyOption> companies = const [],
  List<SsCompanyInvite> invites = const [],
  bool create = true,
  String? notice,
  String? footnote,
  bool loading = false,
}) => SsCompanyChooseScreen(
  companies: companies,
  invites: invites,
  loading: loading,
  notice: notice,
  footnote: footnote,
  onEnter: _okCompany,
  onAccept: _okInvite,
  onDecline: _okInvite,
  onJoin: _ok,
  onCreate: create ? _ok : null,
  onLogout: () {},
);

final _empresa = Componente(
  'ss-company-choose',
  'SsCompanyChooseScreen',
  'Escolher e entrar em empresa (v1.50.0): convites no topo com Aceitar e Recusar na linha, a última usada destacada, '
      'a busca por nome ou CNPJ a partir de 8 empresas e, embaixo, "Entrar com código" e "Criar outra empresa" (só com '
      'onCreate). Modelo próprio (SsCompanyOption, SsCompanyInvite) e ações por callback; no web cada produto tem a '
      'troca de empresa na moldura.',
  comportamentos: const [
    'A empresa com lastUsedAt mais recente vai para o topo, com o card ativo e "Última usada" (com 2 ou mais).',
    'Aceitar chama onAccept e, se deu certo, entra na empresa pelo onEnter; Recusar chama onDecline e avisa "Convite de '
        'X recusado.".',
    'Busca a partir de searchFrom (8) empresas: nome fantasia, razão social ou os dígitos do CNPJ.',
    'Sem empresa: com onCreate, "Criar empresa" é a ação principal; sem onCreate, "Entrar com código".',
    'notice (acesso perdido) vem do app; a peça completa com o que fazer. loading sem dados mostra o esqueleto.',
    'Erro devolvido pelo callback vira aviso; exceção vira o genericError.',
  ],
  estados: [
    Estado('carregando', 'carregando', (_) => _escolha(loading: true), tamanho: _tela),
    Estado('sem-empresa', 'sem empresa (com onCreate)', (_) => _escolha(), tamanho: _tela),
    Estado(
      'convite',
      'com convite',
      (_) => _escolha(companies: _empresas, invites: const [_convite]),
      tamanho: const Size(390, 720),
    ),
    Estado(
      'acesso-perdido',
      'acesso perdido',
      (_) => _escolha(companies: [_empresas.last], notice: 'Você não tem mais acesso a Loja Norte.'),
      tamanho: _tela,
    ),
    Estado('busca', '10 empresas com a busca', (_) => _escolha(companies: _muitas), tamanho: const Size(390, 760)),
    Estado(
      'sem-criar',
      'sem onCreate (app do Vendas), com convite',
      (_) => _escolha(
        invites: const [_convite],
        create: false,
        footnote: 'Para criar uma empresa, use o Minhas Vendas no computador.',
      ),
      tamanho: _tela,
    ),
  ],
);

final _codigo = Componente(
  'ss-company-prompt',
  'SsCompanyPromptDialog',
  'O diálogo de showSsJoinCompanyCode ("Entrar com código", com o código do link de convite já preenchido) e de '
      'showSsCreateCompany (o nome). Envia com o carregando no botão e mostra o erro do servidor embaixo do campo.',
  comportamentos: const [
    'Campo vazio não envia (mensagem embaixo do campo).',
    'onJoin(code)/onCreate(name) devolve null (fecha com true) ou o erro, que fica embaixo do campo com o diálogo aberto.',
    'Com code (link de convite) o título e o texto avisam que a empresa entra na conta conectada.',
  ],
  estados: [
    Estado(
      'codigo',
      'entrar com código',
      (ctx) => SsCompanyPromptDialog(
        title: SsStrings.of(ctx).companyJoinTitle,
        message: SsStrings.of(ctx).companyJoinMessage,
        label: SsStrings.of(ctx).companyJoinCode,
        hint: 'ABCDEFGH23',
        icon: Icons.key_outlined,
        confirmLabel: SsStrings.of(ctx).companyJoinConfirm,
        requiredMessage: SsStrings.of(ctx).companyJoinRequired,
        onSubmit: _ok,
      ),
      tamanho: const Size(390, 480),
    ),
    Estado(
      'codigo-invalido',
      'código do link recusado',
      (ctx) => SsCompanyPromptDialog(
        title: SsStrings.of(ctx).companyJoinLinkTitle,
        message: SsStrings.of(ctx).companyJoinLinkMessage,
        label: SsStrings.of(ctx).companyJoinCode,
        initial: 'ABCDEFGH23',
        icon: Icons.key_outlined,
        confirmLabel: SsStrings.of(ctx).companyJoinConfirm,
        requiredMessage: SsStrings.of(ctx).companyJoinRequired,
        initialError: 'Código inválido ou vencido.',
        onSubmit: _ok,
      ),
      tamanho: const Size(390, 560),
    ),
  ],
);
