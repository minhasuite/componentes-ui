// v1.110.0 (minhasuite/issues#373): o modo arrastar com ações da central (SsNotificationCenter(swipeActions: true)).
// Na caixa de entrada, arrastar para a esquerda abre Lida (só não lido), Silenciar (só com onMute) e Arquivar (na
// borda), a linha fica aberta e nada dispara pelo gesto; nas arquivadas, Desarquivar. Desligado por padrão: sem o
// parâmetro, a central é a de antes.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {bool reduzir = false}) => MaterialApp(
  theme: AppTheme.light,
  locale: const Locale('pt', 'BR'),
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduzir),
      child: Scaffold(body: child),
    ),
  ),
);

class _Registro {
  final leu = <String>[];
  final calou = <String>[];
  final arquivou = <String>[];
  final desarquivou = <String>[];
  final tocou = <String>[];
}

SsNotificationItem _aviso(_Registro r, {String id = '1', bool read = false, bool calar = true}) => SsNotificationItem(
  id: id,
  title: 'Porta da frente aberta $id',
  body: 'Entrada · há 5 min',
  read: read,
  onMute: calar ? () => r.calou.add(id) : null,
);

Widget _central(
  _Registro r,
  List<SsNotificationItem> itens, {
  bool swipe = true,
  bool arquivar = true,
  bool arquivadas = false,
  bool falhaDesarquivar = false,
}) => SsNotificationCenter(
  load: (_) async => SsNotificationPage(itens),
  loadArchived: arquivadas ? (_) async => SsNotificationPage(itens) : null,
  initialView: arquivadas ? SsNotificationView.archived : SsNotificationView.inbox,
  markRead: (id) async => r.leu.add(id),
  archive: arquivar ? (id) async => r.arquivou.add(id) : null,
  unarchive: (id) async {
    if (falhaDesarquivar) throw Exception('sem rede');
    r.desarquivou.add(id);
  },
  onOpen: (n) => r.tocou.add(n.id),
  showHeader: false,
  groupByDay: false,
  swipeActions: swipe,
);

/// O botão do arrasto (rótulo em até duas linhas), não o "Silenciar" de baixo do aviso.
Finder _botao(String rotulo) => find.byWidgetPredicate((w) => w is Text && w.data == rotulo && w.maxLines == 2);

Future<void> _abrir(WidgetTester t, String titulo) async {
  await t.drag(find.text(titulo), const Offset(-400, 0));
  await t.pumpAndSettle();
}

