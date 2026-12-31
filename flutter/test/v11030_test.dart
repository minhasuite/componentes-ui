// v1.103.0 (minhasuite/issues#354): o título que se decifra na tela de entrada (SsAuthLayout, .folhinha nas três
// variantes e .cartaz) e no onboarding (SsOnboarding), com o modo do SsScrambleText que herda a fonte (mono: false).
// Termina no título exato, mostra pronto com "Reduzir movimento", some com o parâmetro desligado, o leitor de tela lê
// um cabeçalho só com o texto final, o tamanho não muda do 1º quadro ao fim e, no onboarding, só a 1ª vez de cada página.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {ThemeData? theme, bool reduzir = false, Size tela = const Size(390, 844)}) => MaterialApp(
  theme: theme ?? AppTheme.light,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduzir, size: tela),
    child: child!,
  ),
  home: Scaffold(body: child),
);

const _form = [Text('formulário')];

/// Os três construtores (e as três variantes da folhinha), com [scramble] no parâmetro.
Map<String, Widget Function(bool scramble)> get _entradas => {
  'padrão': (s) => SsAuthLayout(
    title: 'Entrar',
    subtitle: 'no Meu Gestor',
    halo: (Colors.red, Colors.blue),
    scrambleTitle: s,
    children: _form,
  ),
  for (final v in SsAuthVariant.values)
    'folhinha ${v.name}': (s) => SsAuthLayout.folhinha(
      product: 'Meu Gestor',
      title: 'Entrar',
      variant: v,
      date: DateTime(2026, 12, 22),
      scrambleTitle: s,
      children: _form,
    ),
  'cartaz': (s) => SsAuthLayout.cartaz(product: 'Minhas Vendas', title: 'Entrar', scrambleTitle: s, children: _form),
};

/// O texto que aparece agora no título (a camada animada; não há texto de reserva na árvore).
String _titulo(WidgetTester t) {
  final rich = t
      .widgetList<RichText>(find.descendant(of: find.byType(SsScrambleText), matching: find.byType(RichText)))
      .toList();
  expect(rich, hasLength(1), reason: 'um texto só: a reserva é medida, sem widget de texto a mais');
  return rich.single.text.toPlainText().replaceAll('\n', ' ');
}

Future<void> _desmonta(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
  expect(t.takeException(), isNull);
}

/// Um nó de cabeçalho só com o [texto]: nada dos glifos sorteados.
void _umCabecalho(WidgetTester t, String texto, {bool exato = true}) {
  final nos = find.semantics
      .byPredicate((n) => n.flagsCollection.isHeader && n.label.contains(texto))
      .evaluate()
      .toList();
  expect(nos, hasLength(1));
  // Desligado, o Text de antes junta ao cabeçalho o texto vizinho (o da página); ligado, o rótulo é o texto exato.
  if (exato) {
    expect(nos.single.label, texto);
  } else {
    expect(nos.single.label, startsWith(texto));
  }
}

