// v1.51.0: tela de Sessões (minhasuite/issues#243). Aparelho atual sem botão, "Encerrar as outras" só com 2 ou mais
// outras, confirmar antes de chamar o app, aparelho sem nome, erro com "Tentar de novo" e o aviso quando o app falha.
import 'dart:async';
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget body, {Locale locale = const Locale('pt', 'BR')}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: AppTheme.light,
  locale: locale,
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  home: Scaffold(body: body),
);

SsSession _s(String id, {bool current = false, String? name = 'Moto G'}) => SsSession(
  id: id,
  deviceName: name,
  current: current,
  createdAt: DateTime(2026, 11, 2),
  lastUsedAt: DateTime(2026, 12, 10, 14, 5),
);

class _Chamadas {
  final revogadas = <String>[];
  int outras = 0;
  int retry = 0;
}

Future<_Chamadas> _monta(
  WidgetTester t,
  AsyncValue<List<SsSession>> value, {
  bool sliver = false,
  Future<void> Function()? falha,
}) async {
  final c = _Chamadas();
  Future<void> revoke(SsSession s) async {
    c.revogadas.add(s.id);
    if (falha != null) await falha();
  }

  Future<void> others() async {
    c.outras++;
    if (falha != null) await falha();
  }

  await t.pumpWidget(
    _app(
      sliver
          ? CustomScrollView(
              slivers: [
                SsSessionsView.sliver(value: value, onRevoke: revoke, onRevokeOthers: others, onRetry: () => c.retry++),
              ],
            )
          : SsSessionsView(
              value: value,
              onRevoke: revoke,
              onRevokeOthers: others,
              onRetry: () => c.retry++,
              onRefresh: () async {},
            ),
    ),
  );
  // O vazio tem ilustração animada sem fim: espera um tempo fixo em vez de pumpAndSettle.
  await t.pump();
  await t.pump(const Duration(seconds: 1));
  return c;
}

final _encerrarUma = find.byTooltip('Encerrar');
final _encerrarOutras = find.text('Encerrar as outras sessões');

