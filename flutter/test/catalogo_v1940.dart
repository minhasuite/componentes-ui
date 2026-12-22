// v1.93.0 a lista que abre e fecha o espaço ([comV1930], minhasuite/issues#343): SsAnimatedItem (animateIn: e
// remove() → onRemoved), par do Ss::AnimatedListComponent (Stimulus ss-animated-list). A demonstração é uma lista com
// Duplicar (a cópia entra abrindo espaço) e Excluir (o item sai encolhendo e os de baixo sobem).
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1930(List<Componente> base) => [...base, _animatedItem];

const _tamanho = Size(390, 380);

/// Lista viva com Duplicar e Excluir. [entrando]: a cópia do 1º item já nasce (para a captura no meio da entrada);
/// [saindo]: o 2º item começa a sair ao abrir.
class SsAnimatedListDemo extends StatefulWidget {
  const SsAnimatedListDemo({super.key, this.entrando = false, this.saindo = false});
  final bool entrando;
  final bool saindo;
  @override
  State<SsAnimatedListDemo> createState() => _SsAnimatedListDemoState();
}

class _SsAnimatedListDemoState extends State<SsAnimatedListDemo> {
  final _itens = <({int id, String nome, String qtd})>[
    (id: 1, nome: 'Arroz integral', qtd: '5 kg'),
    (id: 2, nome: 'Feijão carioca', qtd: '1 kg'),
    (id: 3, nome: 'Café torrado', qtd: '500 g'),
  ];
  final _novos = <int>{};
  final _chaves = <int, GlobalKey<SsAnimatedItemState>>{};
  int _proximo = 4;

  @override
  void initState() {
    super.initState();
    if (widget.entrando) _duplica(_itens.first);
    if (widget.saindo) WidgetsBinding.instance.addPostFrameCallback((_) => _chave(2).currentState?.remove());
  }

  GlobalKey<SsAnimatedItemState> _chave(int id) => _chaves.putIfAbsent(id, GlobalKey<SsAnimatedItemState>.new);

  void _duplica(({int id, String nome, String qtd}) item) {
    final copia = (id: _proximo++, nome: '${item.nome} (cópia)', qtd: item.qtd);
    _itens.insert(_itens.indexOf(item) + 1, copia);
    _novos.add(copia.id);
  }

  @override
  Widget build(BuildContext context) {
    return SsCard(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final item in _itens)
            SsAnimatedItem(
              key: _chave(item.id),
              animateIn: _novos.contains(item.id),
              onRemoved: () => setState(() => _itens.remove(item)),
              builder: (context, remove) => SsListItem(
                title: item.nome,
                subtitle: item.qtd,
                icon: Icons.shopping_basket_outlined,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SsIconButton(
                      icon: Icons.content_copy_outlined,
                      tooltip: 'Duplicar ${item.nome}',
                      onPressed: () => setState(() => _duplica(item)),
                    ),
                    SsIconButton(icon: Icons.delete_outline, tooltip: 'Excluir ${item.nome}', onPressed: remove),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Widget _caixa(Widget child) => Padding(padding: const EdgeInsets.all(16), child: child);

final _animatedItem = Componente(
  'ss-animated-item',
  'SsAnimatedItem',
  'Item de lista que entra abrindo espaço e sai encolhendo (v1.93.0, par do Ss::AnimatedListComponent / '
      'ss-animated-list): fica em volta de cada item do ListView/Column que o app já usa.',
  comportamentos: const [
    'animateIn: true (só no item que acabou de nascer: duplicar, adicionar): altura de 0 ao tamanho, opacidade 0 → 1 e escala .94 → 1, SsMotion.medium na curva SsMotion.enter; os de baixo descem junto.',
    'Sem a marca o item monta parado: a lista que carrega não anima. A entrada roda uma vez por State e, com key, não repete quando o ListView.builder recicla o item ao rolar.',
    'remove() (pelo builder ou por GlobalKey<SsAnimatedItemState>): encolhe sem aviso nem desfazer (SsMotion.medium, SsMotion.exit) e só no fim chama onRemoved, para o app tirar da lista; os de baixo sobem.',
    'Saindo: IgnorePointer + ExcludeSemantics, fora do Tab; o foco que estava nele vai para o próximo item (no fim, o anterior).',
    'Entrando: não pega o foco nem cria região viva (o anúncio é do aviso do app).',
    'Reduzir movimento: o item novo aparece no lugar e o removido some na hora.',
    'Com desfazer, use o SsUndoableRemoval (mesma animação de saída).',
  ],
  estados: [
    Estado('lista', 'lista com Duplicar e Excluir', (_) => _caixa(const SsAnimatedListDemo()), tamanho: _tamanho),
    Estado(
      'entrando',
      'Duplicar: a cópia abrindo espaço (meio da entrada)',
      (_) => _caixa(const SsAnimatedListDemo(entrando: true)),
      tamanho: _tamanho,
      aguarde: 140,
    ),
    Estado(
      'saindo',
      'Excluir: o item encolhendo e os de baixo subindo (meio da saída)',
      (_) => _caixa(const SsAnimatedListDemo(saindo: true)),
      tamanho: _tamanho,
      aguarde: 140,
    ),
    Estado(
      'reduzido',
      'Reduzir movimento: a cópia já no lugar',
      (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: _caixa(const SsAnimatedListDemo(entrando: true)),
      ),
      tamanho: _tamanho,
      aguarde: 0,
    ),
  ],
);
