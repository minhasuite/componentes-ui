// v1.120.0 (minhasuite/issues#428): o login padrão dos apps (SsAuthLayout) cabe numa tela só, sem rolar, em 360×640 e
// 412×915 com fonte 1,0 e 1,6 e as barras do Android (3 botões e gestos); com o teclado aberto sobe só o necessário
// para o campo em foco e o Entrar; o título não se embaralha mais por padrão; o rodapé (footer:) e a peça
// SsAuthLegalLinks ("Termos de uso | Política de privacidade").
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

void _nada() {}

/// O formulário do modo Entrar como os apps montam (Meu Financeiro: Google ao lado do Entrar).
List<Widget> _entrar() => [
  const SsTextField(label: 'E-mail', icon: Icons.mail_outline, keyboardType: TextInputType.emailAddress),
  const SizedBox(height: 12),
  const SsTextField(label: 'Senha', icon: Icons.lock_outline, obscureText: true),
  const SizedBox(height: 24),
  Row(
    children: [
      Expanded(
        child: SsButton(label: 'Entrar', onPressed: _nada),
      ),
      const SizedBox(width: 12),
      SsGoogleButton(onTap: _nada),
    ],
  ),
  const SizedBox(height: 8),
  SsButton(label: 'Criar conta', variant: SsButtonVariant.ghost, onPressed: _nada),
  SsButton.text(label: 'Esqueci minha senha', onPressed: _nada),
];

/// O modo Criar conta (nome, e-mail, senha com ajuda e o aviso de termos de consentimento, sem o rodapé).
List<Widget> _cadastro() => [
  const SsTextField(label: 'Seu nome', icon: Icons.person_outline),
  const SizedBox(height: 12),
  const SsTextField(label: 'E-mail', icon: Icons.mail_outline),
  const SizedBox(height: 12),
  const SsTextField(label: 'Senha', icon: Icons.lock_outline, obscureText: true, helperText: 'Ao menos 8 caracteres'),
  const SizedBox(height: 24),
  SsButton(label: 'Criar conta', onPressed: _nada),
  const SizedBox(height: 12),
  SsTermsNotice(termsUrl: 't', privacyUrl: 'p', onOpen: (_) {}),
  const SizedBox(height: 8),
  SsButton(label: 'Já tenho conta', variant: SsButtonVariant.ghost, onPressed: _nada),
];

final _abertos = <String>[];

Widget _login({
  List<Widget>? children,
  bool footer = true,
  String title = 'Entrar',
  bool? scramble,
  ThemeData? theme,
  bool resize = true,
}) => MaterialApp(
  theme: theme ?? AppTheme.light,
  home: Scaffold(
    resizeToAvoidBottomInset: resize,
    body: scramble == null
        ? SsAuthLayout(
            title: title,
            subtitle: 'no Meu Financeiro',
            halo: (Colors.teal, Colors.indigo),
            footer: [
              if (footer) SsAuthLegalLinks(termsUrl: 'https://t', privacyUrl: 'https://p', onOpen: _abertos.add),
            ],
            children: children ?? _entrar(),
          )
        : SsAuthLayout(
            title: title,
            subtitle: 'no Meu Financeiro',
            halo: (Colors.teal, Colors.indigo),
            scrambleTitle: scramble,
            children: children ?? _entrar(),
          ),
  ),
);

/// O ícone do app (assets/branding/icon.png) não existe no pacote: erro de imagem não conta.
void _semIcone() {
  final original = FlutterError.onError;
  FlutterError.onError = (d) {
    if ('${d.exception}'.contains('Unable to load asset')) return;
    original?.call(d);
  };
  addTearDown(() => FlutterError.onError = original);
}

