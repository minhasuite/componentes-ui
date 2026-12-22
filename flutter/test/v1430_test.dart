// v1.43.0: trilho do tablet igual em todo app. Com sideMenu, o SsAdaptiveScaffold monta o SsSideMenuHost no modo
// largo e desenha no topo do trilho o botão "Abrir o menu" (menuBadge, menuButtonKey) e logo abaixo a ação principal
// opcional (railAction); o pé fica vazio. railHeader/railFooter obsoletos seguem valendo sem sideMenu.
// Origem: minhasuite/issues#212.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:componentes_ui/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _abas = [
  SsNavItem(Icons.home_outlined, 'Início', activeIcon: Icons.home_rounded),
  SsNavItem(Icons.receipt_long_outlined, 'Pedidos', activeIcon: Icons.receipt_long_rounded),
  SsNavItem(Icons.people_alt_outlined, 'Clientes', activeIcon: Icons.people_alt_rounded),
];

const _menu = SsSideMenu(
  title: 'Meu App',
  sections: [
    SsSideMenuSection([SsSideMenuItem(Icons.people_outline, 'Pessoas')], title: 'Cadastros'),
  ],
);

Widget _app(Widget home, {ThemeData? theme}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: theme ?? AppTheme.light,
  locale: const Locale('pt', 'BR'),
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  home: home,
);

