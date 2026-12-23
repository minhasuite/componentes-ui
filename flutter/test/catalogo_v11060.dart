// v1.106.0 botões de arrastar por aviso na central de notificações ([comV11060], minha-eva-app#18):
// SsNotificationItem(swipeActions:) abre a linha com os botões do aviso (Abrir, o voto e Calar assunto, como nos
// avisos da Minha Eva) no modo de botões do SsSwipeAction; com o archive da central, o Arquivar vira o último botão.
import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:componentes_ui/componentes_ui.dart';

import 'catalogo.dart';

List<Componente> comV11060(List<Componente> base) => [...base, _botoes];

void _nada() {}

List<SsSwipeSide> _lados(BuildContext ctx) {
  final c = SsColors.of(ctx);
  return [
    SsSwipeSide(icon: Icons.open_in_new_rounded, label: 'Abrir', color: c.accentSolid, onTrigger: _nada),
    const SsSwipeSide(icon: Icons.thumb_up_outlined, label: 'Útil', color: AppColors.success, onTrigger: _nada),
    const SsSwipeSide(
      icon: Icons.notifications_off_outlined,
      label: 'Calar assunto',
      color: AppColors.aquecFg,
      onTrigger: _nada,
    ),
  ];
}

Widget _central(BuildContext ctx, {bool abre = false, bool arquivar = false}) {
  final lados = _lados(ctx);
  final itens = [
    SsNotificationItem(
      id: '1',
      title: 'Conta de luz vence amanhã',
      body: r'R$ 230,00 · Meu Financeiro',
      createdAt: DateTime(2026, 12, 18, 11),
      read: true,
      tone: SsTone.warning,
      swipeActions: lados,
    ),
    SsNotificationItem(
      id: '2',
      title: 'Treino de hoje liberado',
      body: 'Peito e tríceps · Meu Personal',
      createdAt: DateTime(2026, 12, 18, 9),
      read: true,
      swipeActions: lados,
    ),
  ];
  final central = SsNotificationCenter(
    load: (_) async => SsNotificationPage(itens),
    archive: arquivar ? (_) async {} : null,
    showHeader: false,
    groupByDay: false,
    onOpen: (_) {},
  );
  return abre ? _Arrasta(child: central) : central;
}

/// Depois de a central carregar, arrasta a primeira linha para a esquerda e solta: ela para aberta.
class _Arrasta extends StatefulWidget {
  const _Arrasta({required this.child});
  final Widget child;

  @override
  State<_Arrasta> createState() => _ArrastaState();
}

class _ArrastaState extends State<_Arrasta> {
  static var _ponteiro = 11060;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      final box = context.findRenderObject()! as RenderBox;
      // A primeira linha começa no topo da lista (16 de respiro); o meio dela fica por volta de 50.
      final p = box.localToGlobal(Offset(box.size.width / 2, 50));
      final passo = Offset(-box.size.width * .8 / 12, 0);
      final g = GestureBinding.instance;
      final id = _ponteiro++;
      g.handlePointerEvent(PointerDownEvent(pointer: id, position: p));
      const folga = Offset(-20, 0);
      g.handlePointerEvent(PointerMoveEvent(pointer: id, position: p + folga, delta: folga));
      var at = p + folga;
      for (var i = 0; i < 12; i++) {
        at += passo;
        g.handlePointerEvent(PointerMoveEvent(pointer: id, position: at, delta: passo));
      }
      g.handlePointerEvent(PointerUpEvent(pointer: id, position: at));
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

final _botoes = Componente(
  'ss-notification-swipe',
  'SsNotificationItem(swipeActions:)',
  'Botões de arrastar por aviso na central de notificações (v1.106.0): arrastar o aviso para a esquerda mostra os '
      'botões dele (o modo de botões do SsSwipeAction). Par web: os actions:/mute: do item, que lá ficam à vista.',
  comportamentos: const [
    'swipeActions: a lista de SsSwipeSide do aviso, da esquerda para a direita (o último fica na borda).',
    'A linha para aberta ao soltar; a ação sai só no toque no botão, que fecha a linha.',
    'Tocar fora, rolar ou arrastar outra linha fecha a aberta (uma por tela).',
    'Com archive: na central, o Arquivar vira o último botão; o arrastar para a direita (marcar lida) não muda.',
    'Leitor de tela: cada botão é ação personalizada, com o rótulo visível.',
    'Sem a lista (ou vazia), o aviso fica como antes.',
    'SsNotificationCenterController.replace(item) troca o aviso carregado sem reler (o voto mudou, os botões acompanham).',
  ],
  estados: [
    Estado('repouso', 'em repouso', (ctx) => _central(ctx), tamanho: const Size(390, 300), aguarde: 900),
    Estado(
      'aberta',
      'aberta com Abrir, Útil e Calar assunto',
      (ctx) => _central(ctx, abre: true),
      tamanho: const Size(390, 300),
      aguarde: 1500,
    ),
    Estado(
      'com-arquivar',
      'central com archive: o Arquivar vira o último botão',
      (ctx) => _central(ctx, abre: true, arquivar: true),
      tamanho: const Size(390, 300),
      aguarde: 1500,
    ),
  ],
);
