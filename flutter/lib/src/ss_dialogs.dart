import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'density.dart';
import 'motion.dart' show SsHaptics;
import 'motion_view.dart';
import 'space.dart';
import 'ss_button.dart';
import 'ss_list.dart';
import 'ss_sheet.dart';
import 'ss_strings.dart';
import 'v1110/cupertino.dart';
import 'v09/b_inputs.dart' show SsHoldToConfirm;
import 'v1110/platform.dart';

/// Pergunta sim/não e devolve `true` só se confirmou. Botões empilhados na
/// largura toda; [danger] pinta a confirmação de vermelho.
///
/// v1.11.0: no iOS (com [adaptive]), o alerta do iOS (`CupertinoAlertDialog`): Cancelar à esquerda e a
/// confirmação à direita; com [danger], a confirmação é a destrutiva (vermelha) e o Cancelar fica em
/// negrito. Mesma volta (`true` só se confirmou). `adaptive: false` fica com o diálogo da suíte.
///
/// v1.88.0: [hold] troca o botão de confirmar pelo [SsHoldToConfirm] (segurar até encher; um toque não
/// confirma). [confirmLabel] vira o rótulo do segurar (padrão [SsStrings.holdConfirmLabel]). Cancelar, voltar
/// e tocar fora devolvem `false`; o leitor de tela confirma com um toque, como no [SsHoldToConfirm]. Com
/// [hold] o diálogo é sempre o da suíte (o alerta do iOS não tem o gesto). Par do `data-turbo-confirm-hold`.
Future<bool> showSsConfirm(
  BuildContext context, {
  required String title,
  String? message,
  String? confirmLabel,
  String? cancelLabel,
  bool danger = false,
  IconData? icon,
  bool adaptive = true,
  bool hold = false,
}) async => !hold && SsPlatform.cupertino(context, adaptive: adaptive)
    ? ssCupertinoConfirm(
        context,
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        danger: danger,
        icon: icon,
      )
    : await showDialog<bool>(
            context: context,
            animationStyle: SsOverlayMotion.dialog(context),
            builder: (_) => SsConfirmDialog(
              title: title,
              message: message,
              confirmLabel: confirmLabel,
              cancelLabel: cancelLabel,
              danger: danger,
              icon: icon,
              hold: hold,
            ),
          ) ??
          false;

/// Ação irreversível (zerar dados, excluir conta): só libera a confirmação
/// depois de digitar [word] (sem diferenciar maiúscula).
Future<bool> showSsConfirmIrreversible(
  BuildContext context, {
  required String title,
  String? message,
  String? word,
  String? confirmLabel,
  String? cancelLabel,
}) async =>
    await showDialog<bool>(
      context: context,
      animationStyle: SsOverlayMotion.dialog(context),
      builder: (_) => SsConfirmDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        danger: true,
        icon: Icons.warning_amber_rounded,
        word: word ?? SsStrings.of(context).irreversibleWord,
      ),
    ) ??
    false;

/// Conteúdo de [showSsConfirm] / [showSsConfirmIrreversible] (público para o
/// catálogo). Fecha devolvendo `true`/`false`.
class SsConfirmDialog extends StatefulWidget {
  const SsConfirmDialog({
    super.key,
    required this.title,
    this.message,
    this.confirmLabel,
    this.cancelLabel,
    this.danger = false,
    this.icon,
    this.word,
    this.hold = false,
  });

  final String title;
  final String? message;

  /// Padrão: [SsStrings.confirm].
  final String? confirmLabel;

  /// Padrão: [SsStrings.cancel].
  final String? cancelLabel;
  final bool danger;
  final IconData? icon;

  /// Com ela, a confirmação só libera depois de digitar a palavra.
  final String? word;

  /// v1.88.0: confirmar pelo [SsHoldToConfirm] (segurar até encher) no lugar do botão.
  final bool hold;

  @override
  State<SsConfirmDialog> createState() => _SsConfirmDialogState();
}