Future<void> _anda(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('versão 1.114.0; seção no README, linha em Versões, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.114.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.114.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.110.0: o arrastar com ações na central de notificações'));
    expect(readme, contains('- `v1.110.0` ('));
    expect(readme, contains('ref: v1.114.0'));
    expect(readme.indexOf('## v1.110.0'), lessThan(readme.indexOf('## v1.109.0')));
    expect(File('../paridade.yml').readAsStringSync(), contains('v1.110.0: sem par novo'));
    expect(File('test/catalogo.dart').readAsStringSync(), contains('comV11100('));
  });

  test('o rótulo curto Lida nos três idiomas', () {
    expect(SsStrings.pt.notifSwipeRead, 'Lida');
    expect(SsStrings.en.notifSwipeRead, 'Read');
    expect(SsStrings.es.notifSwipeRead, 'Leída');
    expect(SsStrings.pt.copyWith(notifSwipeRead: 'Lido').notifSwipeRead, 'Lido');
  });

  testWidgets('desligado por padrão: o arrastar de ação única de antes (end:, sem endActions:)', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(_central(r, [_aviso(r)], swipe: false)));
    await t.pumpAndSettle();
    final w = t.widget<SsSwipeAction>(find.byType(SsSwipeAction));
    expect(w.endActions, isNull);
    expect(w.end!.label, 'Arquivar');
    expect(w.start!.label, 'Marcar como lida');
    expect(const SsNotificationCenter(load: _vazio).swipeActions, isFalse);
  });

  testWidgets('ligado: Lida, Silenciar e Arquivar nessa ordem, Arquivar na borda, e a linha fica aberta', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(_central(r, [_aviso(r)])));
    await t.pumpAndSettle();
    final w = t.widget<SsSwipeAction>(find.byType(SsSwipeAction));
    expect(w.end, isNull);
    expect(w.endActions!.map((b) => b.label), ['Lida', 'Silenciar', 'Arquivar']);
    expect(w.start!.label, 'Marcar como lida');
    await _abrir(t, 'Porta da frente aberta 1');
    final xs = ['Lida', 'Silenciar', 'Arquivar'].map((l) => t.getCenter(_botao(l)).dx).toList();
    expect(xs[0], lessThan(xs[1]));
    expect(xs[1], lessThan(xs[2]));
    // Passar da largura aberta não dispara nada.
    await t.drag(find.text('Porta da frente aberta 1'), const Offset(-600, 0));
    await t.pumpAndSettle();
    expect(r.arquivou, isEmpty);
    expect(r.leu, isEmpty);
    expect(r.calou, isEmpty);
  });

  testWidgets('aviso já lido não mostra Lida; sem onMute, sem Silenciar', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(_central(r, [_aviso(r, read: true, calar: false)])));
    await t.pumpAndSettle();
    final w = t.widget<SsSwipeAction>(find.byType(SsSwipeAction));
    expect(w.endActions!.map((b) => b.label), ['Arquivar']);
    expect(w.start, isNull);
  });

  testWidgets('o muteLabel do aviso vira o rótulo do Silenciar', (t) async {
    final r = _Registro();
    final item = SsNotificationItem(id: '1', title: 'Porta', onMute: () {}, muteLabel: 'Calar porta');
    await t.pumpWidget(_app(_central(r, [item])));
    await t.pumpAndSettle();
    final w = t.widget<SsSwipeAction>(find.byType(SsSwipeAction));
    expect(w.endActions!.map((b) => b.label), ['Lida', 'Calar porta', 'Arquivar']);
  });

  testWidgets('tocar em Lida marca como lida e fecha a linha', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(_central(r, [_aviso(r)])));
    await t.pumpAndSettle();
    await _abrir(t, 'Porta da frente aberta 1');
    await t.tap(_botao('Lida'));
    await t.pumpAndSettle();
    expect(r.leu, ['1']);
    expect(_botao('Lida'), findsNothing);
    expect(find.text('Porta da frente aberta 1'), findsOneWidget);
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('tocar em Silenciar chama o onMute do aviso', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(_central(r, [_aviso(r)])));
    await t.pumpAndSettle();
    await _abrir(t, 'Porta da frente aberta 1');
    await t.tap(_botao('Silenciar'));
    await t.pumpAndSettle();
    expect(r.calou, ['1']);
    expect(find.text('Porta da frente aberta 1'), findsOneWidget);
  });

  testWidgets('tocar em Arquivar arquiva com o desfazer de sempre', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(_central(r, [_aviso(r)])));
    await t.pumpAndSettle();
    await _abrir(t, 'Porta da frente aberta 1');
    await t.tap(_botao('Arquivar'));
    await _anda(t);
    expect(r.arquivou, ['1']);
    expect(find.text('Porta da frente aberta 1'), findsNothing);
    expect(find.text('Desfazer'), findsOneWidget);
    await t.tap(find.text('Desfazer'));
    await _anda(t);
    expect(r.desarquivou, ['1']);
    expect(find.text('Porta da frente aberta 1'), findsOneWidget);
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('uma aberta por tela: abrir outra fecha a primeira', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(_central(r, [_aviso(r), _aviso(r, id: '2', calar: false)])));
    await t.pumpAndSettle();
    await _abrir(t, 'Porta da frente aberta 1');
    expect(_botao('Silenciar'), findsOneWidget);
    await _abrir(t, 'Porta da frente aberta 2');
    expect(_botao('Silenciar'), findsNothing);
    expect(_botao('Lida'), findsOneWidget);
  });

  testWidgets('arquivadas: Desarquivar como botão; desarquivar tira da lista, a falha devolve com aviso', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(_central(r, [_aviso(r, read: true)], arquivadas: true)));
    await t.pumpAndSettle();
    final w = t.widget<SsSwipeAction>(find.byType(SsSwipeAction));
    expect(w.end, isNull);
    expect(w.endActions!.map((b) => b.label), ['Desarquivar']);
    await _abrir(t, 'Porta da frente aberta 1');
    await t.tap(_botao('Desarquivar'));
    await _anda(t);
    expect(r.desarquivou, ['1']);
    expect(find.text('Porta da frente aberta 1'), findsNothing);
    await t.pump(const Duration(seconds: 10));

    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(_app(_central(r, [_aviso(r, id: '3', read: true)], arquivadas: true, falhaDesarquivar: true)));
    await t.pumpAndSettle();
    await _abrir(t, 'Porta da frente aberta 3');
    await t.tap(_botao('Desarquivar'));
    await _anda(t);
    expect(find.text('Porta da frente aberta 3'), findsOneWidget);
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('leitor de tela: cada botão é uma ação personalizada que roda a ação', (t) async {
    final h = t.ensureSemantics();
    final r = _Registro();
    await t.pumpWidget(_app(_central(r, [_aviso(r)])));
    await t.pumpAndSettle();
    final node = t.getSemantics(find.byType(SsSwipeAction));
    final ids = node.getSemanticsData().customSemanticsActionIds!;
    final rotulos = ids.map((i) => CustomSemanticsAction.getAction(i)!.label).toList();
    expect(rotulos, containsAll(['Lida', 'Silenciar', 'Arquivar']));
    final calar = ids.firstWhere((i) => CustomSemanticsAction.getAction(i)!.label == 'Silenciar');
    node.owner!.performAction(node.id, SemanticsAction.customAction, calar);
    await t.pumpAndSettle();
    expect(r.calou, ['1']);
    h.dispose();
  });

  testWidgets('reduzir movimento: abre e fecha direto, sem a mola', (t) async {
    final r = _Registro();
    await t.pumpWidget(_app(_central(r, [_aviso(r)]), reduzir: true));
    await t.pumpAndSettle();
    await t.drag(find.text('Porta da frente aberta 1'), const Offset(-400, 0));
    // Um quadro só: já está aberta (sem animação a assentar).
    await t.pump();
    expect(_botao('Arquivar'), findsOneWidget);
    expect(t.hasRunningAnimations, isFalse);
    await t.tap(_botao('Silenciar'));
    await t.pump();
    expect(r.calou, ['1']);
    expect(t.hasRunningAnimations, isFalse);
  });
}

Future<SsNotificationPage> _vazio(int _) async => const SsNotificationPage([]);
