// v1.83.0 a pilha de avisos ([comV1830], minhasuite/issues#339): SsToastStack com 3 avisos, fechada e aberta em
// lista, par da .ss-toasts empilhada do Ss::ToastStackComponent.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1830(List<Componente> base) => [...base, _pilha];

Widget _tres({bool aberta = false}) => Align(
  alignment: Alignment.bottomCenter,
  child: Padding(
    padding: const EdgeInsets.all(16),
    child: SsToastStack(
      expanded: aberta,
      children: const [
        SsToast('Upload concluído', key: ValueKey('upload'), icon: Icons.cloud_done_rounded, tone: AppColors.success),
        SsToast('Novo comentário', key: ValueKey('comentario'), icon: Icons.chat_bubble_outline_rounded),
        SsToast(
          'Alterações salvas',
          key: ValueKey('salvas'),
          icon: Icons.check_circle_rounded,
          tone: AppColors.success,
        ),
      ],
    ),
  ),
);

final _pilha = Componente(
  'ss-toast-stack',
  'SsToastStack · showSsToast em pilha',
  'Avisos seguidos empilham (v1.83.0, par da .ss-toasts do Ss::ToastStackComponent): o novo entra por baixo com a '
      'mola e os antigos sobem, encolhem e desbotam.',
  comportamentos: const [
    'Do mais novo ao mais antigo: escala 1 / 0,94 / 0,88, opacidade 1 / 0,7 / 0,4, cada um 12 px acima '
        '(SsToastStackSpec, os mesmos números do CSS).',
    'No máximo 3: o 4º fecha o mais antigo; cada aviso sai no seu tempo e os outros deslizam com a mola.',
    'Aviso sem ação com o mesmo texto e tom renova o tempo e vem para a frente; desfazer sempre empilha.',
    'Tocar num aviso de trás abre a lista e pausa todos; fecha ao tocar fora ou após 3 s sem toque.',
    'showSsUndo volta false só quando o próprio aviso sai (tempo, arrasto ou corte pelo limite).',
    'Leitor de tela: só o mais novo é região viva; os de trás ficam fora enquanto a pilha está fechada.',
    'Menos movimento: a pilha aparece e sai sem animação, com os antigos acima, menores e mais apagados.',
  ],
  estados: [
    Estado('empilhada', '3 avisos empilhados', (_) => _tres(), tamanho: const Size(360, 140), aguarde: 700),
    Estado('aberta', 'aberta em lista', (_) => _tres(aberta: true), tamanho: const Size(360, 220), aguarde: 700),
  ],
);
