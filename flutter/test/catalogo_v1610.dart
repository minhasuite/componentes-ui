// v1.61.0 a caixa da IA e o cartão de aprovação ([comV1610], minhasuite/issues#265): SsAiInbox (lista do que o
// assistente produziu, com filtro por tipo e os estados), o badge "Caixa" no menu (o SsNavItem(badge:) que já existe)
// e SsApprovalCard (o pedido de autorização, da IA ou humano). Dados de exemplo, sem pessoas reais.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1610(List<Componente> base) => [...base, _caixa, _menu, _cartao];

/// O "agora" fixo do catálogo (13/12/2026 10h, no fuso do aparelho).
final agora = DateTime(2026, 12, 13, 10);

final itensCaixa = [
  SsAiInboxItem(
    id: 1,
    kind: SsAiInboxKind.action,
    title: 'Pedido de compra de laticínios',
    summary: 'Laticínios Serra Azul, 3 itens, R\$ 1.837,20',
    at: agora.subtract(const Duration(minutes: 20)),
    unread: true,
    status: 'Expira em 3 h',
    statusVariant: SsBadgeVariant.warning,
  ),
  SsAiInboxItem(
    id: 2,
    kind: SsAiInboxKind.suggestion,
    title: 'Repor o estoque de café antes do feriado',
    summary: 'As vendas de café sobem 40% na semana do Natal; hoje o estoque dura 6 dias.',
    at: agora.subtract(const Duration(hours: 2)),
    unread: true,
  ),
  SsAiInboxItem(
    id: 3,
    kind: SsAiInboxKind.report,
    title: 'Fechamento da semana',
    summary: 'Vendas, margem e as 5 perdas que mais pesaram.',
    at: agora.subtract(const Duration(days: 1)),
  ),
  SsAiInboxItem(
    id: 4,
    kind: SsAiInboxKind.action,
    title: 'Ajuste de preço do pão francês',
    summary: 'De R\$ 16,90 para R\$ 17,90 o quilo',
    at: agora.subtract(const Duration(days: 3)),
    status: 'Aprovado',
    statusVariant: SsBadgeVariant.success,
  ),
];

Widget _caixaCom({SsAiInboxFilter? filtro, List<SsAiInboxItem>? itens, bool loading = false, String? error}) => Padding(
  padding: const EdgeInsets.all(16),
  child: SsAiInbox(
    items: itens ?? itensCaixa,
    filter: filtro,
    onFilterChanged: (_) {},
    loading: loading,
    error: error,
    onRetry: () {},
    onOpen: (_) {},
    assistantName: 'Assistente',
    now: agora,
  ),
);

final _caixa = Componente(
  'ss-ai-inbox',
  'SsAiInbox',
  'Caixa da IA (v1.61.0): o que o assistente produziu (sugestão, ação preparada, relatório), com o filtro por tipo '
      'e a contagem, o novo marcado, o selo de situação e os estados vazio, carregando e erro.',
  comportamentos: const [
    'Recebe a lista inteira e filtra sozinha: Todos, Sugestões, Ações, Relatórios, cada um com a contagem.',
    'Filtro interno ou controlado (filter + onFilterChanged).',
    'Cada item: ícone e nome do tipo em texto, título, resumo numa linha (…), data relativa no fuso do aparelho (DM Mono).',
    'Novo: ponto na cor da marca e "Novo" em texto; o leitor de tela começa por "Novo".',
    'Selo opcional de situação (SsBadge): "Expira em 3 h", "Aprovado".',
    'Vazio geral com o nome do assistente; vazio do filtro ("Nenhuma ação preparada") com "Ver todos".',
    'Carregando: SsSkeleton da lista. Erro: SsErrorView com "Tentar de novo" (onRetry).',
    'Tocar no item chama onOpen; não rola sozinha (vai na lista da tela).',
  ],
  estados: [
    Estado('com-itens', 'todos, com novos e lidos', (_) => _caixaCom(), tamanho: const Size(390, 470)),
    Estado('acoes', 'filtro Ações', (_) => _caixaCom(filtro: SsAiInboxFilter.action), tamanho: const Size(390, 290)),
    Estado(
      'sugestoes',
      'filtro Sugestões',
      (_) => _caixaCom(filtro: SsAiInboxFilter.suggestion),
      tamanho: const Size(390, 200),
    ),
    Estado(
      'relatorios',
      'filtro Relatórios',
      (_) => _caixaCom(filtro: SsAiInboxFilter.report),
      tamanho: const Size(390, 200),
    ),
    Estado(
      'vazio-filtro',
      'vazio do filtro',
      (_) => _caixaCom(filtro: SsAiInboxFilter.report, itens: itensCaixa.take(2).toList()),
      tamanho: const Size(390, 420),
    ),
    Estado('vazio', 'vazio geral', (_) => _caixaCom(itens: const []), tamanho: const Size(390, 420)),
    Estado('carregando', 'carregando', (_) => _caixaCom(loading: true), tamanho: const Size(390, 320), aguarde: 300),
    Estado('erro', 'erro com Tentar de novo', (_) => _caixaCom(error: ''), tamanho: const Size(390, 260)),
  ],
);