class _SsConfirmDialogState extends State<SsConfirmDialog> {
  final _texto = TextEditingController();

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  // O cartão abre de 0,9 com mola (o fundo só esmaece).
  @override
  Widget build(BuildContext context) => SsRouteScale(child: _dialogo(context));

  Widget _dialogo(BuildContext context) {
    final c = SsColors.of(context);
    final word = widget.word;
    final liberado = word == null || _texto.text.trim().toUpperCase() == word.toUpperCase();
    return AlertDialog(
      icon: widget.icon == null ? null : _Bolha(widget.icon!, danger: widget.danger),
      title: Text(widget.title, textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.message != null)
            Text(
              widget.message!,
              textAlign: TextAlign.center,
              style: TextStyle(color: c.ink2, height: 1.4),
            ),
          if (word != null) ...[
            const SizedBox(height: SsSpace.standard),
            TextField(
              controller: _texto,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(labelText: SsStrings.of(context).typeToConfirm(word)),
              onChanged: (_) => setState(() {}),
            ),
          ],
        ],
      ),
      actions: [
        _Empilhados(
          hold: widget.hold,
          confirmLabel:
              widget.confirmLabel ??
              (widget.hold ? SsStrings.of(context).holdConfirmLabel : SsStrings.of(context).confirm),
          cancelLabel: widget.cancelLabel ?? SsStrings.of(context).cancel,
          danger: widget.danger,
          onConfirm: liberado
              ? () {
                  // v1.9: o mapa de vibração (perigosa = atenção; o resto = deu certo).
                  widget.danger ? SsHaptics.warning() : SsHaptics.success();
                  Navigator.pop(context, true);
                }
              : null,
          onCancel: () => Navigator.pop(context, false),
        ),
      ],
    );
  }
}

/// Pede um texto curto. Devolve o texto aparado, ou `null` se cancelou ou
/// deixou vazio (com [allowEmpty], vazio volta `''`: apagar a observação).
/// [validator] devolve a mensagem de erro (ou `null` se ok). [message] é um
/// texto acima do campo; [maxLines] > 1 vira campo de várias linhas.
/// [autofillHints] liga o autopreenchimento (ex.: `[AutofillHints.email]`),
/// [icon] vai no começo do campo e [textCapitalization] troca o padrão
/// (`sentences`; use `none` para e-mail, código e endereço).
Future<String?> showSsPrompt(
  BuildContext context, {
  required String title,
  String? label,
  String initial = '',
  String? hint,
  String? Function(String value)? validator,
  TextInputType keyboardType = TextInputType.text,
  String? confirmLabel,
  bool allowEmpty = false,
  int maxLines = 1,
  int? maxLength,
  String? message,
  Iterable<String>? autofillHints,
  IconData? icon,
  TextCapitalization textCapitalization = TextCapitalization.sentences,
}) async {
  final r = await showDialog<String>(
    context: context,
    animationStyle: SsOverlayMotion.dialog(context),
    builder: (_) => SsPromptDialog(
      title: title,
      label: label,
      initial: initial,
      hint: hint,
      validator: validator,
      keyboardType: keyboardType,
      confirmLabel: confirmLabel,
      maxLines: maxLines,
      maxLength: maxLength,
      message: message,
      autofillHints: autofillHints,
      icon: icon,
      textCapitalization: textCapitalization,
    ),
  );
  return (r == null || (r.isEmpty && !allowEmpty)) ? null : r;
}

/// Conteúdo de [showSsPrompt] (público para o catálogo).
class SsPromptDialog extends StatefulWidget {
  const SsPromptDialog({
    super.key,
    required this.title,
    this.label,
    this.initial = '',
    this.hint,
    this.validator,
    this.keyboardType = TextInputType.text,
    this.confirmLabel,
    this.maxLines = 1,
    this.maxLength,
    this.message,
    this.autofillHints,
    this.icon,
    this.textCapitalization = TextCapitalization.sentences,
  });

  final String title;

  /// Padrão: [SsStrings.name].
  final String? label;
  final String initial;
  final String? hint;
  final String? Function(String value)? validator;
  final TextInputType keyboardType;

