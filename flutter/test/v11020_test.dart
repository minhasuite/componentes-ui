// v1.102.0 (minhasuite/issues#353): o SsLikeButton, o botão de curtir com o coração que enche como líquido. Confere
// alternar e o onChanged, o estado no leitor de tela (toggled com rótulo fixo), o desabilitado, o alvo de 48, o
// teclado, o pulo só ao marcar, a volta no meio sem erro e o Reduzir movimento (estado final sem quadro pendente).
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {bool reduzir = false, Locale locale = const Locale('pt', 'BR')}) => MaterialApp(
  theme: AppTheme.light,
  locale: locale,
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduzir),
    child: child!,
  ),
  home: Scaffold(body: Center(child: child)),
);

/// O botão com o estado guardado aqui (como o produto faz).
class _Host extends StatefulWidget {
  const _Host({this.ao});
  final ValueChanged<bool>? ao;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  bool v = false;

  @override
  Widget build(BuildContext context) => SsLikeButton(
    value: v,
    onChanged: (x) {
      widget.ao?.call(x);
      setState(() => v = x);
    },
  );
}

/// Escala do pulo agora (o Transform dentro do botão).
double _escala(WidgetTester t) {
  final tr = t.widget<Transform>(find.descendant(of: find.byType(SsLikeButton), matching: find.byType(Transform)));
  return tr.transform.getMaxScaleOnAxis();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('versão 1.116.0; seção no README, paridade, strings e o token do coração', () {
    expect(ssComponentesUiVersion, '1.119.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.119.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(
      readme,
      contains('## v1.102.0: botão de curtir com coração de líquido (SsLikeButton ↔ Ss::LikeButtonComponent)'),
    );
    expect(readme.indexOf('## v1.102.0'), lessThan(readme.indexOf('## v1.100.0')));
    expect(readme, contains('ss:like-change'));
    expect(readme, contains('--ss-heart'));
    expect(File('../paridade.yml').readAsStringSync(), contains('SsLikeButton: "Ss::LikeButtonComponent"'));
    expect(SsStrings.pt.likeLabel, 'Curtir');
    expect(SsStrings.en.likeLabel, 'Like');
    expect(SsStrings.es.likeLabel, 'Me gusta');
    for (final s in [SsStrings.pt, SsStrings.en, SsStrings.es]) {
      expect(s.debugSamples['likeLabel'], isNotEmpty);
    }
  });

  test('SsColors.heart: vermelho próprio (não o danger, fora das séries), ≥ 3:1 em claro, escuro e OLED', () {
    for (final (dark, oled) in [(false, false), (true, false), (true, true)]) {
      final c = SsColors.forDark(dark, SsBrand.violeta, oled);
      expect(c.heart, isNot(c.danger));
      expect(AppColors.series, isNot(contains(c.heart)));
      for (final fundo in [c.surface, c.page]) {
        expect(ssContrast(c.heart, fundo), greaterThanOrEqualTo(3), reason: 'dark=$dark oled=$oled');
      }
    }
    expect(SsColors.forDark(false).heart, AppColors.heartLight);
    expect(SsColors.forDark(true).heart, AppColors.heartDark);
  });

  testWidgets('tocar chama onChanged com o valor invertido e alterna', (t) async {
    final vistos = <bool>[];
    await t.pumpWidget(_app(_Host(ao: vistos.add)));
    await t.tap(find.byType(SsLikeButton));
    await t.pumpAndSettle();
    await t.tap(find.byType(SsLikeButton));
    await t.pumpAndSettle();
    expect(vistos, [true, false]);

    final so = <bool>[];
    await t.pumpWidget(_app(SsLikeButton(value: true, onChanged: so.add)));
    await t.tap(find.byType(SsLikeButton));
    expect(so, [false], reason: 'o valor é do produto: o toque só pede o inverso');
  });

  testWidgets('leitor de tela: botão com toggled acompanhando o value e rótulo fixo', (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(_app(const _Host()));
    expect(
      t.getSemantics(find.byType(SsLikeButton)),
      isSemantics(
        label: 'Curtir',
        isButton: true,
        hasToggledState: true,
        isToggled: false,
        isEnabled: true,
        hasEnabledState: true,
        hasTapAction: true,
      ),
    );
    await t.tap(find.byType(SsLikeButton));
    await t.pumpAndSettle();
    expect(
      t.getSemantics(find.byType(SsLikeButton)),
      isSemantics(
        label: 'Curtir',
        isButton: true,
        hasToggledState: true,
        isToggled: true,
        isEnabled: true,
        hasEnabledState: true,
        hasTapAction: true,
      ),
      reason: 'o rótulo não troca para "Descurtir"',
    );
    await t.pumpWidget(_app(SsLikeButton(value: false, label: 'Favoritar produto', onChanged: (_) {})));
    expect(t.getSemantics(find.byType(SsLikeButton)).label, 'Favoritar produto');
    await t.pumpWidget(_app(SsLikeButton(value: false, onChanged: (_) {}), locale: const Locale('en')));
    expect(t.getSemantics(find.byType(SsLikeButton)).label, 'Like');
    await t.pumpWidget(_app(SsLikeButton(value: false, onChanged: (_) {}), locale: const Locale('es')));
    expect(t.getSemantics(find.byType(SsLikeButton)).label, 'Me gusta');
    h.dispose();
  });

  testWidgets('onChanged null: desabilitado, não reage nem anima', (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(_app(const SsLikeButton(value: false, onChanged: null)));
    expect(
      t.getSemantics(find.byType(SsLikeButton)),
      isSemantics(isButton: true, hasEnabledState: true, isEnabled: false, isToggled: false, hasToggledState: true),
    );
    await t.tap(find.byType(SsLikeButton), warnIfMissed: false);
    await t.pumpAndSettle();
    await t.pumpWidget(_app(const SsLikeButton(value: true, onChanged: null)));
    await t.pump();
    expect(t.binding.hasScheduledFrame, isFalse, reason: 'desabilitado não anima');
    expect(
      t.getSemantics(find.byType(SsLikeButton)),
      isSemantics(isButton: true, hasEnabledState: true, isEnabled: false, isToggled: true, hasToggledState: true),
    );
    h.dispose();
  });

  testWidgets('alvo de toque de 48 mesmo com size 24; a onda não vai ao leitor', (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(_app(SsLikeButton(value: false, onChanged: (_) {})));
    final s = t.getSize(find.byType(SsLikeButton));
    expect(s.width, greaterThanOrEqualTo(48));
    expect(s.height, greaterThanOrEqualTo(48));
    expect(t.getSemantics(find.byType(SsLikeButton)).rect.size.shortestSide, greaterThanOrEqualTo(48));
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    h.dispose();
  });

  testWidgets('teclado: Tab dá o foco e Enter/Espaço alternam', (t) async {
    final vistos = <bool>[];
    await t.pumpWidget(_app(_Host(ao: vistos.add)));
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.space);
    await t.pumpAndSettle();
    expect(vistos, [true, false]);
  });

  testWidgets('marcar enche em ~700 ms e pula no fim (1,15); desmarcar esvazia sem pulo', (t) async {
    await t.pumpWidget(_app(const _Host()));
    await t.tap(find.byType(SsLikeButton));
    await t.pump();
    await t.pump(const Duration(milliseconds: 350));
    expect(t.binding.hasScheduledFrame, isTrue, reason: 'ainda enchendo');
    expect(_escala(t), 1, reason: 'o pulo é só no fim');
    // Quadros de 10 ms: o pulo começa depois dos ~700 ms do enchimento e chega a 1,15.
    var ms = 350, maior = 1.0, comeco = 0;
    while (t.binding.hasScheduledFrame && ms < 2000) {
      await t.pump(const Duration(milliseconds: 10));
      ms += 10;
      final e = _escala(t);
      if (e > 1 && comeco == 0) comeco = ms;
      if (e > maior) maior = e;
    }
    expect(comeco, greaterThanOrEqualTo(690), reason: 'o pulo vem depois do enchimento');
    expect(maior, closeTo(1.15, .01));
    expect(ms, lessThan(1000), reason: '~700 ms + ~200 ms');
    await t.pumpAndSettle();
    expect(_escala(t), 1);
    expect(t.binding.hasScheduledFrame, isFalse, reason: 'parado, nada em loop');

    await t.tap(find.byType(SsLikeButton));
    await t.pump();
    for (var i = 0; i < 9; i++) {
      await t.pump(const Duration(milliseconds: 100));
      expect(_escala(t), 1, reason: 'desmarcar não pula');
    }
    expect(t.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('trocar o value no meio volta do ponto atual, sem erro e sem pulo', (t) async {
    await t.pumpWidget(_app(SsLikeButton(value: false, onChanged: (_) {})));
    await t.pumpWidget(_app(SsLikeButton(value: true, onChanged: (_) {})));
    await t.pump(const Duration(milliseconds: 300));
    await t.pumpWidget(_app(SsLikeButton(value: false, onChanged: (_) {})));
    await t.pump(const Duration(milliseconds: 100));
    expect(t.binding.hasScheduledFrame, isTrue, reason: 'esvaziando do meio');
    await t.pump(const Duration(milliseconds: 250));
    expect(t.binding.hasScheduledFrame, isFalse, reason: 'volta só o que tinha andado (~300 ms), não os 700');
    expect(_escala(t), 1);
    expect(t.takeException(), isNull);
  });

  testWidgets('Reduzir movimento: cheio ou vazio na hora, sem quadro pendente', (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(_app(const _Host(), reduzir: true));
    await t.tap(find.byType(SsLikeButton));
    await t.pump();
    // O toque do InkResponse pode deixar o realce; a peça em si não anima.
    await t.pumpWidget(_app(SsLikeButton(value: false, onChanged: (_) {}), reduzir: true));
    await t.pump();
    await t.pumpWidget(_app(SsLikeButton(value: true, onChanged: (_) {}), reduzir: true));
    await t.pump();
    expect(t.binding.hasScheduledFrame, isFalse, reason: 'cheio na hora, sem onda e sem pulo');
    expect(_escala(t), 1);
    expect(
      t.getSemantics(find.byType(SsLikeButton)),
      isSemantics(
        isButton: true,
        hasToggledState: true,
        isToggled: true,
        isEnabled: true,
        hasEnabledState: true,
        hasTapAction: true,
        label: 'Curtir',
      ),
    );
    await t.pumpWidget(_app(SsLikeButton(value: false, onChanged: (_) {}), reduzir: true));
    await t.pump();
    expect(t.binding.hasScheduledFrame, isFalse, reason: 'vazio na hora');
    h.dispose();
  });
}
