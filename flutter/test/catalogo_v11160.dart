// v1.116.0 o quiosque na TV ([comV11160], minha-automacao-app#34): o anel e o OK nas linhas do menu (SsMenuSwitch,
// SsMenuRow), o SsIconButton(onFocusChange:) e o SsKeyWake (a primeira tecla só acorda).
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV11160(List<Componente> base) => [...base, _acordar];

const _tamanho = Size(390, 240);

/// Foco pelo teclado na chave do menu, só enquanto está na tela.
class SsMenuFocusDemo extends StatefulWidget {
  const SsMenuFocusDemo({super.key});
  @override
  State<SsMenuFocusDemo> createState() => _SsMenuFocusDemoState();
}

class _SsMenuFocusDemoState extends State<SsMenuFocusDemo> {
  var _on = true;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
    WidgetsBinding.instance.addPostFrameCallback((_) => FocusScope.of(context).nextFocus());
  }

  @override
  void dispose() {
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      children: [
        SsMenuSwitch(
          icon: Icons.tablet_android_outlined,
          label: 'Modo quiosque',
          subtitle: 'Tela cheia e sempre ligada',
          value: _on,
          onChanged: (v) => setState(() => _on = v),
        ),
        SsMenuRow(SsMenuItem(Icons.sensors_rounded, 'Acordar com movimento', subtitle: 'Nenhum', onTap: () {})),
      ],
    ),
  );
}

final _acordar = Componente(
  'ss-key-wake',
  'SsKeyWake',
  'Quiosque e protetor de tela pelo teclado e pelo controle remoto da TV (v1.116.0): toda tecla conta como uso e, '
      'escurecido, a primeira só acorda. As linhas do menu ganham o anel e o OK.',
  comportamentos: const [
    'onKey: toda tecla apertada conta como uso (o quiosque reinicia o tempo sem uso); só escuta, a tecla segue para o foco.',
    'asleep: guarda o foco de quem tinha; a primeira tecla só chama o onWake (não move o foco, não aciona a peça e não chega ao Voltar) e, ao soltar, o foco volta com o anel.',
    'Acordou por toque, câmera ou movimento: o foco volta na hora.',
    'SsMenuSwitch e SsMenuRow: uma parada só do D-pad por linha (a chave de dentro sai da navegação), o anel no cartão e o OK muda a chave ou abre a linha; pelo D-pad o foco fica na linha depois do OK.',
    'SsIconButton(onFocusChange:, focusNode:): avisa o foco, para o botão apagado do quiosque acender inteiro com ele.',
    'SsFocusEdge: a seta que não acha nada dentro da rota da aba vai ao nó do alvo de fora (o botão de sair do canto do quiosque).',
  ],
  estados: [Estado('menu', 'foco na chave do menu', (_) => const SsMenuFocusDemo(), tamanho: _tamanho)],
);
