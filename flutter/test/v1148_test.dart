// v1.14.8 · logo da empresa: SsIconTile(onGradient: true, image:) mostra a imagem (antes ignorava) e volta ao
// ícone carregando ou com falha. Par do tenants: [{ logo: }] do Ss::AppShellComponent.
import 'dart:typed_data';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child) => MaterialApp(
  theme: AppTheme.light,
  localizationsDelegates: const [SsStrings.delegate],
  home: Scaffold(body: Center(child: child)),
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('versão 1.104.0', () {
    expect(ssComponentesUiVersion, '1.104.0');
  });

  testWidgets('sem image: o ícone claro de sempre', (t) async {
    await t.pumpWidget(_app(const SsIconTile(Icons.storefront_rounded, onGradient: true, size: 46)));
    expect(find.byIcon(Icons.storefront_rounded), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('com image: a imagem contida; com falha, volta ao ícone', (t) async {
    await t.pumpWidget(
      _app(SsIconTile(Icons.storefront_rounded, onGradient: true, size: 46, image: MemoryImage(Uint8List(0)))),
    );
    final img = t.widget<Image>(find.byType(Image));
    expect(img.fit, BoxFit.contain);
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.storefront_rounded), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('no cabeçalho do SsSideMenu (leading:)', (t) async {
    await t.pumpWidget(
      _app(
        SizedBox(
          width: 320,
          child: SsSideMenu(
            title: 'Minhas Vendas',
            subtitle: 'Supermercado Leandro',
            leading: SsIconTile(Icons.storefront_rounded, onGradient: true, size: 46, image: MemoryImage(Uint8List(0))),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Supermercado Leandro'), findsOneWidget);
  });
}
