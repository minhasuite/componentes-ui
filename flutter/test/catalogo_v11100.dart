// v1.110.0 o arrastar com ações na central de notificações ([comV11100], minhasuite/issues#373):
// SsNotificationCenter(swipeActions: true) abre a linha com Lida, Silenciar e Arquivar (nas arquivadas, Desarquivar)
// no modo de botões do SsSwipeAction; a linha para aberta e a ação sai só no toque.
import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:componentes_ui/componentes_ui.dart';

import 'catalogo.dart';

List<Componente> comV11100(List<Componente> base) => [...base, _central];

void _nada() {}

Widget _demo({bool abre = false, bool arquivadas = false}) {
  final itens = [
    SsNotificationItem(
      id: '1',
      title: 'Porta da frente aberta',
      body: 'Entrada · sensor de abertura',
      createdAt: DateTime(2026, 12, 23, 11),
      level: SsNotificationLevel.warning,
      read: arquivadas,
      onMute: _nada,
    ),
    SsNotificationItem(
      id: '2',
      title: 'Lâmpada da sala ligada há 6 h',
      body: 'Sala · automação Fim do dia',
      createdAt: DateTime(2026, 12, 23, 9),
      read: true,
      onMute: _nada,
    ),
  ];
  final central = SsNotificationCenter(
    load: (_) async => SsNotificationPage(itens),
    loadArchived: arquivadas ? (_) async => SsNotificationPage(itens) : null,
    initialView: arquivadas ? SsNotificationView.archived : SsNotificationView.inbox,
    markRead: (_) async {},
    archive: (_) async {},
    unarchive: (_) async {},
    showHeader: false,
    groupByDay: false,
    swipeActions: true,
    onOpen: (_) {},
  );
  return abre ? _Arrasta(topo: arquivadas ? 110 : 50, child: central) : central;
}

/// Depois de a central carregar, arrasta a primeira linha para a esquerda e solta: ela para aberta.
class _Arrasta extends StatefulWidget {
  const _Arrasta({required this.child, required this.topo});
  final Widget child;
  final double topo;

  @override
  State<_Arrasta> createState() => _ArrastaState();
}

class _ArrastaState extends State<_Arrasta> {
  static var _ponteiro = 11100;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      final box = context.findRenderObject()! as RenderBox;
      final p = box.localToGlobal(Offset(box.size.width / 2, widget.topo));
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

final _central = Componente(
  'ss-notification-center-swipe',
  'SsNotificationCenter(swipeActions: true)',
  'O arrastar com ações na central de notificações (v1.110.0): arrastar o aviso para a esquerda mostra Lida, '
      'Silenciar e Arquivar, e a linha fica aberta. Par web: Ss::NotificationCenterComponent(swipe: true).',
  comportamentos: const [
    'Lida só no aviso não lido (com markRead); Silenciar só com o onMute do aviso; Arquivar sempre, na borda.',
    'A linha para aberta ao soltar da metade em diante; passar da largura aberta não dispara nada.',
    'O toque no botão roda a ação e fecha a linha; o Arquivar tem o desfazer do unarchive.',
    'Tocar fora, rolar ou arrastar outra linha fecha a aberta (uma por tela).',
    'O arrastar para a direita (marcar como lida) continua; os botões embaixo do aviso não mudam.',
    'Nas arquivadas, o gesto mostra Desarquivar.',
    'Leitor de tela: cada botão é ação personalizada; Reduzir movimento abre e fecha sem a mola.',
    'Desligado por padrão: sem swipeActions, a central é a de antes.',
  ],
  estados: [
    Estado('fechada', 'linha fechada', (ctx) => _demo(), tamanho: const Size(390, 300), aguarde: 900),
    Estado(
      'aberta',
      'aberta com Lida, Silenciar e Arquivar',
      (ctx) => _demo(abre: true),
      tamanho: const Size(390, 300),
      aguarde: 1500,
    ),
    Estado(
      'arquivadas-aberta',
      'arquivadas: aberta com Desarquivar',
      (ctx) => _demo(abre: true, arquivadas: true),
      tamanho: const Size(390, 360),
      aguarde: 1500,
    ),
  ],
);