/// Aparelho de [size] dp (densidade 3), com a barra de status de 24 e a de navegação de [nav] embaixo.
void _aparelho(WidgetTester t, Size size, {double scale = 1, double nav = 48, double teclado = 0}) {
  const dpr = 3.0;
  t.view.devicePixelRatio = dpr;
  t.view.physicalSize = size * dpr;
  t.view.viewPadding = FakeViewPadding(top: 24 * dpr, bottom: nav * dpr);
  t.view.padding = FakeViewPadding(top: 24 * dpr, bottom: teclado > 0 ? 0 : nav * dpr);
  t.view.viewInsets = FakeViewPadding(bottom: teclado * dpr);
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(() {
    t.view.reset();
    t.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

void _teclado(WidgetTester t, double teclado, {double nav = 48}) {
  const dpr = 3.0;
  t.view.viewInsets = FakeViewPadding(bottom: teclado * dpr);
  t.view.padding = FakeViewPadding(top: 24 * dpr, bottom: teclado > 0 ? 0 : nav * dpr);
}

double _rolagem(WidgetTester t) {
  final s = t.state<ScrollableState>(
    find.descendant(of: find.byType(SsAuthLayout), matching: find.byType(Scrollable)).first,
  );
  return s.position.maxScrollExtent;
}

double _offset(WidgetTester t) => t
    .state<ScrollableState>(find.descendant(of: find.byType(SsAuthLayout), matching: find.byType(Scrollable)).first)
    .position
    .pixels;

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('versão 1.120.0', () {
    expect(ssComponentesUiVersion, '1.136.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.136.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.120.0'));
    expect(readme, contains('ref: v1.136.0'));
  });

  group('cabe numa tela só, sem rolar', () {
    for (final size in const [Size(360, 640), Size(412, 915)]) {
      for (final scale in const [1.0, 1.6]) {
        for (final nav in const [48.0, 24.0]) {
          final nome = '${size.width.toInt()}×${size.height.toInt()}, fonte $scale, barra de $nav';
          testWidgets('Entrar em $nome', (t) async {
            _semIcone();
            _aparelho(t, size, scale: scale, nav: nav);
            await t.pumpWidget(_login());
            await t.pumpAndSettle();
            expect(t.takeException(), isNull, reason: 'sem overflow');
            for (final s in t.stateList<ScrollableState>(find.byType(Scrollable))) {
              expect(s.position.maxScrollExtent, 0, reason: 'nada rola');
            }
            final limite = size.height - nav;
            for (final f in [
              find.byType(SsAuthLegalLinks),
              find.text('Esqueci minha senha'),
              find.text('Criar conta'),
              find.byType(SsGoogleButton),
            ]) {
              expect(t.getRect(f).bottom, lessThanOrEqualTo(limite), reason: 'acima da barra de navegação: $f');
            }
            expect(
              t.getRect(find.byType(Image).first).top,
              greaterThanOrEqualTo(24),
              reason: 'abaixo da barra de status',
            );
            // O formulário não encolhe: o botão e o campo têm a altura de sempre.
            expect(t.getSize(find.byType(SsButton).first).height, greaterThanOrEqualTo(48));
          });
        }
      }
    }

    testWidgets('com espaço, o cabeçalho é o de sempre (ícone 72, título 28)', (t) async {
      _semIcone();
      _aparelho(t, const Size(412, 915));
      await t.pumpWidget(_login());
      await t.pumpAndSettle();
      expect(t.getSize(find.byType(Image).first), const Size(72, 72));
      expect(t.widget<Text>(find.text('Entrar').first).style!.fontSize, 28);
    });

    testWidgets('apertado, o cabeçalho desce de degrau (ícone e título menores), o formulário não', (t) async {
      _semIcone();
      _aparelho(t, const Size(360, 640), scale: 1.6);
      await t.pumpWidget(_login());
      await t.pumpAndSettle();
      final icone = t.getSize(find.byType(Image).first).height;
      expect(icone, lessThan(72));
      expect(icone, greaterThanOrEqualTo(40));
      final titulo = t.widget<Text>(find.text('Entrar').first).style!.fontSize!;
      expect(titulo, inInclusiveRange(AppType.title, AppType.screenTitle));
      expect(find.ancestor(of: find.byType(TextField), matching: find.byType(FittedBox)), findsNothing);
    });

    testWidgets('último recurso: o cadastro com fonte 1,6 em 360×640 rola até o fim, sem overflow', (t) async {
      _semIcone();
      _aparelho(t, const Size(360, 640), scale: 1.6);
      await t.pumpWidget(_login(children: _cadastro(), footer: false, title: 'Criar conta'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      final f = find.text('Já tenho conta');
      await t.scrollUntilVisible(f, 50, scrollable: find.byType(Scrollable).first);
      expect(t.getRect(f).bottom, lessThanOrEqualTo(640 - 48));
    });
  });

  group('teclado aberto', () {
    Rect entrar(WidgetTester t) => t.getRect(find.widgetWithText(SsButton, 'Entrar'));

    for (final resize in [true, false]) {
      testWidgets('sobe só o necessário para o campo em foco e o Entrar; trocar de campo não salta; fechar volta '
          '(Scaffold que ${resize ? '' : 'não '}encolhe o corpo)', (t) async {
        _semIcone();
        _aparelho(t, const Size(360, 640));
        await t.pumpWidget(_login(resize: resize));
        await t.pumpAndSettle();
        final antes = t.getRect(find.byType(Image).first);
        expect(_offset(t), 0);

        const teclado = 300.0;
        const visivel = 640 - teclado;
        await t.tap(find.byType(TextField).first);
        _teclado(t, teclado);
        await t.pumpAndSettle();
        final email = t.getRect(find.byType(TextField).first);
        expect(email.top, greaterThanOrEqualTo(24));
        expect(email.bottom, lessThanOrEqualTo(visivel));
        expect(entrar(t).bottom, lessThanOrEqualTo(visivel));
        final noEmail = _offset(t);
        expect(noEmail, greaterThan(0));
        expect(noEmail, lessThanOrEqualTo(_rolagem(t)));
        // O mínimo: o Entrar encosta no teclado (8 de folga), não sobe além.
        expect(visivel - entrar(t).bottom, lessThanOrEqualTo(8.5));

        await t.tap(find.byType(TextField).at(1));
        await t.pumpAndSettle();
        final senha = t.getRect(find.byType(TextField).at(1));
        expect(senha.bottom, lessThanOrEqualTo(visivel));
        expect(senha.top, greaterThanOrEqualTo(24));
        expect(entrar(t).bottom, lessThanOrEqualTo(visivel));
        expect(_offset(t), greaterThanOrEqualTo(noEmail), reason: 'sem salto: o deslocamento só cresce');
        expect(_offset(t), moreOrLessEquals(noEmail, epsilon: .5), reason: 'já cabia: não mexe');

        FocusManager.instance.primaryFocus?.unfocus();
        _teclado(t, 0);
        await t.pumpAndSettle();
        expect(_offset(t), 0);
        expect(t.getRect(find.byType(Image).first), antes, reason: 'volta à posição de antes');
        for (final s in t.stateList<ScrollableState>(find.byType(Scrollable))) {
          expect(s.position.maxScrollExtent, 0);
        }
      });
    }
  });

  group('título', () {
    testWidgets('não se embaralha por padrão: no 1º quadro já é o texto certo', (t) async {
      _semIcone();
      await t.pumpWidget(_login());
      expect(find.byType(SsScrambleText), findsNothing);
      expect(find.text('Entrar'), findsWidgets);
      expect(t.widget<Text>(find.text('Entrar').first).data, 'Entrar');
    });

    testWidgets('.cartaz e .folhinha também não, por padrão', (t) async {
      _semIcone();
      for (final w in [
        SsAuthLayout.cartaz(product: 'Minhas Vendas', title: 'Entrar', children: const [Text('f')]),
        SsAuthLayout.folhinha(product: 'Meu Gestor', title: 'Entrar', children: const [Text('f')]),
      ]) {
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(body: w),
          ),
        );
        expect(find.byType(SsScrambleText), findsNothing);
        expect(find.text('Entrar'), findsOneWidget);
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 2));
      }
    });

    testWidgets('scrambleTitle: true continua decifrando', (t) async {
      _semIcone();
      await t.pumpWidget(_login(scramble: true));
      expect(find.byType(SsScrambleText), findsOneWidget);
      await t.pumpAndSettle();
    });
  });

  group('rodapé e SsAuthLegalLinks', () {
    testWidgets('sem footer, nada a mais e o mesmo layout de footer vazio', (t) async {
      _semIcone();
      _aparelho(t, const Size(412, 915));
      await t.pumpWidget(_login(scramble: false));
      await t.pumpAndSettle();
      final sem = [for (final e in find.byType(SsButton).evaluate()) t.getRect(find.byWidget(e.widget))];
      final icone = t.getRect(find.byType(Image).first);
      expect(find.byType(SsAuthLegalLinks), findsNothing);
      expect(find.byType(Wrap), findsNothing);
      await t.pumpWidget(_login(footer: false));
      await t.pumpAndSettle();
      expect(find.byType(SsAuthLegalLinks), findsNothing);
      expect([for (final e in find.byType(SsButton).evaluate()) t.getRect(find.byWidget(e.widget))], sem);
      expect(t.getRect(find.byType(Image).first), icone);
    });

    testWidgets('os dois links abrem a URL, alvo de 48, no pé da tela e na área segura', (t) async {
      _semIcone();
      _abertos.clear();
      _aparelho(t, const Size(412, 915));
      await t.pumpWidget(_login());
      await t.pumpAndSettle();
      expect(find.textContaining('Termos de uso', findRichText: true), findsOneWidget);
      expect(find.textContaining('Política de privacidade', findRichText: true), findsOneWidget);
      final termos = find
          .ancestor(
            of: find.textContaining('Termos de uso', findRichText: true),
            matching: find.byType(GestureDetector),
          )
          .first;
      final priv = find
          .ancestor(
            of: find.textContaining('Política de privacidade', findRichText: true),
            matching: find.byType(GestureDetector),
          )
          .first;
      expect(t.getSize(termos).height, greaterThanOrEqualTo(48));
      expect(t.getSize(priv).height, greaterThanOrEqualTo(48));
      await t.tap(find.textContaining('Termos de uso', findRichText: true));
      await t.tap(find.textContaining('Política de privacidade', findRichText: true));
      // Tocar fora do texto, dentro do alvo, também abre.
      await t.tapAt(t.getRect(termos).topLeft + const Offset(2, 2));
      expect(_abertos, ['https://t', 'https://p', 'https://t']);
      final pe = t.getRect(find.byType(SsAuthLegalLinks)).bottom;
      expect(pe, lessThanOrEqualTo(915 - 48));
      expect(pe, greaterThan(915 - 48 - 48), reason: 'no pé da tela');
    });

    testWidgets('lido como link externo, em inglês e espanhol', (t) async {
      _semIcone();
      final h = t.ensureSemantics();
      for (final (locale, termos, priv) in const [
        (Locale('en'), 'Terms of Use', 'Privacy Policy'),
        (Locale('es'), 'Términos de uso', 'Política de privacidad'),
      ]) {
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            locale: locale,
            supportedLocales: SsStrings.supportedLocales,
            localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
            home: Scaffold(
              body: Center(
                child: SsAuthLegalLinks(termsUrl: 't', privacyUrl: 'p', onOpen: (_) {}),
              ),
            ),
          ),
        );
        expect(find.textContaining(termos, findRichText: true), findsOneWidget);
        expect(find.textContaining(priv, findRichText: true), findsOneWidget);
      }
      h.dispose();
    });
  });

  testWidgets('claro e escuro sem erro', (t) async {
    _semIcone();
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      await t.pumpWidget(_login(theme: theme));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(t.renderObject<RenderBox>(find.byType(SsAuthLegalLinks)).hasSize, isTrue);
    }
  });
}
