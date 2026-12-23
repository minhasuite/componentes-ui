// v1.57.0: o teto da fonte do sistema (SsTextScaleClamp + ssMaxTextScale, minhasuite/issues#220), o mesmo valor
// que a auditoria de acessibilidade usa.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:componentes_ui/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Monta um MaterialApp com o SsTextScaleClamp no builder, como os apps, e devolve a escala que a tela vê.
Future<double> _escalaNaTela(WidgetTester tester, double sistema) async {
  tester.platformDispatcher.textScaleFactorTestValue = sistema;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  late double escala;
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => SsTextScaleClamp(child: child!),
      home: Builder(
        builder: (context) {
          escala = MediaQuery.textScalerOf(context).scale(1);
          return const Scaffold(body: Text('Mercado Central'));
        },
      ),
    ),
  );
  return escala;
}

void main() {
  test('o teto é 1,6 e a auditoria usa o mesmo valor', () {
    expect(ssMaxTextScale, 1.6);
    expect(ssA11yLargeText, const TextScaler.linear(ssMaxTextScale));
  });

  testWidgets('sistema em 3,0: abaixo do SsTextScaleClamp fica em 1,6', (tester) async {
    expect(await _escalaNaTela(tester, 3.0), 1.6);
  });

  testWidgets('sistema em 1,3: passa como está', (tester) async {
    expect(await _escalaNaTela(tester, 1.3), 1.3);
  });

  testWidgets('sistema em 1,0: nada muda', (tester) async {
    expect(await _escalaNaTela(tester, 1.0), 1.0);
  });

  testWidgets('a auditoria passa numa tela com o teto (o texto grande dela é o próprio teto)', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
        builder: (context, child) => SsTextScaleClamp(child: child!),
        home: const Scaffold(
          body: SsListItem(title: 'Mercado Central', subtitle: '3 pedidos em aberto', value: r'R$ 1.240,00'),
        ),
      ),
    );
    await ssA11yAudit(tester);
  });

  test('versão 1.112.0; seção no README, linha em Versões, MIGRACAO, paridade.yml, catálogo e export principal', () {
    expect(ssComponentesUiVersion, '1.112.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.112.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.57.0: teto da fonte do sistema nos apps (SsTextScaleClamp)'));
    expect(readme, contains('- `v1.57.0` ('));
    expect(File('../docs/MIGRACAO.md').readAsStringSync(), contains('SsTextScaleClamp'));
    expect(File('../paridade.yml').readAsStringSync(), contains('SsTextScaleClamp: "infra:'));
    expect(File('test/catalogo_v1570.dart').readAsStringSync(), contains("'ss-text-scale-clamp'"));
    expect(File('lib/componentes_ui.dart').readAsStringSync(), contains("export 'src/v1570/text_scale.dart';"));
    // O teto é do app: não pode sair só pelo testing.dart.
    expect(File('lib/testing.dart').readAsStringSync(), isNot(contains('v1570')));
  });
}
