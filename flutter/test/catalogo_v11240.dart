// v1.124.0 a escala de espaçamento ([comV11240], minhasuite/issues#447): a régua do SsSpace (os 7 valores com
// o nome pelo uso) e a mesma linha de lista e o mesmo card nas três densidades, com os respiros que cada uma usa.
// Par da seção ss-space do rails/catalogo/index.html.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV11240(List<Componente> base) => [...base, _espaco];

void _nada() {}

const _escala = [
  (SsSpace.fine, 'fine', 'ajuste fino'),
  (SsSpace.inGroup, 'inGroup', 'dentro do grupo'),
  (SsSpace.betweenItems, 'betweenItems', 'entre itens'),
  (SsSpace.standard, 'standard', 'padrão: tela e card'),
  (SsSpace.betweenGroups, 'betweenGroups', 'entre grupos'),
  (SsSpace.betweenSections, 'betweenSections', 'entre seções'),
  (SsSpace.block, 'block', 'bloco'),
];

/// A régua: a barra no tamanho real, o valor em mono, o nome do SsSpace e o uso.
class _Regua extends StatelessWidget {
  const _Regua();

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    return Padding(
      padding: const EdgeInsets.all(SsSpace.standard),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: SsSpace.inGroup,
        children: [
          for (final (v, nome, uso) in _escala)
            Row(
              spacing: SsSpace.betweenItems,
              children: [
                SizedBox(
                  width: SsSpace.block,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: v,
                      height: SsSpace.standard,
                      decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                ),
                SizedBox(
                  width: SsSpace.betweenGroups,
                  child: Text(
                    v.toInt().toString(),
                    textAlign: TextAlign.right,
                    style: AppTheme.number(context, size: AppType.detail, color: c.ink),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SsSpace.$nome',
                        style: TextStyle(fontSize: AppType.detail, fontWeight: FontWeight.w700, color: c.ink),
                      ),
                      Text(
                        uso,
                        style: TextStyle(fontSize: AppType.caption, color: c.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Uma linha de lista e um card na densidade [d], com os respiros dela na legenda.
class _NaDensidade extends StatelessWidget {
  const _NaDensidade(this.d);
  final SsDensity d;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    return SsDensityScope(
      density: d,
      child: Padding(
        padding: const EdgeInsets.all(SsSpace.standard),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: d.gap,
          children: [
            Text(
              'gap ${d.gap.toInt()} · linha ${d.rowPadV.toInt()} · lateral ${d.padX.toInt()} · card ${d.cardPad.toInt()}',
              style: AppTheme.number(context, size: AppType.caption, color: c.muted),
            ),
            const SsCard(
              child: SsListItem(
                title: 'Conta de luz',
                subtitle: 'Hoje · Casa',
                icon: Icons.bolt_rounded,
                value: r'R$ 182,40',
                onTap: _nada,
              ),
            ),
            SsCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: d.space(SsSpace.fine),
                children: [
                  Text(
                    'Saldo do mês',
                    style: TextStyle(fontSize: AppType.detail, color: c.muted),
                  ),
                  Text(
                    r'R$ 2.418,90',
                    style: AppTheme.number(context, size: AppType.title, color: c.ink),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final _espaco = Componente(
  'ss-space',
  'SsSpace · escala de espaçamento',
  'A escala da grade de 8 (4 só para ajuste fino) com nome pelo uso, e as três densidades só com valores dela, '
      'iguais no web (v1.124.0).',
  comportamentos: const [
    'SsSpace.fine 4, inGroup 8, betweenItems 12, standard 16, betweenGroups 24, betweenSections 32, block 48.',
    'Respiro de tela (EdgeInsets, SizedBox, Gap, spacing:) sai da escala; no web, p-1/2/3/4/6/8/12 do Tailwind.',
    'Densidade: gap 8/12/16, linha 8/12/16, lateral 12/16/24 e card 12/16/24 (compacta/padrão/confortável).',
    'SsDensity.space(v) arredonda v × spaceScale para o valor da escala mais perto (empate para o maior).',
    'A trava dart run componentes_ui:conferir_espacamento acusa literal fora da escala; '
        'exceção com // ss-space: ok <motivo>.',
  ],
  estados: [
    Estado('regua', 'a régua com os 7 valores', (_) => const _Regua(), tamanho: const Size(360, 352)),
    Estado(
      'compacta',
      'lista e card na compacta',
      (_) => const _NaDensidade(SsDensity.compact),
      tamanho: const Size(360, 224),
    ),
    Estado(
      'padrao',
      'lista e card na padrão',
      (_) => const _NaDensidade(SsDensity.standard),
      tamanho: const Size(360, 256),
    ),
    Estado(
      'confortavel',
      'lista e card na confortável',
      (_) => const _NaDensidade(SsDensity.comfortable),
      tamanho: const Size(360, 304),
    ),
  ],
);
