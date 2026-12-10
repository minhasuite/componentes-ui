// v1.42.0: SsCard(dimmed:), par do .ss-card.is-dimmed do web: card apagado sem Opacity, pelas cores do tema
// (fundo field, borda line, sem sombra, texto em ink2, ícone em muted). Origem: minhasuite/issues#211.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(ThemeData theme, Widget child) => MaterialApp(
  theme: theme,
  home: Scaffold(body: Center(child: child)),
);

BoxDecoration _decoracao(WidgetTester t) =>
    t.widget<AnimatedContainer>(find.byType(AnimatedContainer)).decoration! as BoxDecoration;

double _razao(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('versão 1.42.0; seção no README e par no paridade.yml', () {
    expect(ssComponentesUiVersion, '1.42.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.42.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.42.0: card apagado por token, sem opacidade'));
    expect(File('../paridade.yml').readAsStringSync(), contains('SsCard: "css:.ss-card"'));
  });

  testWidgets('dimmed: fundo field, borda line, sem sombra e sem Opacity; texto em ink2', (t) async {
    late SsColors c;
    await t.pumpWidget(
      _app(
        AppTheme.light,
        Builder(
          builder: (ctx) {
            c = SsColors.of(ctx);
            return const SsCard(dimmed: true, child: Text('Viagem 2025'));
          },
        ),
      ),
    );
    final d = _decoracao(t);
    expect(d.color, c.field);
    expect((d.border! as Border).top.color, c.line);
    expect(d.boxShadow, isNull);
    final opacidades = t.widgetList<Opacity>(
      find.ancestor(of: find.text('Viagem 2025'), matching: find.byType(Opacity)),
    );
    expect(opacidades.every((o) => o.opacity == 1), isTrue);
    expect(DefaultTextStyle.of(t.element(find.text('Viagem 2025'))).style.color, c.ink2);
  });

  testWidgets('sem dimmed continua o card de sempre', (t) async {
    late SsColors c;
    await t.pumpWidget(
      _app(
        AppTheme.light,
        Builder(
          builder: (ctx) {
            c = SsColors.of(ctx);
            return const SsCard(child: Text('Casa'));
          },
        ),
      ),
    );
    final d = _decoracao(t);
    expect(d.color, c.surface);
    expect(d.border, isNull);
    expect(d.boxShadow, isNotNull);
  });

  for (final (nome, tema) in [
    ('claro', AppTheme.light),
    ('escuro', AppTheme.dark),
    ('OLED', AppTheme.build(Brightness.dark, oled: true)),
  ]) {
    testWidgets('$nome: ink2 e muted ≥ 4,5:1 sobre o field', (t) async {
      late SsColors c;
      await t.pumpWidget(
        _app(
          tema,
          Builder(
            builder: (ctx) {
              c = SsColors.of(ctx);
              return const SsCard(dimmed: true, child: Text('x'));
            },
          ),
        ),
      );
      expect(_decoracao(t).color, c.field);
      expect(_razao(c.ink2, c.field), greaterThanOrEqualTo(4.5));
      expect(_razao(c.muted, c.field), greaterThanOrEqualTo(4.5));
    });
  }
}
