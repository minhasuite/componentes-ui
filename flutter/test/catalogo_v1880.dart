// v1.88.0 o segurar no diálogo de confirmação ([comV1880], minhasuite/issues#364): showSsConfirm(hold: true) /
// SsConfirmDialog(hold: true), par do data-turbo-confirm-hold do Ss::ConfirmDialogComponent.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1880(List<Componente> base) => [...base, _segurar];

const _dialogo = Size(360, 460);

final _segurar = Componente(
  'ss-confirm-hold',
  'showSsConfirm(hold: true)',
  'Diálogo de confirmação com o segurar no lugar do botão (v1.88.0, par do data-turbo-confirm-hold): um toque não '
      'confirma; só quando o SsHoldToConfirm enche.',
  comportamentos: const [
    'hold: true troca o botão de confirmar pelo SsHoldToConfirm; confirmLabel vira o rótulo do segurar.',
    'Sem confirmLabel, o rótulo é SsStrings.holdConfirmLabel ("Segure para confirmar").',
    'Soltar antes volta ao começo; cheio fecha devolvendo true.',
    'Cancelar, voltar do sistema e tocar fora devolvem false.',
    'O leitor de tela confirma com um toque (como o SsHoldToConfirm); com hold, sempre o diálogo da suíte (sem o alerta do iOS).',
  ],
  estados: [
    Estado(
      'critico',
      'acionar ponto crítico (perigo)',
      (_) => const SsConfirmDialog(
        title: 'Acionar Portão da garagem?',
        message: 'O portão abre agora. Ponto crítico.',
        icon: Icons.warning_amber_rounded,
        confirmLabel: 'Segure para acionar',
        danger: true,
        hold: true,
      ),
      tamanho: _dialogo,
    ),
    Estado(
      'padrao',
      'rótulo padrão',
      (_) => const SsConfirmDialog(title: 'Tem certeza?', hold: true),
      tamanho: _dialogo,
    ),
  ],
);
