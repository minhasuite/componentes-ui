// v1.139.0 (minhasuite/meu-contador#3): o cartão da guia/boleto a pagar, SsBoletoCard (par do
// Ss::BoletoCardComponent). Copiar só os dígitos com retorno, pago sem copiar, composição com total, estados, en/es,
// a linha em blocos que cabe em 360 sem estourar, e a versão e a seção do README.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:componentes_ui/testing.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// DAS do MEI de R$ 80,90 (48 dígitos, DV conferido; o mesmo do catálogo e do teste da gem).
const _das = '858700000006809003282028601201234560789012345675';
const _banco = '34191.09008 00012.345674 89012.345677 1 16560000012345';

Widget _app(Widget child, {Locale locale = const Locale('pt', 'BR'), Brightness b = Brightness.light}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: AppTheme.build(b),
  locale: locale,
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  home: Scaffold(
    body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: child),
  ),
);

Future<void> _pump(WidgetTester t, Widget w, {Locale? locale, Brightness b = Brightness.light}) async {
  await t.pumpWidget(const SizedBox());
  await t.pumpWidget(_app(w, locale: locale ?? const Locale('pt', 'BR'), b: b));
  await t.pump();
}

String? _clip;
void _mockClipboard(WidgetTester t) {
  _clip = null;
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') _clip = (call.arguments as Map)['text'] as String;
    if (call.method == 'Clipboard.getData') return {'text': _clip};
    return null;
  });
}

