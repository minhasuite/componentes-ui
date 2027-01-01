// v1.143.0 fonte grande no SsListItem ([comV11430], minhasuite/issues#536): com a escala de texto em 1,6× o valor
// e a legenda descem para baixo do título, alinhados à esquerda; em 1,0× a mesma linha fica como sempre.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

Widget _escala(double s, Widget w) => Builder(
  builder: (context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(s)),
    child: w,
  ),
);

Widget _lista() => const Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    SsListItem(
      icon: Icons.shopping_cart_outlined,
      title: 'Supermercado Bom Preço do Centro',
      subtitle: 'Alimentação · Nubank',
      value: '-R\$ 12.345,67',
      valueTone: SsTone.danger,
      valueCaption: '12/03',
      trailing: Icon(Icons.chevron_right_rounded),
    ),
    SsListItem(
      icon: Icons.account_balance_wallet_outlined,
      title: 'Salário',
      subtitle: 'Conta corrente',
      value: 'R\$ 8.500,00',
      valueTone: SsTone.success,
    ),
  ],
);

final Map<String, (List<String>, List<Estado>)> _v11430 = {
  'ss-list-item': (
    [
      'v1.143.0: com escala de texto a partir de 1,3× (SsListItem.bigTextScale), value e valueCaption descem para '
          'baixo do título e do subtítulo, alinhados à esquerda; o valor nunca é cortado. Abaixo de 1,3×, nada muda.',
    ],
    [
      Estado(
        'fonte-1-6',
        'fonte grande: 1,6× em 360 dp (v1.143)',
        (_) => _escala(1.6, _lista()),
        tamanho: const Size(360, 330),
      ),
      Estado(
        'fonte-1-0',
        'a mesma lista em 1,0× (v1.143)',
        (_) => _escala(1.0, _lista()),
        tamanho: const Size(360, 150),
      ),
    ],
  ),
};

List<Componente> comV11430(List<Componente> base) => [
  for (final c in base)
    if (_v11430[c.slug] case (final comp, final est))
      Componente(
        c.slug,
        c.nome,
        c.descricao,
        comportamentos: [...c.comportamentos, ...comp],
        estados: [...c.estados, ...est],
      )
    else
      c,
];