Widget _barra(int novos) => Align(
  alignment: Alignment.bottomCenter,
  child: SsNavBar(
    currentIndex: 0,
    onTap: (_) {},
    items: [
      const SsNavItem(Icons.home_outlined, 'Hoje', activeIcon: Icons.home_rounded),
      SsNavItem(Icons.inbox_outlined, 'Caixa', activeIcon: Icons.inbox_rounded, badge: novos),
      const SsNavItem(Icons.receipt_long_outlined, 'Pedidos', activeIcon: Icons.receipt_long_rounded),
    ],
  ),
);

final _menu = Componente(
  'ss-ai-inbox-badge',
  'SsNavItem(badge:) da Caixa',
  'O badge do menu com os itens novos da caixa da IA (v1.61.0): é o SsNavItem(badge:) que a barra já tem, com a '
      'contagem de não lidos; 0 não aparece.',
  comportamentos: const [
    'badge: a contagem de itens novos (SsAiInboxItem.unread) da caixa.',
    '0 ou nulo: o badge some; acima de 99 vira "99+".',
    'O leitor de tela ouve a aba com a contagem.',
  ],
  estados: [
    Estado('com-novos', 'Caixa com 2 novos', (_) => _barra(2), tamanho: const Size(390, 110)),
    Estado('zero', 'Caixa sem novos (some)', (_) => _barra(0), tamanho: const Size(390, 110)),
  ],
);

const _resumo = 'Criar pedido de compra: Laticínios Serra Azul, 3 itens, R\$ 1.837,20';
const _porque =
    'O queijo muçarela acaba em 2 dias pelo ritmo das últimas 4 semanas, e o fornecedor entrega em 3 dias úteis.';
const _detalhes = [('Fornecedor', 'Laticínios Serra Azul'), ('Itens', '3'), ('Total', 'R\$ 1.837,20')];

Widget _pad(SsApprovalCard card) => Padding(padding: const EdgeInsets.all(16), child: card);

