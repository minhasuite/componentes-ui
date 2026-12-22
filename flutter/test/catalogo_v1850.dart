// v1.85.0 arrastar a linha para o lado e mostrar as ações dela ([comV1850], minhasuite/issues#340): o modo de
// botões do SsSwipeAction (endActions:) com Arquivar (neutro, cor do tema) e Apagar (destrutivo), par do
// Ss::RowActionsComponent(swipe: true) do web.
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:componentes_ui/componentes_ui.dart';

import 'catalogo.dart';

List<Componente> comV1850(List<Componente> base) => [...base, _botoes];

void _nada() {}

Widget _lista(BuildContext ctx, {double? fracao, bool solta = false}) {
  final c = SsColors.of(ctx);
  SsListItem item(String t, String s, String v, {bool arrasta = false}) => SsListItem(
    key: ValueKey(t),
    icon: Icons.receipt_long_rounded,
    title: t,
    subtitle: s,
    value: v,
    swipeEndActions: [
      SsSwipeSide(icon: Icons.archive_outlined, label: 'Arquivar', color: c.accentSolid, onTrigger: _nada),
      const SsSwipeSide(
        icon: Icons.delete_outline_rounded,
        label: 'Apagar',
        color: AppColors.danger,
        destructive: true,
        onTrigger: _nada,
      ),
    ],
  );
  final primeira = item('Mercado da semana', 'Hoje · Alimentação', r'R$ 312,40');
  return Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      fracao == null ? primeira : _Arrasta(fracao, solta: solta, child: primeira),
      item('Conta de luz', 'Ontem · Casa', r'R$ 189,90'),
      item('Farmácia', '18/12 · Saúde', r'R$ 46,15'),
    ],
  );
}

/// Arrasta o filho [fracao] da largura (negativo = para a esquerda) por eventos de ponteiro; com [solta], solta
/// no fim (a linha abre e para aberta), senão fica no meio do gesto.
class _Arrasta extends StatefulWidget {
  const _Arrasta(this.fracao, {required this.child, this.solta = false});
  final double fracao;
  final bool solta;
  final Widget child;

  @override
  State<_Arrasta> createState() => _ArrastaState();
}

class _ArrastaState extends State<_Arrasta> {
  static var _ponteiro = 1850;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final box = context.findRenderObject()! as RenderBox;
      final p = box.localToGlobal(box.size.center(Offset.zero));
      final passo = Offset(box.size.width * widget.fracao / 12, 0);
      final g = GestureBinding.instance;
      final id = _ponteiro++;
      g.handlePointerEvent(PointerDownEvent(pointer: id, position: p));
      final folga = Offset(widget.fracao.sign * 20, 0);
      g.handlePointerEvent(PointerMoveEvent(pointer: id, position: p + folga, delta: folga));
      var at = p + folga;
      for (var i = 0; i < 12; i++) {
        at += passo;
        g.handlePointerEvent(PointerMoveEvent(pointer: id, position: at, delta: passo));
      }
      if (widget.solta) g.handlePointerEvent(PointerUpEvent(pointer: id, position: at));
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

final _botoes = Componente(
  'ss-swipe-action-botoes',
  'SsSwipeAction(endActions:) · arrastar e mostrar as ações',
  'Arrastar a linha para a esquerda revela os botões (Arquivar, Apagar) e a linha fica aberta ao soltar '
      '(v1.85.0, par do Ss::RowActionsComponent(swipe: true) no toque). A ação é só no toque no botão.',
  comportamentos: const [
    'Cada botão tem ícone e rótulo; a largura aberta é a soma deles (80 px cada).',
    'Soltar antes da metade da largura aberta volta com mola; da metade em diante, para aberta.',
    'Passar da largura aberta é elástico e nunca dispara ação.',
    'Tocar num botão faz a ação e fecha; o destrutivo encolhe a linha e volta se o app não tirar o item.',
    'Tocar fora, tocar na própria linha, rolar a lista ou abrir outra linha fecha a aberta (uma por tela).',
    'Cores do tema: o neutro na cor da marca (accentSolid), o destrutivo no perigo, escurecidos até AA com o branco.',
    'Leitor de tela: cada botão é ação personalizada; aberta, os botões são focáveis e têm rótulo.',
    'Reduzir movimento: abre e fecha direto, sem a mola.',
    'O start: continua com a ação única (35%); end: e endActions: não andam juntos.',
  ],
  estados: [
    Estado('repouso', 'em repouso', (ctx) => _lista(ctx), tamanho: const Size(360, 230)),
    Estado(
      'arrastando',
      'arrastando para a esquerda (antes da metade)',
      (ctx) => _lista(ctx, fracao: -.15),
      tamanho: const Size(360, 230),
    ),
    Estado(
      'aberta',
      'solta depois da metade: aberta com Arquivar e Apagar',
      (ctx) => _lista(ctx, fracao: -.5, solta: true),
      tamanho: const Size(360, 230),
      aguarde: 900,
    ),
  ],
);
