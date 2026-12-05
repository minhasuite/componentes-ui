// v1.22.0: grade de escala (par do Ss::RosterGridComponent): pessoa × dia, 1ª coluna parada, cabeçalho do dia com as
// marcas, célula com sigla e cor (tocável) e ponto de aviso, legenda numa linha acima. Abaixo de 600 de largura vira a
// lista do dia: a faixa com os dias do período e quem trabalha e quem folga no dia escolhido (nada de tabela com
// rolagem lateral no celular).
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../ss_empty_state.dart';
import '../ss_strings.dart';

/// Tom da sigla: a cor sai do tema (nunca só a cor: a sigla vai junto).
enum SsRosterTone { accent, success, warn, danger, muted, neutral }

/// Uma célula (ou um item da legenda): [code] é a sigla (só visual), [label] o nome por extenso (o que o leitor de
/// tela lê: "Ana Souza, terça 08/12: Folga"), [detail] o horário ou a situação na lista do dia, [alert] o ponto de
/// aviso, [working] põe a pessoa no alto da lista do dia.
class SsRosterCell {
  const SsRosterCell({
    required this.code,
    required this.label,
    this.tone = SsRosterTone.neutral,
    this.detail,
    this.alert,
    this.working = false,
  });

  final String code;
  final String label;
  final SsRosterTone tone;
  final String? detail;
  final String? alert;
  final bool working;
}

/// Um dia do período: [note] é o texto curto embaixo do número (ex. o nome do feriado); [alert] a marca de atenção
/// (furo), lida por extenso.
class SsRosterDay {
  const SsRosterDay(this.date, {this.note, this.alert});
  final DateTime date;
  final String? note;
  final String? alert;
}

/// Uma linha: o nome, o subtítulo (padrão e horário) e uma célula por dia (na ordem de [SsRosterGrid.days]).
class SsRosterPerson {
  const SsRosterPerson({required this.name, required this.cells, this.subtitle});
  final String name;
  final String? subtitle;
  final List<SsRosterCell> cells;
}

/// Textos da grade (pt, en ou es pelo idioma do [SsStrings]); as mesmas chaves estão no `componentes_ui.roster.*`
/// da gem.
class SsRosterStrings {
  const SsRosterStrings({
    required this.legend,
    required this.person,
    required this.today,
    required this.days,
    required this.empty,
  });

  final String legend;
  final String person;
  final String today;
  final String days;
  final String empty;

  static SsRosterStrings of(BuildContext context) => switch (SsStrings.of(context).locale.languageCode) {
    'en' => en,
    'es' => es,
    _ => pt,
  };

  static const pt = SsRosterStrings(
    legend: 'Legenda',
    person: 'Pessoa',
    today: 'hoje',
    days: 'Dias do período',
    empty: 'Ninguém na escala ainda.',
  );
  static const en = SsRosterStrings(
    legend: 'Legend',
    person: 'Person',
    today: 'today',
    days: 'Days in the period',
    empty: 'Nobody on the roster yet.',
  );
  static const es = SsRosterStrings(
    legend: 'Leyenda',
    person: 'Persona',
    today: 'hoy',
    days: 'Días del período',
    empty: 'Nadie en la escala todavía.',
  );
}

