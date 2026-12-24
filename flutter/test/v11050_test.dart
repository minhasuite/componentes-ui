// v1.105.0 (minha-eva-app#16, parte 4 da minhasuite/issues#358): o ✓ de sucesso no SsChatActionCard(successCheck:).
// O Confirmar ocupado que dá certo vira o ✓ que nasce do carregando (SsSuccessCheck da v1.92.0), com a vibração uma
// vez e a área dos botões encolhendo sem pulo; o cartão que já abre confirmado mostra o ✓ parado
// (SsSuccessCheck(done: true)); os outros estados e o padrão desligado ficam como antes; Reduzir movimento mostra
// pronto; o leitor de tela ouve a frase uma vez só.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {bool reduzir = false}) => MaterialApp(
  theme: AppTheme.light,
  locale: const Locale('pt', 'BR'),
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduzir),
    child: child!,
  ),
  home: Scaffold(
    body: ListView(padding: const EdgeInsets.all(16), children: [child]),
  ),
);

Widget _cartao({
  SsChatActionState state = SsChatActionState.pending,
  bool busy = false,
  bool check = true,
  String? result,
}) => SsChatActionCard(
  key: const ValueKey('cartao'),
  title: 'Criar pedido de compra',
  source: 'Meu Gestor',
  expiresLabel: 'Vale até 19/12, 14:30',
  rows: const [('Itens', '3')],
  state: state,
  result: result,
  busy: busy,
  successCheck: check,
  onReview: () {},
  onConfirm: () {},
  onEdit: () {},
  onCancel: () {},
);

/// Os toques do SsHaptics.success (dois lightImpact por sucesso no Android).
List<String> _vibra(WidgetTester t) {
  final v = <String>[];
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') v.add('${call.arguments}');
    return null;
  });
  return v;
}

int _sucessos(List<String> v) => v.where((e) => e.contains('lightImpact')).length ~/ 2;

String _pintor(WidgetTester t) => t
    .widgetList<CustomPaint>(find.descendant(of: find.byType(SsSuccessCheck), matching: find.byType(CustomPaint)))
    .map((c) => c.painter.runtimeType.toString())
    .firstWhere((s) => s != 'Null');

Finder _rotulo(String r) => find.byWidgetPredicate((w) => w is Semantics && w.properties.label == r);

SsSuccessCheck _check(WidgetTester t) => t.widget<SsSuccessCheck>(find.byType(SsSuccessCheck));

