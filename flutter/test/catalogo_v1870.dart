// v1.87.0 o horário por dia da semana ([comV1870], minhasuite/issues#324): SsWeeklyHours com horário comercial,
// fechado no domingo, com erro num dia e não cadastrado, par do Ss::WeeklyHoursComponent.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1870(List<Componente> base) => [...base, _horario];

const _manha = SsTimeRange(start: '07:00', end: '12:00');
const _tarde = SsTimeRange(start: '14:00', end: '18:00');

final _comercial = <int, List<SsTimeRange>>{
  0: const [],
  for (final w in [1, 2, 3, 4, 5]) w: const [_manha, _tarde],
  6: const [SsTimeRange(start: '08:00', end: '12:00')],
};

Widget _peca(Map<int, List<SsTimeRange>>? v, {Map<int, String> errors = const {}}) => SingleChildScrollView(
  padding: const EdgeInsets.all(16),
  child: SsWeeklyHours(value: v, onChanged: (_) {}, errors: errors),
);

final _horario = Componente(
  'ss-weekly-hours',
  'SsWeeklyHours',
  'Horário por dia da semana (v1.87.0, par do Ss::WeeklyHoursComponent): uma linha por dia com a chave Aberto/Fechado '
      'e as faixas Abre – Fecha; resumo curto pelo SsWeeklyHours.summary.',
  comportamentos: const [
    'Dado: chave 0 = domingo … 6 = sábado; lista vazia = fechado; null = não cadastrado (tudo fechado).',
    'Abrir um dia fechado copia as faixas do dia aberto anterior na ordem da tela (senão, uma faixa vazia).',
    'Tirar a última faixa fecha o dia; "Adicionar faixa" põe uma faixa vazia ("--:--").',
    'Toque no campo de hora abre o relógio (showSsTimePicker, 24 h).',
    'errors: a mensagem do produto embaixo do dia, no tom de erro, com a borda de erro nos campos.',
    'fromJson/toJson no formato do web; summary: "Seg–Sex 07:00–12:00, 14:00–18:00 · Sáb 08:00–12:00".',
  ],
  estados: [
    Estado(
      'comercial',
      'Seg–Sex em duas faixas, sábado de manhã',
      (_) => _peca(_comercial),
      tamanho: const Size(390, 1400),
    ),
    Estado(
      'fechado-domingo',
      'Seg–Sáb 07:00–20:00, domingo fechado',
      (_) => _peca({
        0: const [],
        for (final w in [1, 2, 3, 4, 5, 6]) w: const [SsTimeRange(start: '07:00', end: '20:00')],
      }),
      tamanho: const Size(390, 1100),
    ),
    Estado(
      'com-erro',
      'erro no sábado',
      (_) => _peca(_comercial, errors: const {6: 'Fecha antes de abrir'}),
      tamanho: const Size(390, 1460),
    ),
    Estado('nao-cadastrado', 'não cadastrado (tudo fechado)', (_) => _peca(null), tamanho: const Size(390, 560)),
  ],
);
