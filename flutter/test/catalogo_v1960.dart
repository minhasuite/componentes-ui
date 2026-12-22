// v1.96.0 o destaque do seletor de abas que desliza ([comV1960], minhasuite/issues#347): SsSegmented Dia/Semana/Mês/Ano
// e o SsNavBar, par do Ss::SegmentedComponent e da barra de baixo do Ss::AppShellComponent com o ss-indicator. No app
// os dois já animavam; o catálogo mostra parado e no meio do deslize (a troca vem logo depois do 1º quadro).
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1960(List<Componente> base) => [...base, _segmentado, _barra];

const _periodos = [('dia', 'Dia'), ('semana', 'Semana'), ('mes', 'Mês'), ('ano', 'Ano')];

/// Seletor que troca de [inicio] para [para] logo depois do 1º quadro (o [Estado.aguarde] pega o meio).
class _SegDemo extends StatefulWidget {
  const _SegDemo(this.inicio, {this.para, this.onDark = false});
  final String inicio;
  final String? para;
  final bool onDark;

  @override
  State<_SegDemo> createState() => _SegDemoState();
}

class _SegDemoState extends State<_SegDemo> {
  late String v = widget.inicio;

  @override
  void initState() {
    super.initState();
    if (widget.para != null) WidgetsBinding.instance.addPostFrameCallback((_) => setState(() => v = widget.para!));
  }

  @override
  Widget build(BuildContext context) {
    final seg = SsSegmented<String>(
      segments: _periodos,
      value: v,
      onChanged: (n) => setState(() => v = n),
      onDark: widget.onDark,
    );
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: widget.onDark
            ? DecoratedBox(
                decoration: BoxDecoration(
                  color: SsColors.of(context).brandDeep,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: Padding(padding: const EdgeInsets.all(16), child: seg),
              )
            : seg,
      ),
    );
  }
}

final _segmentado = Componente(
  'ss-segmented-desliza',
  'SsSegmented (Dia/Semana/Mês/Ano)',
  'O destaque que desliza (v1.96.0, par do Ss::SegmentedComponent com o ss-indicator): a pílula vai da opção antiga '
      'para a nova com a mola, esticando no caminho, em vez de pular.',
  comportamentos: const [
    'A pílula desliza com SsMotion.bounce (passa ~12% e assenta) e estica no sentido do movimento no meio do caminho.',
    'Troca no meio da animação continua de onde a pílula está, sem teleporte.',
    'Reduzir movimento (MediaQuery.disableAnimations): a pílula aparece direto na opção nova, já no 1º quadro.',
    'Claro: pílula surface com sombra leve; escuro: field clareado; onDark: branca, sem sombra.',
    'Texto da escolhida na cor da marca, em 800; disabled não troca.',
  ],
  estados: [
    Estado('parado', 'parado em Semana', (_) => const _SegDemo('semana'), tamanho: const Size(360, 88)),
    Estado(
      'deslizando',
      'deslizando de Dia para Ano (no meio do caminho)',
      (_) => const _SegDemo('dia', para: 'ano'),
      tamanho: const Size(360, 88),
      aguarde: 140,
      quadros: 8,
    ),
    Estado(
      'on-dark',
      'onDark, parado em Mês',
      (_) => const _SegDemo('mes', onDark: true),
      tamanho: const Size(360, 120),
    ),
  ],
);

const _abas = [
  SsNavItem(Icons.home_outlined, 'Início', activeIcon: Icons.home_rounded),
  SsNavItem(Icons.receipt_long_outlined, 'Pedidos', activeIcon: Icons.receipt_long_rounded),
  SsNavItem(Icons.people_alt_outlined, 'Clientes', activeIcon: Icons.people_alt_rounded),
  SsNavItem(Icons.bar_chart_rounded, 'Relatórios', activeIcon: Icons.bar_chart_rounded),
];

class _BarraDemo extends StatefulWidget {
  const _BarraDemo(this.inicio, {this.para});
  final int inicio;
  final int? para;

  @override
  State<_BarraDemo> createState() => _BarraDemoState();
}

class _BarraDemoState extends State<_BarraDemo> {
  late int i = widget.inicio;

  @override
  void initState() {
    super.initState();
    if (widget.para != null) WidgetsBinding.instance.addPostFrameCallback((_) => setState(() => i = widget.para!));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    extendBody: true,
    body: const SizedBox.expand(),
    bottomNavigationBar: SsNavBar(items: _abas, currentIndex: i, onTap: (v) => setState(() => i = v)),
  );
}

final _barra = Componente(
  'ss-nav-bar-desliza',
  'SsNavBar (troca de aba)',
  'A barra de baixo do app (v1.96.0, par da barra de baixo do Ss::AppShellComponent, que no web ganhou a pílula que '
      'desliza): o círculo da aba atual pula para a nova; no web basta o deslize, sem o pulo com recorte.',
  comportamentos: const [
    'O círculo sai da aba antiga, sobe num arco (mais alto quanto mais longe) e pousa na nova com o recorte acompanhando.',
    'Troca no meio do pulo começa de onde o círculo está.',
    'Reduzir movimento: o círculo aparece direto na aba nova.',
    'O ícone da aba nova passa do contorno ao cheio no fim do voo.',
  ],
  estados: [
    Estado('parado', 'parada em Clientes', (_) => const _BarraDemo(2), tamanho: const Size(360, 150)),
    Estado(
      'trocando',
      'pulando de Início para Clientes',
      (_) => const _BarraDemo(0, para: 2),
      tamanho: const Size(360, 150),
      aguarde: 200,
      quadros: 8,
    ),
  ],
);
