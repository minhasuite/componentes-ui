// v1.16.0 · novidades depois de entrar: showSsNewsDialog / SsNewsDialog (par do Ss::NewsDialogComponent).
import 'dart:io';
import 'dart:typed_data';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:componentes_ui/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {Locale? locale}) => MaterialApp(
  theme: AppTheme.light,
  locale: locale ?? const Locale('pt'),
  supportedLocales: const [Locale('pt'), Locale('en'), Locale('es')],
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  home: Scaffold(body: Builder(builder: (context) => child)),
);

List<SsNewsItem> _itens(int n, {VoidCallback? onWatch}) => [
  for (var i = 0; i < n; i++)
    SsNewsItem(
      id: 'n$i',
      title: 'Novidade $i',
      text: 'Uma frase $i.',
      date: DateTime(2026, 11, 26 - i),
      image: MemoryImage(Uint8List(0)),
      onWatch: onWatch,
    ),
];

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('versão 1.104.0', () {
    expect(ssComponentesUiVersion, '1.104.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.104.0'));
  });

  testWidgets('abre, mostra até 3, o resto em "E mais", e volta ao fechar', (t) async {
    var assistiu = 0, todas = 0, voltou = false;
    await t.pumpWidget(
      _app(
        Builder(
          builder: (context) => SsButton(
            label: 'abrir',
            onPressed: () async {
              await showSsNewsDialog(
                context,
                items: _itens(5, onWatch: () => assistiu++),
                more: 1,
                onSeeAll: () => todas++,
              );
              voltou = true;
            },
          ),
        ),
      ),
    );
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
    expect(find.text('Novidades'), findsOneWidget);
    expect(find.text('O que mudou desde a sua última visita'), findsOneWidget);
    expect(find.text('Novidade 0'), findsOneWidget);
    expect(find.text('Novidade 2'), findsOneWidget);
    expect(find.text('Novidade 3'), findsNothing);
    expect(find.text('E mais 3 novidades em Ver todas as novidades.'), findsOneWidget);
    expect(find.text('Ver vídeo'), findsNWidgets(3));
    // Tamanho normal: a capa ao lado do texto, e o "Ver vídeo" alinhado com o título.
    expect(t.getRect(find.byType(SsNetImage).first).right, lessThan(t.getRect(find.text('Novidade 0')).left));
    expect(
      (t.getRect(find.byIcon(Icons.play_circle_outline_rounded).first).left - t.getRect(find.text('Novidade 0')).left)
          .abs(),
      lessThan(2),
    );
    await t.tap(find.text('Ver vídeo').first);
    await t.tap(find.text('Ver todas as novidades'));
    await t.pump();
    expect((assistiu, todas), (1, 1));
    expect(voltou, isFalse);
    await t.tap(find.text('Fechar'));
    await t.pumpAndSettle();
    expect(find.text('Novidade 0'), findsNothing);
    expect(voltou, isTrue);
  });

  // v1.19.1 (conferência do rodapé do web): "Fechar" e "Ver todas as novidades" com a mesma altura e a mesma largura.
  testWidgets('rodapé: Fechar e Ver todas com a mesma altura', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    for (final scale in [1.0, 1.6]) {
      t.platformDispatcher.textScaleFactorTestValue = scale;
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(
        _app(
          Builder(
            builder: (context) => SsButton(
              label: 'abrir',
              onPressed: () => showSsNewsDialog(context, items: _itens(1), onSeeAll: () {}),
            ),
          ),
        ),
      );
      await t.tap(find.text('abrir'));
      await t.pumpAndSettle();
      final fechar = t.getRect(find.ancestor(of: find.text('Fechar'), matching: find.byType(SsButton)));
      final todas = t.getRect(find.ancestor(of: find.text('Ver todas as novidades'), matching: find.byType(SsButton)));
      expect(todas.height, fechar.height, reason: 'texto ${scale}x');
      expect(todas.width, fechar.width, reason: 'texto ${scale}x');
      expect(fechar.height, greaterThanOrEqualTo(44));
    }
  });

  testWidgets('lista vazia não abre; sem vídeo nem Ver todas', (t) async {
    late BuildContext ctx;
    await t.pumpWidget(
      _app(
        Builder(
          builder: (context) {
            ctx = context;
            return const SizedBox();
          },
        ),
      ),
    );
    await showSsNewsDialog(ctx, items: const []);
    await t.pumpAndSettle();
    expect(find.byType(SsNewsDialog), findsNothing);
    await t.pumpWidget(
      _app(
        SsNewsDialog(
          items: const [SsNewsItem(id: 'x', title: 'Só texto')],
          more: 1,
        ),
      ),
    );
    expect(find.text('Ver vídeo'), findsNothing);
    expect(find.text('Ver todas as novidades'), findsNothing);
    expect(find.text('E mais 1 novidade em Ver todas as novidades.'), findsOneWidget);
  });

  testWidgets('inglês e espanhol', (t) async {
    await t.pumpWidget(
      _app(
        SsNewsDialog(
          items: _itens(1, onWatch: () {}),
          onSeeAll: () {},
        ),
        locale: const Locale('en'),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text("What's new"), findsOneWidget);
    expect(find.text('Watch video'), findsOneWidget);
    expect(find.text('See all updates'), findsOneWidget);
    await t.pumpWidget(
      _app(
        SsNewsDialog(
          items: _itens(1, onWatch: () {}),
          onSeeAll: () {},
        ),
        locale: const Locale('es'),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Novedades'), findsOneWidget);
    expect(find.text('Ver video'), findsOneWidget);
  });

  testWidgets('acessível com texto 1,6x no celular', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(390, 844), textScaler: TextScaler.linear(1.6)),
        child: _app(
          SsNewsDialog(
            items: _itens(3, onWatch: () {}),
            more: 2,
            onSeeAll: () {},
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    // Letra grande: a capa vai para cima do texto (não aperta o título e a frase).
    final capa = t.getRect(find.byType(SsNetImage).first);
    final titulo = t.getRect(find.text('Novidade 0'));
    expect(capa.bottom, lessThanOrEqualTo(titulo.top));
    expect(capa.width, greaterThan(200));
    await ssA11yAudit(t);
  });
}
