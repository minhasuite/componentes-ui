// v1.90.0 (minhasuite/issues#338): a pilha de avatares que abre em leque, SsAvatarStack(fan:, open:). Hover do mouse
// abre (passo size + 4) e sair fecha (passo size - 8); com o leque aberto o mouse no último avatar, já longe, mantém
// aberto e o avatar sob o cursor sobe 4 e é pintado por último; toque abre, outro toque fecha e toque fora fecha; o
// toque no "+" chama onAdd sem mexer no leque; Reduzir movimento mostra a posição final no primeiro pump; fan: false
// é a pilha de sempre; o "+N" é lido "mais N pessoas" e abrir não muda a semântica.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

const _nomes = ['Ana Souza', 'Bruno Lima', 'Carla Dias', 'Davi Melo', 'Eva Rocha'];
const _size = 34.0;

Widget _app(Widget child, {bool reduzir = false, TextDirection dir = TextDirection.ltr}) => MaterialApp(
  theme: AppTheme.light,
  locale: const Locale('pt', 'BR'),
  supportedLocales: const [Locale('pt', 'BR')],
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduzir),
    child: Directionality(textDirection: dir, child: child!),
  ),
  home: Scaffold(
    body: Padding(
      padding: const EdgeInsets.all(40),
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: Row(mainAxisSize: MainAxisSize.min, children: [child, const SizedBox(width: 8), const Text('vizinho')]),
      ),
    ),
  ),
);

/// O leque visível: aberto (ou animando), é a cópia no overlay (sob o CompositedTransformFollower); fechado, a pilha
/// do lugar.
Finder _visivel(Finder f) {
  final layer = find.byType(CompositedTransformFollower);
  return layer.evaluate().isEmpty ? f : find.descendant(of: layer, matching: f);
}

Finder _avatar(String nome) => _visivel(find.byWidgetPredicate((w) => w is SsAvatar && w.name == nome));

/// O círculo do "+N" (não o texto, que fica no meio dele).
Finder _mais() => find.ancestor(of: _visivel(find.text('+2')), matching: find.byType(Container)).first;

double _x(WidgetTester t, String nome) => t.getTopLeft(_avatar(nome)).dx;

/// Passo entre os rostos na tela agora.
double _passo(WidgetTester t) => _x(t, 'Bruno Lima') - _x(t, 'Ana Souza');

