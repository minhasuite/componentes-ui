// v1.101.0 (minhasuite/issues#351): a busca que abre a partir da lupa, SsSearchField(collapsible: true). Fechada é só a
// lupa (botão "Buscar" para o leitor de tela, abre por toque, Enter ou Espaço); ao tocar, a caixa se alarga até a largura
// do pai e o TextField recebe o foco. Sem foco e vazia, volta à lupa; com texto, fica aberta; o ✕ limpa e mantém o foco.
// Reduzir movimento abre num quadro só. Sem collapsible, o campo de sempre.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(
  Widget child, {
  bool reduzir = false,
  double largura = 320,
  SsDensity density = SsDensity.standard,
  TextDirection dir = TextDirection.ltr,
}) => MaterialApp(
  theme: AppTheme.build(Brightness.light, density: density),
  locale: const Locale('pt', 'BR'),
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduzir),
    child: Directionality(textDirection: dir, child: child!),
  ),
  home: Scaffold(
    body: Center(
      child: SizedBox(
        width: largura,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            child,
            const TextField(key: ValueKey('outro')),
          ],
        ),
      ),
    ),
  ),
);

final _campo = find.descendant(of: find.byType(SsSearchField), matching: find.byType(TextField));
final _caixa = find.descendant(of: find.byType(SsSearchField), matching: find.byType(AnimatedContainer)).first;
final _lupa = find.descendant(of: find.byType(SsSearchField), matching: find.byIcon(Icons.search_rounded));

FocusNode _foco(WidgetTester t) => t.widget<TextField>(_campo).focusNode!;

