// v1.102.0 o botão de curtir ([comV11020], minhasuite/issues#353): o SsLikeButton vazio, cheio, no meio do
// enchimento (o líquido na metade, com a onda) e desabilitado, também no escuro OLED. Par do Ss::LikeButtonComponent
// (seção ss-like-button do rails/catalogo/index.html, com o meio pelo --ss-like-level).
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV11020(List<Componente> base) => [...base, _curtir];

/// Marca o botão depois do 1º quadro (para a captura pegar o enchimento no meio).
class _Enchendo extends StatefulWidget {
  const _Enchendo({this.size = 32});
  final double size;

  @override
  State<_Enchendo> createState() => _EnchendoState();
}

class _EnchendoState extends State<_Enchendo> {
  bool v = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => setState(() => v = true));
  }

  @override
  Widget build(BuildContext context) =>
      SsLikeButton(value: v, size: widget.size, onChanged: (x) => setState(() => v = x));
}

/// Uma linha com o botão e o que ele faz, como numa lista.
Widget _linha(Widget botao, String texto) => Center(
  child: Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Row(
      children: [
        Expanded(child: Text(texto)),
        botao,
      ],
    ),
  ),
);

/// O mesmo filho no tema escuro OLED (página preta).
Widget _oled(BuildContext context, Widget child) {
  final t = AppTheme.build(Brightness.dark, oled: true);
  return Theme(
    data: t,
    child: ColoredBox(
      color: SsColors.forDark(true, SsBrand.violeta, true).page,
      child: Center(child: child),
    ),
  );
}

void _x(bool _) {}

final _curtir = Componente(
  'ss-like-button',
  'SsLikeButton',
  'Curtir/favoritar: o coração enche como líquido com onda e dá um pulinho no fim (v1.102.0).',
  comportamentos: [
    'Marcar: o líquido sobe de baixo para cima com a borda ondulada andando de lado (~700 ms) e termina com um pulo '
        'leve (1,0 → 1,15 → 1,0, ~200 ms). Desmarcar: esvazia de cima para baixo, sem pulo.',
    'Trocar no meio volta do ponto em que está, sem salto. O ticker só roda durante a troca (nada em loop parado).',
    'Reduzir movimento: cheio ou vazio na hora, sem onda e sem pulo. Desabilitado (onChanged null): opacidade '
        'reduzida e não anima.',
    'Leitor de tela: botão com estado ligado/desligado e rótulo fixo ("Curtir", ou o label:); a onda fica de fora. '
        'Alvo de 48 mesmo com size 24; Enter/Espaço e foco visível.',
    'Cor cheia: o token SsColors.heart (vermelho próprio, não o danger), ou color:. Contorno vazio no muted.',
  ],
  estados: [
    Estado('vazio', 'Desmarcado', (_) => _linha(const SsLikeButton(value: false, onChanged: _x), 'Tênis de corrida')),
    Estado('cheio', 'Marcado', (_) => _linha(const SsLikeButton(value: true, onChanged: _x), 'Tênis de corrida')),
    Estado(
      'meio',
      'No meio do enchimento (com a onda)',
      (_) => const Center(child: _Enchendo(size: 64)),
      tamanho: const Size(360, 120),
      aguarde: 350,
    ),
    Estado(
      'desabilitado',
      'Desabilitado (vazio e cheio)',
      (_) => const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [SsLikeButton(value: false, onChanged: null), SsLikeButton(value: true, onChanged: null)],
      ),
    ),
    Estado(
      'tamanhos',
      'Tamanhos 24, 32 e 48 marcados',
      (_) => const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SsLikeButton(value: true, onChanged: _x),
          SsLikeButton(value: true, size: 32, onChanged: _x),
          SsLikeButton(value: true, size: 48, onChanged: _x),
        ],
      ),
    ),
    Estado(
      'oled',
      'Escuro OLED: vazio, cheio e desabilitado',
      (c) => _oled(
        c,
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SsLikeButton(value: false, size: 32, onChanged: _x),
            SsLikeButton(value: true, size: 32, onChanged: _x),
            SsLikeButton(value: true, size: 32, onChanged: null),
          ],
        ),
      ),
    ),
    Estado(
      'oled-meio',
      'Escuro OLED: no meio do enchimento',
      (c) => _oled(c, const _Enchendo(size: 64)),
      tamanho: const Size(360, 120),
      aguarde: 350,
    ),
  ],
);