/// O construtor padrão mostra o ícone do app (assets/branding/icon.png), que o pacote não tem.
void _semIcone() {
  final original = FlutterError.onError;
  FlutterError.onError = (d) {
    if ('${d.exception}'.contains('Unable to load asset')) return;
    original?.call(d);
  };
  addTearDown(() => FlutterError.onError = original);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('SsScrambleText(mono: false)', () {
    testWidgets('herda a fonte do pai e o tamanho é o mesmo do 1º quadro ao fim (centrado, em duas linhas)', (t) async {
      const frase = 'Venda na rua, mesmo sem sinal de internet';
      const estilo = TextStyle(fontSize: 24, fontWeight: FontWeight.w800, height: 1.2);
      await t.pumpWidget(
        _app(
          const Center(
            child: SizedBox(
              width: 260,
              child: DefaultTextStyle(
                style: TextStyle(fontFamily: 'Roboto', color: Colors.black),
                child: _Texto(frase, estilo),
              ),
            ),
          ),
        ),
      );
      final inicio = t.getSize(find.byType(SsScrambleText));
      expect(_titulo(t), isNot(frase));
      expect(_titulo(t).length, frase.length, reason: 'as quebras são as da frase final, sem letra a mais');
      // Do tamanho de um Text comum com a mesma fonte e largura (a cópia invisível).
      final painter = TextPainter(
        text: const TextSpan(
          text: frase,
          style: TextStyle(fontFamily: 'Roboto', fontSize: 24, fontWeight: FontWeight.w800, height: 1.2),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 260);
      expect(inicio.height, painter.height);
      expect(painter.computeLineMetrics().length, greaterThan(1), reason: 'o teste cobre o título de várias linhas');
      painter.dispose();
      for (var i = 0; i < 25; i++) {
        await t.pump(const Duration(milliseconds: 60));
        expect(t.getSize(find.byType(SsScrambleText)), inicio);
      }
      await t.pumpAndSettle();
      expect(_titulo(t), frase);
      expect(t.getSize(find.byType(SsScrambleText)), inicio);
      final rich = t.widget<RichText>(
        find.descendant(of: find.byType(SsScrambleText), matching: find.byType(RichText)),
      );
      expect(rich.text.style?.fontFamily, 'Roboto', reason: 'fonte do pai, não DM Mono');
      expect(rich.textAlign, TextAlign.center);
      await _desmonta(t);
    });
  });

  group('SsAuthLayout: o título se decifra', () {
    for (final e in _entradas.entries) {
      testWidgets('${e.key}: começa embaralhado e termina no título exato, sem mudar de tamanho', (t) async {
        _semIcone();
        final h = t.ensureSemantics();
        await t.pumpWidget(_app(e.value(true)));
        expect(find.byType(SsScrambleText), findsOneWidget);
        final inicio = t.getSize(find.byType(SsScrambleText));
        expect(_titulo(t), isNot('Entrar'));
        _umCabecalho(t, 'Entrar');
        await t.pump(const Duration(milliseconds: 700));
        expect(t.getSize(find.byType(SsScrambleText)), inicio);
        await t.pumpAndSettle();
        expect(_titulo(t), 'Entrar');
        expect(t.getSize(find.byType(SsScrambleText)), inicio);
        _umCabecalho(t, 'Entrar');
        await _desmonta(t);
        h.dispose();
      });

      testWidgets('${e.key}: Reduzir movimento mostra o título pronto no 1º quadro', (t) async {
        _semIcone();
        await t.pumpWidget(_app(e.value(true), reduzir: true));
        expect(_titulo(t), 'Entrar');
        await _desmonta(t);
      });

      testWidgets('${e.key}: scrambleTitle: false é o Text de antes', (t) async {
        _semIcone();
        final h = t.ensureSemantics();
        await t.pumpWidget(_app(e.value(false)));
        expect(find.byType(SsScrambleText), findsNothing);
        expect(find.text('Entrar'), findsOneWidget);
        _umCabecalho(t, 'Entrar', exato: false);
        await _desmonta(t);
        h.dispose();
      });
    }

    testWidgets('reconstruir com o mesmo título (senha errada) não toca de novo', (t) async {
      Widget tela(String? erro) => _app(
        SsAuthLayout.folhinha(
          product: 'Meu Gestor',
          title: 'Entrar',
          // v1.120.0: o padrão passou a false; aqui o teste é do título que se decifra.
          scrambleTitle: true,
          children: [if (erro != null) SsAuthError(erro), ..._form],
        ),
      );
      await t.pumpWidget(tela(null));
      await t.pumpAndSettle();
      expect(_titulo(t), 'Entrar');
      await t.pumpWidget(tela('Senha errada'));
      expect(_titulo(t), 'Entrar', reason: 'o mesmo título não recomeça');
      expect(t.hasRunningAnimations, isFalse);
      await _desmonta(t);
    });

    testWidgets('o campo de e-mail recebe o foco durante a animação', (t) async {
      final foco = FocusNode();
      await t.pumpWidget(
        _app(
          SsAuthLayout.folhinha(
            product: 'Meu Gestor',
            title: 'Entrar',
            scrambleTitle: true,
            children: [TextField(focusNode: foco, autofocus: true)],
          ),
        ),
      );
      await t.pump();
      expect(foco.hasFocus, isTrue);
      await t.pump(const Duration(milliseconds: 300));
      expect(foco.hasFocus, isTrue);
      await t.pumpAndSettle();
      expect(foco.hasFocus, isTrue);
      await _desmonta(t);
      foco.dispose();
    });

    testWidgets('mesma fonte, tamanho e cor do título de antes, no claro e no escuro', (t) async {
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        await t.pumpWidget(
          _app(
            SsAuthLayout.folhinha(product: 'Meu Gestor', title: 'Entrar', scrambleTitle: false, children: _form),
            theme: theme,
          ),
        );
        final antes = t.widget<Text>(find.text('Entrar')).style!;
        final tamanhoAntes = t.getSize(find.text('Entrar'));
        await _desmonta(t);
        await t.pumpWidget(
          _app(
            SsAuthLayout.folhinha(product: 'Meu Gestor', title: 'Entrar', scrambleTitle: true, children: _form),
            theme: theme,
          ),
        );
        await t.pumpAndSettle();
        final rich = t.widget<RichText>(
          find.descendant(of: find.byType(SsScrambleText), matching: find.byType(RichText)),
        );
        expect(rich.text.style?.fontFamily, antes.fontFamily);
        expect(rich.text.style?.fontSize, antes.fontSize);
        expect(rich.text.style?.color, antes.color);
        expect(rich.text.style?.fontWeight, antes.fontWeight);
        expect(t.getSize(find.byType(SsScrambleText)), tamanhoAntes);
        await _desmonta(t);
      }
    });
  });

  group('SsOnboarding: o título de cada página se decifra na 1ª vez', () {
    const paginas = [
      SsOnboardingPage(title: 'Venda na rua', text: 'a'),
      SsOnboardingPage(title: 'Mesmo sem sinal', text: 'b'),
      SsOnboardingPage(title: 'Tudo sobe depois', text: 'c'),
    ];

    String atual(WidgetTester t) {
      final s = find.byType(SsScrambleText);
      if (s.evaluate().isEmpty) return '';
      return _titulo(t);
    }

    testWidgets('inicial ao abrir, a próxima quando fica atual e, voltando, pronta', (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(SsOnboarding(pages: paginas, onDone: () {})));
      expect(find.byType(SsScrambleText), findsOneWidget);
      expect(atual(t), isNot('Venda na rua'));
      _umCabecalho(t, 'Venda na rua');
      await t.pump(const Duration(milliseconds: 1500));
      expect(atual(t), 'Venda na rua');

      await t.tap(find.text('Continuar'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      // Página 2 é a atual: o título dela é o que se decifra; o da 1ª fica pronto.
      expect(find.byType(SsScrambleText), findsOneWidget);
      await t.pump(const Duration(milliseconds: 1500));
      expect(atual(t), 'Mesmo sem sinal');
      _umCabecalho(t, 'Mesmo sem sinal');

      // Voltar: a 1ª já foi vista, então o título aparece pronto (Text comum), sem animar.
      await t.fling(find.byType(PageView), const Offset(300, 0), 1000);
      for (var i = 0; i < 40; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(atual(t), '', reason: 'nenhum título se decifrando');
      expect(find.text('Venda na rua'), findsOneWidget);
      _umCabecalho(t, 'Venda na rua', exato: false);
      await _desmonta(t);
      h.dispose();
    });

    testWidgets('o botão Continuar responde durante a animação', (t) async {
      var feito = 0;
      await t.pumpWidget(_app(SsOnboarding(pages: paginas.sublist(0, 2), onDone: () => feito++)));
      await t.tap(find.text('Continuar'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('Começar'), findsOneWidget);
      await t.tap(find.text('Começar'));
      expect(feito, 1);
      await _desmonta(t);
    });

    testWidgets('Reduzir movimento: o título já pronto no 1º quadro', (t) async {
      await t.pumpWidget(_app(SsOnboarding(pages: paginas, onDone: () {}), reduzir: true));
      expect(atual(t), 'Venda na rua');
      await _desmonta(t);
    });

    testWidgets('scrambleTitles: false: sem SsScrambleText, com o título de antes', (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(SsOnboarding(pages: paginas, onDone: () {}, scrambleTitles: false)));
      expect(find.byType(SsScrambleText), findsNothing);
      final texto = t.widget<Text>(find.text('Venda na rua'));
      expect(texto.style?.fontSize, AppType.screenTitle);
      expect(texto.style?.fontWeight, FontWeight.w800);
      _umCabecalho(t, 'Venda na rua', exato: false);
      await _desmonta(t);
      h.dispose();
    });
  });

  test('versão 1.116.0; seção no README, linha em Versões, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.131.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.131.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.103.0: o título que se decifra na entrada e no onboarding'));
    expect(readme, contains('- `v1.103.0` ('));
    expect(readme, contains('minhasuite/issues#354'));
    expect(readme, contains('ref: v1.131.0'));
    expect(readme.indexOf('## v1.103.0'), lessThan(readme.indexOf('## v1.102.0')));
    expect(File('../paridade.yml').readAsStringSync(), contains('v1.103.0:'));
    expect(File('test/catalogo.dart').readAsStringSync(), contains('comV11030('));
    final cat = File('test/catalogo_v11030.dart').readAsStringSync();
    for (final e in [
      "'ss-scramble-title'",
      "'entrada-decifrando'",
      "'onboarding-decifrando'",
      "'desligado'",
      "'reduzido'",
    ]) {
      expect(cat, contains(e));
    }
  });
}

class _Texto extends StatelessWidget {
  const _Texto(this.frase, this.estilo);
  final String frase;
  final TextStyle estilo;

  @override
  Widget build(BuildContext context) => SsScrambleText(frase, mono: false, textAlign: TextAlign.center, style: estilo);
}
