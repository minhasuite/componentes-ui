// v1.119.0 · TV (parte 4 do controle remoto, minha-automacao-app#36): o SsOpenCard com o anel e o OK, o
// SsSnapCarousel pelas setas, o segurar o OK no SsListItem com contextActions (SsContextMenu), o SsCameraTile com
// foco e o SsStateBands com os trechos pelas setas. No toque, nada muda.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {bool dark = false}) => MaterialApp(
  theme: AppTheme.build(dark ? Brightness.dark : Brightness.light, brand: SsBrand.ambar),
  locale: const Locale('pt'),
  supportedLocales: const [Locale('pt')],
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  builder: (_, c) => SsBackKey(child: c!),
  home: Scaffold(body: child),
);

Finder get _rings =>
    find.byWidgetPredicate((w) => w is CustomPaint && w.foregroundPainter?.runtimeType.toString() == '_RingPainter');

Future<void> _key(WidgetTester t, LogicalKeyboardKey k) async {
  await (k == LogicalKeyboardKey.goBack
      ? t.sendKeyEvent(k, physicalKey: PhysicalKeyboardKey.browserBack, platform: 'web')
      : t.sendKeyEvent(k));
  await t.pumpAndSettle();
}

/// O texto dentro da peça com o foco.
bool _focusHas(String text) {
  final ctx = FocusManager.instance.primaryFocus?.context;
  if (ctx == null) return false;
  var found = false;
  void visit(Element e) {
    if (found) return;
    final w = e.widget;
    if (w is Text && w.data == text) found = true;
    e.visitChildren(visit);
  }

  (ctx as Element).visitChildren(visit);
  return found;
}