void main() {
  group('SsChatActionCard(successCheck: true)', () {
    testWidgets('Confirmar ocupado → confirmado: o ✓ nasce do carregando, anima, vibra uma vez e a altura não pula', (
      t,
    ) async {
      final v = _vibra(t);
      await t.pumpWidget(_app(_cartao()));
      await t.pumpAndSettle();
      await t.pumpWidget(_app(_cartao(busy: true)));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byType(SsSuccessCheck), findsNothing, reason: 'enquanto espera, o carregando é o do botão');
      final antes = t.getSize(find.byType(AnimatedSize)).height;

      // O app marca o confirmado antes de soltar o busy.
      await t.pumpWidget(_app(_cartao(state: SsChatActionState.confirmed, busy: true)));
      expect(find.byType(SsSuccessCheck), findsOneWidget, reason: 'nenhum quadro sem indicador');
      expect(_check(t).loading, isTrue, reason: 'o ✓ monta carregando');
      expect(_check(t).size, 20);
      expect(_check(t).sound, isFalse);
      expect(_pintor(t), '_PassagemPainter');
      expect(find.text('Feito'), findsOneWidget);
      expect(find.text('Confirmar'), findsNothing);
      expect(t.getSize(find.byType(AnimatedSize)).height, closeTo(antes, .5), reason: 'a altura parte da de antes');
      expect(_sucessos(v), 0);

      await t.pump();
      expect(_check(t).loading, isFalse, reason: 'no quadro seguinte o arco fecha');
      await t.pump(const Duration(milliseconds: 100));
      expect(t.binding.hasScheduledFrame, isTrue, reason: 'anima');
      final meio = t.getSize(find.byType(AnimatedSize)).height;
      expect(meio, lessThan(antes));

      await t.pumpWidget(_app(_cartao(state: SsChatActionState.confirmed)));
      await t.pumpAndSettle();
      expect(find.byType(SsSuccessCheck), findsOneWidget);
      expect(t.getSize(find.byType(AnimatedSize)).height, lessThan(meio));
      expect(_sucessos(v), 1, reason: 'vibra uma vez, na conclusão');
    });

    testWidgets('já abre confirmado: ✓ parado (done), sem vibrar; igual ao fim da animação', (t) async {
      final v = _vibra(t);
      await t.pumpWidget(_app(_cartao(state: SsChatActionState.confirmed, result: 'Pedido 12 criado')));
      expect(find.byType(SsSuccessCheck), findsOneWidget);
      expect(_check(t).done, isTrue);
      expect(_pintor(t), '_CheckPainter');
      expect(find.text('Pedido 12 criado'), findsOneWidget);
      await t.pumpAndSettle();
      expect(_sucessos(v), 0);
    });

    testWidgets('SsSuccessCheck(done: true): pronto no 1º quadro, nenhum quadro agendado, sem vibrar nem onDone', (
      t,
    ) async {
      final v = _vibra(t);
      var fim = 0;
      await t.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
          supportedLocales: SsStrings.supportedLocales,
          home: Center(child: SsSuccessCheck(done: true, sound: true, onDone: () => fim++)),
        ),
      );
      await t.pump();
      expect(t.binding.hasScheduledFrame, isFalse);
      expect(_sucessos(v), 0);
      expect(fim, 0);
      // Com loading também: done vale mais.
      await t.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
          supportedLocales: SsStrings.supportedLocales,
          home: const Center(child: SsSuccessCheck(done: true, loading: true)),
        ),
      );
      await t.pump();
      expect(t.binding.hasScheduledFrame, isFalse);
      expect(_pintor(t), '_CheckPainter');
    });

    testWidgets('cancelado, falhou, venceu e substituído: só a frase, nunca o ✓', (t) async {
      for (final e in [
        SsChatActionState.cancelled,
        SsChatActionState.failed,
        SsChatActionState.expired,
        SsChatActionState.replaced,
      ]) {
        await t.pumpWidget(_app(_cartao(busy: true)));
        await t.pump();
        await t.pumpWidget(_app(_cartao(state: e)));
        await t.pumpAndSettle();
        expect(find.byType(SsSuccessCheck), findsNothing, reason: '$e');
        await t.pumpWidget(const SizedBox());
        await t.pumpWidget(_app(_cartao(state: e)));
        await t.pumpAndSettle();
        expect(find.byType(SsSuccessCheck), findsNothing, reason: '$e aberto');
      }
    });

    testWidgets('sem rede o cartão segue pendente sem ✓; o Tentar de novo que dá certo desenha o ✓', (t) async {
      final v = _vibra(t);
      await t.pumpWidget(_app(_cartao(busy: true)));
      await t.pump();
      await t.pumpWidget(_app(_cartao()));
      await t.pumpAndSettle();
      expect(find.byType(SsSuccessCheck), findsNothing);
      await t.pumpWidget(_app(_cartao(busy: true)));
      await t.pump();
      await t.pumpWidget(_app(_cartao(state: SsChatActionState.confirmed)));
      await t.pump();
      expect(find.byType(SsSuccessCheck), findsOneWidget);
      expect(_check(t).done, isFalse);
      await t.pumpAndSettle();
      expect(_sucessos(v), 1);
    });

    testWidgets('a resposta veio antes do quadro do ocupado: monta confirmado e ocupado, e o ✓ ainda anima', (t) async {
      final v = _vibra(t);
      await t.pumpWidget(_app(_cartao(state: SsChatActionState.confirmed, busy: true)));
      expect(_check(t).done, isFalse);
      expect(_check(t).loading, isTrue);
      await t.pumpWidget(_app(_cartao(state: SsChatActionState.confirmed)));
      await t.pumpAndSettle();
      expect(_sucessos(v), 1);
    });

    testWidgets('pendente sem busy → confirmado (resolvido em outro canal): o ✓ parado', (t) async {
      final v = _vibra(t);
      await t.pumpWidget(_app(_cartao()));
      await t.pumpAndSettle();
      await t.pumpWidget(_app(_cartao(state: SsChatActionState.confirmed)));
      await t.pumpAndSettle();
      expect(_check(t).done, isTrue);
      expect(_sucessos(v), 0);
    });

    testWidgets('Reduzir movimento: o ✓ pronto no 1º quadro, troca imediata, ainda vibra', (t) async {
      final v = _vibra(t);
      await t.pumpWidget(_app(_cartao(busy: true), reduzir: true));
      await t.pump(const Duration(seconds: 1));
      await t.pumpWidget(_app(_cartao(state: SsChatActionState.confirmed, busy: true), reduzir: true));
      expect(find.byType(SsSuccessCheck), findsOneWidget);
      expect(_check(t).loading, isFalse);
      expect(_pintor(t), '_CheckPainter');
      await t.pump(const Duration(milliseconds: 100));
      expect(t.binding.hasScheduledFrame, isFalse, reason: 'nada anima');
      expect(_sucessos(v), 1);
    });

    testWidgets('leitor de tela: a frase uma vez, como região viva; o ✓ fora da semântica', (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(_cartao(busy: true)));
      await t.pump(const Duration(seconds: 1));
      expect(_rotulo('Carregando'), findsOneWidget, reason: 'o Confirmar ocupado');
      await t.pumpWidget(_app(_cartao(state: SsChatActionState.confirmed)));
      // O "Carregando" do arco que monta no ✓ fica fora da semântica (ExcludeSemantics); o do botão já saiu.
      await t.pump();
      expect(_rotulo('Carregando'), findsNothing);
      await t.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp('Concluído')), findsNothing);
      expect(find.ancestor(of: find.byType(SsSuccessCheck), matching: find.byType(ExcludeSemantics)), findsWidgets);
      expect(find.bySemanticsLabel(RegExp('Feito')), findsOneWidget);
      // Região viva que chega ao leitor de tela: a frase; a do SsSuccessCheck fica dentro do ExcludeSemantics.
      final viva = find.byWidgetPredicate((w) => w is Semantics && (w.properties.liveRegion ?? false));
      final noCartao = find.descendant(of: find.byType(SsChatActionCard), matching: viva).evaluate().toSet();
      final excluidas = find.descendant(of: find.byType(ExcludeSemantics), matching: viva).evaluate().toSet();
      expect(noCartao.difference(excluidas).length, 1);
      h.dispose();
    });
  });

  testWidgets('successCheck desligado (padrão): nenhum ✓ em estado nenhum, sem AnimatedSize (o cartão de antes)', (
    t,
  ) async {
    await t.pumpWidget(_app(_cartao(busy: true, check: false)));
    await t.pump();
    await t.pumpWidget(_app(_cartao(state: SsChatActionState.confirmed, check: false)));
    await t.pumpAndSettle();
    expect(find.byType(SsSuccessCheck), findsNothing);
    expect(find.text('Feito'), findsOneWidget);
    for (final e in SsChatActionState.values) {
      await t.pumpWidget(_app(_cartao(state: e, check: false)));
      await t.pumpAndSettle();
      expect(find.byType(SsSuccessCheck), findsNothing, reason: '$e');
      expect(
        find.descendant(of: find.byType(SsChatActionCard), matching: find.byType(AnimatedSize)),
        findsNothing,
        reason: '$e',
      );
    }
    expect(const SsChatActionCard(title: 'x').successCheck, isFalse);
  });

  test('versão 1.116.0; seção no README, linha em Versões, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.116.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.116.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.105.0: o ✓ de sucesso no cartão de ação do chat'));
    expect(readme, contains('- `v1.105.0` ('));
    expect(readme, contains('ref: v1.116.0'));
    expect(readme.indexOf('## v1.105.0'), lessThan(readme.indexOf('## v1.104.0')));
    expect(File('../paridade.yml').readAsStringSync(), contains('v1.105.0:'));
    expect(File('test/catalogo.dart').readAsStringSync(), contains('comV11050'));
  });
}
