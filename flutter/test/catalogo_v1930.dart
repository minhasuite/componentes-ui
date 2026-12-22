// v1.93.0 o ímã ([comV1930], minhasuite/issues#346): SsMagnetic e o SsButton(magnetic: true), par do Stimulus
// ss-magnet e do Ss::ButtonComponent(magnet: true). O catálogo não tem mouse: o "puxado" fixa o deslocamento que o
// cursor no canto de cima à direita daria (o real anda com o hover).
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1930(List<Componente> base) => [...base, _ima];

void _nada() {}

Widget _par({Offset puxa = Offset.zero, bool carregando = false}) => Padding(
  padding: const EdgeInsets.all(24),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Transform.translate(
        offset: puxa,
        child: SsButton(
          label: 'Começar',
          trailingIcon: Icons.arrow_forward,
          expand: false,
          magnetic: true,
          loading: carregando,
          onPressed: _nada,
        ),
      ),
      const SizedBox(width: 16),
      const SsButton.ghost(label: 'Ver os planos', expand: false, magnetic: true, onPressed: _nada),
    ],
  ),
);

final _ima = Componente(
  'ss-magnetic',
  'SsMagnetic',
  'O ímã (v1.93.0, par do ss-magnet): com o mouse sobre o botão, ele é puxado de leve na direção do cursor e volta '
      'ao centro ao sair. SsMagnetic envolve qualquer filho; no botão, SsButton(magnetic: true). Para o site e o botão '
      'principal da tela de entrada; nunca em tela de trabalho, lista, formulário ou botão de largura toda.',
  comportamentos: const [
    'Só com mouse (PointerDeviceKind.mouse): no toque e na caneta não anda, e o toque chama o onPressed igual, sem atraso.',
    'Deslocamento proporcional à distância do centro, até maxOffset (6 px) em cada eixo; a área de atração é o próprio botão.',
    'Só desenho (Transform.translate sem mexer no toque): layout e área de toque não mudam.',
    'O cursor saiu: volta ao centro com a mola (SsMotion.bounce), sem ficar preso.',
    'Reduzir movimento: fica parado e funciona normal.',
    'SsButton(magnetic: true) desabilitado (onPressed nulo) ou carregando: parado. Foco pelo teclado não move.',
  ],
  estados: [
    Estado('parado', 'parado (Começar → e um secundário)', (_) => _par(), tamanho: const Size(420, 104)),
    Estado(
      'puxado',
      'puxado: cursor no canto de cima à direita do Começar',
      (_) => _par(puxa: const Offset(5, -4)),
      tamanho: const Size(420, 104),
    ),
    Estado('carregando', 'carregando: parado', (_) => _par(carregando: true), tamanho: const Size(420, 104)),
  ],
);
