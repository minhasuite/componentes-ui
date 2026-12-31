import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'density.dart';
import 'motion.dart';
import 'ss_button.dart';
import 'ss_fields.dart';
import 'ss_strings.dart';
import 'v10/tela_barra.dart';
import 'v10/tela_lista.dart';

/// v1.87.0 (minhasuite/issues#324): uma faixa de hora ("07:00" a "12:00") do [SsWeeklyHours]. Hora em texto
/// "HH:MM" (igual ao JSON e ao `<input type="time">` do web); vazio = ainda não preenchido. A faixa pode passar da
/// meia-noite ("18:00" a "02:00"): a peça não valida regra, quem valida é o produto.
@immutable
class SsTimeRange {
  const SsTimeRange({required this.start, required this.end});

  /// `{"start": "07:00", "end": "12:00"}`. Hora "7:00" ou "07:00:00" vira "07:00"; o que não for hora fica como veio
  /// (o produto acusa).
  factory SsTimeRange.fromJson(Map<dynamic, dynamic> json) =>
      SsTimeRange(start: _hhmm(json['start']), end: _hhmm(json['end']));

  /// Faixa nova, sem hora.
  static const empty = SsTimeRange(start: '', end: '');

  final String start;
  final String end;

  /// Início e fim vazios (sai do JSON).
  bool get isEmpty => start.isEmpty && end.isEmpty;

  SsTimeRange copyWith({String? start, String? end}) => SsTimeRange(start: start ?? this.start, end: end ?? this.end);

  Map<String, String> toJson() => {'start': start, 'end': end};

  @override
  bool operator ==(Object other) => other is SsTimeRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => '$start–$end';
}

String _hhmm(Object? v) {
  final t = (v ?? '').toString().trim();
  final m = RegExp(r'^(\d{1,2}):(\d{2})(?::\d{2})?$').firstMatch(t);
  return m == null ? t : '${m.group(1)!.padLeft(2, '0')}:${m.group(2)}';
}

/// v1.87.0: os textos do [SsWeeklyHours] (pt, en, es), par de `componentes_ui.weekly_hours.*` do web. Vêm do idioma
/// do [SsStrings] (`SsStrings.of(context).weeklyHours`); [SsWeeklyHours.strings] troca.
class SsWeeklyHoursStrings {
  const SsWeeklyHoursStrings({
    required this.legend,
    required this.closed,
    required this.openDay,
    required this.opens,
    required this.closes,
    required this.add,
    required this.remove,
    required this.allClosed,
  });

  /// "Horário de funcionamento" (nome do grupo no leitor de tela).
  final String legend;

  /// "Fechado" (o dia fechado).
  final String closed;

  /// "{day}: aberto" (o nome da chave do dia no leitor de tela).
  final String openDay;

  /// "Abre" e "Fecha" (o nome dos campos de hora, com o dia: "Abre, Segunda").
  final String opens, closes;

  /// "Adicionar faixa" e "Tirar faixa".
  final String add, remove;

  /// "Fechado todos os dias" (o resumo com todos os dias fechados).
  final String allClosed;

  String openDayFor(String day) => openDay.replaceAll('{day}', day);

  SsWeeklyHoursStrings copyWith({
    String? legend,
    String? closed,
    String? openDay,
    String? opens,
    String? closes,
    String? add,
    String? remove,
    String? allClosed,
  }) => SsWeeklyHoursStrings(
    legend: legend ?? this.legend,
    closed: closed ?? this.closed,
    openDay: openDay ?? this.openDay,
    opens: opens ?? this.opens,
    closes: closes ?? this.closes,
    add: add ?? this.add,
    remove: remove ?? this.remove,
    allClosed: allClosed ?? this.allClosed,
  );

  static SsWeeklyHoursStrings forLocale(Locale l) => switch (l.languageCode) {
    'en' => en,
    'es' => es,
    _ => pt,
  };

  static const pt = SsWeeklyHoursStrings(
    legend: 'Horário de funcionamento',
    closed: 'Fechado',
    openDay: '{day}: aberto',
    opens: 'Abre',
    closes: 'Fecha',
    add: 'Adicionar faixa',
    remove: 'Tirar faixa',
    allClosed: 'Fechado todos os dias',
  );
  static const en = SsWeeklyHoursStrings(
    legend: 'Opening hours',
    closed: 'Closed',
    openDay: '{day}: open',
    opens: 'Opens',
    closes: 'Closes',
    add: 'Add hours',
    remove: 'Remove hours',
    allClosed: 'Closed every day',
  );
  static const es = SsWeeklyHoursStrings(
    legend: 'Horario de atención',
    closed: 'Cerrado',
    openDay: '{day}: abierto',
    opens: 'Abre',
    closes: 'Cierra',
    add: 'Agregar horario',
    remove: 'Quitar horario',
    allClosed: 'Cerrado todos los días',
  );
}

