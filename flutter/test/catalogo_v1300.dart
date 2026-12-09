// v1.30.0 fichas de ordenação ([comV1300], meu-financeiro#111): SsSortChips para lista que não é tabela (as mesmas
// fichas do SsDataTable no celular).
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1300(List<Componente> base) => [...base, _sortChips];

Widget _pad(Widget w) => Padding(padding: const EdgeInsets.all(16), child: w);

const _opcoes = [SsSortOption('Nome'), SsSortOption('Saldo', descendingFirst: true)];

final _sortChips = Componente(
  'ss-sort-chips',
  'SsSortChips',
  'Fichas de ordenação (v1.30.0) para lista de SsListItem ou linhas de relatório: "Ordenar por" e uma ficha por opção. '
      'Par do cabeçalho que ordena do Ss::DataTableComponent; o SsDataTable usa as mesmas fichas no celular.',
  comportamentos: const [
    'Tocar noutra ficha escolhe ela no sentido inicial: crescente, ou decrescente com SsSortOption(descendingFirst: true).',
    'Tocar na escolhida inverte o sentido; a seta gira com a mola (Reduzir movimento desliga).',
    'selected: null = nenhuma escolhida (a ordem padrão da tela).',
    'Leitor de tela: botão "Ordenar por Nome, crescente" com o estado de selecionado.',
    'Quebra em mais linhas quando não cabe (Wrap); textos do SsStrings (pt/en/es).',
  ],
  estados: [
    Estado(
      'padrao',
      'sem escolha (ordem padrão)',
      (_) => _pad(SsSortChips(options: _opcoes, selected: null, onChanged: (_, _) {})),
    ),
    Estado('nome', 'Nome, A a Z', (_) => _pad(SsSortChips(options: _opcoes, selected: 0, onChanged: (_, _) {}))),
    Estado(
      'saldo',
      'Saldo, do maior para o menor',
      (_) => _pad(SsSortChips(options: _opcoes, selected: 1, ascending: false, onChanged: (_, _) {})),
    ),
  ],
);
