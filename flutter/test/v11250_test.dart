// v1.125.0 (minhasuite/issues#462, ui-design 6b): a tela de ponta a ponta. O recuo das áreas do sistema com a
// navegação de 3 botões (48 dp) e de gestos (24 dp), no claro e no escuro: a SsNavBar, o fim de uma lista longa, o
// rodapé do SsAuthLayout e o botão de uma SsSheet acima da barra; o SafeArea dentro do shell sem dobrar a folga; o
// estilo das barras (o brilho dos ícones) pelo tema; a faixa só com 3 botões; e o ssEdgeToEdge sem quebrar no teste.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:componentes_ui/testing.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void _nada() {}

const _tamanho = Size(412, 915);
const _status = 24.0;

/// Os dois modos de navegação do Android.
const _navegacoes = {'3 botões': 48.0, 'gestos': 24.0};

void _aparelho(WidgetTester tester, double nav, {double right = 0}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = _tamanho;
  final p = FakeViewPadding(top: _status, bottom: nav, right: right);
  tester.view.padding = p;
  tester.view.viewPadding = p;
  addTearDown(tester.view.reset);
}

Widget _app(Widget home, Brightness b) => MaterialApp(
  theme: b == Brightness.dark ? AppTheme.dark : AppTheme.light,
  localizationsDelegates: [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  supportedLocales: SsStrings.supportedLocales,
  locale: const Locale('pt', 'BR'),
  builder: (context, child) => SsSystemBars(child: child!),
  home: home,
);

const _abas = [
  SsNavItem(Icons.home_outlined, 'Início', activeIcon: Icons.home_rounded),
  SsNavItem(Icons.list_alt_outlined, 'Lançamentos', activeIcon: Icons.list_alt_rounded),
  SsNavItem(Icons.menu_outlined, 'Mais', activeIcon: Icons.menu_rounded),
];

Widget _shell(Widget body) => SsNavScaffold(
  navBar: SsNavBar(items: _abas, currentIndex: 0, onTap: (_) {}),
  body: body,
);

/// Lista longa com o safeListPadding, como as telas empurradas e as abas.
Widget _lista() => Builder(
  builder: (context) => ListView(
    padding: safeListPadding(context),
    children: [
      for (var i = 0; i < 40; i++)
        SsListItem(key: ValueKey('item-$i'), title: 'Lançamento $i', subtitle: 'Hoje', onTap: _nada),
    ],
  ),
);

Future<void> _rolarAteOFim(WidgetTester tester) async {
  await tester.drag(find.byType(ListView), const Offset(0, -20000));
  await tester.pumpAndSettle();
}

/// O ícone do app (assets/branding/icon.png) não existe no pacote: erro de imagem não conta (como no v11200_test).
void _semIcone() {
  final original = FlutterError.onError;
  FlutterError.onError = (d) {
    if ('${d.exception}'.contains('Unable to load asset')) return;
    original?.call(d);
  };
  addTearDown(() => FlutterError.onError = original);
}

void main() {
  for (final b in Brightness.values) {
    final tema = b == Brightness.dark ? 'escuro' : 'claro';
    for (final MapEntry(key: modo, value: nav) in _navegacoes.entries) {
      group('$modo, $tema', () {
        testWidgets('a SsNavBar fica acima da barra e o último item da lista também', (tester) async {
          _aparelho(tester, nav);
          await tester.pumpWidget(_app(_shell(_lista()), b));
          await tester.pumpAndSettle();
          final limite = _tamanho.height - nav;
          for (final aba in _abas) {
            expect(tester.getRect(find.text(aba.label)).bottom, lessThanOrEqualTo(limite), reason: aba.label);
          }
          await _rolarAteOFim(tester);
          final ultimo = tester.getRect(find.byKey(const ValueKey('item-39')));
          // Acima da barra do sistema e da faixa da barra de abas (o círculo).
          expect(ultimo.bottom, lessThanOrEqualTo(limite - SsNavBar.barHeight));
        });

        testWidgets('um SafeArea dentro do shell não dobra a folga', (tester) async {
          _aparelho(tester, nav);
          final chave = GlobalKey();
          final topo = GlobalKey();
          await tester.pumpWidget(
            _app(
              _shell(
                SafeArea(
                  child: Stack(
                    children: [
                      Align(
                        alignment: Alignment.topCenter,
                        child: SizedBox(key: topo, height: 10, width: 10),
                      ),
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: SizedBox(key: chave, height: 10, width: 10),
                      ),
                    ],
                  ),
                ),
              ),
              b,
            ),
          );
          await tester.pumpAndSettle();
          final fim = tester.getRect(find.byKey(chave)).bottom;
          // O corpo termina na borda de cima da barra (barHeight + nav) e o SafeArea só tira a faixa do círculo.
          expect(fim, _tamanho.height - nav - SsNavBar.barHeight - SsNavBar.rise);
          // E o topo do SafeArea é só a barra de status, uma vez.
          expect(tester.getRect(find.byKey(topo)).top, _status);
        });

        testWidgets('o rodapé do SsAuthLayout fica acima da barra', (tester) async {
          _semIcone();
          _aparelho(tester, nav);
          await tester.pumpWidget(
            _app(
              Builder(
                builder: (context) => Scaffold(
                  body: SsAuthLayout(
                    title: 'Entrar',
                    subtitle: 'no Meu Financeiro',
                    halo: (SsColors.of(context).brandFrom, SsColors.of(context).brandTo),
                    footer: const [SsAuthLegalLinks(termsUrl: 'https://t', privacyUrl: 'https://p', onOpen: _abrir)],
                    children: [
                      const SsTextField(label: 'E-mail'),
                      SsButton(label: 'Entrar', onPressed: _nada),
                    ],
                  ),
                ),
              ),
              b,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.getRect(find.byType(SsAuthLegalLinks)).bottom, lessThanOrEqualTo(_tamanho.height - nav));
          expect(tester.getRect(find.text('Entrar').last).top, greaterThanOrEqualTo(_status));
        });

        testWidgets('o botão de uma SsSheet fica acima da barra', (tester) async {
          _aparelho(tester, nav);
          await tester.pumpWidget(
            _app(
              Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: SsButton(
                      label: 'Abrir',
                      onPressed: () => showSsSheet<void>(
                        context,
                        title: 'Filtrar',
                        child: SsButton(label: 'Aplicar', onPressed: _nada),
                      ),
                    ),
                  ),
                ),
              ),
              b,
            ),
          );
          await tester.tap(find.text('Abrir'));
          await tester.pumpAndSettle();
          expect(tester.getRect(find.text('Aplicar')).bottom, lessThanOrEqualTo(_tamanho.height - nav));
        });

        testWidgets('as barras seguem o tema e a faixa só aparece com 3 botões', (tester) async {
          _aparelho(tester, nav);
          await tester.pumpWidget(_app(const Scaffold(body: SizedBox.expand()), b));
          await tester.pumpAndSettle();
          final regiao = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
            find
                .descendant(of: find.byType(SsSystemBars), matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>))
                .first,
          );
          final icones = b == Brightness.dark ? Brightness.light : Brightness.dark;
          expect(regiao.value.statusBarIconBrightness, icones);
          expect(regiao.value.systemNavigationBarIconBrightness, icones);
          expect(regiao.value.statusBarColor, Colors.transparent);
          expect(regiao.value.systemNavigationBarColor, Colors.transparent);
          final faixa = find.byKey(const ValueKey('ss-system-bars-faixa'));
          if (nav >= SsSystemBars.threeButtonMin) {
            expect(faixa, findsOneWidget);
            expect(tester.getRect(faixa).height, nav);
            final ctx = tester.element(find.byType(Scaffold));
            expect(tester.widget<ColoredBox>(faixa).color, SsColors.of(ctx).surface);
          } else {
            expect(faixa, findsNothing);
          }
        });
      });
    }
  }

  testWidgets('o systemOverlayStyle que a tela pede continua valendo (a região de dentro ganha)', (tester) async {
    _aparelho(tester, 48);
    await tester.pumpWidget(
      _app(
        Scaffold(
          appBar: AppBar(title: const Text('Em cor'), systemOverlayStyle: SystemUiOverlayStyle.light),
        ),
        Brightness.light,
      ),
    );
    await tester.pumpAndSettle();
    final layer = tester.binding.renderViews.first.debugLayer!;
    final topo = layer.find<SystemUiOverlayStyle>(const Offset(200, 10));
    expect(topo?.statusBarIconBrightness, Brightness.light);
  });

  testWidgets('paisagem com 3 botões à direita: o corpo do SsAdaptiveScaffold recua uma vez', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(915, 412);
    const p = FakeViewPadding(top: _status, right: 48);
    tester.view.padding = p;
    tester.view.viewPadding = p;
    addTearDown(tester.view.reset);
    final chave = GlobalKey();
    await tester.pumpWidget(
      _app(
        SsAdaptiveScaffold(
          items: _abas,
          currentIndex: 0,
          onTap: (_) {},
          body: SafeArea(
            child: Align(
              alignment: Alignment.centerRight,
              child: SizedBox(key: chave, width: 10, height: 10),
            ),
          ),
        ),
        Brightness.light,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(chave)).right, 915 - 48);
    expect(find.byKey(const ValueKey('ss-system-bars-faixa')), findsOneWidget);
  });

  testWidgets('ssEdgeToEdge pode ser chamado de novo e não quebra no teste', (tester) async {
    final chamadas = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      chamadas.add(call);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await ssEdgeToEdge();
    await ssEdgeToEdge();
    final modos = chamadas.where((c) => c.method == 'SystemChrome.setEnabledSystemUIMode').toList();
    expect(modos, hasLength(2));
    expect(modos.every((c) => c.arguments == 'SystemUiMode.edgeToEdge'), isTrue);
  });

  group('ssSystemAreaCheck', () {
    Widget app(SsSystemAreaMode mode, {bool barras = true, bool safe = true}) => MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode.themeMode,
      localizationsDelegates: [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: SsStrings.supportedLocales,
      locale: const Locale('pt', 'BR'),
      builder: barras ? (context, child) => SsSystemBars(child: child!) : null,
      home: _shell(
        SsScreenHeader(
          title: 'Lançamentos',
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList.list(
                children: [for (var i = 0; i < 30; i++) SsListItem(title: 'Lançamento $i', onTap: _nada)],
              ),
            ),
          ],
        ),
      ),
    );

    testWidgets('passa com o shell e o SsSystemBars, nos 4 modos', (tester) async {
      await ssSystemAreaCheck(tester, name: 'lista', build: (mode) => app(mode));
    });

    testWidgets('reprova sem o SsSystemBars', (tester) async {
      await expectLater(
        () => ssSystemAreaCheck(
          tester,
          build: (mode) => app(mode, barras: false),
          modes: const [SsSystemAreaMode(Brightness.light, 48)],
        ),
        throwsA(isA<TestFailure>().having((e) => e.message, 'message', contains('sem o SsSystemBars'))),
      );
    });

    testWidgets('reprova texto sob a barra de navegação no fim da lista', (tester) async {
      await expectLater(
        () => ssSystemAreaCheck(
          tester,
          modes: const [SsSystemAreaMode(Brightness.dark, 48)],
          build: (mode) => MaterialApp(
            builder: (context, child) => SsSystemBars(child: child!),
            home: Scaffold(
              body: ListView(
                padding: const EdgeInsets.only(top: 24),
                children: [for (var i = 0; i < 40; i++) SizedBox(height: 48, child: Text('Item $i'))],
              ),
            ),
          ),
        ),
        throwsA(isA<TestFailure>().having((e) => e.message, 'message', contains('"Item 39" sob a barra de navegação'))),
      );
    });
  });

  test('versão', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.138.0'));
    expect(ssComponentesUiVersion, '1.138.0');
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.125.0: a tela de ponta a ponta'));
    expect(readme, contains('- `v1.125.0` ('));
    expect(readme.indexOf('## v1.125.0'), lessThan(readme.indexOf('## v1.124.0')));
  });
}

void _abrir(String _) {}
