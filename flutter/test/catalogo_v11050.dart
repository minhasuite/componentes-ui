// v1.105.0 o ✓ de sucesso no cartão de ação do chat ([comV11050], minha-eva-app#16): SsChatActionCard(successCheck:)
// com o ✓ que nasce do carregando ao confirmar e o ✓ parado no cartão que já abre confirmado
// (SsSuccessCheck(done: true)). O Ss::ChatActionComponent do web ainda não tem o ✓.
import 'dart:async';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV11050(List<Componente> base) => [...base, _check];

void _nada() {}

Widget _pad(Widget w) => Padding(padding: const EdgeInsets.all(16), child: w);

SsChatActionCard _cartao({SsChatActionState state = SsChatActionState.pending, bool busy = false, String? result}) =>
    SsChatActionCard(
      title: r'Criar pedido de compra: Laticínios Serra Azul, 3 itens, R$ 1.837,20',
      icon: Icons.shopping_cart_outlined,
      source: 'Meu Gestor',
      expiresLabel: 'Vale até 19/12, 14:30',
      rows: const [('Fornecedor', 'Laticínios Serra Azul'), ('Itens', '3'), ('Total', r'R$ 1.837,20')],
      state: state,
      busy: busy,
      result: result,
      successCheck: true,
      onReview: _nada,
      onConfirm: _nada,
      onEdit: _nada,
      onCancel: _nada,
    );

/// Ocupado por [espera] e depois confirmado: a passagem do carregando ao ✓.
class _Passagem extends StatefulWidget {
  const _Passagem();

  @override
  State<_Passagem> createState() => _PassagemState();
}

class _PassagemState extends State<_Passagem> {
  bool _feito = false;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer(const Duration(milliseconds: 500), () => setState(() => _feito = true));
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _cartao(
    state: _feito ? SsChatActionState.confirmed : SsChatActionState.pending,
    busy: true,
    result: 'Pedido 1042 criado no Meu Gestor',
  );
}

final _check = Componente(
  'ss-chat-action-success',
  'SsChatActionCard(successCheck:) · SsSuccessCheck(done:)',
  'O ✓ de sucesso no cartão de ação do chat (v1.105.0, app da Minha Eva): o Confirmar que dá certo termina num ✓ '
      'que se desenha a partir do carregando, ao lado da frase; o cartão que já abre confirmado mostra o ✓ parado. '
      'O Ss::ChatActionComponent do web ainda não tem o ✓.',
  comportamentos: const [
    'Desligado por padrão: sem successCheck o cartão é o de antes (SsAssistantView e os produtos não mudam).',
    'Pendente e ocupado → confirmado: o ✓ monta carregando (arco na cor da marca) e no quadro seguinte o arco fecha e o ✓ se desenha (SsSuccessCheck da v1.92.0), 20 px, ao lado da frase em successText.',
    'Vibração de sucesso uma vez, na conclusão; sem som.',
    'A área dos botões encolhe até a linha do resultado com AnimatedSize (SsMotion.medium, standard): o cartão não pula.',
    'Já confirmado ao abrir (lido da API, resolvido no WhatsApp): SsSuccessCheck(done: true), o ✓ pronto, sem animar e sem vibrar; igual ao fim da animação.',
    'Cancelado, Não deu certo, Venceu e Substituído: só a frase, nunca o ✓.',
    'Reduzir movimento: o ✓ pronto no 1º quadro e a troca imediata (ainda vibra).',
    'Leitor de tela: "Carregando" no botão ocupado e depois a frase, uma vez (o ✓ fica fora da semântica).',
  ],
  estados: [
    Estado(
      'confirmando',
      'o arco fechando e o ✓ se desenhando',
      (_) => _pad(const _Passagem()),
      tamanho: const Size(390, 420),
      aguarde: 900,
      quadros: 30,
    ),
    Estado(
      'confirmado',
      'depois do Confirmar: o ✓ e a frase',
      (_) => _pad(const _Passagem()),
      tamanho: const Size(390, 420),
      aguarde: 2000,
      quadros: 40,
    ),
    Estado(
      'aberto-confirmado',
      'já confirmado ao abrir: o ✓ parado · cancelado sem ✓',
      (_) => _pad(
        Column(
          spacing: 10,
          children: [
            _cartao(state: SsChatActionState.confirmed),
            _cartao(state: SsChatActionState.cancelled),
          ],
        ),
      ),
      tamanho: const Size(390, 560),
      aguarde: 700,
    ),
  ],
);
