// v1.112.1 (minha-automacao-app#23): o fundo que escurece atrás do menu lateral aberto não vira, no leitor de tela, um
// nó da tela inteira tocável e sem rótulo; fica o "Fechar". O toque no fundo continua fechando o menu.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:componentes_ui/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

const _abas = [SsNavItem(Icons.home_outlined, 'Início'), SsNavItem(Icons.receipt_long_outlined, 'Pedidos')];

Widget _app(ThemeData theme) => MaterialApp(
  theme: theme,
  locale: const Locale('pt', 'BR'),
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  home: SsNavScaffold(
    peek: false,
    navBar: SsNavBar(items: _abas, currentIndex: 0, onTap: (_) {}),
    sideMenu: SsSideMenu(
      title: 'Meu App',
      icon: Icons.storefront_rounded,
      sections: [
        SsSideMenuSection(title: 'Painéis', [
          SsSideMenuItem(Icons.dashboard_outlined, 'Casa', selected: true, onTap: () {}),
          SsSideMenuItem(Icons.error_outline_rounded, 'Alertas', badge: 2, onTap: () {}),
        ]),
      ],
    ),
    body: const SizedBox.expand(),
  ),
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('versão 1.115.0; seção no README, linha em Versões e paridade', () {
    expect(ssComponentesUiVersion, '1.115.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.115.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.112.1: o fundo do menu lateral com rótulo no leitor de tela'));
    expect(readme, contains('- `v1.112.1` ('));
    expect(readme, contains('ref: v1.115.0'));
    expect(readme.indexOf('## v1.112.1'), lessThan(readme.indexOf('## v1.112.0')));
    expect(File('../paridade.yml').readAsStringSync(), contains('v1.112.1: sem par novo'));
  });

  for (final (modo, theme) in [('claro', AppTheme.light), ('escuro', AppTheme.dark)]) {
    testWidgets('menu aberto passa no ssA11yAudit ($modo)', (t) async {
      await t.pumpWidget(_app(theme));
      t.state<SsSideMenuHostState>(find.byType(SsSideMenuHost)).open();
      await t.pumpAndSettle();
      await ssA11yAudit(t);
      // O "Fechar" do fundo segue no leitor de tela e fecha o menu.
      expect(find.bySemanticsLabel(SsStrings.pt.close), findsWidgets);
    });
  }

  testWidgets('tocar no fundo fecha o menu', (t) async {
    await t.pumpWidget(_app(AppTheme.light));
    final host = t.state<SsSideMenuHostState>(find.byType(SsSideMenuHost));
    host.open();
    await t.pumpAndSettle();
    expect(host.isOpen, isTrue);
    await t.tapAt(const Offset(780, 300));
    await t.pumpAndSettle();
    expect(host.isOpen, isFalse);
  });
}
