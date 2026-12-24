// v1.70.0 (meu-gestor#205): o voto "Útil / Não útil" (SsFeedbackVote). Rótulos em texto (pt, en, es e os passados),
// voto marcado com Semantics(selected), onVote com o valor certo, o mesmo voto não chama de novo, troca de voto,
// enviando com os dois desligados, erro com "Tentar de novo" repetindo o voto, enabled: false, temas e a auditoria
// de acessibilidade com o texto grande.
import 'dart:async';
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:componentes_ui/testing.dart';
import 'package:flutter/rendering.dart' show SemanticsNode;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {ThemeData? theme, Locale locale = const Locale('pt', 'BR')}) => MaterialApp(
  theme: theme ?? AppTheme.light,
  locale: locale,
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  home: Scaffold(
    body: ListView(padding: const EdgeInsets.all(16), children: [child]),
  ),
);

/// O nó de semântica do botão com [label] (o texto fica no nó do botão, que junta o polegar e o rótulo).
SemanticsNode _no(WidgetTester t, String label) => t.getSemantics(find.text(label));

bool _marcado(WidgetTester t, String label) =>
    _no(t, label).getSemanticsData().flagsCollection.isSelected.toString() == 'Tristate.isTrue';
bool _ligado(WidgetTester t, String label) =>
    _no(t, label).getSemanticsData().flagsCollection.isEnabled.toString() == 'Tristate.isTrue';

