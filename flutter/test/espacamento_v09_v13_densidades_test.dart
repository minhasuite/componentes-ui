// v1.127.0 (minhasuite/issues#449): as peças do catálogo das pastas v09, v10, v12 e v13, com o respiro novo do
// SsSpace, nas três densidades e nos dois temas, sem estouro (overflow vira erro e reprova o teste).
// A caixa de cada estado é a do catálogo (medida no padrão); no compacto e no confortável ela ganha 50% de altura,
// porque ali o que conta é a peça estourar por dentro ou na largura, não a caixa fixa do catálogo.
// Com CAPTURAS=<pasta> grava <pasta>/<densidade>/<componente>/<estado>-<tema>.png para a conferência visual.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';
import 'catalogo_v09_a.dart';
import 'catalogo_v09_b.dart';
import 'catalogo_v10_casa.dart';
import 'catalogo_v10_controles.dart';
import 'catalogo_v10_dados.dart';
import 'catalogo_v10_estrutura.dart';
import 'catalogo_v12.dart';
import 'catalogo_v13.dart';

const _dpr = 2.0;

final _pecas = <Componente>[
  ...catalogoV09A,
  ...catalogoV09B,
  ...catalogoV10Controles,
  ...catalogoV10Dados,
  ...catalogoV10Casa,
  ...catalogoV10Estrutura,
  ...catalogoV12,
  ...catalogoV13,
];

final _temas = {
  for (final d in [SsDensity.compact, SsDensity.standard, SsDensity.comfortable])
    d.name: {
      'claro': AppTheme.build(Brightness.light, density: d),
      'escuro': AppTheme.build(Brightness.dark, density: d),
    },
};

void main() {
  final saida = Platform.environment['CAPTURAS'];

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

  for (final MapEntry(key: densidade, value: temas) in _temas.entries) {
    for (final c in _pecas) {
      testWidgets('${c.nome} ($densidade)', (tester) async {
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
          for (final MapEntry(key: tema, value: theme) in temas.entries) {
            atual = '${c.slug}/${e.slug}/$tema/$densidade';
            final caixa = densidade == 'standard' ? e.tamanho : Size(e.tamanho.width, e.tamanho.height * 1.5);
            tester.view.physicalSize = caixa * _dpr;
            tester.view.devicePixelRatio = _dpr;
            await tester.pumpWidget(
              MaterialApp(
                debugShowCheckedModeBanner: false,
                themeAnimationDuration: Duration.zero,
                theme: theme.copyWith(platform: e.plataforma),
                home: RepaintBoundary(
                  key: const Key('shot'),
                  child: Scaffold(
                    key: ValueKey('${c.slug}/${e.slug}/$tema/$densidade'),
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
              File('$saida/$densidade/${c.slug}/${e.slug}-$tema.png')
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