final _cartao = Componente(
  'ss-approval-card',
  'SsApprovalCard',
  'Cartão de aprovação (v1.61.0): o que muda em texto de negócio, os detalhes, o porquê, a validade e '
      'Aprovar/Editar/Recusar, para a ação preparada pela IA ou a aprovação humana (alçada, fluxo).',
  comportamentos: const [
    'Aprovar é o principal; Editar só com onEdit; Recusar é secundário e não é vermelho.',
    'Validade no fuso do aparelho: "Vale até 15/12 às 14h"; faltando menos de 24 h, "Expira em 3 h" (now injetável).',
    'Pendente com a validade vencida vira expirado sozinho.',
    '"Ver alterações" (onReview) abre a prévia que já existe (showSsAiActionPreview); o cartão não redesenha o antes/depois.',
    'Enviando: o carregando no Aprovar e Editar/Recusar travados (sem clique duplo).',
    'Expirado: "Expirou em …", sem os botões; "Preparar de novo" só com onPrepareAgain.',
    'Executado/recusado: "Aprovado por <nome> em <data>" / "Recusado por …", sem botões.',
    'O nome do estado em texto no selo do topo (a cor nunca é o único sinal); ai: true põe o ✦ com o nome do assistente.',
    'O cartão não executa nada: devolve a escolha pelos callbacks.',
    'Falhou (v1.62.0): "Não deu para executar" e o failureMessage, sem Aprovar nem Recusar; Editar fica com onEdit.',
    'notice (v1.62.0): o aviso de que o dado mudou, só no pendente, título padrão "O dado mudou" (noticeTitle).',
  ],
  estados: [
    Estado(
      'pendente',
      'pendente da IA, com detalhes e Ver alterações',
      (_) => _pad(
        SsApprovalCard(
          ai: true,
          assistantName: 'Assistente',
          summary: _resumo,
          details: _detalhes,
          reason: _porque,
          expiresAt: agora.add(const Duration(hours: 3)),
          now: agora,
          onApprove: () {},
          onEdit: () {},
          onReject: () {},
          onReview: () {},
        ),
      ),
      tamanho: const Size(390, 680),
    ),
    Estado(
      'pendente-simples',
      'pendente, vale até, sem detalhes',
      (_) => _pad(
        SsApprovalCard(
          ai: true,
          summary: 'Mover 12 cards atrasados de "Conferência" para "Separação"',
          reason: 'A conferência foi feita na doca e os cards ficaram parados.',
          expiresAt: agora.add(const Duration(days: 2, hours: 4)),
          now: agora,
          onApprove: () {},
          onEdit: () {},
          onReject: () {},
        ),
      ),
      tamanho: const Size(390, 480),
    ),
    Estado(
      'humano',
      'aprovação humana, sem selo de IA nem Editar',
      (_) => _pad(
        SsApprovalCard(
          kicker: 'Alçada',
          summary: 'Desconto de 18% no pedido 4.512 (Mercado Boa Vista)',
          details: const [('Vendedor', 'Equipe externa'), ('Desconto', '18%'), ('Limite da alçada', '10%')],
          reason: 'Cliente fecha o pedido do mês se o desconto passar de 15%.',
          expiresAt: agora.add(const Duration(hours: 26)),
          now: agora,
          onApprove: () {},
          onReject: () {},
        ),
      ),
      tamanho: const Size(390, 420),
    ),
    Estado(
      'enviando',
      'enviando (Aprovar carregando, resto travado)',
      (_) => _pad(
        SsApprovalCard(
          ai: true,
          summary: _resumo,
          reason: _porque,
          expiresAt: agora.add(const Duration(hours: 3)),
          now: agora,
          state: SsApprovalState.sending,
          onApprove: () {},
          onEdit: () {},
          onReject: () {},
          onReview: () {},
        ),
      ),
      tamanho: const Size(390, 520),
      aguarde: 300,
    ),
    Estado(
      'expirado',
      'expirado com Preparar de novo',
      (_) => _pad(
        SsApprovalCard(
          ai: true,
          summary: _resumo,
          reason: _porque,
          expiresAt: agora.subtract(const Duration(hours: 2)),
          now: agora,
          onApprove: () {},
          onReject: () {},
          onPrepareAgain: () {},
        ),
      ),
      tamanho: const Size(390, 340),
    ),
    Estado(
      'expirado-sem-acao',
      'expirado sem Preparar de novo',
      (_) => _pad(
        SsApprovalCard(
          ai: true,
          summary: _resumo,
          expiresAt: agora.subtract(const Duration(days: 1)),
          now: agora,
          state: SsApprovalState.expired,
        ),
      ),
      tamanho: const Size(390, 200),
    ),
    Estado(
      'aprovado',
      'executado, com quem aprovou',
      (_) => _pad(
        SsApprovalCard(
          ai: true,
          summary: _resumo,
          details: _detalhes,
          state: SsApprovalState.approved,
          decidedBy: 'Ana Souza',
          decidedAt: agora.subtract(const Duration(minutes: 30)),
          now: agora,
        ),
      ),
      tamanho: const Size(390, 300),
    ),
    Estado(
      'recusado',
      'recusado',
      (_) => _pad(
        SsApprovalCard(
          kicker: 'Alçada',
          summary: 'Desconto de 18% no pedido 4.512 (Mercado Boa Vista)',
          state: SsApprovalState.rejected,
          decidedBy: 'Bruno Lima',
          decidedAt: agora.subtract(const Duration(hours: 1)),
          now: agora,
        ),
      ),
      tamanho: const Size(390, 200),
    ),
    // v1.62.0 (meu-gestor#198): falhou e aviso de mudança.
    Estado(
      'falhou',
      'falhou (v1.62.0): a mensagem, sem Aprovar, Editar abre a origem',
      (_) => _pad(
        SsApprovalCard(
          ai: true,
          summary: _resumo,
          state: SsApprovalState.failed,
          failureMessage: 'Produto não está mais na cópia do Minhas Vendas.',
          now: agora,
          onEdit: () {},
        ),
      ),
      tamanho: const Size(390, 320),
    ),
    Estado(
      'aviso-mudanca',
      'pendente com aviso de mudança (v1.62.0)',
      (_) => _pad(
        SsApprovalCard(
          ai: true,
          summary: _resumo,
          reason: _porque,
          notice: 'Itens: de 3 para 4. Total: de R\$ 1.837,20 para R\$ 2.104,90.',
          noticeTitle: 'Mudou desde que preparei',
          expiresAt: agora.add(const Duration(hours: 30)),
          now: agora,
          onApprove: () {},
          onEdit: () {},
          onReject: () {},
        ),
      ),
      tamanho: const Size(390, 560),
    ),
  ],
);