String _chain() {
  final ctx = FocusManager.instance.primaryFocus?.context;
  final out = <String>[];
  (ctx as Element?)?.visitAncestorElements((a) {
    out.add(a.widget.runtimeType.toString());
    return out.length < 8;
  });
  return out.join(' < ');
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional);
  tearDown(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic);

  test('versão 1.119.0', () {
    expect(ssComponentesUiVersion, '1.119.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.119.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.119.0'));
    expect(readme, contains('ref: v1.119.0'));
  });

  testWidgets('SsOpenCard: autofocus, anel no foco do D-pad e o OK abre', (t) async {
    var abriu = 0;
    await t.pumpWidget(
      _app(
        Column(
          children: [
            SsOpenCard(autofocus: true, onOpen: () => abriu++, closed: const Text('Sala')),
            SsOpenCard(onOpen: () {}, closed: const Text('Cozinha')),
          ],
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(_focusHas('Sala'), isTrue);
    expect(_rings, findsOneWidget);
    await _key(t, LogicalKeyboardKey.select);
    expect(abriu, 1);
    await _key(t, LogicalKeyboardKey.arrowDown);
    expect(_focusHas('Cozinha'), isTrue);
  });

  testWidgets('SsOpenCard: no toque, sem anel', (t) async {
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTouch;
    await t.pumpWidget(_app(SsOpenCard(autofocus: true, onOpen: () {}, closed: const Text('Sala'))));
    await t.pumpAndSettle();
    expect(_rings, findsNothing);
  });

  for (final depth in [true, false]) {
    testWidgets('SsSnapCarousel (depth: $depth): setas trocam, o foco fica no centro, OK aciona, ponta não prende', (
      t,
    ) async {
      final paginas = <int>[];
      final acionou = <int>[];
      await t.pumpWidget(
        _app(
          Column(
            children: [
              SsButton(label: 'Topo', autofocus: true, onPressed: () {}),
              SsSnapCarousel(
                depth: depth,
                itemCount: 3,
                height: 160,
                onPageChanged: paginas.add,
                itemBuilder: (_, i) =>
                    SsFeatureTile(icon: Icons.movie_outlined, title: 'Cena $i', onTap: () => acionou.add(i)),
              ),
              SsButton(label: 'Embaixo', onPressed: () {}),
            ],
          ),
        ),
      );
      await t.pumpAndSettle();
      await _key(t, LogicalKeyboardKey.arrowDown);
      expect(_focusHas('Cena 0'), isTrue, reason: 'só o cartão do centro recebe foco');
      await _key(t, LogicalKeyboardKey.arrowLeft); // na ponta: a seta não troca
      expect(paginas, isEmpty);
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pump();
      await _key(t, LogicalKeyboardKey.arrowDown);
      await _key(t, LogicalKeyboardKey.arrowDown);
      expect(_focusHas('Cena 0'), isTrue);
      await _key(t, LogicalKeyboardKey.arrowRight);
      expect(paginas, [1]);
      expect(_focusHas('Cena 1'), isTrue, reason: 'o foco segue no cartão do centro (${_chain()})');
      await _key(t, LogicalKeyboardKey.arrowRight);
      expect(paginas, [1, 2]);
      expect(_focusHas('Cena 2'), isTrue);
      await _key(t, LogicalKeyboardKey.select);
      expect(acionou, [2]);
      await _key(t, LogicalKeyboardKey.arrowRight); // na ponta: devolve a tecla e o foco sai
      expect(paginas, [1, 2], reason: 'a seta foi devolvida (o foco pode sair do carrossel)');
      await _key(t, LogicalKeyboardKey.arrowLeft);
      await _key(t, LogicalKeyboardKey.arrowLeft);
      expect(paginas.length, greaterThan(2));
    });
  }

  testWidgets('SsListItem com contextActions: OK curto aciona, segurar o OK abre o menu, setas e Voltar', (t) async {
    final log = <String>[];
    await t.pumpWidget(
      _app(
        ListView(
          children: [
            SsListItem(
              title: 'Regar o jardim',
              autofocus: true,
              onTap: () => log.add('toque'),
              contextActions: [
                SsContextAction(Icons.play_arrow, 'Executar', () => log.add('executar')),
                SsContextAction(Icons.toggle_off, 'Desligar', () => log.add('desligar')),
              ],
            ),
          ],
        ),
      ),
    );
    await t.pumpAndSettle();
    await _key(t, LogicalKeyboardKey.select);
    expect(log, ['toque']);

    await t.sendKeyDownEvent(LogicalKeyboardKey.select);
    await t.pump(ssOkHold + const Duration(milliseconds: 50));
    await t.pumpAndSettle();
    expect(find.text('Executar'), findsOneWidget, reason: 'segurar o OK abre o menu');
    await t.sendKeyRepeatEvent(LogicalKeyboardKey.select);
    await t.sendKeyUpEvent(LogicalKeyboardKey.select);
    await t.pumpAndSettle();
    expect(log, ['toque'], reason: 'o OK ainda seguro não escolhe a 1ª ação');
    expect(_focusHas('Executar'), isTrue, reason: 'o foco vai à 1ª ação (${_chain()})');
    expect(_rings, findsOneWidget);
    await _key(t, LogicalKeyboardKey.arrowDown);
    expect(_focusHas('Desligar'), isTrue);
    await _key(t, LogicalKeyboardKey.goBack);
    expect(find.text('Desligar'), findsNothing, reason: 'o Voltar fecha');
    expect(_focusHas('Regar o jardim'), isTrue, reason: 'o foco volta à linha');

    await t.sendKeyDownEvent(LogicalKeyboardKey.select);
    await t.pump(ssOkHold + const Duration(milliseconds: 50));
    await t.sendKeyUpEvent(LogicalKeyboardKey.select);
    await t.pumpAndSettle();
    await _key(t, LogicalKeyboardKey.select);
    expect(log, ['toque', 'executar']);
    expect(find.text('Desligar'), findsNothing);
  });

  testWidgets('SsNotificationTile com botões: o anel envolve o cartão inteiro e a lista rola até ele', (t) async {
    var abriu = 0, ciente = 0;
    await t.pumpWidget(
      _app(
        SizedBox(
          height: 400,
          width: 420,
          child: ListView(
            children: [
              const SizedBox(height: 330),
              SsNotificationTile(
                item: SsNotificationItem(
                  id: '1',
                  title: 'Porta dos fundos aberta',
                  body: 'Aberta há 5 min.',
                  actions: [SsNotificationAction('Ciente', () => ciente++), SsNotificationAction('Lembrar', () {})],
                ),
                onTap: () => abriu++,
              ),
              const SizedBox(height: 600),
            ],
          ),
        ),
      ),
    );
    await _key(t, LogicalKeyboardKey.arrowDown);
    expect(_focusHas('Porta dos fundos aberta'), isTrue);
    // Um anel só, do tamanho do cartão (não só do topo).
    expect(_rings, findsOneWidget);
    final card = t.getRect(find.byType(SsNotificationTile));
    expect(t.getRect(_rings), card);
    final pintor = (t.widget<CustomPaint>(_rings).foregroundPainter!) as dynamic;
    expect(pintor.inside, isTrue, reason: 'por dentro da borda: o recorte do deslizar não corta o anel');
    // O cartão inteiro, com os botões, cabe na lista.
    final lista = t.getRect(find.byType(ListView));
    expect(card.bottom, lessThanOrEqualTo(lista.bottom));
    expect(card.top, greaterThanOrEqualTo(lista.top));
    await _key(t, LogicalKeyboardKey.select);
    expect(abriu, 1);
    // A seta para baixo vai ao botão, e o anel passa a ser só o dele.
    await _key(t, LogicalKeyboardKey.arrowDown);
    expect(_focusHas('Ciente') || _focusHas('Lembrar'), isTrue, reason: _chain());
    expect(_rings, findsOneWidget);
    expect(t.getRect(_rings).height, lessThan(card.height));
    if (_focusHas('Lembrar')) await _key(t, LogicalKeyboardKey.arrowLeft);
    expect(_focusHas('Ciente'), isTrue, reason: _chain());
    await _key(t, LogicalKeyboardKey.select);
    expect(ciente, 1);
  });

  testWidgets('SsNotificationTile sem botões: um anel por dentro do cartão e o OK abre', (t) async {
    var abriu = 0;
    await t.pumpWidget(
      _app(
        SsNotificationTile(
          item: const SsNotificationItem(id: '1', title: 'Backup concluído'),
          onTap: () => abriu++,
        ),
      ),
    );
    await _key(t, LogicalKeyboardKey.arrowDown);
    expect(_rings, findsOneWidget);
    expect(t.getRect(_rings), t.getRect(find.byType(SsNotificationTile)));
    await _key(t, LogicalKeyboardKey.select);
    expect(abriu, 1);
  });

  testWidgets('SsNotificationTile com botões: no toque, sem anel', (t) async {
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTouch;
    var abriu = 0;
    await t.pumpWidget(
      _app(
        SsNotificationTile(
          item: SsNotificationItem(id: '1', title: 'Porta', actions: [SsNotificationAction('Ciente', () {})]),
          onTap: () => abriu++,
        ),
      ),
    );
    await t.tap(find.text('Porta'));
    await t.pumpAndSettle();
    expect(abriu, 1);
    expect(_rings, findsNothing);
  });

  testWidgets('SsCameraTile: foco com anel e o OK abre', (t) async {
    var abriu = 0;
    await t.pumpWidget(
      _app(
        SizedBox(
          width: 320,
          child: SsCameraTile(title: 'Garagem', state: SsCameraState.offline, onTap: () => abriu++),
        ),
      ),
    );
    await _key(t, LogicalKeyboardKey.arrowDown);
    expect(FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<SsCameraTile>(), isNotNull);
    expect(_rings, findsOneWidget);
    await _key(t, LogicalKeyboardKey.select);
    expect(abriu, 1);
  });

  testWidgets('SsStateBands: a faixa recebe foco, as setas andam entre os trechos e o balão segue', (t) async {
    final ini = DateTime(2026, 12, 24, 8);
    await t.pumpWidget(
      _app(
        Column(
          children: [
            SsButton(label: 'Topo', autofocus: true, onPressed: () {}),
            const SizedBox(height: 80),
            SsStateBands(
              rows: [
                SsStateRow('Luz', [
                  SsStateSegment(ini, ini.add(const Duration(hours: 1)), 'on', label: 'Ligada'),
                  SsStateSegment(
                    ini.add(const Duration(hours: 1)),
                    ini.add(const Duration(hours: 3)),
                    'off',
                    label: 'Desligada',
                  ),
                ]),
              ],
            ),
            SsButton(label: 'Embaixo', onPressed: () {}),
          ],
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Ligada'), findsNothing);
    await _key(t, LogicalKeyboardKey.arrowDown);
    expect(find.text('Ligada'), findsOneWidget, reason: 'o 1º trecho abre o balão ao chegar');
    expect(_rings, findsOneWidget);
    await _key(t, LogicalKeyboardKey.arrowRight);
    expect(find.text('Desligada'), findsOneWidget);
    expect(find.text('Ligada'), findsNothing);
    await _key(t, LogicalKeyboardKey.arrowRight); // ponta: não prende
    await _key(t, LogicalKeyboardKey.arrowDown);
    expect(_focusHas('Embaixo'), isTrue);
    expect(find.text('Desligada'), findsNothing, reason: 'ao sair, o balão fecha');
  });

  testWidgets('SsSplitView lado a lado: seta à direita vai ao detalhe e o Voltar devolve o foco ao cartão', (t) async {
    t.view.physicalSize = const Size(1920, 1080);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    var sel = -1;
    var voltou = 0;
    await t.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, set) => SsSplitView(
            onBack: () => voltou++,
            list: ListView(
              children: [
                for (var i = 0; i < 3; i++)
                  SsCard(autofocus: i == 0, active: sel == i, onTap: () => set(() => sel = i), child: Text('Área $i')),
              ],
            ),
            detail: sel < 0 ? null : SsButton(label: 'Luz $sel', expand: false, onPressed: () {}),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(_focusHas('Área 0'), isTrue, reason: 'o foco começa no 1º cartão');
    await _key(t, LogicalKeyboardKey.arrowDown);
    expect(_focusHas('Área 1'), isTrue);
    await _key(t, LogicalKeyboardKey.select);
    expect(find.text('Luz 1'), findsOneWidget);
    await _key(t, LogicalKeyboardKey.arrowRight);
    expect(_focusHas('Luz 1'), isTrue, reason: 'a seta à direita vai da lista ao detalhe');
    await _key(t, LogicalKeyboardKey.goBack);
    expect(_focusHas('Área 1'), isTrue, reason: 'o Voltar devolve o foco ao cartão que abriu');
    expect(find.text('Luz 1'), findsOneWidget, reason: 'o detalhe fica');
    expect(voltou, 0);
  });

  testWidgets('SsCard: a seta à direita entra no controle de dentro e a esquerda volta ao cartão', (t) async {
    var on = false;
    await t.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, set) => SizedBox(
            width: 600,
            child: SsCard(
              autofocus: true,
              onTap: () {},
              child: Row(
                children: [
                  const Expanded(child: Text('Luz')),
                  SsSwitch(value: on, onChanged: (v) => set(() => on = v)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(_focusHas('Luz'), isTrue);
    await _key(t, LogicalKeyboardKey.arrowRight);
    expect(FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<SsSwitch>(), isNotNull);
    await _key(t, LogicalKeyboardKey.select);
    expect(on, isTrue);
    await _key(t, LogicalKeyboardKey.arrowLeft);
    expect(_focusHas('Luz'), isTrue);
  });

  testWidgets('SsSegmented: cada segmento recebe foco e o OK escolhe', (t) async {
    var v = 'a';
    await t.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, set) => Column(
            children: [
              SsButton(label: 'Topo', autofocus: true, onPressed: () {}),
              SsSegmented<String>(
                segments: const [('a', 'Caixa'), ('b', 'Arquivadas')],
                value: v,
                onChanged: (x) => set(() => v = x),
              ),
            ],
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await _key(t, LogicalKeyboardKey.arrowDown);
    await _key(t, LogicalKeyboardKey.arrowRight);
    expect(_rings, findsOneWidget);
    await _key(t, LogicalKeyboardKey.select);
    expect(v, 'b');
  });

  testWidgets('SsSearchField e SsTextField de várias linhas: param no foco, o OK edita e as setas saem', (t) async {
    await t.pumpWidget(
      _app(
        Column(
          children: [
            SsButton(label: 'Topo', autofocus: true, onPressed: () {}),
            const SsSearchField(),
            const SsTextField(label: 'Notas', maxLines: 4),
            SsButton(label: 'Embaixo', onPressed: () {}),
          ],
        ),
      ),
    );
    await t.pumpAndSettle();
    EditableText? campo() => FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<EditableText>();
    await _key(t, LogicalKeyboardKey.arrowDown);
    expect(campo(), isNotNull, reason: 'a busca recebe o foco');
    expect(campo()!.readOnly, isTrue, reason: 'parada pelo foco: sem teclado');
    await _key(t, LogicalKeyboardKey.select);
    expect(campo()!.readOnly, isFalse, reason: 'o OK entra na edição');
    await _key(t, LogicalKeyboardKey.arrowDown);
    expect(campo()?.maxLines, 4, reason: 'a seta para baixo sai da busca');
    expect(campo()!.readOnly, isTrue);
    await _key(t, LogicalKeyboardKey.arrowDown);
    expect(_focusHas('Embaixo'), isTrue, reason: 'e sai do campo de várias linhas parado pelo foco');
  });
}