/// v1.87.0: os textos do horário por dia da semana pelo idioma do [SsStrings] (`SsStrings.of(context).weeklyHours`).
extension SsWeeklyHoursText on SsStrings {
  SsWeeklyHoursStrings get weeklyHours => SsWeeklyHoursStrings.forLocale(locale);
}

/// v1.87.0 (minhasuite/issues#324): horário por dia da semana (horário de funcionamento da loja, do atendimento, da
/// entrega), par do `Ss::WeeklyHoursComponent` do web. Uma linha por dia na ordem da tela, com o nome, a chave
/// Aberto/Fechado ([SsSwitch]) e as faixas de hora (Abre – Fecha, pelo relógio do [showSsTimePicker]), o × "Tirar
/// faixa" e o "Adicionar faixa".
///
/// Controlado: o app guarda o mapa e devolve em [onChanged] (sempre com as 7 chaves).
///
/// ```dart
/// SsWeeklyHours(
///   value: horario, // SsWeeklyHours.fromJson(loja['horario'])
///   onChanged: (v) => setState(() => horario = v),
///   errors: {6: 'Fecha antes de abrir'},
/// )
/// // Para a API: SsWeeklyHours.toJson(horario) → {"0": [], "1": [{"start": "07:00", "end": "12:00"}], …}
/// ```
///
/// - O dado: chave 0 = domingo … 6 = sábado (`DateTime.weekday % 7`, o `Date#wday` do Ruby); lista vazia = fechado no
///   dia; `null` = horário não cadastrado (a peça mostra tudo fechado).
/// - Abrir um dia fechado copia as faixas do dia aberto anterior na ordem da tela (senão, uma faixa vazia); tirar a
///   última faixa fecha o dia.
/// - [errors]: a mensagem do produto embaixo do dia (tom de erro), com a borda de erro nos campos daquele dia.
/// - [firstDay]: 1 começa na segunda (padrão); 0 (ou 7) no domingo.
/// - Resumo para lista e ficha: [SsWeeklyHours.summary] (a mesma regra do `ss_weekly_hours_summary` do web).
class SsWeeklyHours extends StatelessWidget {
  const SsWeeklyHours({
    super.key,
    required this.value,
    required this.onChanged,
    this.errors = const {},
    this.firstDay = 1,
    this.enabled = true,
    this.legend,
    this.strings,
  });

  /// Faixas por dia (0 = domingo); `null` = não cadastrado.
  final Map<int, List<SsTimeRange>>? value;
  final ValueChanged<Map<int, List<SsTimeRange>>> onChanged;

  /// Erro por dia (0 = domingo), o que a API do produto devolveu.
  final Map<int, String> errors;
  final int firstDay;
  final bool enabled;

  /// Título visível em cima (nulo: sem título; o leitor de tela ouve o [SsWeeklyHoursStrings.legend]).
  final String? legend;

  /// Troca os textos (padrão: `SsStrings.of(context).weeklyHours`).
  final SsWeeklyHoursStrings? strings;

  static const _days = [0, 1, 2, 3, 4, 5, 6];

  /// Dias (0 = domingo) na ordem da tela a partir de [firstDay].
  static List<int> order(int firstDay) => [for (var i = 0; i < 7; i++) (firstDay + i) % 7];

  /// JSON (Map ou texto) → faixas por dia. Tolerante: `null`, vazio ou formato errado → `null`; dia ausente → `[]`;
  /// faixa com início e fim vazios sai; com um lado só, fica. Aceita também o dia no formato do POST do web
  /// (`{"closed": "1", "ranges": [...]}`).
  static Map<int, List<SsTimeRange>>? fromJson(Object? json) {
    var j = json;
    if (j is String) {
      if (j.trim().isEmpty) return null;
      try {
        j = jsonDecode(j);
      } on FormatException {
        return null;
      }
    }
    if (j is! Map || j.isEmpty) return null;
    final m = {for (final e in j.entries) e.key.toString(): e.value};
    return {for (final w in _days) w: _day(m['$w'] ?? (w == 0 ? m['7'] : null))};
  }

  static List<SsTimeRange> _day(Object? d) {
    if (d is List) return _ranges(d);
    if (d is Map) {
      final closed = d['closed'];
      if (closed != null && (closed.toString() == '1' || closed.toString() == 'true')) return [];
      final r = d['ranges'];
      if (r is List) return _ranges(r);
      if (r is Map) {
        final keys = r.keys.toList()..sort((a, b) => (int.tryParse('$a') ?? 0).compareTo(int.tryParse('$b') ?? 0));
        return _ranges([for (final k in keys) r[k]]);
      }
    }
    return [];
  }

