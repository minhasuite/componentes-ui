// v1.125.0 a tela de ponta a ponta ([comV11250], minhasuite/issues#462, ui-design 6b): o SsSystemBars com a faixa
// da cor da superfície sob os 3 botões e a tela passando por trás da alça dos gestos, e o shell com a lista longa
// rolada até o fim acima da barra.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV11250(List<Componente> base) => [...base, _barras];

void _nada() {}

const _abas = [
  SsNavItem(Icons.home_outlined, 'Início', activeIcon: Icons.home_rounded),
  SsNavItem(Icons.list_alt_outlined, 'Lançamentos', activeIcon: Icons.list_alt_rounded),
  SsNavItem(Icons.menu_outlined, 'Mais', activeIcon: Icons.menu_rounded),
];

/// O celular com a barra de status de 24 e a de navegação de [nav] (48: 3 botões; 24: gestos).
Widget _celular(BuildContext context, double nav, Widget child) => MediaQuery(
  data: MediaQuery.of(context).copyWith(
    padding: EdgeInsets.only(top: 24, bottom: nav),
    viewPadding: EdgeInsets.only(top: 24, bottom: nav),
  ),
  child: SsSystemBars(child: child),
);

Widget _tela(BuildContext context, double nav, {bool lista = false}) => _celular(
  context,
  nav,
  lista
      ? SsNavScaffold(
          navBar: SsNavBar(items: _abas, currentIndex: 1, onTap: (_) {}),
          body: SsScreenHeader(
            title: 'Lançamentos',
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList.list(
                  children: [
                    for (var i = 0; i < 8; i++)
                      SsListItem(title: 'Lançamento $i', subtitle: 'Hoje · Casa', value: r'R$ 12,90', onTap: _nada),
                  ],
                ),
              ),
            ],
          ),
        )
      : Scaffold(
          body: Builder(
            builder: (context) => ListView(
              padding: safeListPadding(context),
              children: [
                for (var i = 0; i < 14; i++)
                  SsListItem(title: 'Item $i', subtitle: 'Tela empurrada, sem a barra de abas', onTap: _nada),
              ],
            ),
          ),
        ),
);

final _barras = Componente(
  'ss-system-bars',
  'ssEdgeToEdge · SsSystemBars · a tela de ponta a ponta',
  'O helper do main liga a tela de ponta a ponta com as barras transparentes; o SsSystemBars, no builder do '
      'MaterialApp, põe os ícones das barras pelo tema e a faixa da superfície só sob os 3 botões (v1.125.0).',
  comportamentos: const [
    'ssEdgeToEdge() no main antes do runApp: SystemUiMode.edgeToEdge e as barras transparentes, sem o véu do sistema.',
    'Chamar de novo não tem efeito colateral: a tela cheia (immersiveSticky) volta por ele ao sair. Fora do Android, nada.',
    'Ícones escuros no claro e claros no escuro, na barra de status e na de navegação; o systemOverlayStyle da tela ganha.',
    '3 botões (40 dp ou mais embaixo, ou à direita no paisagem): faixa da cor da superfície atrás dos botões, sem toque.',
    'Gestos (~24 dp): sem faixa, a tela passa por trás da alça.',
    'Recuo pelo scaffold: SsNavBar, SsScreenHeader, safeListPadding, SsAuthLayout e SsSheet; SafeArea no shell não dobra.',
  ],
  estados: [
    Estado('tres-botoes', 'lista empurrada, 3 botões (48)', (c) => _tela(c, 48), tamanho: const Size(360, 640)),
    Estado('gestos', 'lista empurrada, gestos (24)', (c) => _tela(c, 24), tamanho: const Size(360, 640)),
    Estado(
      'shell-tres-botoes',
      'shell com abas, 3 botões',
      (c) => _tela(c, 48, lista: true),
      tamanho: const Size(360, 640),
    ),
    Estado('shell-gestos', 'shell com abas, gestos', (c) => _tela(c, 24, lista: true), tamanho: const Size(360, 640)),
  ],
);
