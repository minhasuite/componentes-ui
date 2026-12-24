// v1.118.0: a confirmação na tela da TV (minha-automacao-app#40): o portão não abre com um OK sem querer.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../density.dart';
import '../ss_badge.dart';
import '../ss_button.dart';
import '../ss_strings.dart';

/// Confirmação na TV (10 pés), no lugar do [SsTvNotice] do botão de risco: [title] e [message] de quem chama (o
/// servidor diz o texto), **Cancelar** e **Confirmar**.
///
/// - O foco começa em **Cancelar** (pedido à mão ao abrir, mesmo com outra peça focada): dois OK seguidos não
///   confirmam. As setas andam entre os dois e ficam dentro da caixa.
/// - **Voltar** (ou Esc) cancela; [timeout] sem tecla (padrão 10 s) também, com a barra que esvazia embaixo. Cada
///   tecla recomeça a contagem.
/// - Só o OK em **Confirmar** chama [onConfirm].
///
/// `SsTvConfirm(title: 'Crítico', message: 'Acionar Portão?', onConfirm: enviar, onCancel: voltar)`
class SsTvConfirm extends StatefulWidget {
  const SsTvConfirm({
    super.key,
    this.title,
    this.message,
    required this.onConfirm,
    required this.onCancel,
    this.confirmLabel,
    this.cancelLabel,
    this.timeout = const Duration(seconds: 10),
    this.danger = true,
    this.width = 560,
  });

  /// Padrão: [SsStrings.tvConfirmTitle] ("Confirmar?").
  final String? title;
  final String? message;
  final VoidCallback onConfirm;

  /// Cancelar, Voltar ou o tempo sem tecla.
  final VoidCallback onCancel;

  /// Padrão: [SsStrings.confirm] e [SsStrings.cancel].
  final String? confirmLabel;
  final String? cancelLabel;
  final Duration timeout;

  /// Confirmar em vermelho e o tom de alerta no cartão (o comando de risco). Falso: o tom da marca.
  final bool danger;
  final double width;

  @override
  State<SsTvConfirm> createState() => _SsTvConfirmState();
}

class _SsTvConfirmState extends State<SsTvConfirm> with SingleTickerProviderStateMixin {
  final _cancel = FocusNode(debugLabel: 'ss-tv-confirm-cancelar');
  final _confirm = FocusNode(debugLabel: 'ss-tv-confirm-confirmar');
  late final AnimationController _clock;
  var _done = false;

  @override
  void initState() {
    super.initState();
    _clock = AnimationController(vsync: this, duration: widget.timeout)
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _finish(widget.onCancel);
      })
      ..forward();
    // O autofocus só vale com nada focado; a caixa abre a partir de um botão focado do aviso.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _cancel.requestFocus();
    });
  }

  @override
  void dispose() {
    _clock.dispose();
    _cancel.dispose();
    _confirm.dispose();
    super.dispose();
  }

  /// Uma resposta só: Confirmar, Cancelar, Voltar e o tempo não somam.
  void _finish(VoidCallback f) {
    if (_done) return;
    _done = true;
    _clock.stop();
    f();
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    if (e is KeyDownEvent || e is KeyRepeatEvent) {
      if (!_done) _clock.forward(from: 0); // tecla = ainda tem gente olhando
    }
    if (e is KeyDownEvent && (e.logicalKey == LogicalKeyboardKey.goBack || e.logicalKey == LogicalKeyboardKey.escape)) {
      _finish(widget.onCancel);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final s = SsStrings.of(context);
    final t = (widget.danger ? SsTone.danger : SsTone.accent).colors(context);
    final message = widget.message;
    final seconds = widget.timeout.inSeconds;

    final content = Padding(
      padding: EdgeInsets.all(d.space(24)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(d.radiusField)),
            child: Icon(
              widget.danger ? Icons.warning_amber_rounded : Icons.help_outline_rounded,
              color: t.text,
              size: 32,
            ),
          ),
          SizedBox(width: d.space(16)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.title ?? s.tvConfirmTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: c.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: d.font(AppType.screenTitle),
                    height: AppType.tight,
                  ),
                ),
                if ((message ?? '').isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: d.space(8)),
                    child: Text(
                      message!,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: c.ink2, fontSize: d.font(AppType.headerTitle), height: AppType.snug),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.only(top: d.space(16)),
                  child: Wrap(
                    spacing: d.space(12),
                    runSpacing: d.space(12),
                    children: [
                      SsButton.ghost(
                        label: widget.cancelLabel ?? s.cancel,
                        icon: Icons.close_rounded,
                        onPressed: () => _finish(widget.onCancel),
                        expand: false,
                        focusNode: _cancel,
                      ),
                      SsButton(
                        label: widget.confirmLabel ?? s.confirm,
                        icon: Icons.check_rounded,
                        variant: widget.danger ? SsButtonVariant.danger : SsButtonVariant.primary,
                        onPressed: () => _finish(widget.onConfirm),
                        expand: false,
                        focusNode: _confirm,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: d.space(8)),
                Text(
                  s.tvConfirmHint(seconds),
                  style: TextStyle(color: c.muted, fontSize: d.font(AppType.md)),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    // O escopo prende as setas na caixa; o Focus de fora lê toda tecla (recomeça a contagem) e o Voltar.
    return FocusScope(
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: Semantics(
        container: true,
        liveRegion: true,
        scopesRoute: true,
        explicitChildNodes: true,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: widget.width),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(d.radiusCard + 4),
              border: Border.all(color: t.solid, width: 3),
              boxShadow: c.tintedShadow(t.solid, strength: 1.5),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(d.radiusCard + 3),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  content,
                  AnimatedBuilder(
                    animation: _clock,
                    builder: (_, _) => Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: 1 - _clock.value,
                        child: Container(height: 6, color: t.solid),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
