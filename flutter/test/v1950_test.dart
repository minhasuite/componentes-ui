// v1.95.0 (minhasuite/issues#348): o conteúdo que sai do esqueleto se revela com uma varredura (SsSkeletonReveal.sweep, o
// padrão do SsSkeletonSwitch e do SsAsyncBody), par do ss-skeleton (reveal "sweep") e da .ss-skel-reveal da gem.
// Máscara no meio da animação, nenhuma no fim (sem camada, clicável, sem perder o estado do filho), Reduzir
// movimento, erro → dado e reveal: fade com o crossfade de antes, vazio também varre, RTL e o esqueleto que sai fora
// da semântica.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo_v1950.dart';

Widget _app(Widget child, {bool reduzir = false, TextDirection dir = TextDirection.ltr}) => MaterialApp(
  theme: AppTheme.light,
  locale: const Locale('pt', 'BR'),
  supportedLocales: const [Locale('pt', 'BR')],
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduzir),
    child: Directionality(textDirection: dir, child: child!),
  ),
  home: Scaffold(body: child),
);

var _toques = 0;
var _montou = 0;

/// O dado: conta quantas vezes o State nasce (não pode renascer no fim da varredura) e os toques.
class _Dado extends StatefulWidget {
  const _Dado(this.texto);
  final String texto;
  @override
  State<_Dado> createState() => _DadoState();
}

class _DadoState extends State<_Dado> {
  @override
  void initState() {
    super.initState();
    _montou++;
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => _toques++,
    child: SizedBox(width: 300, height: 60, child: Text(widget.texto)),
  );
}

Widget _corpo(AsyncValue<String> v, {SsSkeletonReveal reveal = SsSkeletonReveal.sweep, bool vazio = false}) =>
    SsAsyncBody<String>(
      value: v,
      data: (s) => _Dado(s),
      isEmpty: (_) => vazio,
      empty: const Text('Nada ainda'),
      reveal: reveal,
    );

Finder _sweepDe(String texto) => find.ancestor(of: find.text(texto), matching: find.byType(SsSweepReveal)).first;

RenderSsSweepReveal _render(WidgetTester t, String texto) => t.renderObject<RenderSsSweepReveal>(_sweepDe(texto));

int _mascaras(WidgetTester t) => t.layers.whereType<ShaderMaskLayer>().length;

