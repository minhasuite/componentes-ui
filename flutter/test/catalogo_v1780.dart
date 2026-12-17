// v1.78.0 o cartão de aprovação da Minha Eva ([comV1780], minha-eva#1): SsChatActionCard com Editar, o nome do
// produto, a validade e os estados Venceu e Substituído.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1780(List<Componente> base) => [...base, _aprovacao];

void _nada() {}

Widget _pad(Widget w) => Padding(padding: const EdgeInsets.all(16), child: w);

SsChatActionCard _cartao({SsChatActionState state = SsChatActionState.pending, bool busy = false}) => SsChatActionCard(
  title: r'Criar pedido de compra: Laticínios Serra Azul, 3 itens, R$ 1.837,20',
  description: 'O estoque de queijo minas acaba em 4 dias pelo giro das últimas semanas.',
  icon: Icons.shopping_cart_outlined,
  source: 'Meu Gestor',
  expiresLabel: 'Vale até 19/12, 14:30',
  rows: const [('Fornecedor', 'Laticínios Serra Azul'), ('Itens', '3'), ('Total', r'R$ 1.837,20')],
  state: state,
  busy: busy,
  onReview: _nada,
  onConfirm: _nada,
  onEdit: _nada,
  onCancel: _nada,
);

final _aprovacao = Componente(
  'ss-chat-approval',
  'SsChatActionCard(onEdit:, source:, expiresLabel:)',
  'Cartão de aprovação no chat (v1.78.0, par do Ss::ChatActionComponent(edit_url:, source:, expires_label:)): a '
      'ação que um produto propõe pela assistente, com Confirmar, Editar e Cancelar, a validade e o nome do produto.',
  comportamentos: const [
    'onEdit: Editar entre Cancelar e Confirmar (o ajuste antes de confirmar); os três dividem a largura.',
    'source: o nome do produto junto do rótulo de cima ("AÇÃO PROPOSTA · MEU GESTOR").',
    'expiresLabel: a validade no pendente, com o relógio, já formatada pelo produto.',
    'busy trava os três botões e põe o carregando no Confirmar (não confirma duas vezes).',
    'Estados sem botões: Feito, Cancelado, Não deu certo, Venceu (âmbar) e Substituído (apagado), em região viva.',
    'Rótulos pelo idioma (SsChatApprovalStrings: pt, en, es); editLabel e result ganham.',
  ],
  estados: [
    Estado(
      'pendente',
      'com Editar, produto e validade',
      (_) => _pad(_cartao()),
      tamanho: const Size(390, 400),
      aguarde: 700,
    ),
    Estado(
      'ocupado',
      'confirmando: os botões travam',
      (_) => _pad(_cartao(busy: true)),
      tamanho: const Size(390, 400),
      aguarde: 700,
    ),
    Estado(
      'vencido',
      'venceu · substituído',
      (_) => _pad(
        Column(
          spacing: 10,
          children: [
            _cartao(state: SsChatActionState.expired),
            _cartao(state: SsChatActionState.replaced),
          ],
        ),
      ),
      tamanho: const Size(390, 560),
      aguarde: 700,
    ),
  ],
);
