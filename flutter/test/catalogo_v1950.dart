// v1.95.0 o esqueleto que se revela com varredura ([comV1950], minhasuite/issues#348): o SsSkeletonSwitch (e o
// SsAsyncBody, que o usa) revela o conteúdo que sai do esqueleto com uma varredura da esquerda para a direita
// (SsSkeletonReveal.sweep, o padrão), par do ss-skeleton da gem (reveal "sweep") e da classe .ss-skel-reveal. A demonstração
// é um cartão (imagem, título e texto) que vai do esqueleto ao dado, com "Recarregar".
import 'dart:async';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1950(List<Componente> base) => [...base, _reveal];

const _tamanho = Size(390, 400);

/// Cartão que carrega: [inicio] 'carregando' fica no esqueleto, 'varrendo' sai do esqueleto ao abrir (para a
/// captura no meio da varredura) e 'dado' já abre pronto. "Recarregar" volta ao esqueleto e o dado chega em
/// [espera]. [reveal] escolhe a varredura (padrão) ou o crossfade.
class SsRevealDemo extends StatefulWidget {
  const SsRevealDemo({
    super.key,
    this.inicio = 'dado',
    this.reveal = SsSkeletonReveal.sweep,
    this.espera = const Duration(milliseconds: 900),
  });
  final String inicio;
  final SsSkeletonReveal reveal;
  final Duration espera;
  @override
  State<SsRevealDemo> createState() => _SsRevealDemoState();
}

class _SsRevealDemoState extends State<SsRevealDemo> {
  late bool _carregando = widget.inicio != 'dado';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.inicio == 'varrendo') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _carregando = false);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _recarregar() {
    _timer?.cancel();
    setState(() => _carregando = true);
    _timer = Timer(widget.espera, () {
      if (mounted) setState(() => _carregando = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SsSkeletonSwitch(
          stateKey: _carregando ? 'carregando' : 'dado',
          reveal: widget.reveal,
          child: _carregando ? const _CartaoEsqueleto() : const _Cartao(),
        ),
        const SizedBox(height: 16),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SsButton(
            label: 'Recarregar',
            icon: Icons.refresh_rounded,
            variant: SsButtonVariant.ghost,
            expand: false,
            onPressed: _carregando ? null : _recarregar,
          ),
        ),
      ],
    );
  }
}

const _alturaImagem = 140.0;

class _Cartao extends StatelessWidget {
  const _Cartao();
  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    return SsCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: _alturaImagem,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.card)),
              color: c.accentSoft,
            ),
            alignment: Alignment.center,
            child: Icon(Icons.local_florist_outlined, size: 48, color: c.accent),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Horta da varanda', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  'Manjericão, alecrim e cebolinha. Rega pela manhã, a cada dois dias.',
                  style: TextStyle(color: c.ink2, fontSize: AppType.detail),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartaoEsqueleto extends StatelessWidget {
  const _CartaoEsqueleto();
  @override
  Widget build(BuildContext context) => Semantics(
    label: SsStrings.of(context).loading,
    child: SsCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SkeletonBox(height: _alturaImagem, radius: 0),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                FractionallySizedBox(widthFactor: .55, child: SkeletonBox(height: 18)),
                SizedBox(height: 10),
                SkeletonBox(height: 12),
                SizedBox(height: 6),
                FractionallySizedBox(widthFactor: .7, child: SkeletonBox(height: 12)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _caixa(Widget child) => Padding(padding: const EdgeInsets.all(16), child: child);

final _reveal = Componente(
  'ss-skeleton-reveal',
  'SsSkeletonSwitch (reveal:)',
  'Esqueleto que se revela com varredura (v1.95.0, par do ss-skeleton com reveal "sweep" e da .ss-skel-reveal): '
      'saindo do esqueleto, o conteúdo aparece por uma varredura da esquerda para a direita. Vale no SsAsyncBody e no '
      'SsSkeletonSwitch; o SsAsyncSliver segue esmaecendo e o SsInlineAsync troca direto.',
  comportamentos: const [
    'Saindo do esqueleto (skeletonKey, padrão \'carregando\') para o dado ou o vazio: a varredura (máscara em gradiente com borda suave, só no alfa) anda do começo ao fim da linha em SsMotion.medium na curva SsMotion.enter; em RTL entra pela direita.',
    'O esqueleto que sai esmaece no mesmo ritmo e fica fora da semântica (não é anunciado de novo).',
    'Erro → dado, dado → vazio e reveal: SsSkeletonReveal.fade: o crossfade com a subida curta de antes. Revalidar (o mesmo estado com dado novo) não anima.',
    'No fim não sobra máscara nem camada: o conteúdo pinta direto, clicável, e o estado dele não se perde.',
    'Reduzir movimento: o dado aparece no primeiro quadro, sem varredura.',
    '"Recarregar" (demo): volta ao esqueleto e o dado chega de novo com a varredura.',
  ],
  estados: [
    Estado(
      'esqueleto',
      'carregando: o esqueleto do cartão',
      (_) => _caixa(const SsRevealDemo(inicio: 'carregando')),
      tamanho: _tamanho,
    ),
    Estado(
      'varrendo',
      'o dado chegou: meio da varredura',
      (_) => _caixa(const SsRevealDemo(inicio: 'varrendo')),
      tamanho: _tamanho,
      aguarde: 60,
    ),
    Estado('dado', 'dado: o cartão pronto, com Recarregar', (_) => _caixa(const SsRevealDemo()), tamanho: _tamanho),
    Estado(
      'reduzido',
      'Reduzir movimento: o dado já no lugar',
      (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: _caixa(const SsRevealDemo(inicio: 'varrendo')),
      ),
      tamanho: _tamanho,
      aguarde: 0,
    ),
  ],
);
