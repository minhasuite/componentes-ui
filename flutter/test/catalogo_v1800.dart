// v1.80.0 a umidade do solo com planta ([comV1800], minhasuite/issues#310): SsSoilMoisture nas quatro faixas e com
// dado velho, par do helper ss_soil_moisture.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1800(List<Componente> base) => [...base, _solo];

Widget _vaso(double? v, SsSoilBand b, String nome, {bool stale = false}) => Padding(
  padding: const EdgeInsets.all(16),
  child: SsSoilMoisture(value: v, band: b, label: nome, stale: stale),
);

final _solo = Componente(
  'ss-soil-moisture',
  'SsSoilMoisture',
  'Umidade do solo com planta (v1.80.0, par do helper ss_soil_moisture): vaso com terra, a água sobe até o valor e a '
      'planta fica viçosa, meio caída ou murcha conforme a faixa; sem leitura, "—".',
  comportamentos: const [
    'value de 0 a 1 = a água no vaso; text = o número na pílula (padrão: a porcentagem).',
    'band: ok (viçosa, verde), warn (meio caída), dry (murcha e amarelada), unknown (neutra, sem água, "—").',
    'Mudou o valor ou a faixa: transição de 0,4 s, sem loop; entra na tela com a água subindo. Menos movimento: direto.',
    'stale: o desenho esmaece e o leitor de tela ouve "dado antigo".',
    'Leitor de tela: "rótulo: valor, faixa".',
  ],
  estados: [
    Estado('ok', 'ok, 42%', (_) => _vaso(.42, SsSoilBand.ok, 'Vaso da varanda'), tamanho: const Size(200, 220)),
    Estado('atencao', 'atenção, 22%', (_) => _vaso(.22, SsSoilBand.warn, 'Horta'), tamanho: const Size(200, 220)),
    Estado('seco', 'seco, 9%', (_) => _vaso(.09, SsSoilBand.dry, 'Samambaia'), tamanho: const Size(200, 220)),
    Estado(
      'sem-leitura',
      'sem sinal',
      (_) => _vaso(null, SsSoilBand.unknown, 'Orquídea'),
      tamanho: const Size(200, 220),
    ),
    Estado(
      'dado-velho',
      'ok com dado velho',
      (_) => _vaso(.35, SsSoilBand.ok, 'Jabuticabeira', stale: true),
      tamanho: const Size(200, 220),
    ),
  ],
);
