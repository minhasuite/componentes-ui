// v1.87.0 (minhasuite/issues#324): o horário por dia da semana (SsWeeklyHours, SsTimeRange). Linha por dia na ordem
// da tela, abrir um dia copia as faixas do dia aberto anterior, fechar zera, adicionar e tirar faixa (tirar a última
// fecha), o erro sai embaixo do dia certo, fromJson/toJson/summary com a mesma regra do web, e cabe a 360 px com
// texto 1,6× sem estouro.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:componentes_ui/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

const _manha = SsTimeRange(start: '07:00', end: '12:00');
const _tarde = SsTimeRange(start: '14:00', end: '18:00');
const _sab = SsTimeRange(start: '08:00', end: '12:00');

Map<int, List<SsTimeRange>> get _comercial => {
  0: const [],
  for (final w in [1, 2, 3, 4, 5]) w: const [_manha, _tarde],
  6: const [_sab],
};

Widget _app(Widget child, {ThemeData? theme, Locale locale = const Locale('pt', 'BR'), double scale = 1}) =>
    MaterialApp(
      theme: theme ?? AppTheme.light,
      locale: locale,
      supportedLocales: SsStrings.supportedLocales,
      localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: child),
      ),
    );

/// O SsWeeklyHours controlado num StatefulBuilder: guarda o que vier do onChanged.
Widget _vivo(
  Map<int, List<SsTimeRange>>? inicial,
  List<Map<int, List<SsTimeRange>>> saidas, {
  Map<int, String> errors = const {},
}) {
  var v = inicial;
  return StatefulBuilder(
    builder: (context, set) => SsWeeklyHours(
      value: v,
      errors: errors,
      onChanged: (n) {
        saidas.add(n);
        set(() => v = n);
      },
    ),
  );
}