  /// Padrão: [SsStrings.save].
  final String? confirmLabel;
  final int maxLines;
  final int? maxLength;
  final String? message;
  final Iterable<String>? autofillHints;

  /// Ícone no começo do campo.
  final IconData? icon;
  final TextCapitalization textCapitalization;

  @override
  State<SsPromptDialog> createState() => _SsPromptDialogState();
}

class _SsPromptDialogState extends State<SsPromptDialog> {
  late final _texto = TextEditingController(text: widget.initial);
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _salvar() {
    if (_form.currentState!.validate()) Navigator.pop(context, _texto.text.trim());
  }

  @override
  Widget build(BuildContext context) => SsRouteScale(child: _dialogo(context));

  Widget _dialogo(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.message != null) ...[
            Text(
              widget.message!,
              style: TextStyle(color: SsColors.of(context).ink2, fontSize: AppType.detail),
            ),
            const SizedBox(height: SsSpace.betweenItems),
          ],
          TextFormField(
            controller: _texto,
            autofocus: true,
            keyboardType: widget.maxLines > 1 ? TextInputType.multiline : widget.keyboardType,
            textCapitalization: widget.textCapitalization,
            autofillHints: widget.autofillHints,
            maxLines: widget.maxLines,
            minLines: 1,
            maxLength: widget.maxLength,
            decoration: InputDecoration(
              labelText: widget.label ?? SsStrings.of(context).name,
              hintText: widget.hint,
              prefixIcon: widget.icon == null ? null : Icon(widget.icon, size: SsDensity.of(context).iconSize + 1),
            ),
            validator: widget.validator == null ? null : (v) => widget.validator!((v ?? '').trim()),
            onFieldSubmitted: widget.maxLines > 1 ? null : (_) => _salvar(),
          ),
        ],
      ),
    ),
    actions: [
      _Empilhados(
        confirmLabel: widget.confirmLabel ?? SsStrings.of(context).save,
        cancelLabel: SsStrings.of(context).cancel,
        onConfirm: _salvar,
        onCancel: () => Navigator.pop(context),
      ),
    ],
  );
}

/// Bloqueia a tela (fundo escurecido, spinner e [label]) enquanto [task]
/// roda, e sempre fecha no fim. Devolve o resultado ou repassa o erro:
/// `final r = await ssRunBlocking(context, () => api.salvar(p));`
/// Com [onCancel], o cartão ganha "Cancelar": chama [onCancel] (o app cancela
/// o `CancelToken`, e a [task] termina com erro) e a tela fecha quando ela acabar.
///
/// v0.15.2, para espera longa (leitura por IA):
/// - [art] no lugar do spinner (ilustração do produto, ícone);
/// - [showElapsedAfter]: passado esse tempo, aparece "12 s · ainda trabalhando,
///   não feche o app" ([SsStrings.waitingElapsed]; [elapsedLabel] troca o texto),
///   que separa "demorando" de "travado";
/// - [cancelAfter]: o "Cancelar" só aparece depois desse tempo. Com [onCancel],
///   segue o caminho acima. Sem [onCancel], o toque fecha a tela na hora e o
///   `Future` termina com [SsBlockingCancelled] (a [task] segue rodando e o
///   resultado dela é descartado):
///
/// ```dart
/// final r = await ssRunBlocking(context, () => api.ler(foto),
///     label: 'Lendo o cupom…', art: const Icon(Icons.receipt_long),
///     showElapsedAfter: const Duration(seconds: 8),
///     cancelAfter: const Duration(seconds: 15), onCancel: token.cancel);
/// ```
Future<T> ssRunBlocking<T>(
  BuildContext context,
  Future<T> Function() task, {
  String? label,
  VoidCallback? onCancel,
  Widget? art,
  Duration? showElapsedAfter,
  Duration? cancelAfter,
  String Function(int seconds)? elapsedLabel,
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final cancelado = Completer<void>();
  final soFecha = onCancel == null && cancelAfter != null;
  final rota = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: SsBlockingIndicator(
        label: label,
        art: art,
        showElapsedAfter: showElapsedAfter,
        cancelAfter: cancelAfter,
        elapsedLabel: elapsedLabel,
        onCancel: soFecha
            ? () {
                if (!cancelado.isCompleted) cancelado.complete();
              }
            : onCancel,
      ),
    ),
  );
  navigator.push(rota);
  try {
    if (!soFecha) return await task();
    return await Future.any<T>([task(), cancelado.future.then<T>((_) => throw const SsBlockingCancelled())]);
  } finally {
    if (rota.isCurrent) {
      navigator.pop();
    } else if (rota.isActive) {
      navigator.removeRoute(rota);
    }
  }
}

