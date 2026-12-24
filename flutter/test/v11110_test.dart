// v1.111.0 (minhasuite/issues#379): a escolha de plano em carrossel com profundidade. O SsPlansView põe os planos num
// SsSnapCarousel(depth: true): abre no plano atual pago, senão no Max, senão no primeiro pago; trocar Mensal/Anual não
// volta o carrossel; a altura vem do cartão mais alto (medido) e, se passar da tela, a lista de recursos rola dentro do
// cartão com o botão sempre à vista. No carrossel com profundidade, só o cartão do centro recebe o toque nos filhos:
// tocar num vizinho só o traz para o centro (sem animar com Reduzir movimento). Com um item, sem indicador.
// Com CAPTURA_SAIDA=<pasta>, grava o SsPlansView em claro e escuro (360 dp, textScaler 1,3).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _dpr = 2.0;

const _recursosMax = [
  'Tudo do Pro',
  'IA sem limite por mês',
  'Relatórios com exportação para planilha',
  'Vários aparelhos ao mesmo tempo',
  'Backup automático todo dia',
  'Suporte prioritário pelo WhatsApp',
  'Temas e paletas exclusivos',
  'Acesso antecipado às novidades',
];

List<SsPlanOffer> _ofertas({
  SsTier atual = SsTier.free,
  bool anual = false,
  List<String> compras = const [],
  List<String> recursosMax = _recursosMax,
}) => [
  SsPlanOffer(
    tier: SsTier.free,
    name: 'Grátis',
    price: 'R\$ 0',
    features: const ['Até 50 clientes', 'Relatório do mês'],
    current: atual == SsTier.free,
  ),
  SsPlanOffer(
    tier: SsTier.pro,
    name: 'Pro',
    price: anual ? 'R\$ 199,00/ano' : 'R\$ 19,90/mês',
    features: const ['Clientes ilimitados', 'Relatórios', '30 perguntas à IA por mês'],
    current: atual == SsTier.pro,
    ctaLabel: 'Assinar Pro',
    onBuy: () => compras.add('pro'),
  ),
  SsPlanOffer(
    tier: SsTier.max,
    name: 'Max',
    price: anual ? 'R\$ 399,00/ano' : 'R\$ 39,90/mês',
    features: recursosMax,
    current: atual == SsTier.max,
    ctaLabel: 'Assinar Max',
    onBuy: () => compras.add('max'),
  ),
];

Widget _app(Widget child, {ThemeData? tema, double escala = 1, bool reduzir = false}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  themeAnimationDuration: Duration.zero,
  theme: tema ?? AppTheme.light,
  locale: const Locale('pt', 'BR'),
  supportedLocales: const [Locale('pt', 'BR')],
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(escala), disableAnimations: reduzir),
    child: child!,
  ),
  home: RepaintBoundary(
    key: const Key('shot'),
    child: Scaffold(body: child),
  ),
);

/// Tela de planos com a chave Mensal/Anual de verdade (estado no teste).
class _Tela extends StatefulWidget {
  const _Tela({this.atual = SsTier.free, this.compras, this.recursosMax = _recursosMax});
  final SsTier atual;
  final List<String>? compras;
  final List<String> recursosMax;

  @override
  State<_Tela> createState() => _TelaState();
}

class _TelaState extends State<_Tela> {
  bool anual = false;

  @override
  Widget build(BuildContext context) => SsPlansView(
    currentName: widget.atual == SsTier.free ? 'Grátis' : 'Plano Pro',
    currentTier: widget.atual,
    currentLines: const ['Renova em 12/01/2027'],
    yearly: anual,
    yearlySavings: 17,
    onYearly: (v) => setState(() => anual = v),
    offers: _ofertas(atual: widget.atual, anual: anual, compras: widget.compras ?? [], recursosMax: widget.recursosMax),
    compare: const [
      (label: 'Clientes', free: '50', pro: '∞', max: '∞'),
      (label: 'IA', free: '—', pro: '30/mês', max: '∞'),
    ],
    footnote: 'A assinatura renova sozinha. Cancele quando quiser na loja.',
    onRestore: () {},
    onManage: () {},
  );
}

