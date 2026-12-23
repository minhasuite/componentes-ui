// v1.106.0 (minha-eva-app#18): botões de arrastar por aviso na central de notificações
// (SsNotificationItem(swipeActions:)). Arrastar para a esquerda abre a linha com os botões do aviso, a ação sai só
// no toque, cada botão é ação personalizada do leitor de tela, o Arquivar da central vira o último botão, e sem a
// lista nada muda.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child) => MaterialApp(
  theme: AppTheme.light,
  locale: const Locale('pt', 'BR'),
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  home: Scaffold(body: child),
);

class _Registro {
  final abriu = <String>[];
  final calou = <String>[];
  final arquivou = <String>[];
  final leu = <String>[];
  final tocou = <String>[];
}

SsNotificationItem _aviso(_Registro r, {String id = '1', bool botoes = true, bool read = true}) => SsNotificationItem(
  id: id,
  title: 'Conta de luz vence amanhã $id',
  body: r'R$ 230,00 · Meu Financeiro',
  read: read,
  swipeActions: botoes
      ? [
          SsSwipeSide(
            icon: Icons.open_in_new_rounded,
            label: 'Abrir',
            color: AppColors.success,
            onTrigger: () => r.abriu.add(id),
          ),
          SsSwipeSide(
            icon: Icons.notifications_off_outlined,
            label: 'Calar assunto',
            color: AppColors.aquecFg,
            onTrigger: () => r.calou.add(id),
          ),
        ]
      : null,
);

Widget _central(_Registro r, List<SsNotificationItem> itens, {bool arquivar = false, bool ler = false}) =>
    SsNotificationCenter(
      load: (_) async => SsNotificationPage(itens),
      markRead: ler ? (id) async => r.leu.add(id) : null,
      archive: arquivar ? (id) async => r.arquivou.add(id) : null,
      onOpen: (n) => r.tocou.add(n.id),
      showHeader: false,
      groupByDay: false,
    );