/// Erro do [ssRunBlocking] quando a pessoa tocou "Cancelar" (com `cancelAfter:`
/// e sem `onCancel:`).
class SsBlockingCancelled implements Exception {
  const SsBlockingCancelled();

  @override
  String toString() => 'SsBlockingCancelled';
}

/// O cartão de espera do [ssRunBlocking] (público para o catálogo).
class SsBlockingIndicator extends StatefulWidget {
  const SsBlockingIndicator({
    super.key,
    this.label,
    this.onCancel,
    this.art,
    this.showElapsedAfter,
    this.cancelAfter,
    this.elapsedLabel,
    this.elapsed = Duration.zero,
  });

  /// Padrão: [SsStrings.pleaseWait].
  final String? label;
  final VoidCallback? onCancel;

  /// No lugar do spinner (v0.15.2).
  final Widget? art;

  /// Tempo decorrido embaixo do texto depois disso (v0.15.2).
  final Duration? showElapsedAfter;

  /// "Cancelar" só depois disso; nulo = desde o começo (v0.15.2).
  final Duration? cancelAfter;

  /// Texto do tempo decorrido; padrão [SsStrings.waitingElapsed].
  final String Function(int seconds)? elapsedLabel;

  /// De onde a contagem começa (catálogo e teste); padrão zero.
  final Duration elapsed;

  @override
  State<SsBlockingIndicator> createState() => _SsBlockingIndicatorState();
}

class _SsBlockingIndicatorState extends State<SsBlockingIndicator> {
  var _cancelado = false;
  late int _segundos = widget.elapsed.inSeconds;
  Timer? _relogio;