Future<void> _tela(WidgetTester t, Size tamanho) async {
  t.view.physicalSize = tamanho * _dpr;
  t.view.devicePixelRatio = _dpr;
  addTearDown(t.view.reset);
}

/// A página do carrossel (o PageView invisível é o dono da posição).
double _pagina(WidgetTester t) => t.widget<PageView>(find.byType(PageView)).controller!.page!;

Future<void> _montar(WidgetTester t, Widget w) async {
  await t.pumpWidget(w);
  await t.pump(); // a altura medida chega no quadro seguinte
  await t.pumpAndSettle();
}

void main() {
  // Os ícones nas capturas (como o catalogo_test.dart): a fonte do Material vem do SDK.
  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT'] ?? '/sdk/flutter';
    final arquivo = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (!arquivo.existsSync()) return;
    final l = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(arquivo.readAsBytesSync())));
    await l.load();
  });

  group('SsPlansView em carrossel', () {
    testWidgets('os planos ficam num SsSnapCarousel(depth: true), sem a pilha de cartões', (t) async {
      await _tela(t, const Size(360, 780));
      await _montar(t, _app(const _Tela()));
      final c = t.widget<SsSnapCarousel>(find.byType(SsSnapCarousel));
      expect(c.depth, isTrue);
      expect(c.itemCount, 3);
      // O resto da tela continua: "Seu plano", a chave, "Comparar os planos".
      expect(find.text('SEU PLANO'), findsOneWidget);
      expect(find.byType(SegmentedButton<bool>), findsOneWidget);
      await t.dragUntilVisible(find.text('Comparar os planos'), find.byType(ListView), const Offset(0, -200));
      expect(find.text('Comparar os planos'), findsOneWidget);
    });

    testWidgets('abre no plano atual pago (caso 1)', (t) async {
      await _tela(t, const Size(360, 780));
      await _montar(t, _app(const _Tela(atual: SsTier.pro)));
      expect(_pagina(t), 1);
      expect(SsPlansView.initialOffer(_ofertas(atual: SsTier.pro)), 1);
    });

    testWidgets('no Grátis, abre no Max (caso 2)', (t) async {
      await _tela(t, const Size(360, 780));
      await _montar(t, _app(const _Tela()));
      expect(_pagina(t), 2);
    });

    test('ordem da abertura: atual pago, Max, primeiro pago, 0', () {
      SsPlanOffer o(SsTier tier, {bool current = false}) =>
          SsPlanOffer(tier: tier, name: tier.name, features: const [], current: current);
      expect(SsPlansView.initialOffer([o(SsTier.free), o(SsTier.pro, current: true), o(SsTier.max)]), 1);
      expect(SsPlansView.initialOffer([o(SsTier.free, current: true), o(SsTier.pro), o(SsTier.max)]), 2);
      expect(SsPlansView.initialOffer([o(SsTier.free, current: true), o(SsTier.pro), o(SsTier.pro)]), 1);
      expect(SsPlansView.initialOffer([o(SsTier.free, current: true)]), 0);
      expect(SsPlansView.initialOffer([]), 0);
    });

    testWidgets('trocar Mensal/Anual não volta o carrossel', (t) async {
      await _tela(t, const Size(360, 780));
      await _montar(t, _app(const _Tela()));
      expect(_pagina(t), 2);
      // Vai ao Pro (tocando no vizinho da esquerda) e troca o ciclo.
      final carrossel = t.getRect(find.byType(SsSnapCarousel));
      await t.tapAt(Offset(carrossel.left + 8, carrossel.top + carrossel.height / 2));
      await t.pumpAndSettle();
      expect(_pagina(t), 1);
      final estado = t.state(find.byType(SsSnapCarousel));
      await t.tap(find.textContaining('Anual'));
      await t.pumpAndSettle();
      expect(find.text('R\$ 199,00/ano'), findsOneWidget);
      expect(_pagina(t), 1);
      expect(t.state(find.byType(SsSnapCarousel)), same(estado));
    });

    testWidgets('lista longa, 360 dp e texto 1,3×: sem overflow e o botão à vista', (t) async {
      await _tela(t, const Size(360, 780));
      await _montar(t, _app(const _Tela(), escala: 1.3));
      expect(t.takeException(), isNull);
      final botao = find.text('Assinar Max').hitTestable();
      expect(botao, findsOneWidget);
      final c = t.getRect(find.byType(SsSnapCarousel));
      expect(t.getRect(botao).bottom, lessThanOrEqualTo(c.bottom));
      // A altura veio do cartão mais alto (o Max, com 8 recursos): todos os recursos aparecem.
      expect(find.text('Acesso antecipado às novidades').hitTestable(), findsOneWidget);
    });

    testWidgets('mais alto que a tela: a lista rola dentro do cartão e o botão fica embaixo', (t) async {
      await _tela(t, const Size(360, 600));
      final muitos = [for (var i = 1; i <= 20; i++) 'Recurso número $i do plano completo'];
      await _montar(t, _app(_Tela(recursosMax: muitos), escala: 1.3));
      expect(t.takeException(), isNull);
      // A lista da tela rola até o carrossel caber inteiro (ele nunca é mais alto que a área da tela de planos).
      await t.ensureVisible(find.byType(SsSnapCarousel));
      await t.pumpAndSettle();
      final c = t.getRect(find.byType(SsSnapCarousel));
      expect(c.height, lessThan(600));
      expect(c.top, greaterThanOrEqualTo(0));
      final botao = find.text('Assinar Max').hitTestable();
      expect(botao, findsOneWidget);
      expect(t.getRect(botao).bottom, lessThanOrEqualTo(c.bottom));
      // O último recurso começa fora e chega rolando a lista de dentro do cartão.
      expect(find.text('Recurso número 20 do plano completo').hitTestable(), findsNothing);
      final rolagem = find.descendant(of: find.byType(SsPlanCard), matching: find.byType(Scrollable)).hitTestable();
      await t.drag(rolagem.first, const Offset(0, -2000));
      await t.pumpAndSettle();
      expect(find.text('Recurso número 20 do plano completo').hitTestable(), findsOneWidget);
      expect(find.text('Assinar Max').hitTestable(), findsOneWidget);
    });

    testWidgets('só o central compra: o toque no botão de um vizinho não chama o onBuy e muda a página', (t) async {
      await _tela(t, const Size(360, 780));
      final compras = <String>[];
      await _montar(t, _app(_Tela(compras: compras)));
      expect(_pagina(t), 2);
      // O botão do Pro (à esquerda) aparece na fresta entre a borda da tela e o central.
      final pro = find.text('Assinar Pro');
      expect(pro, findsOneWidget);
      final y = t.getCenter(pro).dy;
      await t.tapAt(Offset(t.getRect(find.byType(SsSnapCarousel)).left + 6, y));
      await t.pumpAndSettle();
      expect(compras, isEmpty);
      expect(_pagina(t), 1);
      // Agora no centro, o botão do Pro compra.
      await t.tap(find.text('Assinar Pro').hitTestable());
      expect(compras, ['pro']);
    });

    testWidgets('Reduzir movimento: tocar no vizinho pula sem animar', (t) async {
      await _tela(t, const Size(360, 780));
      await _montar(t, _app(const _Tela(), reduzir: true));
      final c = t.getRect(find.byType(SsSnapCarousel));
      await t.tapAt(Offset(c.left + 6, c.center.dy));
      await t.pump();
      expect(_pagina(t), 1);
      expect(t.hasRunningAnimations, isFalse);
    });

    testWidgets('leitor de tela: o central é "Item n de N" e o botão dele pode ser acionado', (t) async {
      final sem = t.ensureSemantics();
      await _tela(t, const Size(360, 780));
      final compras = <String>[];
      await _montar(t, _app(_Tela(compras: compras)));
      expect(find.bySemanticsLabel(RegExp('Item 3 de 3')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Item 2 de 3')), findsNothing);
      expect(find.bySemanticsLabel('Assinar Max'), findsOneWidget);
      expect(find.bySemanticsLabel('Assinar Pro'), findsNothing);
      t.semantics.tap(find.semantics.byLabel('Assinar Max'));
      expect(compras, ['max']);
      sem.dispose();
    });

    testWidgets('claro e escuro, 360 dp e 1,3×, sem erro (e as capturas com CAPTURA_SAIDA)', (t) async {
      final saida = Platform.environment['CAPTURA_SAIDA'];
      for (final (nome, tema) in [('claro', AppTheme.light), ('escuro', AppTheme.dark)]) {
        for (final (alt, atual) in [(780.0, SsTier.free), (780.0, SsTier.pro), (640.0, SsTier.free)]) {
          await _tela(t, Size(360, alt));
          await _montar(
            t,
            _app(
              KeyedSubtree(
                key: ValueKey('$nome$alt$atual'),
                child: _Tela(atual: atual),
              ),
              tema: tema,
              escala: 1.3,
            ),
          );
          expect(t.takeException(), isNull);
          if (saida == null) continue;
          for (final rolada in [false, true]) {
            if (rolada) {
              // A lista rolada até o carrossel inteiro (com o botão) à vista.
              await t.ensureVisible(find.byType(SsSnapCarousel));
              await t.pumpAndSettle();
            }
            final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const Key('shot')));
            await t.runAsync(() async {
              final img = await b.toImage(pixelRatio: _dpr);
              final png = await img.toByteData(format: ui.ImageByteFormat.png);
              final fim = rolada ? '-rolada' : '';
              File('$saida/app-ss-plans-${atual.name}-360x${alt.toInt()}-1.3x$fim-$nome.png')
                  .writeAsBytesSync(png!.buffer.asUint8List());
            });
          }
        }
      }
    });
  });

  group('SsSnapCarousel com um item', () {
    testWidgets('sem bolinhas nem contador', (t) async {
      for (final ind in [SsCarouselIndicator.dots, SsCarouselIndicator.counter]) {
        await t.pumpWidget(
          _app(
            KeyedSubtree(
              key: ValueKey(ind),
              child: SsSnapCarousel(
                depth: true,
                itemCount: 1,
                indicator: ind,
                height: 120,
                itemBuilder: (_, _) => const Text('Único'),
              ),
            ),
          ),
        );
        await t.pump();
        expect(find.text('Único'), findsOneWidget);
        expect(find.text('1/1'), findsNothing);
        expect(find.byType(AnimatedContainer), findsNothing);
      }
    });
  });

  test('catálogo: SsPlansView com 3 planos e um com 7 ou mais recursos', () {
    final cat = File('test/catalogo.dart').readAsStringSync();
    final ini = cat.indexOf("'ss-plans',");
    final entrada = cat.substring(ini, cat.indexOf('  Componente(', ini));
    expect(RegExp(r'SsPlanOffer\(').allMatches(entrada).length, 3);
    expect(entrada, contains('SsSnapCarousel(depth: true)'));
    final maior = RegExp(
      r'features: \[(.*?)\]',
      dotAll: true,
    ).allMatches(entrada).map((m) => RegExp(r"'[^']+'").allMatches(m.group(1)!).length).reduce((a, b) => a > b ? a : b);
    expect(maior, greaterThanOrEqualTo(7));
  });

  test('versão 1.114.0; seção no README, linha em Versões e paridade', () {
    expect(ssComponentesUiVersion, '1.114.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.114.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.111.0: a escolha de plano em carrossel com profundidade'));
    expect(readme, contains('- `v1.111.0` ('));
    expect(readme, contains('ref: v1.114.0'));
    expect(readme.indexOf('## v1.111.0'), lessThan(readme.indexOf('## v1.110.0')));
    expect(File('../paridade.yml').readAsStringSync(), contains('v1.111.0: sem par novo'));
  });
}
