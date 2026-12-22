// v1.83.0 · a pilha de avisos (minhasuite/issues#339): showSsToast/showSsUndo empilham em vez de trocar, no máximo 3,
// mensagem repetida renova, desfazer só volta false quando o próprio aviso sai, tocar num de trás abre a lista e
// "Reduzir movimento" mostra a pilha sem animação.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

late BuildContext _ctx;

Widget _app({bool semMov = false}) => MaterialApp(
  theme: AppTheme.light,
  builder: semMov
      ? (ctx, child) => MediaQuery(data: MediaQuery.of(ctx).copyWith(disableAnimations: true), child: child!)
      : null,
  home: Scaffold(
    body: Builder(
      builder: (ctx) {
        _ctx = ctx;
        return const SizedBox.expand();
      },
    ),
  ),
);

Finder _aviso(String texto) => find.ancestor(of: find.text(texto), matching: find.byType(SsToast));

/// Avança [ms] em quadros de 20 ms (as animações precisam de quadros, não só de tempo).
Future<void> _anda(WidgetTester t, [int ms = 700]) async {
  for (var i = 0; i < ms ~/ 20; i++) {
    await t.pump(const Duration(milliseconds: 20));
  }
}

/// Deixa terminar tudo (tempos e saídas), para o teste não acabar com Timer pendente.
Future<void> _esvazia(WidgetTester t) async {
  await t.pump(const Duration(seconds: 12));
  await t.pumpAndSettle();
  expect(find.byType(SsToast), findsNothing);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('avisos seguidos empilham: 3 chamadas deixam 3 avisos', (t) async {
    await t.pumpWidget(_app());
    showSsToast(_ctx, 'Upload concluído');
    await t.pump(const Duration(milliseconds: 100));
    showSsToast(_ctx, 'Novo comentário');
    await t.pump(const Duration(milliseconds: 100));
    showSsToast(_ctx, 'Alterações salvas');
    await _anda(t);
    expect(find.byType(SsToast), findsNWidgets(3));
    // Os antigos ficam acima, menores (o topo de cada um 12 px acima do da frente).
    final novo = t.getRect(_aviso('Alterações salvas'));
    final meio = t.getRect(_aviso('Novo comentário'));
    final velho = t.getRect(_aviso('Upload concluído'));
    expect(novo.top - meio.top, closeTo(SsToastStackSpec.step, 1));
    expect(meio.top - velho.top, closeTo(SsToastStackSpec.step, 1));
    expect(meio.width, lessThan(novo.width * .97 + 1));
    await _esvazia(t);
  });

  testWidgets('a 4ª chamada fecha o mais antigo e cada um sai no seu tempo', (t) async {
    await t.pumpWidget(_app());
    for (final m in ['Um', 'Dois', 'Três']) {
      showSsToast(_ctx, m);
      await t.pump(const Duration(milliseconds: 50));
    }
    showSsToast(_ctx, 'Quatro', duration: const Duration(seconds: 8));
    await _anda(t);
    expect(find.text('Um'), findsNothing);
    expect(find.byType(SsToast), findsNWidgets(3));
    // 4 s dos outros: sai Dois e Três; o Quatro (8 s) fica.
    await t.pump(const Duration(seconds: 4));
    await _anda(t);
    expect(find.text('Dois'), findsNothing);
    expect(find.text('Três'), findsNothing);
    expect(find.text('Quatro'), findsOneWidget);
    await _esvazia(t);
  });

  testWidgets('a mesma mensagem 2x deixa 1 aviso e reinicia o tempo dele', (t) async {
    await t.pumpWidget(_app());
    showSsToast(_ctx, 'Salvo');
    await t.pump(const Duration(seconds: 3));
    showSsToast(_ctx, 'Salvo');
    await _anda(t);
    expect(find.text('Salvo'), findsOneWidget);
    // Sem renovar teria saído aos 4 s.
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Salvo'), findsOneWidget);
    // Outro tom é outro aviso.
    showSsToast(_ctx, 'Salvo', tone: AppColors.danger);
    await _anda(t);
    expect(find.text('Salvo'), findsNWidgets(2));
    await _esvazia(t);
  });

  testWidgets('desfazer sempre empilha, mesmo com o mesmo texto', (t) async {
    await t.pumpWidget(_app());
    final a = showSsUndo(_ctx, 'Pedido excluído');
    await t.pump(const Duration(milliseconds: 100));
    final b = showSsUndo(_ctx, 'Pedido excluído');
    await _anda(t);
    expect(find.text('Pedido excluído'), findsNWidgets(2));
    await _esvazia(t);
    expect(await a, isFalse);
    expect(await b, isFalse);
  });

  testWidgets('showSsUndo seguido de showSsToast não volta false antes do tempo', (t) async {
    await t.pumpWidget(_app());
    bool? r;
    showSsUndo(_ctx, 'Pedido excluído').then((v) => r = v);
    await t.pump(const Duration(milliseconds: 300));
    showSsToast(_ctx, 'Cliente salvo');
    await t.pump(const Duration(seconds: 2));
    expect(r, isNull);
    expect(find.text('Pedido excluído'), findsOneWidget);
    // O desfazer sai no tempo dele (5 s), não quando o outro chegou.
    await t.pump(const Duration(seconds: 3));
    await _anda(t);
    expect(r, isFalse);
    await _esvazia(t);
  });

  testWidgets('showSsUndo cortado pelo limite de 3 volta false', (t) async {
    await t.pumpWidget(_app());
    bool? r;
    showSsUndo(_ctx, 'Pedido excluído').then((v) => r = v);
    await t.pump(const Duration(milliseconds: 100));
    for (final m in ['Um', 'Dois']) {
      showSsToast(_ctx, m);
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(r, isNull);
    showSsToast(_ctx, 'Três');
    await _anda(t);
    expect(r, isFalse);
    expect(find.text('Pedido excluído'), findsNothing);
    await _esvazia(t);
  });

  testWidgets('tocar num aviso de trás abre a lista, pausa e o Desfazer de trás funciona', (t) async {
    await t.pumpWidget(_app());
    bool? r;
    showSsUndo(_ctx, 'Pedido excluído').then((v) => r = v);
    await t.pump(const Duration(milliseconds: 100));
    showSsToast(_ctx, 'Cliente salvo');
    await _anda(t);
    final tras = t.getRect(_aviso('Pedido excluído'));
    final frente = t.getRect(_aviso('Cliente salvo'));
    expect(tras.top, lessThan(frente.top));
    // Fechada: o de trás não aceita o toque no Desfazer (o da frente cobre); tocar na faixa dele abre.
    await t.tapAt(Offset(frente.center.dx, tras.top + 4));
    await _anda(t);
    final aberto = t.getRect(_aviso('Pedido excluído'));
    expect(aberto.bottom, lessThanOrEqualTo(t.getRect(_aviso('Cliente salvo')).top + .5));
    // Pausado: passa do tempo dos dois e nada sai (o toque reinicia a espera de 3 s).
    await t.pump(const Duration(milliseconds: 2000));
    await t.tapAt(t.getCenter(find.text('Cliente salvo')));
    await t.pump(const Duration(milliseconds: 2500));
    // Ainda aberta (o toque reiniciou a espera).
    expect(t.getRect(_aviso('Pedido excluído')).bottom, lessThanOrEqualTo(t.getRect(_aviso('Cliente salvo')).top + .5));
    expect(find.text('Cliente salvo'), findsOneWidget);
    expect(find.text('Pedido excluído'), findsOneWidget);
    expect(r, isNull);
    // Aberta, o Desfazer de trás funciona.
    await t.tap(find.text('Desfazer'));
    await t.pump();
    expect(r, isTrue);
    await _esvazia(t);
  });

  testWidgets('tocar fora fecha a lista e os tempos voltam a correr', (t) async {
    await t.pumpWidget(_app());
    showSsToast(_ctx, 'Upload concluído');
    await t.pump(const Duration(milliseconds: 100));
    showSsToast(_ctx, 'Novo comentário');
    await _anda(t);
    final tras = t.getRect(_aviso('Upload concluído'));
    await t.tapAt(Offset(tras.center.dx, tras.top + 4));
    await _anda(t);
    expect(
      t.getRect(_aviso('Upload concluído')).bottom,
      lessThanOrEqualTo(t.getRect(_aviso('Novo comentário')).top + .5),
    );
    await t.tapAt(const Offset(20, 20));
    await _anda(t);
    expect(
      t.getRect(_aviso('Novo comentário')).top - t.getRect(_aviso('Upload concluído')).top,
      closeTo(SsToastStackSpec.step, 1),
    );
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(find.byType(SsToast), findsNothing);
  });

  testWidgets('a lista aberta fecha sozinha depois de 3 s sem toque', (t) async {
    await t.pumpWidget(_app());
    showSsToast(_ctx, 'Upload concluído');
    await t.pump(const Duration(milliseconds: 100));
    showSsToast(_ctx, 'Novo comentário');
    await _anda(t);
    final tras = t.getRect(_aviso('Upload concluído'));
    await t.tapAt(Offset(tras.center.dx, tras.top + 4));
    await _anda(t);
    expect(
      t.getRect(_aviso('Upload concluído')).bottom,
      lessThanOrEqualTo(t.getRect(_aviso('Novo comentário')).top + .5),
    );
    await t.pump(SsToastStackSpec.openIdle);
    await _anda(t);
    expect(
      t.getRect(_aviso('Novo comentário')).top - t.getRect(_aviso('Upload concluído')).top,
      closeTo(SsToastStackSpec.step, 1),
    );
    await _esvazia(t);
  });

  testWidgets('leitor de tela: só o mais novo é região viva; o repetido não anuncia de novo', (t) async {
    await t.pumpWidget(_app());
    int vivos() => t
        .widgetList<Semantics>(find.descendant(of: find.byType(SsToast), matching: find.byType(Semantics)))
        .where((s) => s.properties.liveRegion == true)
        .length;
    showSsToast(_ctx, 'Upload concluído');
    await t.pump(const Duration(milliseconds: 100));
    showSsToast(_ctx, 'Novo comentário');
    await _anda(t);
    expect(vivos(), 1);
    showSsToast(_ctx, 'Upload concluído');
    await _anda(t);
    expect(find.byType(SsToast), findsNWidgets(2));
    expect(vivos(), 0);
    await _esvazia(t);
  });

  testWidgets('com Reduzir movimento a pilha aparece e sai sem animação', (t) async {
    await t.pumpWidget(_app(semMov: true));
    showSsToast(_ctx, 'Upload concluído');
    showSsToast(_ctx, 'Novo comentário');
    await t.pump();
    await t.pump();
    expect(t.hasRunningAnimations, isFalse);
    expect(
      t.getRect(_aviso('Novo comentário')).top - t.getRect(_aviso('Upload concluído')).top,
      closeTo(SsToastStackSpec.step, 1),
    );
    final undo = showSsUndo(_ctx, 'Pedido excluído');
    await t.pump();
    expect(t.hasRunningAnimations, isFalse);
    await t.pump(const Duration(seconds: 4));
    await t.pump();
    expect(t.hasRunningAnimations, isFalse);
    expect(find.text('Upload concluído'), findsNothing);
    expect(find.text('Pedido excluído'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    await t.pump();
    expect(find.byType(SsToast), findsNothing);
    expect(await undo, isFalse);
  });

  testWidgets('global e com contexto caem na mesma pilha', (t) async {
    final key = GlobalKey<NavigatorState>();
    SsToastHost.navigatorKey = key;
    addTearDown(() => SsToastHost.navigatorKey = null);
    await t.pumpWidget(
      MaterialApp(
        navigatorKey: key,
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (ctx) {
              _ctx = ctx;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    showSsToast(_ctx, 'Um');
    showSsToastGlobal('Dois');
    showSsToast(_ctx, 'Três');
    showSsToastGlobal('Quatro');
    await _anda(t);
    expect(find.byType(SsToast), findsNWidgets(3));
    expect(find.text('Um'), findsNothing);
    await _esvazia(t);
  });

  testWidgets('SsToastStack (catálogo): fechada e aberta', (t) async {
    Widget pilha(bool aberta) => MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: SsToastStack(
            expanded: aberta,
            children: const [
              SsToast('A', key: ValueKey('a')),
              SsToast('B', key: ValueKey('b')),
            ],
          ),
        ),
      ),
    );
    await t.pumpWidget(pilha(false));
    await t.pumpAndSettle();
    expect(t.getRect(_aviso('B')).top - t.getRect(_aviso('A')).top, closeTo(SsToastStackSpec.step, 1));
    await t.pumpWidget(pilha(true));
    await t.pumpAndSettle();
    expect(t.getRect(_aviso('A')).bottom, lessThanOrEqualTo(t.getRect(_aviso('B')).top + .5));
  });
}
