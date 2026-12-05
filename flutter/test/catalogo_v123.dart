// v1.23.0 efeitos dos componentes de painel ([comV123], minhasuite/issues#87): ponto e gradiente da SsSparkline e a
// troca de dados animada; hover do SsStatCard/SsKpiCard com onTap; entrada em cascata do SsMasonry (stagger:).
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV123(List<Componente> base) => [
  for (final c in base)
    if (_v123[c.slug] case (final comp, final est))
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

Widget _pad(Widget w) => Padding(padding: const EdgeInsets.all(16), child: w);

void _nada() {}

Widget _card(String t, double h) => SsCard(
  child: SizedBox(
    height: h,
    child: Align(alignment: Alignment.topLeft, child: Text(t)),
  ),
);

final Map<String, (List<String>, List<Estado>)> _v123 = {
  'ss-sparkline': (
    [
      'v1.23: ao trocar os dados, cada ponto vai do valor anterior ao novo em 520 ms (SsChartTransition), sem redesenhar do zero; outro número de pontos ou movimento reduzido trocam direto.',
      'v1.23 (web): ss_sparkline ganhou a área em gradiente (24% até 0) com id próprio e o ponto no último valor, como aqui; area: false tira o gradiente.',
    ],
    [
      Estado(
        'ponto-gradiente',
        'v1.23: gradiente até transparente e ponto no último valor (escuro)',
        (_) => Theme(
          data: AppTheme.dark,
          child: Builder(
            builder: (context) => ColoredBox(
              color: SsColors.of(context).surface,
              child: _pad(const SsSparkline([4, 6, 5, 8, 7, 9.5, 8.8, 11], height: 60)),
            ),
          ),
        ),
        tamanho: const Size(360, 100),
        aguarde: 900,
      ),
    ],
  ),
  'ss-stat-card': (
    [
      'v1.23: com onTap e mouse em cima, ganha a sombra de hover (AppShadows.hoverOf, a do --shadow-hover do web) e sobe 2 px em SsMotion.short, com o cursor de clique. Sem onTap, nada muda; com movimento reduzido, só a sombra.',
    ],
    [
      Estado(
        'tocavel-v123',
        'v1.23: tocável (hover com o mouse: sombra e sobe 2 px)',
        (_) => _pad(
          SizedBox(
            width: 200,
            child: SsStatCard(
              label: 'Receitas',
              icon: Icons.south_west_rounded,
              tone: AppColors.success,
              value: r'R$ 8.240,00',
              spark: const [3, 4, 3.6, 5, 4.8, 6.2],
              onTap: _nada,
            ),
          ),
        ),
        tamanho: const Size(232, 200),
        aguarde: 900,
      ),
    ],
  ),
  'ss-kpi-card': (
    [
      'v1.23: com onTap, o mouse em cima dá a sombra de hover e sobe 2 px (par do .ss-kpi-card.is-link:hover). Sem onTap, nada muda.',
      'v1.23 (web): o Ss::KpiCardComponent entra subindo em cascata (index: ou o ss-in-view com stagger do pai); enter: false tira.',
    ],
    const [],
  ),
  'ss-masonry': (
    [
      'v1.23: os cards entram em cascata (SsReveal com o índice; só os 8 primeiros esperam). stagger: false tira a entrada; movimento reduzido mostra sem deslocar.',
    ],
    [
      Estado(
        'cascata',
        'v1.23: entrando em cascata (captura no meio)',
        (_) => _pad(
          SizedBox(
            width: 700,
            child: SsMasonry(
              maxColumns: 2,
              children: [_card('Receitas', 60), _card('Despesas', 90), _card('Saldo', 70), _card('Cartão', 60)],
            ),
          ),
        ),
        tamanho: const Size(732, 260),
        aguarde: 260,
      ),
      Estado(
        'sem-cascata',
        'v1.23: stagger: false (aparece pronto)',
        (_) => _pad(
          SizedBox(
            width: 700,
            child: SsMasonry(
              maxColumns: 2,
              stagger: false,
              children: [_card('Receitas', 60), _card('Despesas', 90), _card('Saldo', 70), _card('Cartão', 60)],
            ),
          ),
        ),
        tamanho: const Size(732, 260),
        aguarde: 100,
      ),
    ],
  ),
};