DateTime _d(DateTime d) => DateTime(d.year, d.month, d.day);
String _dm(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

/// Cores (fundo, tinta) do tom.
({Color bg, Color fg}) ssRosterToneColors(BuildContext context, SsRosterTone tone) {
  final c = SsColors.of(context);
  return switch (tone) {
    SsRosterTone.accent => (bg: c.accentSoft, fg: c.accentText),
    SsRosterTone.success => (bg: AppColors.successSoft, fg: c.successText),
    SsRosterTone.warn => (bg: c.aquecSoft, fg: c.aquecText),
    SsRosterTone.danger => (bg: AppColors.dangerSoft, fg: c.dangerText),
    SsRosterTone.muted => (bg: c.field, fg: c.muted),
    SsRosterTone.neutral => (bg: c.field, fg: c.ink2),
  };
}

/// A sigla com a cor do tom (célula, legenda, lista). Só visual: quem lê é o rótulo de quem a usa.
class SsRosterCode extends StatelessWidget {
  const SsRosterCode(this.code, {super.key, this.tone = SsRosterTone.neutral, this.size = 28, this.alert = false});
  final String code;
  final SsRosterTone tone;
  final double size;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final t = ssRosterToneColors(context, tone);
    final c = SsColors.of(context);
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: t.bg,
                  borderRadius: BorderRadius.circular(8),
                  border: tone == SsRosterTone.neutral ? Border.all(color: c.line) : null,
                ),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Text(
                        code,
                        style: TextStyle(color: t.fg, fontSize: AppType.meta, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (alert)
              Positioned(
                top: -2,
                right: -2,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: c.dangerText,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.surface, width: 2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Grade de escala. [onTap] recebe a pessoa e o índice do dia (nulo = só leitura). No modo lista (largura menor que
/// [listBelow]), [selectedDay]/[onDayChanged] dizem o dia aberto (sem eles, a peça guarda: hoje, se estiver no
/// período, senão o 1º). [compact] = colunas estreitas (quinzena). [empty] entra no lugar quando não há pessoas.
class SsRosterGrid extends StatefulWidget {
  const SsRosterGrid({
    super.key,
    required this.days,
    required this.people,
    this.legend = const [],
    this.onTap,
    this.selectedDay,
    this.onDayChanged,
    this.compact = false,
    this.listBelow = 600,
    this.today,
    this.empty,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  final List<SsRosterDay> days;
  final List<SsRosterPerson> people;
  final List<SsRosterCell> legend;
  final void Function(int person, int day)? onTap;
  final DateTime? selectedDay;
  final ValueChanged<DateTime>? onDayChanged;
  final bool compact;
  final double listBelow;
  final DateTime? today;
  final Widget? empty;
  final EdgeInsets padding;

  @override
  State<SsRosterGrid> createState() => _SsRosterGridState();
}

class _SsRosterGridState extends State<SsRosterGrid> {
  DateTime? _picked;

  DateTime get _today => _d(widget.today ?? DateTime.now());

  int get _dayIndex {
    final want = [widget.selectedDay, _picked, _today].whereType<DateTime>().map(_d);
    for (final w in want) {
      final i = widget.days.indexWhere((d) => _d(d.date) == w);
      if (i >= 0) return i;
    }
    return 0;
  }

  void _pick(int i) {
    final d = _d(widget.days[i].date);
    setState(() => _picked = d);
    widget.onDayChanged?.call(d);
  }

  String _long(BuildContext context, DateTime d) => '${SsStrings.of(context).weekdaysLong[d.weekday - 1]} ${_dm(d)}';

  String _cellLabel(BuildContext context, SsRosterPerson p, int i) {
    final cell = p.cells[i];
    return '${p.name}, ${_long(context, widget.days[i].date)}: '
        '${[cell.label, if (cell.alert != null && cell.alert!.isNotEmpty) cell.alert!].join('. ')}';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.people.isEmpty) {
      return Padding(
        padding: widget.padding,
        child: widget.empty ?? SsEmptyState(title: SsRosterStrings.of(context).empty, compact: true),
      );
    }
    return LayoutBuilder(
      builder: (context, box) {
        final list = box.maxWidth < widget.listBelow;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.legend.isNotEmpty) Padding(padding: widget.padding, child: _legend(context)),
            const SizedBox(height: 12),
            if (list) _list(context) else _grid(context, box.maxWidth),
          ],
        );
      },
    );
  }

  Widget _legend(BuildContext context) {
    final c = SsColors.of(context);
    return Semantics(
      container: true,
      label: SsRosterStrings.of(context).legend,
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        children: [
          for (final l in widget.legend)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SsRosterCode(l.code, tone: l.tone, size: 24),
                const SizedBox(width: 6),
                Text(
                  l.label,
                  style: TextStyle(color: c.muted, fontSize: AppType.meta),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _headCell(BuildContext context, SsRosterDay day, double w) {
    final c = SsColors.of(context);
    final s = SsStrings.of(context);
    final today = _d(day.date) == _today;
    final ink = today ? c.accentText : c.ink;
    return SizedBox(
      width: w,
      child: Semantics(
        label: [
          _long(context, day.date),
          if (day.note != null) day.note!,
          if (day.alert != null) day.alert!,
          if (today) SsRosterStrings.of(context).today,
        ].join(', '),
        excludeSemantics: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              s.weekdaysShort[day.date.weekday - 1].toLowerCase(),
              style: TextStyle(
                color: today ? c.accentText : c.muted,
                fontSize: AppType.meta,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              day.date.day.toString().padLeft(2, '0'),
              style: AppTheme.number(context, size: AppType.set, color: ink, weight: FontWeight.w800),
            ),
            if (day.note != null)
              Text(
                day.note!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: c.aquecText, fontSize: AppType.meta, fontWeight: FontWeight.w700),
              ),
            if (day.alert != null)
              Container(
                margin: const EdgeInsets.only(top: 2),
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: c.dangerText, shape: BoxShape.circle),
              ),
          ],
        ),
      ),
    );
  }

  Widget _grid(BuildContext context, double width) {
    final c = SsColors.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final nameW = widget.compact ? 120.0 : 152.0;
    final minCol = widget.compact ? 40.0 : 52.0;
    final avail = width - widget.padding.horizontal - nameW;
    final colW = (avail / widget.days.length).clamp(minCol, 96.0);
    final rowH = scaler.scale(40).clamp(52.0, 96.0);
    final cellSize = widget.compact ? 32.0 : 40.0;
    final days = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Row(children: [for (final d in widget.days) _headCell(context, d, colW)]),
            const SizedBox(height: 4),
            for (var p = 0; p < widget.people.length; p++)
              Container(
                height: rowH,
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: c.line)),
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < widget.days.length; i++)
                      SizedBox(
                        width: colW,
                        child: i < widget.people[p].cells.length ? _cell(context, p, i, cellSize) : null,
                      ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
    final names = SizedBox(
      width: nameW,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: SizedBox(
              height: scaler.scale(36),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  SsRosterStrings.of(context).person,
                  style: TextStyle(color: c.muted, fontSize: AppType.meta, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          for (final p in widget.people)
            Container(
              height: rowH,
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.line)),
              ),
              alignment: Alignment.centerLeft,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: c.ink, fontWeight: FontWeight.w700, fontSize: AppType.sub),
                  ),
                  if (p.subtitle != null)
                    Text(
                      p.subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: c.muted, fontSize: AppType.meta),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
    return Padding(
      padding: EdgeInsets.only(left: widget.padding.left),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          names,
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.only(right: widget.padding.right),
              child: days,
            ),
          ),
        ],
      ),
    );
  }

  Widget _cell(BuildContext context, int p, int i, double size) {
    final cell = widget.people[p].cells[i];
    final label = _cellLabel(context, widget.people[p], i);
    final tap = widget.onTap;
    return Semantics(
      label: label,
      button: tap != null,
      excludeSemantics: true,
      child: InkWell(
        onTap: tap == null ? null : () => tap(p, i),
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          height: 48,
          child: Center(
            child: SsRosterCode(cell.code, tone: cell.tone, size: size, alert: cell.alert != null),
          ),
        ),
      ),
    );
  }

  Widget _list(BuildContext context) {
    final c = SsColors.of(context);
    final s = SsStrings.of(context);
    final sel = _dayIndex;
    final day = widget.days[sel];
    final rows = [
      for (var p = 0; p < widget.people.length; p++)
        if (sel < widget.people[p].cells.length) p,
    ];
    rows.sort((a, b) {
      final wa = widget.people[a].cells[sel].working ? 0 : 1;
      final wb = widget.people[b].cells[sel].working ? 0 : 1;
      return wa != wb ? wa - wb : a - b;
    });
    final weekday = s.weekdaysLong[day.date.weekday - 1];
    final title = [
      '${weekday[0].toUpperCase()}${weekday.substring(1)}, ${_dm(day.date)}',
      if (day.note != null) day.note!,
      if (day.alert != null) day.alert!,
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          container: true,
          label: SsRosterStrings.of(context).days,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: widget.padding,
            child: Row(
              children: [
                for (var i = 0; i < widget.days.length; i++)
                  Padding(
                    padding: EdgeInsets.only(right: i == widget.days.length - 1 ? 0 : 6),
                    child: _pill(context, i, i == sel),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: widget.padding.add(const EdgeInsets.only(top: 16, bottom: 4)),
          child: Semantics(
            container: true,
            header: true,
            child: Text(
              title,
              style: TextStyle(color: c.ink, fontWeight: FontWeight.w800, fontSize: AppType.set),
            ),
          ),
        ),
        for (final p in rows) _item(context, p, sel),
      ],
    );
  }

  Widget _pill(BuildContext context, int i, bool on) {
    final c = SsColors.of(context);
    final s = SsStrings.of(context);
    final day = widget.days[i];
    final today = _d(day.date) == _today;
    final fg = on ? AppColors.onDark : (today ? c.accentText : c.ink);
    final mark = day.alert != null || day.note != null;
    return Semantics(
      button: true,
      selected: on,
      label: [_long(context, day.date), if (day.note != null) day.note!, if (day.alert != null) day.alert!].join(', '),
      excludeSemantics: true,
      child: InkWell(
        onTap: () => _pick(i),
        borderRadius: BorderRadius.circular(999),
        child: Container(
          width: 46,
          height: 60,
          decoration: BoxDecoration(color: on ? c.accentSolid : c.field, borderRadius: BorderRadius.circular(999)),
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      s.weekdaysShort[day.date.weekday - 1].toLowerCase(),
                      style: TextStyle(
                        color: on ? AppColors.onDark : c.muted,
                        fontSize: AppType.meta,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      day.date.day.toString().padLeft(2, '0'),
                      style: AppTheme.number(context, size: AppType.md, color: fg, weight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              if (mark)
                Positioned(
                  top: 6,
                  right: 9,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: day.alert != null ? c.dangerText : c.aquecText,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(BuildContext context, int p, int i) {
    final c = SsColors.of(context);
    final person = widget.people[p];
    final cell = person.cells[i];
    final tap = widget.onTap;
    return Semantics(
      container: true,
      label: _cellLabel(context, person, i),
      button: tap != null,
      excludeSemantics: true,
      child: InkWell(
        onTap: tap == null ? null : () => tap(p, i),
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: widget.padding.add(const EdgeInsets.symmetric(vertical: 8)),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Row(
            children: [
              SsRosterCode(cell.code, tone: cell.tone, size: 32, alert: cell.alert != null),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  person.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: c.ink, fontWeight: FontWeight.w700, fontSize: AppType.set),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                cell.detail ?? cell.label,
                style: AppTheme.number(context, size: AppType.sub, color: c.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