Future<void> _abrir(WidgetTester t, String titulo) async {
  await t.drag(find.text(titulo), const Offset(-400, 0));
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('versão 1.107.0; seção no README, linha em Versões, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.107.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.107.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.106.0: botões de arrastar por aviso na central'));
    expect(readme, contains('- `v1.106.0` ('));
    expect(readme, contains('ref: v1.107.0'));
    expect(readme.indexOf('## v1.106.0'), lessThan(readme.indexOf('## v1.105.0')));
    expect(File('../paridade.yml').readAsStringSync(), contains('v1.106.0: sem par novo'));
    expect(File('test/catalogo.dart').readAsStringSync(), contains('comV11060('));
  });

  test('swipeActions entra no copyWith', () {
    final r = _Registro();
    expect(_aviso(r).copyWith(read: false).swipeActions!.map((b) => b.label), ['Abrir', 'Calar assunto']);
    expect(_aviso(r, botoes: false).swipeActions, isNull);
  });

  testWidgets('arrastar abre a linha com os botões, nada dispara no gesto e o toque no botão roda a ação', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(_central(r, [_aviso(r)])));
    await t.pumpAndSettle();
    expect(find.text('Calar assunto'), findsNothing);
    await _abrir(t, 'Conta de luz vence amanhã 1');
    expect(find.text('Abrir'), findsOneWidget);
    expect(find.text('Calar assunto'), findsOneWidget);
    expect(r.abriu, isEmpty);
    expect(r.calou, isEmpty);
    expect(r.tocou, isEmpty);
    // A ordem da lista: Abrir à esquerda de Calar assunto.
    expect(t.getCenter(find.text('Abrir')).dx, lessThan(t.getCenter(find.text('Calar assunto')).dx));
    await t.tap(find.text('Calar assunto'));
    await t.pumpAndSettle();
    expect(r.calou, ['1']);
    expect(r.tocou, isEmpty);
    // O aviso continua na lista e a linha fechou.
    expect(find.text('Conta de luz vence amanhã 1'), findsOneWidget);
    expect(find.text('Calar assunto'), findsNothing);
  });

  testWidgets('rótulo de duas palavras quebra em duas linhas no botão, sem reticências', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(_central(r, [_aviso(r)])));
    await t.pumpAndSettle();
    await _abrir(t, 'Conta de luz vence amanhã 1');
    final p = t.renderObject<RenderParagraph>(find.text('Calar assunto'));
    expect(p.didExceedMaxLines, isFalse);
    expect(t.getSize(find.text('Calar assunto')).width, lessThanOrEqualTo(SsSwipeAction.actionWidth));
  });

  testWidgets('leitor de tela: uma ação personalizada por rótulo', (t) async {
    final h = t.ensureSemantics();
    final r = _Registro();
    await t.pumpWidget(_app(_central(r, [_aviso(r)])));
    await t.pumpAndSettle();
    final node = t.getSemantics(find.byType(SsSwipeAction));
    final ids = node.getSemanticsData().customSemanticsActionIds!;
    final rotulos = ids.map((i) => CustomSemanticsAction.getAction(i)!.label).toList();
    expect(rotulos, containsAll(['Abrir', 'Calar assunto']));
    final abrir = ids.firstWhere((i) => CustomSemanticsAction.getAction(i)!.label == 'Abrir');
    node.owner!.performAction(node.id, SemanticsAction.customAction, abrir);
    await t.pumpAndSettle();
    expect(r.abriu, ['1']);
    h.dispose();
  });

  testWidgets('com archive, o Arquivar vira o último botão; o marcar lida da direita continua', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(_central(r, [_aviso(r, read: false)], arquivar: true, ler: true)));
    await t.pumpAndSettle();
    await _abrir(t, 'Conta de luz vence amanhã 1');
    final xs = ['Abrir', 'Calar assunto', 'Arquivar'].map((l) => t.getCenter(find.text(l)).dx).toList();
    expect(xs[0], lessThan(xs[1]));
    expect(xs[1], lessThan(xs[2]));
    await t.tap(find.text('Arquivar'));
    // O toast do arquivar fica de pé um tempo: anda o relógio em vez de esperar assentar.
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(r.arquivou, ['1']);
    expect(find.text('Conta de luz vence amanhã 1'), findsNothing);

    // Outro aviso: arrastar para a direita marca lida.
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
    await t.pumpWidget(_app(_central(r, [_aviso(r, id: '2', read: false)], arquivar: true, ler: true)));
    await t.pumpAndSettle();
    await t.drag(find.text('Conta de luz vence amanhã 2'), const Offset(500, 0));
    await t.pumpAndSettle();
    expect(r.leu, ['2']);
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('sem a lista nada muda: archive continua o arrastar de ação única', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(_central(r, [_aviso(r, botoes: false)], arquivar: true)));
    await t.pumpAndSettle();
    expect(t.widget<SsSwipeAction>(find.byType(SsSwipeAction)).endActions, isNull);
    expect(t.widget<SsSwipeAction>(find.byType(SsSwipeAction)).end, isNotNull);
    await t.drag(find.text('Conta de luz vence amanhã 1'), const Offset(-600, 0));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(r.arquivou, ['1']);
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('controller.replace troca o aviso carregado sem reler (os botões acompanham)', (t) async {
    final r = _Registro();
    final ctl = SsNotificationCenterController();
    var leituras = 0;
    await t.pumpWidget(
      _app(
        SsNotificationCenter(
          controller: ctl,
          load: (_) async {
            leituras++;
            return SsNotificationPage([_aviso(r)]);
          },
          showHeader: false,
          groupByDay: false,
        ),
      ),
    );
    await t.pumpAndSettle();
    ctl.replace(
      SsNotificationItem(
        id: '1',
        title: 'Conta de luz vence amanhã 1',
        read: true,
        swipeActions: [
          SsSwipeSide(icon: Icons.thumb_down_outlined, label: 'Não útil', color: AppColors.danger, onTrigger: () {}),
        ],
      ),
    );
    // Aviso que não está carregado: nada muda.
    ctl.replace(const SsNotificationItem(id: 'x', title: 'Outro'));
    await t.pumpAndSettle();
    expect(leituras, 1);
    expect(find.text('Outro'), findsNothing);
    await _abrir(t, 'Conta de luz vence amanhã 1');
    expect(find.text('Não útil'), findsOneWidget);
    expect(find.text('Calar assunto'), findsNothing);
  });

  testWidgets('sem lista, sem archive e lida: sem arrastar', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(_central(r, [_aviso(r, botoes: false)])));
    await t.pumpAndSettle();
    expect(find.byType(SsSwipeAction), findsNothing);
  });
}
