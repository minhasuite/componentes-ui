// v1.79.0 o rodapé do aviso da central de notificações ([comV1790], minha-eva#9): SsNotificationItem(footer:) com o
// SsFeedbackVote embaixo de cada aviso da Minha Eva.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1790(List<Componente> base) => [...base, _rodape];

Widget _avisos({String? voto}) => Padding(
  padding: const EdgeInsets.all(16),
  child: Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SsNotificationTile(
        onTap: () {},
        item: SsNotificationItem(
          id: '1',
          title: 'Conta de luz vence amanhã',
          body: r'R$ 230,00 · Meu Financeiro',
          createdAt: DateTime(2026, 12, 18, 11),
          tone: SsTone.warning,
          footer: SsFeedbackVote(value: voto, question: '', onVote: (_) async {}),
        ),
      ),
      const SizedBox(height: 8),
      SsNotificationTile(
        onTap: () {},
        item: SsNotificationItem(
          id: '2',
          title: 'Treino de hoje liberado',
          body: 'Peito e tríceps · Meu Personal',
          createdAt: DateTime(2026, 12, 18, 9),
          read: true,
        ),
      ),
    ],
  ),
);

final _rodape = Componente(
  'ss-notification-footer',
  'SsNotificationItem(footer:)',
  'Rodapé de um aviso da central de notificações (v1.79.0, par do footer: do Ss::NotificationCenterComponent): o que '
      'vai embaixo do aviso, alinhado ao texto, fora do toque da linha (ex. o voto Útil / Não útil da Minha Eva).',
  comportamentos: const [
    'footer: um widget qualquer embaixo do aviso, alinhado ao texto, depois dos botões de resposta.',
    'Fora do toque e da semântica da linha: tocar no rodapé não abre o aviso; os botões dele têm nome próprio.',
    'Sem footer, o aviso fica igual ao de antes.',
  ],
  estados: [
    Estado('sem-voto', 'aviso com o voto sem escolha', (_) => _avisos(), tamanho: const Size(390, 300)),
    Estado(
      'marcado',
      'voto marcado em Útil',
      (_) => _avisos(voto: SsFeedbackVote.useful),
      tamanho: const Size(390, 300),
    ),
  ],
);