  static List<SsTimeRange> _ranges(List<Object?> list) => [
    for (final r in list)
      if (r is Map) SsTimeRange.fromJson(r),
  ].where((r) => !r.isEmpty).toList();

  /// Faixas por dia → `{"0": [{"start": "07:00", "end": "12:00"}], …, "6": []}`, com as 7 chaves (dia ausente = `[]`)
  /// e sem as faixas de início e fim vazios (o mesmo que o `Ss::WeeklyHoursComponent.parse` do web devolve).
  static Map<String, List<Map<String, String>>> toJson(Map<int, List<SsTimeRange>> map) => {
    for (final w in _days)
      '$w': [
        for (final r in map[w] ?? const <SsTimeRange>[])
          if (!r.isEmpty) r.toJson(),
      ],
  };

  /// Resumo curto: dias seguidos (na ordem da tela) com as mesmas faixas viram um grupo ("Seg–Sex 07:00–12:00,
  /// 14:00–18:00"), grupos separados por " · ", dia fechado não entra, tudo fechado = "Fechado todos os dias" e `null`
  /// = `null` (o app diz "Horário não cadastrado"). A mesma regra do `Ss::WeeklyHoursComponent.summary` do web.
  static String? summary(
    Map<int, List<SsTimeRange>>? map,
    SsStrings s, {
    int firstDay = 1,
    SsWeeklyHoursStrings? strings,
  }) {
    if (map == null) return null;
    final short = [for (final w in _days) _short(s, w)];
    final grupos = <({int from, int to, List<SsTimeRange> ranges})>[];
    int? ultimo; // índice do grupo que ainda pode crescer
    for (final w in order(firstDay)) {
      final ranges = [...?map[w]]..removeWhere((r) => r.isEmpty);
      if (ranges.isEmpty) {
        ultimo = null;
      } else if (ultimo != null && _iguais(grupos[ultimo].ranges, ranges)) {
        final g = grupos[ultimo];
        grupos[ultimo] = (from: g.from, to: w, ranges: g.ranges);
      } else {
        grupos.add((from: w, to: w, ranges: ranges));
        ultimo = grupos.length - 1;
      }
    }
    if (grupos.isEmpty) return (strings ?? s.weeklyHours).allClosed;
    return grupos
        .map((g) {
          final dias = g.from == g.to ? short[g.from] : '${short[g.from]}–${short[g.to]}';
          return '$dias ${g.ranges.map((r) => '${r.start}–${r.end}').join(', ')}';
        })
        .join(' · ');
  }

  static bool _iguais(List<SsTimeRange> a, List<SsTimeRange> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  // weekdaysShort e weekdaysLong do SsStrings começam na segunda.
  static String _short(SsStrings s, int w) => _cap(s.weekdaysShort[(w + 6) % 7]);
  static String _long(SsStrings s, int w) => _cap(s.weekdaysLong[(w + 6) % 7]);
  static String _cap(String t) => t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);

  List<SsTimeRange> _of(int w) => value?[w] ?? const [];

  void _emit(int w, List<SsTimeRange> ranges) {
    onChanged({
      for (final d in _days) d: d == w ? ranges : [..._of(d)],
    });
  }

  void _toggle(int w, bool open) {
    if (!open) return _emit(w, const []);
    if (_of(w).isNotEmpty) return;
    final dias = order(firstDay);
    for (var i = dias.indexOf(w) - 1; i >= 0; i--) {
      final prev = _of(dias[i]);
      if (prev.isNotEmpty) return _emit(w, [...prev]);
    }
    _emit(w, const [SsTimeRange.empty]);
  }

  @override
  Widget build(BuildContext context) {
    final s = SsStrings.of(context);
    final t = strings ?? s.weeklyHours;
    final d = SsDensity.of(context);
    final dias = order(firstDay % 7);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: legend ?? t.legend,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (legend != null) ExcludeSemantics(child: SsFieldLabel(legend!)),
          for (final (i, w) in dias.indexed) ...[
            if (i > 0) SsDivider(height: d.space(8)),
            _Dia(
              nome: _long(s, w),
              ranges: _of(w),
              erro: errors[w],
              enabled: enabled,
              t: t,
              onToggle: (open) => _toggle(w, open),
              onRanges: (r) => _emit(w, r),
            ),
          ],
        ],
      ),
    );
  }
}

class _Dia extends StatelessWidget {
  const _Dia({
    required this.nome,
    required this.ranges,
    required this.erro,
    required this.enabled,
    required this.t,
    required this.onToggle,
    required this.onRanges,
  });