void main() {
  testWidgets('rótulos em texto (pt) e a pergunta padrão; sem voto nada marcado', (t) async {
    await t.pumpWidget(_app(SsFeedbackVote(onVote: (_) async {})));
    expect(find.text('Este aviso ajudou?'), findsOneWidget);
    expect(find.text('Útil'), findsOneWidget);
    expect(find.text('Não útil'), findsOneWidget);
    expect(find.byIcon(Icons.thumb_up_outlined), findsOneWidget);
    expect(find.byIcon(Icons.thumb_down_outlined), findsOneWidget);
    expect(_marcado(t, 'Útil'), isFalse);
    expect(_marcado(t, 'Não útil'), isFalse);
  });

  testWidgets('rótulos em en, es e os passados ganham; question "" tira a pergunta visível', (t) async {
    await t.pumpWidget(_app(SsFeedbackVote(onVote: (_) async {}), locale: const Locale('en')));
    expect(find.text('Was this notice helpful?'), findsOneWidget);
    expect(find.text('Helpful'), findsOneWidget);
    expect(find.text('Not helpful'), findsOneWidget);

    await t.pumpWidget(_app(SsFeedbackVote(onVote: (_) async {}), locale: const Locale('es')));
    expect(find.text('¿Te ayudó este aviso?'), findsOneWidget);
    expect(find.text('No útil'), findsOneWidget);

    await t.pumpWidget(
      _app(SsFeedbackVote(onVote: (_) async {}, question: '', usefulLabel: 'Ajudou', notUsefulLabel: 'Não ajudou')),
    );
    expect(find.text('Este aviso ajudou?'), findsNothing);
    expect(find.text('Ajudou'), findsOneWidget);
    expect(find.text('Não ajudou'), findsOneWidget);
  });

  testWidgets('value marca o botão (Semantics selected e polegar cheio)', (t) async {
    await t.pumpWidget(_app(SsFeedbackVote(value: SsFeedbackVote.notUseful, onVote: (_) async {})));
    expect(_marcado(t, 'Não útil'), isTrue);
    expect(_marcado(t, 'Útil'), isFalse);
    expect(find.byIcon(Icons.thumb_down_rounded), findsOneWidget);
    expect(find.byIcon(Icons.thumb_up_outlined), findsOneWidget);
  });

  testWidgets('tocar chama onVote com o valor certo e marca; o mesmo voto não chama de novo; o outro troca', (t) async {
    final votos = <String>[];
    await t.pumpWidget(_app(SsFeedbackVote(onVote: (v) async => votos.add(v))));
    await t.tap(find.text('Útil'));
    await t.pump();
    await t.pump();
    expect(votos, ['util']);
    expect(_marcado(t, 'Útil'), isTrue);

    await t.tap(find.text('Útil'));
    await t.pump();
    expect(votos, ['util'], reason: 'o voto marcado não envia de novo');

    await t.tap(find.text('Não útil'));
    await t.pump();
    await t.pump();
    expect(votos, ['util', 'nao_util']);
    expect(_marcado(t, 'Não útil'), isTrue);
    expect(_marcado(t, 'Útil'), isFalse);
  });

  testWidgets('value marcado vindo do pai: tocar nele não chama onVote', (t) async {
    final votos = <String>[];
    await t.pumpWidget(_app(SsFeedbackVote(value: 'util', onVote: (v) async => votos.add(v))));
    await t.tap(find.text('Útil'));
    await t.pump();
    expect(votos, isEmpty);
  });

  testWidgets('enviando: os dois desligados, carregando no tocado, sem duplo envio', (t) async {
    final votos = <String>[];
    final envio = Completer<void>();
    await t.pumpWidget(
      _app(
        SsFeedbackVote(
          onVote: (v) {
            votos.add(v);
            return envio.future;
          },
        ),
      ),
    );
    await t.tap(find.text('Não útil'));
    await t.pump();
    expect(votos, ['nao_util']);
    expect(_ligado(t, 'Útil'), isFalse);
    expect(_ligado(t, 'Não útil'), isFalse);
    expect(find.byType(SsSpinner), findsOneWidget);
    expect(find.byIcon(Icons.thumb_down_outlined), findsNothing, reason: 'o carregando toma o lugar do polegar');

    await t.tap(find.text('Útil'), warnIfMissed: false);
    await t.tap(find.text('Não útil'), warnIfMissed: false);
    await t.pump();
    expect(votos, ['nao_util'], reason: 'desligado enquanto envia');

    envio.complete();
    await t.pump();
    await t.pump();
    expect(find.byType(SsSpinner), findsNothing);
    expect(_ligado(t, 'Útil'), isTrue);
    expect(_marcado(t, 'Não útil'), isTrue);
  });

  testWidgets('erro: mensagem e "Tentar de novo" repete o último voto; voto marcado continua o de antes', (t) async {
    final votos = <String>[];
    var falha = true;
    await t.pumpWidget(
      _app(
        SsFeedbackVote(
          value: 'util',
          onVote: (v) async {
            votos.add(v);
            if (falha) throw StateError('sem rede');
          },
        ),
      ),
    );
    await t.tap(find.text('Não útil'));
    await t.pump();
    await t.pump();
    expect(votos, ['nao_util']);
    expect(find.text('Não deu para enviar seu voto.'), findsOneWidget);
    expect(find.text('Tentar de novo'), findsOneWidget);
    expect(_marcado(t, 'Útil'), isTrue, reason: 'o voto que falhou não marca');
    expect(_marcado(t, 'Não útil'), isFalse);

    falha = false;
    await t.tap(find.text('Tentar de novo'));
    await t.pump();
    await t.pump();
    expect(votos, ['nao_util', 'nao_util']);
    expect(find.text('Não deu para enviar seu voto.'), findsNothing);
    expect(find.text('Tentar de novo'), findsNothing);
    expect(_marcado(t, 'Não útil'), isTrue);
  });

  testWidgets('textos do erro em en e es', (t) async {
    for (final (locale, erro, tentar) in [
      (const Locale('en'), "Couldn't send your vote.", 'Try again'),
      (const Locale('es'), 'No se pudo enviar tu voto.', 'Reintentar'),
    ]) {
      await t.pumpWidget(
        _app(
          SsFeedbackVote(key: UniqueKey(), onVote: (_) => Future.error('x')),
          locale: locale,
        ),
      );
      await t.tap(find.byIcon(Icons.thumb_up_outlined));
      await t.pump();
      await t.pump();
      expect(find.text(erro), findsOneWidget);
      expect(find.text(tentar), findsOneWidget);
    }
  });

  testWidgets('enabled: false desliga os dois e não chama onVote; o voto marcado continua', (t) async {
    final votos = <String>[];
    await t.pumpWidget(_app(SsFeedbackVote(value: 'nao_util', enabled: false, onVote: (v) async => votos.add(v))));
    expect(_ligado(t, 'Útil'), isFalse);
    expect(_ligado(t, 'Não útil'), isFalse);
    expect(_marcado(t, 'Não útil'), isTrue);
    await t.tap(find.text('Útil'), warnIfMissed: false);
    await t.pump();
    expect(votos, isEmpty);
  });

  testWidgets('value novo do pai manda no voto marcado', (t) async {
    Widget voto(String? v) => _app(SsFeedbackVote(value: v, onVote: (_) async {}));
    await t.pumpWidget(voto(null));
    await t.tap(find.text('Útil'));
    await t.pump();
    await t.pump();
    expect(_marcado(t, 'Útil'), isTrue);
    await t.pumpWidget(voto('nao_util'));
    expect(_marcado(t, 'Não útil'), isTrue);
    expect(_marcado(t, 'Útil'), isFalse);
  });

  for (final (nome, tema) in [
    ('claro', AppTheme.light),
    ('escuro', AppTheme.dark),
    ('OLED', AppTheme.build(Brightness.dark, oled: true)),
  ]) {
    testWidgets('monta no tema $nome, marcado e com erro, sem estourar', (t) async {
      await t.pumpWidget(
        _app(
          SsFeedbackVote(value: 'util', onVote: (_) => Future.error('x')),
          theme: tema,
        ),
      );
      await t.tap(find.text('Não útil'));
      await t.pump();
      await t.pump();
      expect(find.text('Tentar de novo'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('celular estreito com o texto em 1,6×: quebra a linha sem estourar', (t) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(320, 640), textScaler: TextScaler.linear(1.6)),
        child: _app(SsFeedbackVote(value: 'util', onVote: (_) => Future.error('x'))),
      ),
    );
    await t.tap(find.text('Não útil'));
    await t.pump();
    await t.pump();
    expect(t.takeException(), isNull);
  });

  testWidgets('acessibilidade (alvo 48, rótulos, texto grande)', (t) async {
    await t.pumpWidget(_app(SsFeedbackVote(value: 'util', onVote: (_) async {})));
    await ssA11yAudit(t, settle: const Duration(milliseconds: 100));
  });

  test('versão 1.116.0; seção no README, linha em Versões, paridade e catálogo', () {
    expect(ssComponentesUiVersion, '1.119.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.119.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.70.0: voto "Útil / Não útil" (SsFeedbackVote ↔ Ss::FeedbackVoteComponent)'));
    expect(readme, contains('- `v1.70.0` ('));
    expect(File('../paridade.yml').readAsStringSync(), contains('SsFeedbackVote: "Ss::FeedbackVoteComponent"'));
    final cat = File('test/catalogo_v1700.dart').readAsStringSync();
    expect(cat, contains("'ss-feedback-vote'"));
    for (final e in ["'normal'", "'marcado'", "'enviando'", "'erro'"]) {
      expect(cat, contains(e));
    }
  });
}
