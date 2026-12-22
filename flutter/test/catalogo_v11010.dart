// v1.101.0 a busca que abre a partir da lupa ([comV11010], minhasuite/issues#351): SsSearchField(collapsible: true),
// par do Ss::FilterInputComponent(collapsible: true) com o ss-search-toggle. Fechada é só a lupa no fim da linha; ao
// tocar, a caixa se alarga até a largura do pai, já com o cursor; volta à lupa sem foco e vazia. Nas três densidades.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV11010(List<Componente> base) => [...base, _lupa];

/// Linha de cabeçalho de lista com a busca secundária à direita (o lugar típico do modo).
class _Linha extends StatefulWidget {
  const _Linha({this.texto, this.foco = false, this.density, this.inicio = false});
  final String? texto;
  final bool foco;
  final SsDensity? density;
  final bool inicio;

  @override
  State<_Linha> createState() => _LinhaState();
}

class _LinhaState extends State<_Linha> {
  late final _ctrl = TextEditingController(text: widget.texto);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final busca = SsSearchField(
      collapsible: true,
      controller: _ctrl,
      autofocus: widget.foco,
      hint: 'Buscar produtos…',
      collapsedAlignment: widget.inicio ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
    );
    final linha = Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Text('Produtos', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(width: 16),
          Expanded(child: busca),
        ],
      ),
    );
    final d = widget.density;
    return d == null ? linha : SsDensityScope(density: d, child: linha);
  }
}

const _tam = Size(400, 96);

final _lupa = Componente(
  'ss-search-field-lupa',
  'SsSearchField(collapsible: true)',
  'Busca que abre a partir da lupa (v1.101.0, par do Ss::FilterInputComponent(collapsible: true)): para a busca '
      'secundária, ao lado das ações. Fechada, só a lupa; ao tocar, a caixa se alarga até a largura do pai, já com o '
      'cursor e o teclado. A busca principal de uma lista continua sempre aberta.',
  comportamentos: const [
    'Fechada: só a lupa, num quadrado da altura do campo (d.fieldHeight - 4) com alvo de toque de 48; a linha não pula ao abrir.',
    'Tocar na lupa (ou Enter/Espaço com o foco nela): a caixa se alarga com SsMotion.medium e a curva standard até a largura que o pai dá, e o foco vai para o campo.',
    'Cresce para o lado oposto ao collapsedAlignment (padrão centerEnd: cresce para o início); o RTL segue a direção.',
    'Sem largura limitada (Row sem Expanded): abre até SsSearchField.collapsibleMaxWidth (320).',
    'Perdeu o foco com o campo vazio: volta a ser só a lupa. Com texto, fica aberta; o ✕ limpa e mantém o foco.',
    'Começa aberta com texto no controller ou autofocus; o suffix só aparece aberta.',
    'Leitor de tela: a lupa fechada é botão "Buscar"; o campo fechado sai do Tab e da árvore de acessibilidade.',
    'Reduzir movimento: abre e fecha direto, sem animar.',
    'collapsible: false (o padrão): o SsSearchField de sempre.',
  ],
  estados: [
    Estado('fechada', 'fechada (só a lupa)', (_) => const _Linha(), tamanho: _tam),
    Estado('aberta-foco', 'aberta, vazia, com o cursor', (_) => const _Linha(foco: true), tamanho: _tam),
    Estado('com-texto', 'com texto (fica aberta sem foco)', (_) => const _Linha(texto: 'arroz'), tamanho: _tam),
    Estado('fechada-inicio', 'fechada com a lupa no início', (_) => const _Linha(inicio: true), tamanho: _tam),
    Estado(
      'fechada-compacta',
      'fechada, densidade compacta',
      (_) => const _Linha(density: SsDensity.compact),
      tamanho: _tam,
    ),
    Estado(
      'aberta-compacta',
      'aberta, densidade compacta',
      (_) => const _Linha(foco: true, density: SsDensity.compact),
      tamanho: _tam,
    ),
    Estado(
      'fechada-confortavel',
      'fechada, densidade confortável',
      (_) => const _Linha(density: SsDensity.comfortable),
      tamanho: _tam,
    ),
    Estado(
      'aberta-confortavel',
      'aberta com texto, densidade confortável',
      (_) => const _Linha(texto: 'arroz', density: SsDensity.comfortable),
      tamanho: _tam,
    ),
  ],
);