Future<void> _tela(WidgetTester t, Size s) async {
  t.view.physicalSize = s * 2;
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('SsTimeRange', () {
    test('==, hashCode, toJson, fromJson normaliza a hora', () {
      expect(const SsTimeRange(start: '07:00', end: '12:00'), _manha);
      expect(const SsTimeRange(start: '07:00', end: '12:00').hashCode, _manha.hashCode);
      expect(_manha == _tarde, isFalse);
      expect(_manha.toJson(), {'start': '07:00', 'end': '12:00'});
      expect(
        SsTimeRange.fromJson({'start': '7:00', 'end': '18:30:00'}),
        const SsTimeRange(start: '07:00', end: '18:30'),
      );
      expect(SsTimeRange.fromJson({'start': null}), SsTimeRange.empty);
      expect(SsTimeRange.empty.isEmpty, isTrue);
    });
  });

  group('fromJson / toJson', () {
    test('formato do web, dia ausente = [], faixa vazia sai, um lado só fica', () {
      final v = SsWeeklyHours.fromJson({
        '1': [
          {'start': '07:00', 'end': '12:00'},
          {'start': '', 'end': ''},
          {'start': '14:00', 'end': ''},
        ],
        '6': [
          {'start': '18:00', 'end': '02:00'},
        ],
        '0': <Object>[],
      })!;
      expect(v.keys.toList()..sort(), [0, 1, 2, 3, 4, 5, 6]);
      expect(v[1], [_manha, const SsTimeRange(start: '14:00', end: '')]);
      expect(v[6], [const SsTimeRange(start: '18:00', end: '02:00')]);
      expect(v[3], isEmpty);
      expect(v[0], isEmpty);
    });

    test('tolerante: null, vazio, texto que não é JSON e lista → null; texto JSON e chave inteira valem', () {
      for (final x in [null, '', 'não é json', <Object>[], <String, Object>{}, 42]) {
        expect(SsWeeklyHours.fromJson(x), isNull, reason: '$x');
      }
      expect(SsWeeklyHours.fromJson('{"1":[{"start":"07:00","end":"12:00"}]}')![1], [_manha]);
      expect(SsWeeklyHours.fromJson({1: 'errado'})![1], isEmpty);
      // Dia no formato do POST do web (closed + ranges).
      final post = SsWeeklyHours.fromJson({
        '2': {
          'closed': '1',
          'ranges': [
            {'start': '07:00', 'end': '12:00'},
          ],
        },
        '3': {
          'closed': '0',
          'ranges': [
            {'start': '07:00', 'end': '12:00'},
          ],
        },
      })!;
      expect(post[2], isEmpty);
      expect(post[3], [_manha]);
    });

    test('toJson: 7 chaves, sem faixa vazia, e volta igual pelo fromJson', () {
      final j = SsWeeklyHours.toJson({
        1: const [_manha, SsTimeRange.empty],
        6: const [_sab],
      });
      expect(j.keys, ['0', '1', '2', '3', '4', '5', '6']);
      expect(j['1'], [
        {'start': '07:00', 'end': '12:00'},
      ]);
      expect(j['0'], isEmpty);
      expect(SsWeeklyHours.fromJson(SsWeeklyHours.toJson(_comercial)), _comercial);
    });
  });

  group('summary (a mesma regra do ss_weekly_hours_summary)', () {
    test('pt', () {
      final s = SsStrings.pt;
      final segSab = {
        for (var w = 0; w < 7; w++) w: w == 0 ? <SsTimeRange>[] : const [SsTimeRange(start: '07:00', end: '20:00')],
      };
      expect(SsWeeklyHours.summary(segSab, s), 'Seg–Sáb 07:00–20:00');
      expect(SsWeeklyHours.summary(_comercial, s), 'Seg–Sex 07:00–12:00, 14:00–18:00 · Sáb 08:00–12:00');
      expect(
        SsWeeklyHours.summary({
          1: const [_sab],
          3: const [_sab],
          5: const [_sab],
        }, s),
        'Seg 08:00–12:00 · Qua 08:00–12:00 · Sex 08:00–12:00',
      );
      final todos = {
        for (var w = 0; w < 7; w++) w: const [SsTimeRange(start: '00:00', end: '23:59')],
      };
      expect(SsWeeklyHours.summary(todos, s), 'Seg–Dom 00:00–23:59');
      expect(SsWeeklyHours.summary(todos, s, firstDay: 0), 'Dom–Sáb 00:00–23:59');
      expect(SsWeeklyHours.summary({for (var w = 0; w < 7; w++) w: <SsTimeRange>[]}, s), 'Fechado todos os dias');
      expect(SsWeeklyHours.summary(null, s), isNull);
      expect(
        SsWeeklyHours.summary({
          5: const [SsTimeRange(start: '18:00', end: '02:00')],
        }, s),
        'Sex 18:00–02:00',
      );
    });

    test('en e es', () {
      expect(SsWeeklyHours.summary(_comercial, SsStrings.en), 'Mon–Fri 07:00–12:00, 14:00–18:00 · Sat 08:00–12:00');
      expect(SsWeeklyHours.summary({0: const []}, SsStrings.en), 'Closed every day');
      expect(SsWeeklyHours.summary({0: const []}, SsStrings.es), 'Cerrado todos los días');
      expect(
        SsWeeklyHours.summary({
          1: const [_manha],
          2: const [_manha],
        }, SsStrings.es),
        'Lun–Mar 07:00–12:00',
      );
      expect(SsStrings.pt.weeklyHours.add, 'Adicionar faixa');
      expect(SsStrings.en.weeklyHours.closed, 'Closed');
    });
  });

  group('SsWeeklyHours', () {
    testWidgets('linha por dia na ordem da tela, faixas, Fechado e semântica', (t) async {
      await _tela(t, const Size(420, 2000));
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(SsWeeklyHours(value: _comercial, onChanged: (_) {})));
      await t.pumpAndSettle();
      final seg = t.getTopLeft(find.text('Segunda')).dy;
      final dom = t.getTopLeft(find.text('Domingo')).dy;
      expect(seg, lessThan(dom));
      expect(t.getTopLeft(find.text('Sábado')).dy, lessThan(dom));
      expect(find.text('07:00'), findsNWidgets(5));
      expect(find.text('08:00'), findsOneWidget);
      expect(find.text('Fechado'), findsOneWidget);
      expect(find.byType(SsSwitch), findsNWidgets(7));
      expect(find.text('Adicionar faixa'), findsNWidgets(6));
      expect(find.bySemanticsLabel('Abre, Segunda'), findsNWidgets(2));
      expect(find.bySemanticsLabel('Fecha, Sábado'), findsOneWidget);
      expect(find.bySemanticsLabel('Domingo: aberto'), findsOneWidget);
      h.dispose();
    });

    testWidgets('null (não cadastrado): tudo fechado; firstDay 0 começa no domingo', (t) async {
      await _tela(t, const Size(420, 2000));
      await t.pumpWidget(_app(SsWeeklyHours(value: null, firstDay: 0, onChanged: (_) {})));
      await t.pumpAndSettle();
      expect(find.text('Fechado'), findsNWidgets(7));
      expect(t.getTopLeft(find.text('Domingo')).dy, lessThan(t.getTopLeft(find.text('Segunda')).dy));
    });

    testWidgets('abrir um dia copia as faixas do dia aberto anterior; fechar zera', (t) async {
      await _tela(t, const Size(420, 2000));
      final saidas = <Map<int, List<SsTimeRange>>>[];
      await t.pumpWidget(_app(_vivo(_comercial, saidas)));
      await t.pumpAndSettle();
      // Domingo é o último na tela: abre com as faixas do sábado.
      await t.tap(find.byType(SsSwitch).last);
      await t.pumpAndSettle();
      expect(saidas.last[0], [_sab]);
      expect(saidas.last.keys.length, 7);
      expect(find.text('Fechado'), findsNothing);
      // Fechar a segunda zera as faixas dela.
      await t.tap(find.byType(SsSwitch).first);
      await t.pumpAndSettle();
      expect(saidas.last[1], isEmpty);
      // Reabrir a segunda (a primeira da tela, sem dia anterior): uma faixa vazia.
      await t.tap(find.byType(SsSwitch).first);
      await t.pumpAndSettle();
      expect(saidas.last[1], [SsTimeRange.empty]);
      expect(find.text('--:--'), findsNWidgets(2));
    });

    testWidgets('adicionar faixa; tirar faixa; tirar a última fecha o dia', (t) async {
      await _tela(t, const Size(420, 2000));
      final saidas = <Map<int, List<SsTimeRange>>>[];
      await t.pumpWidget(
        _app(
          _vivo({
            6: const [_sab],
          }, saidas),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Adicionar faixa'));
      await t.pumpAndSettle();
      expect(saidas.last[6], [_sab, SsTimeRange.empty]);
      await t.tap(find.ssTooltip('Tirar faixa').first);
      await t.pumpAndSettle();
      expect(saidas.last[6], [SsTimeRange.empty]);
      await t.tap(find.ssTooltip('Tirar faixa'));
      await t.pumpAndSettle();
      expect(saidas.last[6], isEmpty);
      expect(find.text('Fechado'), findsNWidgets(7));
    });

    testWidgets('erro embaixo do dia certo, no tom de erro', (t) async {
      await _tela(t, const Size(420, 2000));
      await t.pumpWidget(
        _app(SsWeeklyHours(value: _comercial, onChanged: (_) {}, errors: const {6: 'Fecha antes de abrir'})),
      );
      await t.pumpAndSettle();
      final erro = find.text('Fecha antes de abrir');
      expect(erro, findsOneWidget);
      final y = t.getTopLeft(erro).dy;
      expect(y, greaterThan(t.getTopLeft(find.text('Sábado')).dy));
      expect(y, lessThan(t.getTopLeft(find.text('Domingo')).dy));
      final ctx = t.element(erro);
      expect(t.widget<Text>(erro).style?.color, SsColors.of(ctx).dangerText);
    });

    testWidgets('desligado: nada muda', (t) async {
      await _tela(t, const Size(420, 2000));
      final saidas = <Map<int, List<SsTimeRange>>>[];
      await t.pumpWidget(_app(SsWeeklyHours(value: _comercial, enabled: false, onChanged: saidas.add)));
      await t.pumpAndSettle();
      await t.tap(find.byType(SsSwitch).first, warnIfMissed: false);
      await t.tap(find.text('Adicionar faixa').first, warnIfMissed: false);
      await t.pumpAndSettle();
      expect(saidas, isEmpty);
    });

    testWidgets('en: textos do idioma', (t) async {
      await _tela(t, const Size(420, 2000));
      await t.pumpWidget(
        _app(
          SsWeeklyHours(value: _comercial, onChanged: (_) {}),
          locale: const Locale('en'),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Monday'), findsOneWidget);
      expect(find.text('Closed'), findsOneWidget);
      expect(find.text('Add hours'), findsNWidgets(6));
    });

    for (final theme in [AppTheme.light, AppTheme.dark]) {
      testWidgets('360 px com texto 1,6×: sem estouro e acessibilidade', (t) async {
        await _tela(t, const Size(360, 1800));
        await t.pumpWidget(
          _app(
            SsWeeklyHours(value: _comercial, onChanged: (_) {}, errors: const {6: 'Fecha antes de abrir'}),
            theme: theme,
            scale: 1.6,
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await ssA11yAudit(t);
      });
    }
  });

  test('versão 1.104.0; seção no README, linha em Versões, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.104.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.104.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.87.0: horário por dia da semana'));
    expect(readme, contains('- `v1.87.0` ('));
    expect(File('../paridade.yml').readAsStringSync(), contains('SsWeeklyHours: "Ss::WeeklyHoursComponent"'));
    final cat = File('test/catalogo_v1870.dart').readAsStringSync();
    for (final e in ["'ss-weekly-hours'", "'comercial'", "'fechado-domingo'", "'com-erro'", "'nao-cadastrado'"]) {
      expect(cat, contains(e));
    }
  });
}
