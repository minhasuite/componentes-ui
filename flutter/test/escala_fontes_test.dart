// v1.131.0 (minhasuite/issues#457): a escala de fontes de 6 degraus. Confere os valores do AppType (os apelidos
// deprecados ficam em app_type_apelidos_test.dart) e monta as peças que mais crescem com 13→14 e 15→16 (tabela, chip,
// botão, menu, planos, lista e selo) e a própria escala, com o texto do sistema a 1,0× e a 1,6×, nos dois temas, sem
// estouro (overflow vira erro e reprova). A 1,6× a caixa do catálogo ganha 60% de altura: o que conta é a peça estourar
// por dentro ou na largura.
// Com CAPTURAS=<pasta> grava <pasta>/<escala>/<componente>/<estado>-<tema>.png para a conferência visual.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

const _dpr = 2.0;

const _slugs = [
  'ss-escala-fontes',
  'ss-data-table',
  'ss-filter-chip',
  'ss-input-chip',
  'ss-button',
  'ss-badge',
  'ss-list-item',
  'ss-menu',
  'ss-plans',
];

const _escalas = {'1.0x': 1.0, '1.6x': 1.6};

void main() {
  final saida = Platform.environment['CAPTURAS'];

  test('6 degraus pelo uso', () {
    expect(
      [AppType.caption, AppType.detail, AppType.body, AppType.title, AppType.screenTitle, AppType.statNum],
      [12.0, 14.0, 16.0, 20.0, 28.0, 34.0],
    );
  });

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final root = Platform.environment['FLUTTER_ROOT'] ?? '/sdk/flutter';
    final l = FontLoader('MaterialIcons');
    l.addFont(
      Future.value(
        ByteData.sublistView(
          File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf').readAsBytesSync(),
        ),
      ),
    );
    await l.load();
  });

  final pecas = [for (final s in _slugs) ...catalogo.where((c) => c.slug == s)];

  for (final MapEntry(key: nomeEscala, value: escala) in _escalas.entries) {
    for (final c in pecas) {
      testWidgets('${c.nome} (texto $nomeEscala)', (tester) async {
        final original = FlutterError.onError;
        var atual = '';
        FlutterError.onError = (d) {
          if ('${d.exception}'.contains('Unable to load asset')) return;
          // ignore: avoid_print
          print('estouro em $atual: ${d.exception}');
          original?.call(d);
        };
        addTearDown(() => FlutterError.onError = original);

        for (final e in c.estados) {
          for (final tema in ['claro', 'escuro']) {
            atual = '${c.slug}/${e.slug}/$tema/$nomeEscala';
            final caixa = Size(e.tamanho.width, e.tamanho.height * escala);
            tester.view.physicalSize = caixa * _dpr;
            tester.view.devicePixelRatio = _dpr;
            await tester.pumpWidget(
              MaterialApp(
                debugShowCheckedModeBanner: false,
                themeAnimationDuration: Duration.zero,
                theme: (tema == 'claro' ? AppTheme.light : AppTheme.dark).copyWith(platform: e.plataforma),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(escala)),
                  child: child!,
                ),
                home: RepaintBoundary(
                  key: const Key('shot'),
                  child: Scaffold(
                    key: ValueKey(atual),
                    body: Builder(builder: e.build),
                  ),
                ),
              ),
            );
            await tester.pump();
            for (var q = 0; q < e.quadros; q++) {
              await tester.pump(Duration(milliseconds: e.aguarde ~/ e.quadros));
            }
            await tester.runAsync(GoogleFonts.pendingFonts);
            await tester.pump();
            if (saida == null) continue;
            final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('shot')));
            await tester.runAsync(() async {
              final img = await b.toImage(pixelRatio: _dpr);
              final png = await img.toByteData(format: ui.ImageByteFormat.png);
              File('$saida/$nomeEscala/${c.slug}/${e.slug}-$tema.png')
                ..createSync(recursive: true)
                ..writeAsBytesSync(png!.buffer.asUint8List());
            });
          }
        }
        tester.view.reset();
      });
    }
  }
}
