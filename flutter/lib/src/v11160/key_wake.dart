import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// v1.116.0: acordar pelo teclado e pelo controle remoto da TV (quiosque, protetor de tela, tela escurecida).
///
/// - [onKey]: toda tecla apertada, em qualquer lugar do app, conta como uso (o quiosque reinicia o tempo sem uso).
///   Só escuta: a tecla segue para o foco como sempre.
/// - [asleep] verdadeiro: o [SsKeyWake] guarda o foco de quem tinha e segura as teclas. A primeira só chama o
///   [onWake]: não move o foco, não aciona a peça e não chega ao Voltar ([SsBackKey], que fica por fora). Ao soltar
///   a tecla (e com [asleep] falso de novo), o foco volta a quem tinha, com o anel.
/// - Acordou por outro caminho (toque, câmera, movimento): o foco volta na hora.
///
/// Ponha em volta do conteúdo da tela, abaixo do `MaterialApp(builder:)` com o [SsBackKey].
class SsKeyWake extends StatefulWidget {
  const SsKeyWake({super.key, required this.asleep, required this.onWake, this.onKey, required this.child});

  final bool asleep;
  final VoidCallback onWake;
  final VoidCallback? onKey;
  final Widget child;

  @override
  State<SsKeyWake> createState() => _SsKeyWakeState();
}

class _SsKeyWakeState extends State<SsKeyWake> {
  final _node = FocusNode(debugLabel: 'SsKeyWake', skipTraversal: true);
  final _held = <PhysicalKeyboardKey>{};
  FocusNode? _restore;

  /// Pegou o foco para dormir e ainda não devolveu (o devolver pode ser pedido duas vezes no mesmo quadro).
  var _holding = false;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onAnyKey);
    if (widget.asleep) WidgetsBinding.instance.addPostFrameCallback((_) => _sleep());
  }

  @override
  void didUpdateWidget(SsKeyWake old) {
    super.didUpdateWidget(old);
    if (widget.asleep && !old.asleep) {
      _sleep();
    } else if (!widget.asleep && old.asleep && _held.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _giveBack());
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onAnyKey);
    _node.dispose();
    super.dispose();
  }

  bool _onAnyKey(KeyEvent e) {
    if (e is KeyDownEvent) widget.onKey?.call();
    return false; // só escuta: quem decide é o foco
  }

  void _sleep() {
    if (!mounted || !widget.asleep || _node.hasPrimaryFocus) return;
    final now = FocusManager.instance.primaryFocus;
    _restore = now == _node ? _restore : now;
    _holding = true;
    _node.requestFocus();
  }

  void _giveBack() {
    if (!mounted || widget.asleep || _held.isNotEmpty) return;
    if (!_holding) return;
    _holding = false;
    final r = _restore;
    _restore = null;
    if (r != null && r.context != null && r.canRequestFocus) {
      r.requestFocus();
    } else {
      _node.unfocus();
    }
  }

  KeyEventResult _onKeyEvent(FocusNode _, KeyEvent e) {
    if (!_node.hasPrimaryFocus) return KeyEventResult.ignored; // acordado: a tecla é do foco de dentro
    switch (e) {
      case KeyDownEvent():
        _held.add(e.physicalKey);
        if (widget.asleep) widget.onWake();
        return KeyEventResult.handled;
      case KeyRepeatEvent():
        return KeyEventResult.handled;
      case KeyUpEvent():
        if (!_held.remove(e.physicalKey)) return KeyEventResult.ignored;
        if (_held.isEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _giveBack());
        return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) =>
      Focus(focusNode: _node, includeSemantics: false, onKeyEvent: _onKeyEvent, child: widget.child);
}