double _largura(WidgetTester t) => t.getSize(_caixa).width;

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('versão 1.104.0; seção no README, linha em Versões, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.104.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.104.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.101.0: busca que abre a partir da lupa'));
    expect(readme, contains('- `v1.101.0` ('));
    expect(readme, contains('ref: v1.104.0'));
    expect(readme.indexOf('## v1.101.0'), lessThan(readme.indexOf('## v1.98.0')));
    expect(readme, contains('SsSearchField(collapsible: true'));
    expect(File('../paridade.yml').readAsStringSync(), contains('"js:ss-search-toggle"'));
    expect(File('test/catalogo.dart').readAsStringSync(), contains('comV11010('));
    expect(const SsSearchField().collapsible, isFalse);
    expect(const SsSearchField().collapsedAlignment, AlignmentDirectional.centerEnd);
  });

  testWidgets('fechada: só a lupa, quadrada na altura do campo, botão "Buscar" no leitor de tela', (t) async {
    final sem = t.ensureSemantics();
    await t.pumpWidget(_app(const SsSearchField(collapsible: true)));
    final d = SsDensity.standard;
    expect(_largura(t), d.fieldHeight - 4);
    expect(t.getSize(_caixa).height, d.fieldHeight - 4);
    // a lupa encaixa no fim (cresce para o início)
    final caixa = t.getRect(_caixa);
    final pai = t.getRect(find.byType(SsSearchField));
    expect(caixa.right, pai.right);
    expect(
      t.getSemantics(_lupa),
      matchesSemantics(isButton: true, label: 'Buscar', hasTapAction: true, isFocusable: true, hasEnabledState: false),
    );
    // o campo fechado está fora da árvore e do Tab
    expect(find.bySemanticsLabel('Buscar…'), findsNothing);
    expect(_foco(t).skipTraversal, isTrue);
    expect(_foco(t).hasFocus, isFalse);
    sem.dispose();
  });

  testWidgets('tocar na lupa: alarga até a largura do pai e o TextField recebe o foco', (t) async {
    await t.pumpWidget(_app(const SsSearchField(collapsible: true)));
    await t.tap(_lupa);
    await t.pump();
    expect(_foco(t).hasFocus, isTrue);
    expect(t.testTextInput.isVisible, isTrue);
    await t.pump(SsMotion.medium ~/ 2);
    final meio = _largura(t);
    expect(meio, greaterThan(SsDensity.standard.fieldHeight - 4));
    expect(meio, lessThan(320));
    await t.pumpAndSettle();
    expect(_largura(t), 320);
    expect(t.takeException(), isNull);
  });

  testWidgets('sem foco e vazia, volta à lupa', (t) async {
    await t.pumpWidget(_app(const SsSearchField(collapsible: true)));
    await t.tap(_lupa);
    await t.pumpAndSettle();
    expect(_largura(t), 320);
    await t.tap(find.byKey(const ValueKey('outro')));
    await t.pumpAndSettle();
    expect(_foco(t).hasFocus, isFalse);
    expect(_largura(t), SsDensity.standard.fieldHeight - 4);
    expect(_foco(t).skipTraversal, isTrue);
  });

  testWidgets('com texto, perde o foco e continua aberta', (t) async {
    await t.pumpWidget(_app(const SsSearchField(collapsible: true)));
    await t.tap(_lupa);
    await t.pumpAndSettle();
    await t.enterText(_campo, 'arroz');
    await t.tap(find.byKey(const ValueKey('outro')));
    await t.pumpAndSettle();
    expect(_foco(t).hasFocus, isFalse);
    expect(_largura(t), 320);
  });

  testWidgets('o ✕ limpa e o campo continua aberto e focado', (t) async {
    final ditos = <String>[];
    await t.pumpWidget(_app(SsSearchField(collapsible: true, onChanged: ditos.add)));
    await t.tap(_lupa);
    await t.pumpAndSettle();
    await t.enterText(_campo, 'feijão');
    await t.pump();
    await t.tap(find.byIcon(Icons.close_rounded));
    await t.pumpAndSettle();
    expect(t.widget<TextField>(_campo).controller!.text, isEmpty);
    expect(ditos.last, '');
    expect(_foco(t).hasFocus, isTrue);
    expect(_largura(t), 320);
  });

  testWidgets('Reduzir movimento: um pump só e já está aberta e focada', (t) async {
    await t.pumpWidget(_app(const SsSearchField(collapsible: true), reduzir: true));
    await t.tap(_lupa);
    await t.pump();
    expect(_foco(t).hasFocus, isTrue);
    expect(_largura(t), 320);
    // e fecha direto também
    await t.tap(find.byKey(const ValueKey('outro')));
    await t.pump();
    expect(_largura(t), SsDensity.standard.fieldHeight - 4);
  });

  testWidgets('teclado físico: Tab chega à lupa e Enter ou Espaço abrem', (t) async {
    for (final tecla in [LogicalKeyboardKey.enter, LogicalKeyboardKey.space]) {
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(_app(const SsSearchField(collapsible: true)));
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
      expect(_foco(t).hasFocus, isFalse);
      expect(FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<SsSearchField>(), isNotNull);
      await t.sendKeyEvent(tecla);
      await t.pumpAndSettle();
      expect(_foco(t).hasFocus, isTrue, reason: '$tecla');
      expect(_largura(t), 320);
    }
  });

  testWidgets('começa aberta com texto no controller ou autofocus; suffix só aberta', (t) async {
    final c = TextEditingController(text: 'arroz');
    await t.pumpWidget(_app(SsSearchField(collapsible: true, controller: c)));
    expect(_largura(t), 320);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(_app(const SsSearchField(collapsible: true, autofocus: true)));
    await t.pump();
    expect(_largura(t), 320);
    expect(_foco(t).hasFocus, isTrue);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(_app(const SsSearchField(collapsible: true, suffix: Icon(Icons.tune_rounded))));
    expect(find.byIcon(Icons.tune_rounded), findsNothing);
    await t.tap(_lupa);
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.tune_rounded), findsOneWidget);
    c.dispose();
  });

  testWidgets('encaixe no início cresce para o fim; RTL segue a direção', (t) async {
    await t.pumpWidget(
      _app(const SsSearchField(collapsible: true, collapsedAlignment: AlignmentDirectional.centerStart)),
    );
    expect(t.getRect(_caixa).left, t.getRect(find.byType(SsSearchField)).left);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(_app(const SsSearchField(collapsible: true), dir: TextDirection.rtl));
    // no RTL o "fim" é a esquerda
    expect(t.getRect(_caixa).left, t.getRect(find.byType(SsSearchField)).left);
  });

  testWidgets('largura sem limite (Row sem Expanded): abre até o teto, sem estourar', (t) async {
    await t.pumpWidget(
      _app(
        const SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [SsSearchField(collapsible: true)]),
        ),
        largura: 600,
      ),
    );
    await t.tap(_lupa);
    await t.pumpAndSettle();
    expect(_largura(t), SsSearchField.collapsibleMaxWidth);
    expect(t.takeException(), isNull);
  });

  testWidgets('nas três densidades a lupa fechada tem a altura do campo aberto e a linha não pula', (t) async {
    for (final d in SsDensity.values) {
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(_app(const SsSearchField(collapsible: true), density: d));
      final fechada = t.getSize(find.byType(SsSearchField)).height;
      expect(_largura(t), d.fieldHeight - 4);
      await t.tap(_lupa);
      await t.pumpAndSettle();
      expect(t.getSize(find.byType(SsSearchField)).height, fechada);
      expect(t.getSize(_caixa).height, d.fieldHeight - 4);
    }
  });

  testWidgets('compacta fechada: o toque vale 48 também na horizontal (a caixa tem 40)', (t) async {
    await t.pumpWidget(_app(const SsSearchField(collapsible: true), density: SsDensity.compact));
    final caixa = t.getRect(_caixa);
    expect(caixa.width, lessThan(SsDensity.compact.minTarget));
    // 3 px antes da borda inicial da caixa, dentro da sobra de (48 − 40) / 2 = 4
    await t.tapAt(Offset(caixa.left - 3, caixa.center.dy));
    await t.pump();
    expect(_foco(t).hasFocus, isTrue);
  });

  testWidgets('sem collapsible: o campo de sempre (sem botão de lupa, o TextField no Tab)', (t) async {
    await t.pumpWidget(_app(const SsSearchField()));
    expect(_foco(t).skipTraversal, isFalse);
    expect(
      find.descendant(of: find.byType(SsSearchField), matching: find.byType(FocusableActionDetector)),
      findsNothing,
    );
    expect(find.descendant(of: find.byType(SsSearchField), matching: find.byType(LayoutBuilder)), findsNothing);
    await t.tap(_campo);
    await t.pump();
    expect(_foco(t).hasFocus, isTrue);
  });
}