  @override
  void initState() {
    super.initState();
    if (widget.showElapsedAfter != null || widget.cancelAfter != null) {
      _relogio = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _segundos++));
    }
  }

  @override
  void dispose() {
    _relogio?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final s = SsStrings.of(context);
    final texto = _cancelado ? s.cancelling : widget.label ?? s.pleaseWait;
    final mostraTempo = widget.showElapsedAfter != null && _segundos >= widget.showElapsedAfter!.inSeconds;
    final tempo = mostraTempo ? (widget.elapsedLabel ?? s.waitingElapsed)(_segundos) : null;
    final mostraCancelar =
        widget.onCancel != null && (widget.cancelAfter == null || _segundos >= widget.cancelAfter!.inSeconds);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: SsSpace.betweenGroups),
        child: Semantics(
          liveRegion: true,
          label: tempo == null ? texto : '$texto. $tempo',
          child: Material(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: SsSpace.betweenGroups, vertical: SsSpace.standard),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      widget.art ??
                          SizedBox.square(
                            dimension: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.6, color: c.accent),
                          ),
                      SizedBox(width: SsSpace.standard),
                      Flexible(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              texto,
                              style: TextStyle(color: c.ink, fontWeight: FontWeight.w700, fontSize: AppType.body),
                            ),
                            if (tempo != null) ...[
                              const SizedBox(height: SsSpace.fine),
                              Text(
                                tempo,
                                style: TextStyle(
                                  color: c.muted,
                                  fontSize: AppType.caption,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (mostraCancelar) ...[
                    const SizedBox(height: SsSpace.betweenItems),
                    TextButton(
                      onPressed: _cancelado
                          ? null
                          : () {
                              setState(() => _cancelado = true);
                              widget.onCancel!();
                            },
                      child: Text(s.cancel),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Em volta de um formulário: com [dirty], voltar pergunta "Descartar as
/// alterações?" antes de sair. [isDirty] é a alternativa sem rebuild: é
/// chamada na hora de voltar (ex.: `() => _form.mudou`).
class SsUnsavedGuard extends StatelessWidget {
  const SsUnsavedGuard({super.key, this.dirty = false, this.isDirty, required this.child});

  final bool dirty;
  final bool Function()? isDirty;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !dirty && isDirty == null,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop) return;
      final navigator = Navigator.of(context);
      if (!dirty && !(isDirty?.call() ?? false)) return navigator.pop();
      final s = SsStrings.of(context);
      final ok = await showSsConfirm(
        context,
        title: s.discardTitle,
        message: s.discardMessage,
        confirmLabel: s.discard,
        cancelLabel: s.keepEditing,
        danger: true,
      );
      if (ok) navigator.pop();
    },
    child: child,
  );
}

/// De onde vem a foto. O app chama o `image_picker` (ou apaga, em [remove]).
enum SsImageSource { camera, gallery, remove }

/// Folha "Câmera / Galeria (/ Remover)". Devolve `null` se fechou sem
/// escolher.
Future<SsImageSource?> showSsImageSource(BuildContext context, {bool allowRemove = false, String? title}) =>
    showSsSheet<SsImageSource>(
      context,
      title: title ?? SsStrings.of(context).photo,
      child: SsImageSourcePicker(allowRemove: allowRemove),
    );

/// Opções de [showSsImageSource] (público para o catálogo). Tocar fecha a
/// folha devolvendo a escolha.
class SsImageSourcePicker extends StatelessWidget {
  const SsImageSourcePicker({super.key, this.allowRemove = false});

  final bool allowRemove;

  @override
  Widget build(BuildContext context) {
    void escolher(SsImageSource s) => Navigator.pop(context, s);
    final t = SsStrings.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SsListItem(
          icon: Icons.photo_camera_outlined,
          title: t.takePhoto,
          subtitle: t.opensCamera,
          onTap: () => escolher(SsImageSource.camera),
        ),
        SsListItem(
          icon: Icons.photo_library_outlined,
          title: t.chooseFromGallery,
          onTap: () => escolher(SsImageSource.gallery),
        ),
        if (allowRemove)
          SsListItem(
            icon: Icons.delete_outline,
            title: t.removePhoto,
            tone: AppColors.danger,
            onTap: () => escolher(SsImageSource.remove),
          ),
      ],
    );
  }
}

class _Empilhados extends StatelessWidget {
  const _Empilhados({
    required this.confirmLabel,
    required this.cancelLabel,
    required this.onConfirm,
    required this.onCancel,
    this.danger = false,
    this.hold = false,
  });

  final bool hold;
  final String confirmLabel;
  final String cancelLabel;
  final VoidCallback? onConfirm;
  final VoidCallback onCancel;
  final bool danger;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (hold)
        SsHoldToConfirm(label: confirmLabel, danger: danger, onConfirmed: onConfirm)
      else
        SsButton(
          label: confirmLabel,
          variant: danger ? SsButtonVariant.danger : SsButtonVariant.primary,
          onPressed: onConfirm,
        ),
      SizedBox(height: SsDensity.of(context).gap - SsSpace.fine),
      // v1.114.0: abre com o foco no Cancelar (o D-pad da TV e o teclado não confirmam sem querer).
      SsButton(label: cancelLabel, variant: SsButtonVariant.ghost, onPressed: onCancel, autofocus: true),
    ],
  );
}

/// Ícone no topo do diálogo, numa bolha da cor do assunto.
class _Bolha extends StatelessWidget {
  const _Bolha(this.icon, {this.danger = false});
  final IconData icon;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: danger ? AppColors.danger.withValues(alpha: c.isDark ? .2 : .12) : c.accentSoft,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: danger ? c.dangerText : c.accentText, size: 26),
    );
  }
}