void main() {
  test('versão 1.107.0; seção no README, linha em Versões e o paridade.yml', () {
    expect(ssComponentesUiVersion, '1.107.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.107.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.51.0: tela de Sessões'));
    expect(readme, contains('- `v1.51.0` ('));
    final par = File('../paridade.yml').readAsStringSync();
    expect(par, contains('SsSessionsView:'));
  });

  test('textos em pt/en/es', () {
    expect(SsStrings.pt.sessionsUnnamed, 'Aparelho sem nome');
    expect(SsStrings.pt.sessionsLastUsed('10/12/2026 14:05'), 'último uso 10/12/2026 14:05');
    expect(SsStrings.pt.sessionsSince('02/11/2026'), 'desde 02/11/2026');
    expect(SsStrings.pt.sessionsRevokeMessage('Moto G'), 'Moto G vai precisar entrar de novo.');
    expect(SsStrings.en.sessionsCurrent, 'this device');
    expect(SsStrings.es.sessionsRevokeOthers, 'Cerrar las otras sesiones');
  });

  for (final sliver in [false, true]) {
    final modo = sliver ? '(sliver)' : '(corpo)';

    testWidgets('aparelho atual com selo e sem botão de encerrar $modo', (t) async {
      await _monta(t, AsyncData([_s('1', current: true)]), sliver: sliver);
      expect(find.text('ESTE APARELHO'), findsOneWidget);
      expect(_encerrarUma, findsNothing);
      expect(find.text('último uso 10/12/2026 14:05\ndesde 02/11/2026'), findsOneWidget);
      expect(find.textContaining('Aparelhos com a sua conta aberta'), findsOneWidget);
    });

    testWidgets('"Encerrar as outras" some com 0 e 1 outra e aparece com 2 $modo', (t) async {
      await _monta(t, AsyncData([_s('1', current: true)]), sliver: sliver);
      expect(_encerrarOutras, findsNothing);
      await _monta(t, AsyncData([_s('1', current: true), _s('2')]), sliver: sliver);
      expect(_encerrarOutras, findsNothing);
      expect(_encerrarUma, findsOneWidget);
      await _monta(t, AsyncData([_s('1', current: true), _s('2'), _s('3')]), sliver: sliver);
      expect(_encerrarOutras, findsOneWidget);
      expect(_encerrarUma, findsNWidgets(2));
    });

    testWidgets('estado de erro chama onRetry $modo', (t) async {
      final c = await _monta(t, AsyncError<List<SsSession>>(Exception('x'), StackTrace.empty), sliver: sliver);
      expect(find.text('Algo deu errado. Tente de novo.'), findsOneWidget);
      await t.tap(find.text('Tentar de novo'));
      expect(c.retry, 1);
    });

    testWidgets('tentar de novo depois do erro mostra o carregando, não o erro de antes $modo', (t) async {
      final erro = AsyncError<List<SsSession>>(Exception('x'), StackTrace.empty);
      final recarregando = const AsyncLoading<List<SsSession>>().copyWithPrevious(erro);
      expect(recarregando.hasError, isTrue);
      await _monta(t, recarregando, sliver: sliver);
      expect(find.text('Tentar de novo'), findsNothing);
    });

    testWidgets('vazio mostra o estado vazio $modo', (t) async {
      await _monta(t, const AsyncData([]), sliver: sliver);
      expect(find.text('Nenhuma sessão aberta'), findsOneWidget);
    });
  }

  testWidgets('encerrar uma: cancelar não chama, confirmar chama onRevoke com a sessão', (t) async {
    final c = await _monta(t, AsyncData([_s('1', current: true), _s('2', name: 'Samsung A15')]));
    await t.tap(_encerrarUma);
    await t.pumpAndSettle();
    expect(find.text('Encerrar esta sessão?'), findsOneWidget);
    expect(find.text('Samsung A15 vai precisar entrar de novo.'), findsOneWidget);
    await t.tap(find.text('Cancelar'));
    await t.pumpAndSettle();
    expect(c.revogadas, isEmpty);

    await t.tap(_encerrarUma);
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(SsButton, 'Encerrar'));
    await t.pumpAndSettle();
    expect(c.revogadas, ['2']);
  });

  testWidgets('encerrar as outras: cancelar não chama, confirmar chama onRevokeOthers', (t) async {
    final c = await _monta(t, AsyncData([_s('1', current: true), _s('2'), _s('3')]));
    await t.tap(_encerrarOutras);
    await t.pumpAndSettle();
    expect(find.text('Encerrar as outras sessões?'), findsOneWidget);
    await t.tap(find.text('Cancelar'));
    await t.pumpAndSettle();
    expect(c.outras, 0);

    await t.tap(_encerrarOutras);
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(SsButton, 'Encerrar'));
    await t.pumpAndSettle();
    expect(c.outras, 1);
  });

  testWidgets('deviceName nulo mostra "Aparelho sem nome"', (t) async {
    await _monta(t, AsyncData([_s('1', current: true), _s('2', name: null)]));
    expect(find.text('Aparelho sem nome'), findsOneWidget);
  });

  testWidgets('enquanto o callback roda: fio de progresso e sem outro toque; erro vira aviso', (t) async {
    final fim = Completer<void>();
    final c = await _monta(t, AsyncData([_s('1', current: true), _s('2'), _s('3')]), falha: () => fim.future);
    await t.tap(_encerrarUma.first);
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(SsButton, 'Encerrar'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('ss-sessions-busy')), findsOneWidget);
    await t.tap(_encerrarUma.last, warnIfMissed: false);
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Encerrar esta sessão?'), findsNothing);
    expect(c.revogadas, ['2']);

    fim.completeError(Exception('rede'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Algo deu errado. Tente de novo.'), findsOneWidget);
    expect(find.byKey(const ValueKey('ss-sessions-busy')), findsNothing);
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
  });

  testWidgets('em inglês', (t) async {
    await t.pumpWidget(
      _app(
        SsSessionsView(
          value: AsyncData([_s('1', current: true), _s('2', name: null)]),
          onRevoke: (_) async {},
          onRevokeOthers: () async {},
        ),
        locale: const Locale('en'),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('THIS DEVICE'), findsOneWidget);
    expect(find.text('Unnamed device'), findsOneWidget);
  });
}