Future<TestGesture> _mouse(WidgetTester t) async {
  final g = await t.createGesture(kind: PointerDeviceKind.mouse);
  await g.addPointer(location: Offset.zero);
  addTearDown(g.removePointer);
  return g;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('versão 1.116.0; seção no README, linha em Versões, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.119.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.119.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.90.0: pilha de avatares que abre em leque'));
    expect(readme, contains('- `v1.90.0` ('));
    expect(readme, contains('ref: v1.119.0'));
    expect(readme.indexOf('## v1.90.0'), lessThan(readme.indexOf('## v1.89.0')));
    expect(
      File('../paridade.yml').readAsStringSync(),
      contains('SsAvatarStack: ["css:.ss-avatars", "css:.ss-avatars--fan", "js:ss-avatar-fan"]'),
    );
    final cat = File('test/catalogo.dart').readAsStringSync();
    expect(cat, contains("'leque'"));
    expect(cat, contains('fan: true, open: true'));
  });

  testWidgets('(f) fan: false é a pilha de sempre: passo size - 8 e largura da pilha fechada', (t) async {
    await t.pumpWidget(_app(const SsAvatarStack(_nomes)));
    expect(_passo(t), _size - 8);
    expect(t.getSize(find.byType(SsAvatarStack)).width, (_size - 8) * 3 + _size);
    // Sem leque, o hover não muda nada.
    final g = await _mouse(t);
    await g.moveTo(t.getCenter(_avatar('Ana Souza')));
    await t.pumpAndSettle();
    expect(_passo(t), _size - 8);
    expect(find.byType(OverlayPortal), findsNothing);
    final h = t.ensureSemantics();
    await t.pump();
    expect(find.bySemanticsLabel(RegExp('mais 2 pessoas')), findsOneWidget);
    h.dispose();
  });

  testWidgets('(a) hover do mouse abre no passo size + 4, sair fecha; o lugar no layout é o da pilha fechada', (
    t,
  ) async {
    await t.pumpWidget(_app(const SsAvatarStack(_nomes, fan: true)));
    final fechada = t.getSize(find.byType(SsAvatarStack));
    final vizinho = t.getTopLeft(find.text('vizinho'));
    final ana = _x(t, 'Ana Souza');
    expect(_passo(t), _size - 8);
    expect(fechada.width, (_size - 8) * 3 + _size);

    final g = await _mouse(t);
    await g.moveTo(t.getCenter(_avatar('Ana Souza')));
    await t.pumpAndSettle();
    expect(_passo(t), _size + 4);
    expect(_x(t, 'Ana Souza'), ana);
    expect(t.getTopLeft(_mais()).dx - _x(t, 'Carla Dias'), _size + 4);
    // Não empurra o vizinho nem muda o tamanho no layout.
    expect(t.getSize(find.byType(SsAvatarStack)), fechada);
    expect(t.getTopLeft(find.text('vizinho')), vizinho);

    await g.moveTo(const Offset(700, 500));
    await t.pumpAndSettle();
    expect(_passo(t), _size - 8);
  });

  testWidgets(
    '(b) aberto, o mouse no último avatar (já fora da caixa fechada) mantém o leque; ele sobe 4 e passa à frente',
    (t) async {
      await t.pumpWidget(_app(const SsAvatarStack(_nomes, fan: true)));
      final caixa = t.getRect(find.byType(SsAvatarStack));
      final topo = t.getTopLeft(_avatar('Ana Souza')).dy;
      final g = await _mouse(t);
      await g.moveTo(t.getCenter(_avatar('Ana Souza')));
      await t.pumpAndSettle();

      // O "+2" aberto fica além da borda da caixa fechada.
      final mais = t.getCenter(_mais());
      expect(mais.dx, greaterThan(caixa.right));
      await g.moveTo(mais);
      await t.pumpAndSettle();
      expect(_passo(t), _size + 4);

      // No vão entre dois rostos continua aberto.
      await g.moveTo(Offset(_x(t, 'Bruno Lima') + _size + 2, t.getCenter(_avatar('Bruno Lima')).dy));
      await t.pumpAndSettle();
      expect(_passo(t), _size + 4);

      // O avatar sob o cursor sobe 4 e é pintado por último (o último filho do Stack).
      await g.moveTo(t.getCenter(_avatar('Bruno Lima')));
      await t.pumpAndSettle();
      expect(t.getTopLeft(_avatar('Bruno Lima')).dy, topo - SsMotion.distSmall);
      expect(t.getTopLeft(_avatar('Ana Souza')).dy, topo);
      final stack = t.widget<Stack>(
        find.descendant(of: find.byType(CompositedTransformFollower), matching: find.byType(Stack)).first,
      );
      expect(find.descendant(of: find.byWidget(stack.children.last), matching: _avatar('Bruno Lima')), findsOneWidget);
      // Ao sair dele, volta.
      await g.moveTo(t.getCenter(_avatar('Ana Souza')));
      await t.pumpAndSettle();
      expect(t.getTopLeft(_avatar('Bruno Lima')).dy, topo);
    },
  );

  testWidgets('(c) toque abre, segundo toque fecha e toque fora fecha', (t) async {
    await t.pumpWidget(_app(const SsAvatarStack(_nomes, fan: true)));
    await t.tap(_avatar('Ana Souza'));
    await t.pumpAndSettle();
    expect(_passo(t), _size + 4);
    // No toque não há cursor: ninguém sobe.
    expect(t.getTopLeft(_avatar('Ana Souza')).dy, t.getTopLeft(_avatar('Bruno Lima')).dy);

    await t.tap(_avatar('Bruno Lima'));
    await t.pumpAndSettle();
    expect(_passo(t), _size - 8);

    await t.tap(_avatar('Ana Souza'));
    await t.pumpAndSettle();
    expect(_passo(t), _size + 4);
    // Toque fora (longe da pilha e do leque aberto) fecha.
    await t.tapAt(const Offset(700, 500));
    await t.pumpAndSettle();
    expect(_passo(t), _size - 8);
    expect(find.byType(CompositedTransformFollower), findsNothing);
  });

  testWidgets('(d) toque no "+" chama onAdd e não muda o leque; o alvo segue com 48', (t) async {
    var add = 0;
    await t.pumpWidget(_app(SsAvatarStack(const ['Ana Souza', 'Bruno Lima'], fan: true, onAdd: () => add++)));
    // O alvo do "+" (o GestureDetector de 48 em volta do ícone) visível agora.
    Finder alvo() =>
        find.ancestor(of: _visivel(find.byIcon(Icons.add_rounded)), matching: find.byType(GestureDetector)).first;
    final h = t.ensureSemantics();
    final rotulo = find.bySemanticsLabel('Adicionar pessoa');
    expect(t.getSize(rotulo).width, greaterThanOrEqualTo(48));
    expect(t.getSize(rotulo).height, greaterThanOrEqualTo(48));
    h.dispose();
    expect(t.getSize(alvo()).width, greaterThanOrEqualTo(48));
    await t.tap(alvo());
    await t.pumpAndSettle();
    expect(add, 1);
    expect(_passo(t), _size - 8);

    await t.tap(_avatar('Ana Souza'));
    await t.pumpAndSettle();
    expect(_passo(t), _size + 4);
    // Aberto, o "+" andou junto (passo size + 4 depois do último rosto) e continua com 48.
    expect(t.getCenter(alvo()).dx - t.getCenter(_avatar('Bruno Lima')).dx, _size + 4);
    expect(t.getSize(alvo()).width, greaterThanOrEqualTo(48));
    expect(t.getSize(alvo()).height, greaterThanOrEqualTo(48));
    await t.tap(alvo());
    await t.pumpAndSettle();
    expect(add, 2);
    expect(_passo(t), _size + 4);
  });

  testWidgets('(e) Reduzir movimento: a posição final sai no primeiro pump, sem pumpAndSettle', (t) async {
    await t.pumpWidget(_app(const SsAvatarStack(_nomes, fan: true), reduzir: true));
    final g = await _mouse(t);
    await g.moveTo(t.getCenter(_avatar('Ana Souza')));
    await t.pump();
    expect(_passo(t), _size + 4);
    expect(t.hasRunningAnimations, isFalse);
    await g.moveTo(const Offset(700, 500));
    await t.pump();
    expect(_passo(t), _size - 8);

    await t.tap(_avatar('Ana Souza'));
    await t.pump();
    expect(_passo(t), _size + 4);
    expect(t.hasRunningAnimations, isFalse);
  });

  testWidgets('com animação, o leque passa pelo meio do caminho (e o reduzir é que corta)', (t) async {
    await t.pumpWidget(_app(const SsAvatarStack(_nomes, fan: true)));
    await t.tap(_avatar('Ana Souza'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 60));
    expect(_passo(t), allOf(greaterThan(_size - 8), lessThan(_size + 4)));
    await t.pumpAndSettle();
    expect(_passo(t), _size + 4);
  });

  testWidgets('open: força aberto ou fechado; RTL abre para a esquerda', (t) async {
    await t.pumpWidget(_app(const SsAvatarStack(_nomes, fan: true, open: true)));
    expect(_passo(t), _size + 4);
    await t.pumpWidget(_app(const SsAvatarStack(_nomes, fan: true, open: false)));
    await t.pumpAndSettle();
    await t.tap(_avatar('Ana Souza'));
    await t.pumpAndSettle();
    expect(_passo(t), _size - 8);

    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(_app(const SsAvatarStack(_nomes, fan: true, open: true), dir: TextDirection.rtl));
    expect(_passo(t), -(_size + 4));
    final caixa = t.getRect(find.byType(SsAvatarStack));
    expect(t.getTopLeft(_avatar('Ana Souza')).dx + _size, caixa.right);
  });

  testWidgets('leitor de tela: nomes e "mais 2 pessoas" iguais com o leque aberto ou fechado', (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(_app(const SsAvatarStack(_nomes, fan: true)));
    // Os rótulos da pilha juntam-se no nó de cima (como antes do leque): o rótulo inteiro precisa ser o mesmo.
    String rotulo() => t.getSemantics(find.bySemanticsLabel(RegExp('Ana Souza')).last).label;
    final fechado = rotulo();
    for (final n in [..._nomes.take(3), 'mais 2 pessoas']) {
      expect(fechado, contains(n));
    }
    expect(fechado, isNot(contains('Davi')));
    await t.tap(_avatar('Ana Souza'));
    await t.pumpAndSettle();
    expect(find.byType(CompositedTransformFollower), findsOneWidget);
    expect(rotulo(), fechado);
    expect(find.bySemanticsLabel(RegExp('Ana Souza')), findsOneWidget);
    // Os rótulos de "+N" nos três idiomas.
    expect(SsStrings.pt.morePeople(1), 'mais 1 pessoa');
    expect(SsStrings.en.morePeople(3), '3 more people');
    expect(SsStrings.es.morePeople(2), '2 personas más');
    h.dispose();
  });
}