void main() {
  test('versão 1.139.0; seção no README acima da v1.138.0, linha em Versões e o par no paridade.yml', () {
    expect(ssComponentesUiVersion, '1.143.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.143.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.139.0: o cartão da guia/boleto a pagar'));
    expect(readme, contains('- `v1.139.0` ('));
    expect(readme, contains('ref: v1.143.0'));
    expect(readme, contains('minhasuite/meu-contador#3'));
    expect(readme.indexOf('## v1.139.0'), lessThan(readme.indexOf('## v1.138.0')));
    expect(File('../paridade.yml').readAsStringSync(), contains('SsBoletoCard: "Ss::BoletoCardComponent"'));
  });

  testWidgets('em aberto: valor, vencimento, a linha em blocos; copia só os dígitos com retorno e chama onCopy', (
    t,
  ) async {
    _mockClipboard(t);
    var copiou = 0;
    await _pump(
      t,
      SsBoletoCard(
        line: _das,
        amountCents: 8090,
        dueDate: DateTime(2026, 2, 20),
        title: 'DAS de janeiro/2026',
        status: SsBoletoStatus.open,
        onCopy: () => copiou++,
      ),
    );
    expect(find.text('DAS de janeiro/2026'), findsOneWidget);
    expect(find.text('Em aberto'), findsOneWidget);
    expect(find.text('Vencimento 20/02/2026'), findsOneWidget);
    expect(find.bySemanticsLabel('Valor a pagar: ${money(8090)}'), findsOneWidget);
    for (final b in SsBr.formatBoleto(_das).split(' ')) {
      expect(find.text(b), findsOneWidget);
    }
    expect(find.text('85870000000-6'), findsOneWidget);
    expect(find.text('No app do banco, escolha pagar boleto e cole o código.'), findsOneWidget);
    await ssA11yAudit(t);
    await t.tap(find.text('Copiar código'));
    await t.pump();
    expect(_clip, _das);
    expect(copiou, 1);
    expect(find.text('Copiado'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Copiar código'), findsOneWidget);
  });

  testWidgets('boleto bancário com pontuação: copia os 47 dígitos; sem status, sem selo e com copiar', (t) async {
    _mockClipboard(t);
    await _pump(t, const SsBoletoCard(line: _banco, amountCents: 12345));
    expect(find.byType(SsBadge), findsNothing);
    expect(find.text('Boleto'), findsOneWidget);
    await t.tap(find.text('Copiar código'));
    await t.pump();
    expect(_clip, SsBr.digits(_banco));
    expect(_clip!.length, 47);
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('pago: o copiar e a linha saem, o valor e o selo ficam', (t) async {
    await _pump(t, const SsBoletoCard(line: _das, amountCents: 8090, title: 'DAS', status: SsBoletoStatus.paid));
    expect(find.text('Pago'), findsOneWidget);
    expect(find.text('Copiar código'), findsNothing);
    expect(find.byType(SsButton), findsNothing);
    expect(find.text('85870000000-6'), findsNothing);
    expect(find.bySemanticsLabel('Valor a pagar: ${money(8090)}'), findsOneWidget);
    expect(find.text('Já está pago. Não precisa fazer mais nada.'), findsOneWidget);
    await ssA11yAudit(t);
  });

  testWidgets('vencido e expirado: tons do selo; statusLabel troca o texto; expirado sem copiar', (t) async {
    await _pump(t, const SsBoletoCard(line: _das, status: SsBoletoStatus.overdue));
    var badge = t.widget<SsBadge>(find.byType(SsBadge));
    expect(badge.variant, SsBadgeVariant.danger);
    expect(find.text('Vencido'), findsOneWidget);
    expect(find.text('Copiar código'), findsOneWidget);

    await _pump(t, const SsBoletoCard(line: _das, status: SsBoletoStatus.expired, statusLabel: 'Fora do prazo'));
    badge = t.widget<SsBadge>(find.byType(SsBadge));
    expect(badge.variant, SsBadgeVariant.muted);
    expect(find.text('Fora do prazo'), findsOneWidget);
    expect(find.text('Copiar código'), findsNothing);

    await _pump(t, const SsBoletoCard(line: _das, status: SsBoletoStatus.open));
    expect(t.widget<SsBadge>(find.byType(SsBadge)).variant, SsBadgeVariant.warning);
    await _pump(t, const SsBoletoCard(line: _das, status: SsBoletoStatus.paid));
    expect(t.widget<SsBadge>(find.byType(SsBadge)).variant, SsBadgeVariant.success);
  });

  testWidgets('composição: as linhas e o total em destaque; sem valor, sem total; totalLabel e dueLabel', (t) async {
    const rows = [
      SsBoletoRow(label: 'Principal', amountCents: 7590),
      SsBoletoRow(label: 'Multa', amountCents: 300),
      SsBoletoRow(label: 'Juros', amountCents: 200),
    ];
    await _pump(t, const SsBoletoCard(line: _das, amountCents: 8090, rows: rows, dueLabel: 'Pagar até 20/02/2026'));
    expect(find.bySemanticsLabel('Principal: ${money(7590)}'), findsOneWidget);
    expect(find.bySemanticsLabel('Multa: ${money(300)}'), findsOneWidget);
    expect(find.bySemanticsLabel('Juros: ${money(200)}'), findsOneWidget);
    expect(find.bySemanticsLabel('Total: ${money(8090)}'), findsOneWidget);
    expect(find.text('Pagar até 20/02/2026'), findsOneWidget);

    await _pump(t, const SsBoletoCard(line: _das, amountCents: 8090, rows: rows, totalLabel: 'Total com encargos'));
    expect(find.bySemanticsLabel('Total com encargos: ${money(8090)}'), findsOneWidget);

    await _pump(t, const SsBoletoCard(line: _das, rows: rows));
    expect(find.bySemanticsLabel('Principal: ${money(7590)}'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Total')), findsNothing);
  });

  testWidgets('en e es: selo, copiar, vencimento e dica do idioma; hint vazio tira a dica', (t) async {
    _mockClipboard(t);
    await _pump(
      t,
      SsBoletoCard(line: _das, amountCents: 8090, dueDate: DateTime(2026, 2, 20), status: SsBoletoStatus.overdue),
      locale: const Locale('en'),
    );
    expect(find.text('Overdue'), findsOneWidget);
    expect(find.text('Copy code'), findsOneWidget);
    expect(find.textContaining('Due '), findsOneWidget);
    expect(find.text('In your bank app, choose pay boleto and paste the code.'), findsOneWidget);
    await t.tap(find.text('Copy code'));
    await t.pump();
    expect(find.text('Copied'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));

    await _pump(
      t,
      const SsBoletoCard(line: _das, status: SsBoletoStatus.paid, hint: ''),
      locale: const Locale('es'),
    );
    expect(find.text('Pagado'), findsOneWidget);
    expect(find.text('Ya está pagado. No hace falta nada más.'), findsNothing);
  });

  testWidgets('ações do app no pé; a linha cabe em 360 sem estourar, também no escuro e com texto 1,6×', (t) async {
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    var gerou = 0;
    for (final b in [Brightness.light, Brightness.dark]) {
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(360, 900), textScaler: TextScaler.linear(1.6)),
          child: _app(
            SsBoletoCard(
              line: _das,
              amountCents: 8090,
              dueDate: DateTime(2026, 2, 20),
              title: 'DAS de janeiro/2026',
              rows: const [
                SsBoletoRow(label: 'INSS', amountCents: 7590),
                SsBoletoRow(label: 'ISS', amountCents: 500),
              ],
              status: SsBoletoStatus.open,
              actions: [SsButton(label: 'Gerar outra guia', expand: false, onPressed: () => gerou++)],
            ),
            b: b,
          ),
        ),
      );
      await t.pump();
      expect(t.takeException(), isNull);
      final card = t.getRect(find.byType(SsBoletoCard));
      for (final e in find.text('85870000000-6').evaluate()) {
        final r = t.getRect(find.byWidget(e.widget));
        expect(r.right, lessThanOrEqualTo(card.right));
      }
    }
    await t.tap(find.text('Gerar outra guia'));
    expect(gerou, 1);
  });
}
