// v1.57.0 teto da fonte do sistema ([comV1570], minhasuite/issues#220): SsTextScaleClamp no builder do MaterialApp
// limita a fonte do sistema a ssMaxTextScale (1,6×), o mesmo valor da ssA11yAudit. Os estados mostram a mesma linha
// com o sistema em 1,3× (passa como está) e em 3,0× (fica em 1,6×). Dados de exemplo, sem pessoas reais.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1570(List<Componente> base) => [...base, _clamp];

/// A linha de exemplo com o sistema na escala [sistema], abaixo do teto.
Widget _comSistema(double sistema) => Builder(
  builder: (context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(sistema)),
    child: SsTextScaleClamp(
      child: Builder(
        builder: (context) {
          String x(double v) => v.toStringAsFixed(1).replaceAll('.', ',');
          final escala = MediaQuery.textScalerOf(context).scale(1);
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sistema em ${x(sistema)}× · tela em ${x(escala)}×', style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 8),
                const SsListItem(title: 'Mercado Central', subtitle: '3 pedidos em aberto', value: 'R\$ 1.240,00'),
              ],
            ),
          );
        },
      ),
    ),
  ),
);

final _clamp = Componente(
  'ss-text-scale-clamp',
  'SsTextScaleClamp',
  'Teto da fonte do sistema (v1.57.0): no builder de todo MaterialApp do app, limita o texto a ssMaxTextScale '
      '(1,6×, o "fonte grande" do Android), o mesmo valor que a ssA11yAudit confere. Entre 1,0 e 1,6 nada muda.',
  comportamentos: const [
    'Sistema entre 1,0× e 1,6×: o texto fica como o sistema pede.',
    'Sistema acima de 1,6× (3,0×, por exemplo): o texto fica em 1,6× e as telas densas não quebram.',
    'Vai por fora do resto que o app põe no builder (privacidade, bloqueio, fila de envio).',
    'ssA11yLargeText e o padrão textScale da ssA11yAudit vêm da mesma constante ssMaxTextScale.',
  ],
  estados: [
    Estado('sistema-1-3', 'sistema em 1,3× (passa como está)', (_) => _comSistema(1.3), tamanho: const Size(360, 150)),
    Estado('sistema-3-0', 'sistema em 3,0× (fica em 1,6×)', (_) => _comSistema(3.0), tamanho: const Size(360, 170)),
  ],
);
