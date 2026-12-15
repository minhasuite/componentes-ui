// v1.72.0 o rodapé do item da caixa da IA ([comV1720], meu-financeiro#172): SsAiInboxItem(footer:) com o
// SsFeedbackVote embaixo da linha de cada aviso da olhada.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1720(List<Componente> base) => [...base, _rodape];

Widget _caixa({String? voto}) => Padding(
  padding: const EdgeInsets.all(16),
  child: SsAiInbox(
    assistantName: 'Eva',
    now: DateTime(2026, 12, 15, 12),
    onOpen: (_) {},
    items: [
      SsAiInboxItem(
        id: 1,
        kind: SsAiInboxKind.suggestion,
        title: 'Orçamento de Mercado em 85%',
        summary: r'R$ 850,00 de R$ 1.000,00 em dezembro',
        at: DateTime(2026, 12, 15, 11),
        unread: true,
        footer: SsFeedbackVote(value: voto, question: '', onVote: (_) async {}),
      ),
      SsAiInboxItem(
        id: 2,
        kind: SsAiInboxKind.action,
        title: r'Conta de luz · R$ 230,00',
        summary: 'Marcar como pago · vence hoje',
        at: DateTime(2026, 12, 15, 7),
        status: 'Pendente',
        statusVariant: SsBadgeVariant.accent,
      ),
    ],
  ),
);

final _rodape = Componente(
  'ss-ai-inbox-footer',
  'SsAiInboxItem(footer:)',
  'Rodapé de um item da caixa da IA (v1.72.0, par do footer: do Ss::AiInboxComponent): o que vai embaixo da linha, '
      'alinhado ao título, fora do toque da linha (ex. o voto Útil / Não útil).',
  comportamentos: const [
    'footer: um widget qualquer embaixo da linha, alinhado ao título (depois do ícone).',
    'Fora do toque e da semântica da linha: tocar no rodapé não abre o item; os botões dele têm nome próprio.',
    'Sem footer, a linha fica igual à da v1.61.0.',
  ],
  estados: [
    Estado('sem-voto', 'item com o voto sem escolha', (_) => _caixa(), tamanho: const Size(390, 300)),
    Estado(
      'marcado',
      'voto marcado em Útil',
      (_) => _caixa(voto: SsFeedbackVote.useful),
      tamanho: const Size(390, 300),
    ),
  ],
);
