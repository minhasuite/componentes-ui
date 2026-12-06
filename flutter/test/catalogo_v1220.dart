// v1.22.0 grade de escala ([comV1220]): pessoa × dia com a 1ª coluna parada e, abaixo de 600, a lista do dia (par do
// Ss::RosterGridComponent). Dados de exemplo, sem pessoas reais.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1220(List<Componente> base) => [...base, ..._v1220];

const _t = SsRosterCell(code: 'T', label: 'Trabalha', tone: SsRosterTone.accent, detail: '08:00–16:20', working: true);
const _f = SsRosterCell(code: 'F', label: 'Folga', tone: SsRosterTone.muted);
const _ft = SsRosterCell(code: 'FT', label: 'Falta', tone: SsRosterTone.danger);
const _ex = SsRosterCell(code: 'EX', label: 'Extra (trabalha)', tone: SsRosterTone.success, working: true);
const _fg = SsRosterCell(code: 'FG', label: 'Folga trocada', tone: SsRosterTone.neutral);
const _fr = SsRosterCell(code: 'FR', label: 'Feriado', tone: SsRosterTone.warn);

final _dias = [
  for (var i = 0; i < 7; i++)
    SsRosterDay(
      DateTime(2026, 12, 7 + i),
      note: i == 5 ? 'Feriado' : null,
      alert: i == 1 ? '1 furo na cobertura' : null,
    ),
];

final _pessoas = [
  const SsRosterPerson(name: 'Ana Souza', subtitle: '6x1 · 08:00–16:20', cells: [_t, _t, _t, _f, _t, _fr, _t]),
  const SsRosterPerson(name: 'Bruno Lima', subtitle: '5x2 · 08:00–17:00', cells: [_t, _ft, _t, _t, _t, _fr, _f]),
  SsRosterPerson(
    name: 'Carla Mendes',
    subtitle: '5x2 · 08:00–17:00',
    cells: [
      _f,
      _fg,
      const SsRosterCell(code: 'EX', label: 'Extra (trabalha)', tone: SsRosterTone.success, alert: '7º dia seguido'),
      _t,
      _t,
      _fr,
      _ex,
    ],
  ),
];

const _legenda = [_t, _ex, _f, _fg, _fr, _ft];

final _v1220 = <Componente>[
  Componente(
    'ss-roster-grid',
    'SsRosterGrid',
    'Grade de escala (v1.22, par do Ss::RosterGridComponent): pessoa × dia com a 1ª coluna parada, cabeçalho do dia com as marcas (feriado, furo), célula com sigla e cor e o ponto de aviso, legenda acima. Abaixo de 600 vira a lista do dia com a faixa de dias.',
    comportamentos: const [
      'A sigla é só visual: o leitor de tela lê "Ana Souza, terça 08/12: Folga" (e o aviso, se houver).',
      'Tocar na célula (ou na pessoa da lista) chama onTap(pessoa, dia); sem onTap a grade é só leitura.',
      'Abaixo de listBelow (600) a grade some: faixa com os dias do período (hoje aberto) e a lista de quem trabalha e quem folga no dia escolhido.',
      'compact: true usa colunas estreitas (quinzena); a semana cabe sem rolagem lateral.',
      'Sem pessoas mostra o empty: (ou um SsEmptyState com a frase padrão).',
      'v1.26: onPersonTap(pessoa) faz o nome abrir a pessoa (na lista do dia, o botão "Ver <nome>" à direita); note:/actionLabel: da pessoa põem a linha da situação com a ação (onPersonAction) embaixo da linha dela.',
    ],
    estados: [
      Estado(
        'semana',
        'semana, grade (600 ou mais)',
        (_) => SizedBox(
          width: 720,
          child: SsRosterGrid(
            days: _dias,
            people: _pessoas,
            legend: _legenda,
            today: DateTime(2026, 12, 8),
            onTap: (_, _) {},
          ),
        ),
        tamanho: const Size(720, 300),
      ),
      Estado(
        'lista',
        'celular: lista do dia',
        (_) => SsRosterGrid(
          days: _dias,
          people: _pessoas,
          legend: _legenda,
          today: DateTime(2026, 12, 8),
          onTap: (_, _) {},
        ),
        tamanho: const Size(390, 420),
      ),
      Estado(
        'pessoa',
        'v1.26: nome que abre a pessoa e a linha "sem padrão" com a ação',
        (_) => SizedBox(
          width: 720,
          child: SsRosterGrid(
            days: _dias,
            people: [
              ..._pessoas.take(2),
              const SsRosterPerson(
                name: 'Diego Alves',
                subtitle: 'sem padrão',
                note: 'sem padrão: conta como trabalhando todo dia',
                actionLabel: 'Pôr num padrão',
                cells: [_t, _t, _t, _t, _t, _fr, _t],
              ),
            ],
            legend: _legenda,
            today: DateTime(2026, 12, 8),
            onTap: (_, _) {},
            onPersonTap: (_) {},
            onPersonAction: (_) {},
          ),
        ),
        tamanho: const Size(720, 360),
      ),
      Estado(
        'pessoa-lista',
        'v1.26: celular, "Ver <nome>" e a linha "sem padrão"',
        (_) => SsRosterGrid(
          days: _dias,
          people: const [
            SsRosterPerson(name: 'Ana Souza', subtitle: '6x1', cells: [_t, _t, _t, _f, _t, _fr, _t]),
            SsRosterPerson(
              name: 'Diego Alves',
              note: 'sem padrão: conta como trabalhando todo dia',
              actionLabel: 'Pôr num padrão',
              cells: [_t, _t, _t, _t, _t, _fr, _t],
            ),
          ],
          legend: _legenda,
          today: DateTime(2026, 12, 8),
          onTap: (_, _) {},
          onPersonTap: (_) {},
          onPersonAction: (_) {},
        ),
        tamanho: const Size(390, 420),
      ),
      Estado(
        'vazia',
        'sem pessoas',
        (_) => SsRosterGrid(days: _dias, people: const [], legend: _legenda),
        tamanho: const Size(390, 260),
      ),
    ],
  ),
  Componente(
    'ss-roster-code',
    'SsRosterCode',
    'A sigla da escala com a cor do tom (v1.22, par do .ss-roster-code): na célula, na legenda e na lista do dia.',
    comportamentos: const [
      'Fica fora do leitor de tela: quem usa põe o rótulo por extenso.',
      'alert: true põe o ponto de aviso no canto.',
    ],
    estados: [
      Estado(
        'tons',
        'os seis tons',
        (_) => const Padding(
          padding: EdgeInsets.all(16),
          child: Wrap(
            spacing: 8,
            children: [
              SsRosterCode('T', tone: SsRosterTone.accent),
              SsRosterCode('EX', tone: SsRosterTone.success),
              SsRosterCode('FR', tone: SsRosterTone.warn),
              SsRosterCode('FT', tone: SsRosterTone.danger, alert: true),
              SsRosterCode('F', tone: SsRosterTone.muted),
              SsRosterCode('FG'),
            ],
          ),
        ),
      ),
    ],
  ),
];