Future<void> _largo(WidgetTester t) async {
  t.view.physicalSize = const Size(1000, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  SsSideMenuHost.debugResetPeek();
}

/// Deixa a dica de abrir o app correr até o fim (sem timer pendente no fim do teste).
Future<void> _assenta(WidgetTester t) async {
  await t.pump(const Duration(seconds: 1));
  await t.pump(const Duration(seconds: 4));
  await t.pumpAndSettle();
}

Widget _casca({String? badge, GlobalKey? chave, Widget? acao, Widget? header, Widget? footer}) => SsAdaptiveScaffold(
  items: _abas,
  currentIndex: 0,
  onTap: (_) {},
  body: const Center(child: Text('Corpo')),
  sideMenu: _menu,
  menuBadge: badge,
  menuButtonKey: chave,
  railAction: acao,
  // ignore: deprecated_member_use_from_same_package
  railHeader: header,
  // ignore: deprecated_member_use_from_same_package
  railFooter: footer,
);

void main() {
  test('versão 1.101.0; seção no README, linha em Versões e nota no paridade.yml', () {
    expect(ssComponentesUiVersion, '1.101.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.101.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.43.0: trilho do tablet igual em todo app'));
    expect(readme, contains('- `v1.43.0` ('));
    expect(File('../paridade.yml').readAsStringSync(), contains('v1.43.0: sem par novo'));
    expect(File('test/catalogo_v19_paridade_app.dart').readAsStringSync(), contains("'casca-larga-menu'"));
  });

  testWidgets('com sideMenu: botão "Abrir o menu" no topo do trilho, que abre o menu', (t) async {
    await _largo(t);
    await t.pumpWidget(_app(_casca()));
    final botao = find.ssTooltip('Abrir o menu');
    expect(botao, findsOneWidget);
    final trilho = t.getRect(find.byType(SsSideRail));
    final b = t.getRect(find.ancestor(of: botao, matching: find.byType(SsIconButton)));
    expect(b.top - trilho.top, lessThan(40), reason: 'o botão fica no topo do trilho');
    expect(b.width, greaterThanOrEqualTo(48));
    expect(b.height, greaterThanOrEqualTo(48));
    expect(find.text('Pessoas'), findsNothing);
    await t.tap(botao);
    await _assenta(t);
    expect(SsSideMenuHost.maybeOf(t.element(find.text('Corpo')))!.isOpen, isTrue);
    expect(find.text('CADASTROS'), findsOneWidget);
    expect(find.text('Pessoas'), findsOneWidget);
  });

  testWidgets('selo no botão do menu e a chave do passeio nele', (t) async {
    await _largo(t);
    final chave = GlobalKey();
    await t.pumpWidget(_app(_casca(badge: '3', chave: chave)));
    expect(find.descendant(of: find.byKey(chave), matching: find.text('3')), findsOneWidget);
    expect(t.widget<SsIconButton>(find.byKey(chave)).tooltip, 'Abrir o menu');
    await _assenta(t);
  });

  testWidgets('ação principal só quando passada, logo abaixo do botão do menu', (t) async {
    await _largo(t);
    await t.pumpWidget(_app(_casca()));
    expect(find.ssTooltip('Novo pedido'), findsNothing);
    await _assenta(t);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(
      _app(
        _casca(
          acao: SsIconButton(
            icon: Icons.add_rounded,
            tooltip: 'Novo pedido',
            color: AppColors.onDark,
            onPressed: () {},
          ),
        ),
      ),
    );
    final menu = t.getRect(find.ssTooltip('Abrir o menu'));
    final acao = t.getRect(find.ssTooltip('Novo pedido'));
    expect(acao.top, greaterThanOrEqualTo(menu.bottom));
    expect(acao.top - menu.bottom, lessThanOrEqualTo(16));
    expect(acao.center.dx, closeTo(menu.center.dx, .5), reason: 'alinhados no eixo do trilho');
    await _assenta(t);
  });

  testWidgets('com sideMenu, railHeader e railFooter antigos são ignorados e o pé fica vazio', (t) async {
    await _largo(t);
    await t.pumpWidget(
      _app(
        _casca(
          header: SsIconButton(icon: Icons.search_rounded, tooltip: 'Buscar', onPressed: () {}),
          footer: SsIconButton(icon: Icons.person_outline, tooltip: 'Conta', onPressed: () {}),
        ),
      ),
    );
    expect(find.ssTooltip('Abrir o menu'), findsOneWidget);
    expect(find.ssTooltip('Buscar'), findsNothing);
    expect(find.ssTooltip('Conta'), findsNothing);
    await _assenta(t);
  });

  testWidgets('sem sideMenu: railHeader e railFooter antigos ainda renderizam, sem botão do menu', (t) async {
    await _largo(t);
    await t.pumpWidget(
      _app(
        SsAdaptiveScaffold(
          items: _abas,
          currentIndex: 0,
          onTap: (_) {},
          body: const Text('Corpo'),
          // ignore: deprecated_member_use_from_same_package
          railHeader: SsIconButton(icon: Icons.search_rounded, tooltip: 'Buscar', onPressed: () {}),
          // ignore: deprecated_member_use_from_same_package
          railFooter: SsIconButton(icon: Icons.person_outline, tooltip: 'Conta', onPressed: () {}),
        ),
      ),
    );
    expect(find.ssTooltip('Buscar'), findsOneWidget);
    expect(find.ssTooltip('Conta'), findsOneWidget);
    expect(find.ssTooltip('Abrir o menu'), findsNothing);
    expect(find.byType(SsSideMenuHost), findsNothing);
  });

  testWidgets('no celular nada muda: o menu vai no SsNavScaffold, sem botão no topo', (t) async {
    t.view.physicalSize = const Size(390, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SsSideMenuHost.debugResetPeek();
    await t.pumpWidget(_app(_casca(badge: '3')));
    expect(find.byType(SsSideRail), findsNothing);
    expect(find.ssTooltip('Abrir o menu'), findsNothing);
    expect(find.byType(SsSideMenuHost), findsOneWidget);
    await _assenta(t);
  });

  for (final (nome, tema) in [('claro', AppTheme.light), ('escuro', AppTheme.dark)]) {
    testWidgets('trilho com menu e ação passa no ssA11yAudit ($nome)', (t) async {
      await _largo(t);
      await t.pumpWidget(
        _app(
          _casca(
            badge: '2',
            acao: SsIconButton(
              icon: Icons.add_rounded,
              tooltip: 'Novo pedido',
              color: AppColors.onDark,
              onPressed: () {},
            ),
          ),
          theme: tema,
        ),
      );
      await _assenta(t);
      await ssA11yAudit(t);
    });
  }
}
