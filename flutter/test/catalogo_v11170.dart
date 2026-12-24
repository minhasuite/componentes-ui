// v1.117.0 a troca de conteúdo com efeito em registro ([comV11170], minhasuite/issues#409): SsSwap e SsSwapEffects,
// par do Ss::SwapComponent / ss-swap.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV11170(List<Componente> base) => [...base, _swap];

Widget _painel(String nome, String passo) => SsCard(
  key: ValueKey(nome),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(nome, style: const TextStyle(fontWeight: FontWeight.w800)),
      Text(passo),
    ],
  ),
);

/// Troca sozinha depois do 1º quadro, para a captura pegar o meio do efeito.
class _Troca extends StatefulWidget {
  const _Troca(this.effect);
  final String effect;

  @override
  State<_Troca> createState() => _TrocaState();
}

class _TrocaState extends State<_Troca> {
  bool b = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => b = true);
    });
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: SsSwap(
      effect: widget.effect,
      child: b ? _painel('Jardim', 'Passo 2 de 3 · ${widget.effect}') : _painel('Câmeras', 'Passo 1 de 3'),
    ),
  );
}

final _swap = Componente(
  'ss-swap',
  'SsSwap · SsSwapEffects',
  'Troca de conteúdo com efeito em registro (v1.117.0, par do Ss::SwapComponent / ss-swap): none, fade, slide e zoom; '
      'efeito novo é uma entrada no SsSwapEffects.register.',
  comportamentos: const [
    'Troca quando a key do child muda: o novo entra com o efeito e o de antes sai e deixa a árvore no fim (dispose: câmera ao vivo fecha).',
    'Registro aberto/fechado: SsSwapEffects.register(nome, SsSwapEffect(duration:, builder:)); nome desconhecido = none. Os nomes são os mesmos do web.',
    'Tempo dos tokens: fade em SsMotion.medium; slide e zoom em SsMotion.long; entra com SsMotion.enter e sai com SsMotion.exit.',
    'slide: entra pela direita e sai pela esquerda; zoom: entra de .92 e sai até 1,08, com fade.',
    'Durante a troca os dois ficam empilhados; quem sai não recebe toque e fica fora do leitor de tela.',
    'Reduzir movimento (disableAnimations): troca na hora.',
  ],
  estados: [
    Estado('parado', 'conteúdo de agora', (_) => const _Troca('none'), tamanho: const Size(360, 120), aguarde: 0),
    Estado(
      'esmaecendo',
      'fade no meio',
      (_) => const _Troca('fade'),
      tamanho: const Size(360, 120),
      aguarde: 140,
      quadros: 4,
    ),
    Estado(
      'deslizando',
      'slide no meio',
      (_) => const _Troca('slide'),
      tamanho: const Size(360, 120),
      aguarde: 200,
      quadros: 4,
    ),
    Estado(
      'zoom',
      'zoom no meio',
      (_) => const _Troca('zoom'),
      tamanho: const Size(360, 120),
      aguarde: 200,
      quadros: 4,
    ),
  ],
);
