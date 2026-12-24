// v1.114.0 o anel de foco do D-pad da TV e do teclado ([comV11140], minha-automacao-app#28): SsFocusRing, aplicado às
// peças que recebem foco (SsButton, SsIconButton, SsTextField, SsListItem, SsDeviceTile, SsFilterChip, SsCard com onTap,
// abas, trilho e menu lateral, e o SsPressable com toque), e o SsBackKey do Voltar do controle.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV11140(List<Componente> base) => [...base, _anel];

const _tamanho = Size(390, 300);

/// Força o modo de foco do teclado só enquanto está na tela e põe o foco no [alvo] (0 botão, 1 campo).
class SsFocusRingDemo extends StatefulWidget {
  const SsFocusRingDemo({super.key, this.alvo = 0});
  final int alvo;
  @override
  State<SsFocusRingDemo> createState() => _SsFocusRingDemoState();
}

class _SsFocusRingDemoState extends State<SsFocusRingDemo> {
  final _nos = [FocusNode(), FocusNode()];

  @override
  void initState() {
    super.initState();
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
    WidgetsBinding.instance.addPostFrameCallback((_) => _nos[widget.alvo].requestFocus());
  }

  @override
  void dispose() {
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic;
    for (final n in _nos) {
      n.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SsButton(label: 'Entrar', focusNode: _nos[0], onPressed: () {}),
        const SizedBox(height: 16),
        SsTextField(label: 'E-mail', focusNode: _nos[1]),
        const SizedBox(height: 16),
        SsListItem(icon: Icons.home_rounded, title: 'Casa', subtitle: '192.168.0.10', onTap: () {}),
      ],
    ),
  );
}

final _anel = Componente(
  'ss-focus-ring',
  'SsFocusRing',
  'Anel do controle com foco pelo D-pad da TV ou pelo teclado (v1.114.0), já aplicado às peças que recebem foco; '
      'segurar o OK vale como toque longo. SsBackKey leva o Voltar do controle ao voltar do sistema.',
  comportamentos: const [
    'Cor SsColors.focusRing: o acento da marca puxado para o ink até 3:1 sobre a página, a superfície e o campo (claro, escuro e preto total, qualquer marca).',
    'Contorno de 3 px a 2 px da peça, no canto dela (círculo no botão de ícone; branco sobre o trilho na cor da marca).',
    'Só no modo de foco tradicional (teclado ou D-pad); no toque nunca aparece.',
    'OK = select (centro do D-pad), Enter ou Enter numérico: aciona pelo ActivateIntent do Flutter. Segurar o OK 500 ms chama o onLongPress (tile, linha).',
    'SsPressable com toque próprio ganha foco e o ActivateIntent; o SsTextField parado pelo foco não abre o teclado da tela: o OK entra na edição e as setas saem do campo de uma linha.',
    'Menu lateral aberto recebe o foco (a tela de baixo sai da navegação) e, fechado, devolve ao controle que abriu. O diálogo de confirmar abre com o foco no Cancelar.',
    'SsBackKey (em volta do Navigator): a tecla Voltar do controle passa pelo voltar do sistema (diálogo, folha, PopScope e, na raiz, sai do app).',
  ],
  estados: [
    Estado('botao', 'foco no botão', (_) => const SsFocusRingDemo(), tamanho: _tamanho),
    Estado('campo', 'foco no campo (sem teclado até o OK)', (_) => const SsFocusRingDemo(alvo: 1), tamanho: _tamanho),
  ],
);