  final String nome;
  final List<SsTimeRange> ranges;
  final String? erro;
  final bool enabled;
  final SsWeeklyHoursStrings t;
  final ValueChanged<bool> onToggle;
  final ValueChanged<List<SsTimeRange>> onRanges;

  bool get _open => ranges.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final gap = d.space(8);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: d.space(4)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: d.minTarget),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    nome,
                    style: TextStyle(
                      color: erro != null ? c.dangerText : (_open ? c.ink : c.ink2),
                      fontWeight: FontWeight.w700,
                      fontSize: d.font(AppType.body),
                    ),
                  ),
                ),
                if (!_open) ...[
                  Text(
                    t.closed,
                    style: TextStyle(color: c.muted, fontSize: d.font(AppType.detail)),
                  ),
                  SizedBox(width: gap),
                ],
                SsSwitch(value: _open, onChanged: enabled ? onToggle : null, semanticLabel: t.openDayFor(nome)),
              ],
            ),
          ),
          if (_open) ...[
            for (final (i, r) in ranges.indexed)
              Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : gap),
                child: Row(
                  children: [
                    Expanded(
                      child: _Hora(
                        value: r.start,
                        label: '${t.opens}, $nome',
                        erro: erro != null,
                        enabled: enabled,
                        onChanged: (v) => onRanges([...ranges]..[i] = r.copyWith(start: v)),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: gap),
                      child: ExcludeSemantics(
                        child: Text(
                          '–',
                          style: TextStyle(color: c.muted, fontSize: d.font(AppType.body)),
                        ),
                      ),
                    ),
                    Expanded(
                      child: _Hora(
                        value: r.end,
                        label: '${t.closes}, $nome',
                        erro: erro != null,
                        enabled: enabled,
                        onChanged: (v) => onRanges([...ranges]..[i] = r.copyWith(end: v)),
                      ),
                    ),
                    SsIconButton(
                      icon: Icons.close_rounded,
                      tooltip: t.remove,
                      onPressed: enabled ? () => onRanges([...ranges]..removeAt(i)) : null,
                    ),
                  ],
                ),
              ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: SsButton.text(
                label: t.add,
                icon: Icons.add_rounded,
                small: true,
                onPressed: enabled ? () => onRanges([...ranges, SsTimeRange.empty]) : null,
              ),
            ),
          ],
          if (erro != null)
            Padding(
              padding: EdgeInsets.only(top: d.space(4), bottom: d.space(4)),
              child: Semantics(
                liveRegion: true,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.error_outline_rounded, size: d.iconSize, color: c.dangerText),
                    SizedBox(width: d.space(6)),
                    Expanded(
                      child: Text(
                        erro!,
                        style: TextStyle(
                          color: c.dangerText,
                          fontWeight: FontWeight.w600,
                          fontSize: d.font(AppType.detail),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Campo de hora compacto (o do [SsTimeField] sem o ícone, para caber dois numa linha a 360 px): "07:00" em DM Mono
/// ou "--:--" vazio; o toque abre o [showSsTimePicker] (24 h).
class _Hora extends StatelessWidget {
  const _Hora({
    required this.value,
    required this.label,
    required this.erro,
    required this.enabled,
    required this.onChanged,
  });

  final String value, label;
  final bool erro, enabled;
  final ValueChanged<String> onChanged;

  TimeOfDay? get _time {
    final m = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(value);
    if (m == null) return null;
    final h = int.parse(m.group(1)!), min = int.parse(m.group(2)!);
    return h < 24 && min < 60 ? TimeOfDay(hour: h, minute: min) : null;
  }

  Future<void> _abrir(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final r = await showSsTimePicker(context, initialTime: _time ?? const TimeOfDay(hour: 8, minute: 0));
    if (r != null) onChanged(SsTimeField.format(r));
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final vazio = value.isEmpty;
    return SsTapTarget(
      semantics: true,
      minSize: Size(0, d.minTarget),
      child: Semantics(
        button: true,
        enabled: enabled,
        label: label,
        value: vazio ? SsStrings.of(context).noTime : value,
        excludeSemantics: true,
        child: SsPressable(
          enabled: enabled,
          onTap: enabled ? () => _abrir(context) : null,
          child: AnimatedContainer(
            duration: reduceMotion(context) ? Duration.zero : SsMotion.fast,
            height: d.fieldHeight,
            padding: EdgeInsets.symmetric(horizontal: d.space(8)),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: enabled ? c.field : c.fieldOff,
              borderRadius: BorderRadius.circular(d.radiusField),
              border: erro ? Border.all(color: c.danger.withValues(alpha: .55), width: 2) : null,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                vazio ? '--:--' : value,
                maxLines: 1,
                style: AppTheme.number(context, size: d.font(AppType.body), color: vazio || !enabled ? c.muted : c.ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