void main() {
  setUp(() {
    _toques = 0;
    _montou = 0;
  });

  test('versão 1.116.0; seção no README, linha em Versões, paridade, catálogo e exportado', () {
    expect(ssComponentesUiVersion, '1.117.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.117.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.95.0: esqueleto que se revela com varredura'));
    expect(readme, contains('- `v1.95.0` ('));
    expect(readme, contains('ref: v1.117.0'));
    expect(readme.indexOf('## v1.95.0'), lessThan(readme.indexOf('## v1.94.0')));
    expect(readme, contains('SsSkeletonReveal.fade'));
    expect(File('../paridade.yml').readAsStringSync(), contains('SsSkeletonReveal'));
    expect(File('test/catalogo.dart').readAsStringSync(), contains('comV1950('));
    expect(File('example/lib/categorias.dart').readAsStringSync(), contains("'ss-skeleton-reveal'"));
  });

  testWidgets('esqueleto → dado: varredura no meio, sem máscara no fim, clicável e sem perder o estado', (t) async {
    await t.pumpWidget(_app(_corpo(const AsyncValue.loading())));
    expect(find.byType(SkeletonList), findsOneWidget);
    expect(_mascaras(t), 0);
    await t.pumpWidget(_app(_corpo(const AsyncValue.data('Pronto'))));
    await t.pump(const Duration(milliseconds: 100));
    // No meio: o esqueleto esmaecendo por baixo e o dado sob a máscara, sem esmaecer nem subir.
    expect(find.byType(SkeletonList), findsOneWidget);
    final r = _render(t, 'Pronto');
    expect(r.masking, isTrue);
    expect(r.progress, inExclusiveRange(0, 1));
    expect(_mascaras(t), 1);
    final fade = t.widget<FadeTransition>(
      find.ancestor(of: find.text('Pronto'), matching: find.byType(FadeTransition)).first,
    );
    expect(fade.opacity.value, 1);
    final sobe = t.widget<Transform>(find.ancestor(of: find.text('Pronto'), matching: find.byType(Transform)).first);
    expect(sobe.transform.getTranslation().y, 0);
    await t.pump(const Duration(milliseconds: 100));
    await t.pumpAndSettle();
    expect(find.byType(SkeletonList), findsNothing);
    expect(_render(t, 'Pronto').masking, isFalse);
    expect(_mascaras(t), 0);
    expect(_montou, 1, reason: 'o fim da varredura não troca o dado de lugar na árvore');
    await t.tap(find.text('Pronto'));
    expect(_toques, 1);
  });

  testWidgets('a varredura anda do começo ao fim em SsMotion.medium', (t) async {
    await t.pumpWidget(_app(_corpo(const AsyncValue.loading())));
    await t.pumpWidget(_app(_corpo(const AsyncValue.data('Pronto'))));
    await t.pump(const Duration(milliseconds: 50));
    final a = _render(t, 'Pronto').progress;
    await t.pump(const Duration(milliseconds: 100));
    final b = _render(t, 'Pronto').progress;
    expect(b, greaterThan(a));
    await t.pump(SsMotion.medium - const Duration(milliseconds: 150));
    await t.pump(const Duration(milliseconds: 16));
    expect(_render(t, 'Pronto').masking, isFalse);
    expect(t.hasRunningAnimations, isFalse);
  });

  testWidgets('esqueleto → vazio também varre', (t) async {
    await t.pumpWidget(_app(_corpo(const AsyncValue.loading(), vazio: true)));
    await t.pumpWidget(_app(_corpo(const AsyncValue.data('x'), vazio: true)));
    await t.pump(const Duration(milliseconds: 100));
    expect(_render(t, 'Nada ainda').masking, isTrue);
    await t.pumpAndSettle();
    expect(_render(t, 'Nada ainda').masking, isFalse);
  });

  testWidgets('Reduzir movimento: o dado no primeiro quadro, sem máscara', (t) async {
    await t.pumpWidget(_app(_corpo(const AsyncValue.loading()), reduzir: true));
    await t.pumpWidget(_app(_corpo(const AsyncValue.data('Pronto')), reduzir: true));
    expect(find.byType(SkeletonList), findsNothing);
    expect(find.text('Pronto'), findsOneWidget);
    expect(_render(t, 'Pronto').masking, isFalse);
    expect(_mascaras(t), 0);
    expect(t.hasRunningAnimations, isFalse);
  });

  testWidgets('erro → dado: crossfade com subida, sem máscara', (t) async {
    await t.pumpWidget(_app(_corpo(AsyncValue<String>.error('falhou', StackTrace.empty))));
    await t.pumpWidget(_app(_corpo(const AsyncValue.data('Pronto'))));
    await t.pump(const Duration(milliseconds: 100));
    expect(_render(t, 'Pronto').masking, isFalse);
    expect(_mascaras(t), 0);
    final fade = t.widget<FadeTransition>(
      find.ancestor(of: find.text('Pronto'), matching: find.byType(FadeTransition)).first,
    );
    expect(fade.opacity.value, inExclusiveRange(0, 1));
    await t.pumpAndSettle();
  });

  testWidgets('dado → vazio: crossfade, sem máscara', (t) async {
    await t.pumpWidget(_app(_corpo(const AsyncValue.data('Pronto'))));
    await t.pumpWidget(_app(_corpo(const AsyncValue.data('Pronto'), vazio: true)));
    await t.pump(const Duration(milliseconds: 100));
    expect(_render(t, 'Nada ainda').masking, isFalse);
    expect(_mascaras(t), 0);
    await t.pumpAndSettle();
  });

  testWidgets('reveal: SsSkeletonReveal.fade volta ao crossfade de antes, sem máscara', (t) async {
    await t.pumpWidget(_app(_corpo(const AsyncValue.loading(), reveal: SsSkeletonReveal.fade)));
    await t.pumpWidget(_app(_corpo(const AsyncValue.data('Pronto'), reveal: SsSkeletonReveal.fade)));
    await t.pump(const Duration(milliseconds: 100));
    expect(_render(t, 'Pronto').masking, isFalse);
    expect(_mascaras(t), 0);
    final sobe = t.widget<Transform>(find.ancestor(of: find.text('Pronto'), matching: find.byType(Transform)).first);
    expect(sobe.transform.getTranslation().y, greaterThan(0));
    await t.pumpAndSettle();
  });

  testWidgets('SsSkeletonSwitch direto: skeletonKey próprio e o construtor de antes', (t) async {
    Widget sw(Object k) => SsSkeletonSwitch(
      stateKey: k,
      skeletonKey: 'esq',
      child: k == 'esq' ? const SkeletonBox(height: 40) : const Text('Pronto'),
    );
    await t.pumpWidget(_app(sw('esq')));
    await t.pumpWidget(_app(sw('ok')));
    await t.pump(const Duration(milliseconds: 100));
    expect(_render(t, 'Pronto').masking, isTrue);
    await t.pumpAndSettle();
    // Sem skeletonKey, o padrão é 'carregando'.
    const antigo = SsSkeletonSwitch(stateKey: 'carregando', child: SizedBox());
    expect(antigo.skeletonKey, 'carregando');
    expect(antigo.reveal, SsSkeletonReveal.sweep);
  });

  testWidgets('o esqueleto que sai fica fora da semântica', (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(_app(_corpo(const AsyncValue.loading())));
    await t.pumpWidget(_app(_corpo(const AsyncValue.data('Pronto'))));
    await t.pump(const Duration(milliseconds: 100));
    final ex = t.widget<ExcludeSemantics>(
      find.ancestor(of: find.byType(SkeletonList), matching: find.byType(ExcludeSemantics)).first,
    );
    expect(ex.excluding, isTrue);
    final dado = t.widget<ExcludeSemantics>(
      find.ancestor(of: find.text('Pronto'), matching: find.byType(ExcludeSemantics)).first,
    );
    expect(dado.excluding, isFalse);
    await t.pumpAndSettle();
    h.dispose();
  });

  testWidgets('RTL: a máscara segue a direção do texto', (t) async {
    await t.pumpWidget(_app(_corpo(const AsyncValue.loading()), dir: TextDirection.rtl));
    await t.pumpWidget(_app(_corpo(const AsyncValue.data('Pronto')), dir: TextDirection.rtl));
    await t.pump(const Duration(milliseconds: 100));
    final r = _render(t, 'Pronto');
    expect(r.masking, isTrue);
    expect(r.textDirection, TextDirection.rtl);
    await t.pumpAndSettle();
  });

  testWidgets('catálogo: Recarregar volta ao esqueleto e o dado chega com a varredura', (t) async {
    await t.pumpWidget(_app(const SsRevealDemo()));
    expect(find.text('Horta da varanda'), findsOneWidget);
    await t.tap(find.text('Recarregar'));
    await t.pump();
    // O esqueleto volta (o cartão de antes sai esmaecendo, fora da semântica).
    expect(find.byType(SkeletonBox), findsWidgets);
    await t.pump(const Duration(milliseconds: 900));
    await t.pump(const Duration(milliseconds: 100));
    expect(_render(t, 'Horta da varanda').masking, isTrue);
    await t.pumpAndSettle();
    expect(_render(t, 'Horta da varanda').masking, isFalse);
  });
}
