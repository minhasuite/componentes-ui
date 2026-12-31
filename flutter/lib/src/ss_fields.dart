import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoDatePickerMode, CupertinoSwitch;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'app_theme.dart';
import 'density.dart';
import 'format.dart';
import 'motion.dart';
import 'space.dart';
import 'ss_button.dart';
import 'ss_controls.dart';
import 'ss_list.dart';
import 'ss_picker.dart';
import 'ss_sheet.dart';
import 'ss_stat.dart';
import 'ss_strings.dart';
import 'v15/amount.dart';
import 'v20/pecas.dart';
import 'v1110/cupertino.dart';
import 'v1130/speech.dart';
import 'v1130/spoken_amount.dart';
import 'v1130/strings.dart';
import 'v1110/platform.dart';
import 'v11140/focus.dart';

/// Validadores prontos para os campos `Ss*`. As mensagens saem em português;
/// para outro idioma, passe [SsStrings] (ex.:
/// `validator: (v) => SsValidators.required(v, SsStrings.of(context))`).
abstract final class SsValidators {
  /// Vazio (nulo ou texto em branco) → "Campo obrigatório". Serve para texto e escolha.
  static String? required(Object? v, [SsStrings? strings]) =>
      v == null || (v is String && v.trim().isEmpty) ? (strings ?? SsStrings.pt).requiredField : null;

  /// Para o [SsMoneyField]: precisa de valor maior que zero.
  static String? money(int? cents, [SsStrings? strings]) =>
      cents == null || cents <= 0 ? (strings ?? SsStrings.pt).enterAmount : null;

  /// Número inteiro entre [min] e [max] (inclusive).
  static FormFieldValidator<String> intRange(int min, int max, [SsStrings? strings]) => (v) {
    final s = strings ?? SsStrings.pt;
    final n = int.tryParse(v?.trim() ?? '');
    if (n == null) return s.enterNumber;
    return n < min || n > max ? s.numberRange(min, max) : null;
  };

  /// v0.16: quantidade em texto ("1,5", "2.25"; vírgula ou ponto, o [parseQty]).
  /// Vazio só passa sem [required]; negativo nunca; zero só com [allowZero].
  /// `validator: (v) => SsValidators.qty(v, allowZero: false)`.
  static String? qty(String? text, {bool required = true, bool allowZero = true, SsStrings? strings}) {
    final s = strings ?? SsStrings.pt;
    final t = (text ?? '').trim();
    if (t.isEmpty) return required ? s.enterQuantity : null;
    final v = parseQty(t);
    if (v == null) return s.invalidNumber;
    if (v < 0) return s.notNegative;
    if (!allowZero && v == 0) return s.mustBePositive;
    return null;
  }

  /// v0.16: dinheiro digitado num campo de texto comum ("12,50", "R\$ 1.234,56",
  /// pelo [parseMoney]). Vazio passa, a menos que [required]. `validator: SsValidators.moneyText`.
  static String? moneyText(String? text, {bool required = false, SsStrings? strings, SsFormats? formats}) {
    final s = strings ?? SsStrings.pt;
    final t = (text ?? '').trim();
    if (t.isEmpty) return required ? s.enterAmount : null;
    return parseMoney(t, formats) == null ? s.invalidValue : null;
  }
}

/// v0.16: o calendário do pacote fora do [SsDateField] (chip, linha, botão):
/// textos do [SsStrings] (título, Cancelar, Confirmar, idioma do calendário),
/// a data inicial presa entre [firstDate] e [lastDate] (padrão 2000–2100) e o
/// tema do app. Devolve o dia (sem hora) ou nulo se cancelar. No lugar do
/// `showDatePicker` cru.
///
/// `final d = await showSsDatePicker(context, initialDate: item.expiresOn, firstDate: hoje)`
///
/// v1.11.0: no iOS (com [adaptive]), a roda do `CupertinoDatePicker` numa folha (Cancelar, o título e
/// Confirmar em cima), com os mesmos limites, o mesmo [selectableDayPredicate] e a mesma volta (o dia, ou
/// nulo). [initialEntryMode] não vale lá. `adaptive: false` fica no calendário da suíte.
Future<DateTime?> showSsDatePicker(
  BuildContext context, {
  DateTime? initialDate,
  DateTime? firstDate,
  DateTime? lastDate,
  String? helpText,
  String? confirmText,
  String? cancelText,
  DatePickerEntryMode initialEntryMode = DatePickerEntryMode.calendar,
  bool Function(DateTime day)? selectableDayPredicate,
  bool adaptive = true,
}) {
  final s = SsStrings.of(context);
  final first = DateUtils.dateOnly(firstDate ?? DateTime(2000));
  final last = DateUtils.dateOnly(lastDate ?? DateTime(2100));
  var inicial = DateUtils.dateOnly(initialDate ?? DateTime.now());
  if (inicial.isBefore(first)) inicial = first;
  if (inicial.isAfter(last)) inicial = last;
  if (SsPlatform.cupertino(context, adaptive: adaptive)) {
    return ssWheelSheet(
      context,
      mode: CupertinoDatePickerMode.date,
      initial: inicial,
      minimum: first,
      maximum: last,
      title: helpText,
      confirmText: confirmText,
      cancelText: cancelText,
      selectableDayPredicate: selectableDayPredicate,
    ).then((d) => d == null ? null : DateUtils.dateOnly(d));
  }
  return showDatePicker(
    context: context,
    initialDate: inicial,
    firstDate: first,
    lastDate: last,
    locale: s.locale,
    helpText: helpText ?? s.pickDate,
    confirmText: confirmText ?? s.confirm,
    cancelText: cancelText ?? s.cancel,
    initialEntryMode: initialEntryMode,
    selectableDayPredicate: selectableDayPredicate,
  );
}

/// v0.23: o relógio do pacote fora do [SsTimeField] (chip, linha, botão), par
/// do [showSsDatePicker]: textos do [SsStrings] (título, Cancelar, Confirmar),
/// 24 horas por padrão e o tema do app. Devolve a hora ou nulo se cancelar. No
/// lugar do `showTimePicker` cru.
///
/// `final t = await showSsTimePicker(context, initialTime: TimeOfDay.now())`
///
/// v1.11.0: no iOS (com [adaptive]), a roda de hora do `CupertinoDatePicker` numa folha, como a do
/// [showSsDatePicker]; [use24h] vale lá também.
Future<TimeOfDay?> showSsTimePicker(
  BuildContext context, {
  TimeOfDay? initialTime,
  String? helpText,
  String? confirmText,
  String? cancelText,
  TimePickerEntryMode initialEntryMode = TimePickerEntryMode.dial,
  bool use24h = true,
  bool adaptive = true,
}) {
  final s = SsStrings.of(context);
  if (SsPlatform.cupertino(context, adaptive: adaptive)) {
    final t = initialTime ?? TimeOfDay.now();
    final hoje = DateTime.now();
    return ssWheelSheet(
      context,
      mode: CupertinoDatePickerMode.time,
      initial: DateTime(hoje.year, hoje.month, hoje.day, t.hour, t.minute),
      use24h: use24h,
      title: helpText,
      confirmText: confirmText,
      cancelText: cancelText,
    ).then((d) => d == null ? null : TimeOfDay.fromDateTime(d));
  }
  return showTimePicker(
    context: context,
    initialTime: initialTime ?? TimeOfDay.now(),
    helpText: helpText ?? s.pickTime,
    confirmText: confirmText ?? s.confirm,
    cancelText: cancelText ?? s.cancel,
    initialEntryMode: initialEntryMode,
    builder: use24h
        ? (context, child) =>
              MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!)
        : null,
  );
}

/// Rótulo acima dos campos `Ss*` (o mesmo de [SsTextField]). Público para o
/// campo próprio do produto ficar igual aos do pacote.
///
/// v0.14.1: [icon] opcional antes do texto, na cor apagada (o `<svg>` dentro
/// do `.ss-label` do web), para o rótulo de um recurso (brilho, modo, nível).
class SsFieldLabel extends StatelessWidget {
  const SsFieldLabel(this.text, {super.key, this.icon});
  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final label = Text(
      text,
      style: TextStyle(color: c.ink2, fontSize: d.font(AppType.detail), fontWeight: FontWeight.w700),
    );
    return Padding(
      // ss-space: ok deslocamento ótico de 2 px do rótulo sobre a borda arredondada do campo
      padding: EdgeInsets.only(left: 2, bottom: d.space(6)),
      child: icon == null
          ? label
          : Row(
              children: [
                Icon(icon, size: d.font(16), color: c.muted),
                SizedBox(width: d.space(6)),
                Flexible(child: label),
              ],
            ),
    );
  }
}

/// Dica fixa embaixo do campo (o `helperText` dos campos `Ss*`): texto
/// apagado, até 3 linhas. Os campos a escondem enquanto há erro.
class SsFieldHelper extends StatelessWidget {
  const SsFieldHelper(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    // ss-space: ok deslocamento ótico de 2 px da ajuda sobre a borda arredondada do campo
    padding: EdgeInsets.only(top: SsDensity.of(context).space(6), left: 2),
    child: Text(
      text,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: SsColors.of(context).muted, fontSize: AppType.caption),
    ),
  );
}

/// Mensagem de erro embaixo do campo: ícone + texto (a cor nunca vai sozinha).
class _ErrorLine extends StatelessWidget {
  const _ErrorLine(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final cor = SsColors.of(context).dangerText;
    return Semantics(
      liveRegion: true,
      child: Padding(
        // ss-space: ok deslocamento ótico de 2 px do ícone de erro sobre a borda arredondada do campo
        padding: const EdgeInsets.only(top: SsSpace.inGroup, left: 2),
        child: Row(
          children: [
            Icon(Icons.error_outline_rounded, size: 16, color: cor),
            const SizedBox(width: SsSpace.fine),
            Expanded(
              child: Text(
                text,
                style: TextStyle(color: cor, fontSize: AppType.caption, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Campo de texto do design system: rótulo acima, fundo de campo e, no foco,
/// anel e halo da marca (como o [SsSearchField]). Valida ao sair do campo e,
/// depois do 1º erro, a cada digitação; a mensagem vem embaixo com ícone e o
/// campo dá uma sacudida curta quando o `Form.validate()` acha erro nele.
/// É um [TextFormField] por dentro: funciona dentro de [Form].
class SsTextField extends StatefulWidget {
  const SsTextField({
    super.key,
    this.label,
    this.controller,
    this.initialValue,
    this.hint,
    this.icon,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.obscureText = false,
    this.maxLines = 1,
    this.minLines,
    this.helperText,
    this.enabled = true,
    this.autofocus = false,
    this.readOnly = false,
    this.onTap,
    this.style,
    this.prefixText,
    this.suffix,
    this.suffixText,
    this.textCapitalization = TextCapitalization.none,
    this.maxLength,
    this.autofillHints,
    this.focusNode,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.hideLabel = false,
    this.mask,
    this.textAlign = TextAlign.start,
  });

  final String? label;

  /// v1.14.1: alinhamento do texto digitado. [TextAlign.end] nos campos de
  /// número (quantidade, preço, %), como a coluna da tabela; a dica segue.
  /// Par do `f.ss_text_field(align: :end)`.
  final TextAlign textAlign;

  /// v0.20: o [label] não aparece em cima, só para o leitor de tela (campo de
  /// busca numa barra, célula de tabela editável). Par do `f.ss_*(hide_label: true)`.
  final bool hideLabel;

  /// v0.20: máscara brasileira enquanto digita ([SsMask.document] CPF/CNPJ,
  /// [SsMask.phone], [SsMask.cep]); põe o teclado numérico se [keyboardType]
  /// for nulo. Par do `f.ss_text_field(mask: :document)`.
  final SsMask? mask;
  final TextEditingController? controller;
  final String? initialValue;
  final String? hint;
  final IconData? icon;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final bool obscureText;
  final int? maxLines;

  /// Altura mínima em linhas (observação que já abre com 3 linhas).
  final int? minLines;

  /// Dica fixa embaixo do campo (some enquanto há erro).
  final String? helperText;
  final bool enabled;
  final bool autofocus;
  final bool readOnly;
  final VoidCallback? onTap;

  /// Estilo do texto digitado (ex.: DM Mono no dinheiro).
  final TextStyle? style;
  final String? prefixText;

  /// Fim do campo (ex.: botão de mostrar senha).
  final Widget? suffix;

  /// Unidade depois do valor ("kg", "cm").
  final String? suffixText;

  /// `sentences` em nome e título.
  final TextCapitalization textCapitalization;

  /// Limite de caracteres (sem contador embaixo).
  final int? maxLength;

  /// Autopreenchimento do sistema (`AutofillHints.email`, `.password`).
  final Iterable<String>? autofillHints;

  /// Foco de fora (pular para o próximo campo); sem ele, o campo cria o seu.
  final FocusNode? focusNode;

  /// Correção automática do teclado. Falso em código, usuário, endereço,
  /// nome de dispositivo (o teclado não "conserta" o que foi digitado).
  final bool autocorrect;

  /// Sugestões do teclado acima das teclas (falso junto com [autocorrect]).
  final bool enableSuggestions;

  @override
  State<SsTextField> createState() => _SsTextFieldState();
}

class _SsTextFieldState extends State<SsTextField> with SingleTickerProviderStateMixin {
  Widget _alvo48(Widget campo, SsDensity d) =>
      widget.suffix != null ? campo : SsTapTarget(minSize: Size(0, d.minTarget), semantics: true, child: campo);

  late final FocusNode _focus = widget.focusNode ?? FocusNode();
  final _field = GlobalKey<FormFieldState<String>>();
  late final _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  var _mode = AutovalidateMode.disabled;
  var _hasError = false;
  var _blur = false;

  // v1.114.0 (TV e teclado): no foco pelo D-pad ou pelo teclado ([ssFocusVisible]) o campo só para ali, sem abrir
  // o teclado da tela (somente leitura); o OK (ou um toque) entra na edição e abre o teclado. Sai do foco, volta.
  var _typing = false;
  var _okDown = false;
  bool get _dpadOnly => !_typing && !widget.readOnly && widget.enabled && ssFocusVisible();

  void _hlMode(FocusHighlightMode _) {
    if (mounted && !_focus.hasFocus) setState(() {});
  }

  void _startTyping() {
    if (widget.readOnly) {
      widget.onTap?.call();
      return;
    }
    if (!_typing) setState(() => _typing = true);
  }

  KeyEventResult _key(FocusNode _, KeyEvent e) {
    if (!_focus.hasFocus) return KeyEventResult.ignored;
    if (ssOkKeys.contains(e.logicalKey)) {
      if (e is KeyDownEvent && (_dpadOnly || (widget.readOnly && widget.onTap != null))) {
        _okDown = true;
        _startTyping();
        return KeyEventResult.handled;
      }
      if (_okDown) {
        if (e is KeyUpEvent) _okDown = false;
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    // Teclado de verdade: começar a digitar num campo parado pelo foco entra na edição.
    final ch = e.character;
    if (e is KeyDownEvent && _dpadOnly && ch != null && ch.trim().isNotEmpty && ch.codeUnitAt(0) >= 32) {
      _startTyping();
    }
    return KeyEventResult.ignored;
  }

  // Seta para cima/baixo sai do campo de uma linha (o padrão do Flutter deixa a seta no texto); parado pelo foco,
  // as laterais também.
  Map<ShortcutActivator, Intent> get _arrows {
    final oneLine = widget.obscureText || widget.maxLines == 1;
    return {
      if (oneLine) ...{
        const SingleActivator(LogicalKeyboardKey.arrowUp): const DirectionalFocusIntent(
          TraversalDirection.up,
          ignoreTextFields: false,
        ),
        const SingleActivator(LogicalKeyboardKey.arrowDown): const DirectionalFocusIntent(
          TraversalDirection.down,
          ignoreTextFields: false,
        ),
      },
      // v1.119.0: parado pelo foco, o campo de várias linhas também deixa a seta para cima e para baixo sair.
      if (_dpadOnly && !oneLine) ...{
        const SingleActivator(LogicalKeyboardKey.arrowUp): const DirectionalFocusIntent(
          TraversalDirection.up,
          ignoreTextFields: false,
        ),
        const SingleActivator(LogicalKeyboardKey.arrowDown): const DirectionalFocusIntent(
          TraversalDirection.down,
          ignoreTextFields: false,
        ),
      },
      if (_dpadOnly) ...{
        const SingleActivator(LogicalKeyboardKey.arrowLeft): const DirectionalFocusIntent(
          TraversalDirection.left,
          ignoreTextFields: false,
        ),
        const SingleActivator(LogicalKeyboardKey.arrowRight): const DirectionalFocusIntent(
          TraversalDirection.right,
          ignoreTextFields: false,
        ),
      },
    };
  }

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_hlMode);
    _focus.addListener(() {
      // Só passou pelo campo com o D-pad (sem entrar na edição): não valida ao sair, senão o formulário
      // inteiro acusaria erro enquanto a pessoa só anda até o botão.
      final passou = !_focus.hasFocus && _dpadOnly;
      if (!_focus.hasFocus) {
        _typing = false;
        _okDown = false;
      }
      setState(() {});
      if (!_focus.hasFocus && !passou && widget.validator != null) {
        _blur = true;
        _field.currentState?.validate();
        _blur = false;
      }
    });
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_hlMode);
    if (widget.focusNode == null) _focus.dispose();
    _shake.dispose();
    super.dispose();
  }

  String? _validate(String? v) {
    final r = widget.validator?.call(v);
    final had = _hasError;
    _hasError = r != null;
    if (had != _hasError || (_hasError && _mode != AutovalidateMode.always)) {
      // Pode vir de dentro do build do campo: muda o estado no quadro seguinte.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _hasError ? _mode = AutovalidateMode.always : null);
      });
    }
    // Sacode só no envio do Form (fora do build e fora da saída do campo).
    final noBuild = SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks;
    if (r != null && !_blur && !noBuild && !reduceMotion(context)) _shake.forward(from: 0);
    return r;
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    // v1.18: desabilitado (texto apagado) e somente leitura sem onTap (texto ink2, selecionável) usam o
    // fundo [SsColors.fieldOff], sem borda nem halo de foco. Com onTap (seletor, teclado de valor) o
    // readOnly é só o gatilho e o campo fica com o visual de editável.
    final off = !widget.enabled;
    final ro = !off && widget.readOnly && widget.onTap == null;
    final on = _focus.hasFocus && !off && !ro;
    final base = widget.style ?? TextStyle(color: c.ink, fontSize: d.font(AppType.body), fontWeight: FontWeight.w600);
    final estilo = off ? base.copyWith(color: c.muted) : (ro ? base.copyWith(color: c.ink2) : base);
    OutlineInputBorder borda(Color cor) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(d.radiusField),
      borderSide: BorderSide(color: cor, width: 2),
    );
    final campo = TextFormField(
      key: _field,
      controller: widget.controller,
      initialValue: widget.controller == null ? widget.initialValue : null,
      focusNode: _focus,
      autovalidateMode: _mode,
      validator: widget.validator == null ? null : _validate,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted,
      keyboardType: widget.keyboardType ?? widget.mask?.keyboardType,
      textInputAction: widget.textInputAction,
      inputFormatters: [
        ...?widget.inputFormatters,
        ?widget.mask,
        if (widget.maxLength != null) LengthLimitingTextInputFormatter(widget.maxLength),
      ],
      textCapitalization: widget.textCapitalization,
      autofillHints: widget.autofillHints,
      autocorrect: widget.autocorrect,
      enableSuggestions: widget.enableSuggestions,
      obscureText: widget.obscureText,
      maxLines: widget.obscureText ? 1 : widget.maxLines,
      minLines: widget.obscureText ? null : widget.minLines,
      enabled: widget.enabled,
      autofocus: widget.autofocus,
      readOnly: widget.readOnly || _dpadOnly,
      onTap: widget.onTap == null && !_dpadOnly
          ? null
          : () {
              if (_dpadOnly) _startTyping();
              widget.onTap?.call();
            },
      textAlign: widget.textAlign,
      style: estilo,
      errorBuilder: (_, msg) => _ErrorLine(msg),
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle: TextStyle(color: c.muted, fontSize: d.font(AppType.body), fontWeight: FontWeight.w500),
        helperText: widget.helperText,
        helperMaxLines: 3,
        helperStyle: TextStyle(color: c.muted, fontSize: AppType.caption),
        prefixIcon: widget.icon == null
            ? null
            : Icon(widget.icon, size: d.iconSize + 1, color: on ? c.accent : c.muted),
        prefixText: widget.prefixText,
        prefixStyle: (widget.style ?? TextStyle(fontSize: d.font(AppType.body), fontWeight: FontWeight.w600)).copyWith(
          color: off ? c.muted : (ro && widget.style != null ? c.ink2 : (widget.style?.color ?? c.muted)),
        ),
        suffixIcon: widget.suffix,
        suffixText: widget.suffixText,
        suffixStyle: TextStyle(color: c.muted, fontSize: d.font(AppType.detail), fontWeight: FontWeight.w600),
        filled: true,
        fillColor: off || ro ? c.fieldOff : (on ? c.surface : c.field),
        // Padrão 14/14 (52 de altura); a densidade muda a altura pela folga vertical.
        // ss-space: ok centraliza a linha de texto (24) na altura do campo: medida, não respiro
        contentPadding: EdgeInsets.symmetric(horizontal: d.padX, vertical: (d.fieldHeight - 24) / 2),
        isDense: d.isCompact,
        enabledBorder: borda(Colors.transparent),
        disabledBorder: borda(Colors.transparent),
        focusedBorder: borda(ro ? Colors.transparent : c.accent.withValues(alpha: .45)),
        errorBorder: borda(c.danger.withValues(alpha: .55)),
        focusedErrorBorder: borda(c.danger),
      ),
    );
    final dur = reduceMotion(context) ? Duration.zero : SsMotion.short;
    // Compacto: a caixa desenha 44 e o toque continua com 48 (por fora de tudo).
    return SsTapTarget(
      minSize: Size(0, d.minTarget),
      child: AnimatedBuilder(
        animation: _shake,
        builder: (_, child) {
          final t = _shake.value;
          return Transform.translate(offset: Offset(math.sin(t * math.pi * 6) * 8 * (1 - t), 0), child: child);
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // v1.2.2 (achado 17): o rótulo visível não é lido à parte; o nome do campo vai no próprio
            // campo (abaixo), dentro e fora de lista, com ou sem hideLabel.
            if (widget.label != null && !widget.hideLabel) ExcludeSemantics(child: SsFieldLabel(widget.label!)),
            // O halo só sem erro: com erro, a caixa ganharia a altura da mensagem.
            AnimatedContainer(
              duration: dur,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(d.radiusField),
                boxShadow: on && !_hasError
                    ? [BoxShadow(color: c.accent.withValues(alpha: .12), spreadRadius: 4)]
                    : const [],
              ),
              // v1.9.3: o nó do campo no leitor de tela tem 48 (no compacto media 33). Com suffix (um botão
              // próprio, ex. mostrar senha) fica como estava, para o botão não se fundir ao campo.
              child: SsFocusRing(
                radius: BorderRadius.circular(d.radiusField),
                child: Focus(
                  canRequestFocus: false,
                  skipTraversal: true,
                  includeSemantics: false,
                  onKeyEvent: _key,
                  child: Shortcuts(
                    shortcuts: _arrows,
                    child: _alvo48(widget.label != null ? Semantics(label: widget.label, child: campo) : campo, d),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dinheiro em centavos: digita só números e o valor cresce da direita
/// (0,00 → 0,05 → 0,50 → 5,00), em DM Mono com "R$" na frente. Moeda e
/// separadores vêm de [SsFormats.of] (padrão: real) ou de [formats] (v0.15: a
/// moeda da conta, "US$").
/// [keypad] troca o teclado do sistema pelo [showSsAmountKeypad].
///
/// v0.15 (o mesmo do `Ss::MoneyInputComponent(signed:, expression:)` do web):
/// - [signed]: aceita negativo (saldo inicial): "-" na frente, tecla ± no
///   teclado. Sem ele, o sinal não entra;
/// - [expression]: aceita conta ("45+12,50", "3×19,90"): o campo fica livre,
///   embaixo aparece "= R$ 57,50", [onChanged] recebe o resultado (nulo se a
///   conta não fecha, que também é erro de validação) e, ao sair do campo, o
///   texto vira o valor. O teclado ([keypad]) ganha + − × ÷ e vírgula.
///
/// v0.18 (o formulário que guarda o valor em texto, preenchido de fora):
/// - [controller]: o texto do campo em reais, sem o símbolo ("1.234,56",
///   "1234,56", "57.5" e, com [expression], "45+12,50"). O que o app escreve
///   nele aparece no campo; o que a pessoa digita (ou confirma no teclado) vai
///   para ele. Leia o valor com [SsMoneyField.parse]. Sem [expression], o texto
///   escrito de fora é posto no formato do campo ("1234,5" → "1.234,50"). Com
///   ele, [cents] e [onChanged] são opcionais ([cents] só preenche o vazio);
/// - [focusNode], [autofocus], [textInputAction], [onSubmitted];
/// - [required] (vazio → "Informe um valor") e [errorText] (o erro do
///   servidor, que ganha de tudo na validação);
/// - [calculator]: falso tira o botão de calculadora do modo conta;
///   [onKeypad] troca o teclado do pacote pelo do app (botão e toque com [keypad]).
class SsMoneyField extends StatefulWidget {
  const SsMoneyField({
    super.key,
    this.label,
    this.cents,
    this.onChanged,
    this.validator,
    this.hint,
    this.keypad = false,
    this.enabled = true,
    this.readOnly = false,
    this.formats,
    this.signed = false,
    this.expression = false,
    this.controller,
    this.focusNode,
    this.autofocus = false,
    this.required = false,
    this.errorText,
    this.calculator = true,
    this.onKeypad,
    this.textInputAction,
    this.onSubmitted,
    this.onVoice,
    this.textAlign = TextAlign.end,
  });

  /// v1.14.1: o valor fica à direita por padrão (como o `.ss-money` do web e a
  /// coluna de dinheiro); [TextAlign.start] volta ao de antes.
  final TextAlign textAlign;

  final String? label;

  /// v1.13.0: o microfone no campo. O app escuta (o plugin de voz é dele) e devolve o texto reconhecido (nulo =
  /// desistiu); o campo converte com [SsSpeech.parseAmountPtBr] e mostra embaixo o que ouviu ([SsSpokenAmount]).
  final Future<String?> Function()? onVoice;

  /// Valor em centavos. Com [controller], só o inicial (se o texto estiver vazio)
  /// e as trocas seguintes.
  final int? cents;
  final ValueChanged<int?>? onChanged;

  /// Recebe os centavos (ex.: [SsValidators.money]).
  final String? Function(int? cents)? validator;

  /// Padrão: zero no formato da moeda ("0,00"). `''` tira a dica.
  final String? hint;
  final bool keypad;
  final bool enabled;

  /// v1.18: só para ler (valor travado que veio de fora): fundo apagado, texto selecionável e copiável,
  /// sem teclado (nem o [keypad]), sem calculadora e sem microfone.
  final bool readOnly;

  /// Moeda e separadores do campo; nulo = [SsFormats.of].
  final SsFormats? formats;
  final bool signed;
  final bool expression;

  /// v0.18: texto do campo, em reais sem o símbolo; nulo = o campo cria o seu.
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Vazio é erro ("Informe um valor"; zero passa).
  final bool required;

  /// Erro vindo de fora (servidor): aparece na validação no lugar dos outros.
  final String? errorText;

  /// Botão de calculadora no modo conta ([expression]) sem [keypad].
  final bool calculator;

  /// Troca o [showSsAmountKeypad] pelo teclado do app (quem abre escreve no [controller]).
  final VoidCallback? onKeypad;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  /// Centavos do texto do campo ("1.234,56", "57.5", "45+12,50", "-10"), ou
  /// nulo se não é valor. O mesmo que o campo usa para validar.
  static int? parse(String text, {SsFormats? formats}) {
    final f = formats ?? SsFormats.brl;
    if (text.trim().isEmpty) return null;
    return ssEvalAmount(text, f) ?? _comSinal(text, f);
  }

  @override
  State<SsMoneyField> createState() => _SsMoneyFieldState();
}

String _semRs(int? cents, SsFormats f) => cents == null ? '' : f.amount(cents);

int? _comSinal(String text, SsFormats f) {
  final v = parseMoney(text, f);
  if (v == null) return null;
  return text.trimLeft().startsWith(RegExp('[-−]')) ? -v : v;
}

/// Só dígitos; os 2 últimos são centavos. Até 11 dígitos (R$ 999.999.999,99).
/// Com [signed], o "-" na frente fica (e digitar "-" em qualquer lugar troca o sinal).
class _CentavosFormatter extends TextInputFormatter {
  _CentavosFormatter(this.f, {this.signed = false});
  final SsFormats f;
  final bool signed;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue value) {
    final d = value.text.replaceAll(RegExp(r'\D'), '');
    if (d.length > 11) return old;
    final eraNeg = old.text.startsWith('-');
    final menos = '-'.allMatches(value.text).length;
    final neg = signed && (eraNeg ? menos == 1 : menos >= 1);
    final t = d.isEmpty ? (neg ? '-' : '') : '${neg ? '-' : ''}${_semRs(int.parse(d), f)}';
    return TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: t.length),
    );
  }
}

class _SsMoneyFieldState extends State<SsMoneyField> {
  SsFormats get _f => widget.formats ?? SsFormats.of(context);
  TextEditingController? _own;
  FocusNode? _ownFocus;

  TextEditingController get _ctrl =>
      widget.controller ?? (_own ??= TextEditingController(text: _semRs(widget.cents, _f)));
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focus.addListener(_saiu);
    widget.controller?.addListener(_externo);
    if (widget.controller != null) {
      // Fora do build de quem está montando a tela (o app pode ouvir o controller).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || widget.controller == null) return;
        if (_ctrl.text.isEmpty && widget.cents != null) _ctrl.text = _semRs(widget.cents, _f);
        _externo();
      });
    }
  }

  @override
  void didUpdateWidget(SsMoneyField old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _ownFocus)?.removeListener(_saiu);
      _focus.addListener(_saiu);
    }
    if (old.controller != widget.controller) {
      old.controller?.removeListener(_externo);
      widget.controller?.addListener(_externo);
      if (widget.controller == null) _own ??= TextEditingController(text: old.controller?.text ?? '');
    }
    if (widget.controller != null) {
      if (widget.cents != old.cents && widget.cents != null && widget.cents != _valor()) {
        _ctrl.text = _semRs(widget.cents, _f);
      }
      return;
    }
    final atual = _valor();
    if (widget.cents != atual) _ctrl.text = _semRs(widget.cents, _f);
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_externo);
    _focus.removeListener(_saiu);
    _ownFocus?.dispose();
    _own?.dispose();
    super.dispose();
  }

  int? _valor() => widget.expression ? ssEvalAmount(_ctrl.text, _f) : _comSinal(_ctrl.text, _f);

  // v1.13.0: o valor falado.
  var _ouvindo = false;
  String? _ouvido;
  int? _ouvidoCents;

  Future<void> _falar() async {
    if (_ouvindo || widget.onVoice == null) return;
    setState(() => _ouvindo = true);
    String? texto;
    try {
      texto = await widget.onVoice!();
    } finally {
      if (mounted) setState(() => _ouvindo = false);
    }
    if (!mounted || texto == null || texto.trim().isEmpty) return;
    var v = SsSpeech.parseAmountPtBr(texto);
    if (v != null && v < 0 && !widget.signed) v = -v;
    setState(() {
      _ouvido = texto!.trim();
      _ouvidoCents = v;
    });
    if (v == null) return;
    _ctrl.text = _semRs(v, _f);
    widget.onChanged?.call(v);
  }

  Widget? _mic(SsColors c) {
    if (widget.onVoice == null || widget.readOnly) return null;
    final t = SsTrustStrings.of(context);
    return IconButton(
      tooltip: _ouvindo ? t.voiceListening : t.voiceSpeak,
      isSelected: _ouvindo,
      icon: Icon(
        _ouvindo ? Icons.graphic_eq_rounded : Icons.mic_none_rounded,
        color: _ouvindo ? c.accentText : c.muted,
      ),
      onPressed: widget.enabled ? _falar : null,
    );
  }

  Widget _comVoz(Widget campo) {
    if (widget.onVoice == null || (!_ouvindo && _ouvido == null)) return campo;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        campo,
        SsSpokenAmount(text: _ouvido, cents: _ouvidoCents, listening: _ouvindo, formats: widget.formats),
      ],
    );
  }

  bool _vale(int? v) => v != null && (widget.signed || v >= 0);

  /// Sem conta, o texto escrito de fora vai para o formato do campo ("1234,5" → "1.234,50").
  void _externo() {
    if (widget.expression || !mounted) return;
    final t = _ctrl.text;
    if (t.isEmpty || t == '-') return;
    var v = ssEvalAmount(t, _f) ?? _comSinal(t, _f);
    if (v == null) return;
    if (!widget.signed && v < 0) v = -v;
    final canon = _semRs(v, _f);
    if (canon == t) return;
    _ctrl.value = TextEditingValue(
      text: canon,
      selection: TextSelection.collapsed(offset: canon.length),
    );
  }

  void _saiu() {
    if (_focus.hasFocus || !widget.expression || !mounted) return;
    final v = ssEvalAmount(_ctrl.text, _f);
    if (_vale(v) && ssIsAmountExpression(_ctrl.text)) _ctrl.text = _semRs(v, _f);
  }

  void _digitouConta(String s) {
    final v = s.trim().isEmpty ? null : ssEvalAmount(s, _f);
    widget.onChanged?.call(_vale(v) ? v : null);
  }

  Future<void> _abrir() async {
    if (widget.onKeypad != null) return widget.onKeypad!();
    final v = await showSsAmountKeypad(
      context,
      initial: widget.controller != null ? _valor() : widget.cents,
      title: widget.label,
      expression: widget.expression,
      signed: widget.signed,
      formats: widget.formats,
    );
    if (v == null || !mounted) return;
    _ctrl.text = _semRs(v, _f);
    widget.onChanged?.call(v);
  }

  FormFieldValidator<String>? _validador(SsStrings s, SsFormats f) {
    if (widget.validator == null && !widget.required && widget.errorText == null && !widget.expression) return null;
    return (t) {
      if (widget.errorText != null) return widget.errorText;
      final txt = (t ?? '').trim();
      if (txt.isEmpty) return widget.required ? s.enterAmount : widget.validator?.call(null);
      if (widget.expression) {
        final v = ssEvalAmount(txt, f);
        if (!_vale(v)) return s.invalidAmount;
        return widget.validator?.call(v);
      }
      return widget.validator?.call(_comSinal(txt, f));
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final f = _f;
    final s = SsStrings.of(context);
    final prefixo = f.symbolAfter ? null : f.prefix;
    final sufixo = f.symbolAfter ? f.suffix : null;
    final estilo = AppTheme.number(context, size: AppType.body, color: c.ink);
    final dica = widget.hint ?? f.amount(0);
    if (widget.expression) {
      // O "= R$ 57,50" acompanha o texto, também quando ele vem de fora.
      return _comVoz(
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _ctrl,
          builder: (context, valor, _) {
            final txt = valor.text;
            final conta = txt.trim().isEmpty ? null : ssEvalAmount(txt, f);
            final mostra = _vale(conta) && ssIsAmountExpression(txt);
            return SsTextField(
              label: widget.label,
              controller: _ctrl,
              focusNode: _focus,
              autofocus: widget.autofocus,
              hint: dica.isEmpty ? null : dica,
              prefixText: prefixo,
              suffixText: sufixo,
              enabled: widget.enabled,
              readOnly: widget.keypad || widget.readOnly,
              onTap: widget.keypad && !widget.readOnly ? _abrir : null,
              keyboardType: TextInputType.numberWithOptions(decimal: true, signed: widget.signed),
              textInputAction: widget.textInputAction,
              onSubmitted: widget.onSubmitted,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,+\-*/×÷−() ]'))],
              style: estilo,
              textAlign: widget.textAlign,
              helperText: mostra ? '= ${f.money(conta)}' : null,
              suffix: widget.keypad || !widget.calculator || widget.readOnly
                  ? _mic(c)
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ?_mic(c),
                        IconButton(
                          tooltip: s.calculator,
                          icon: Icon(Icons.calculate_outlined, color: c.muted),
                          onPressed: widget.enabled ? _abrir : null,
                        ),
                      ],
                    ),
              validator: _validador(s, f),
              onChanged: _digitouConta,
            );
          },
        ),
      );
    }
    return _comVoz(
      SsTextField(
        label: widget.label,
        controller: _ctrl,
        focusNode: _focus,
        autofocus: widget.autofocus,
        hint: dica.isEmpty ? null : dica,
        prefixText: prefixo,
        suffixText: sufixo,
        enabled: widget.enabled,
        readOnly: widget.keypad || widget.readOnly,
        onTap: widget.keypad && !widget.readOnly ? _abrir : null,
        keyboardType: TextInputType.numberWithOptions(signed: widget.signed),
        textInputAction: widget.textInputAction,
        onSubmitted: widget.onSubmitted,
        inputFormatters: [_CentavosFormatter(f, signed: widget.signed)],
        style: estilo,
        textAlign: widget.textAlign,
        suffix: _mic(c),
        validator: _validador(s, f),
        onChanged: (t) => widget.onChanged?.call(_comSinal(t, f)),
      ),
    );
  }
}

/// Abre a folha com o valor grande (DM Mono) e um teclado 3×4 próprio
/// (1–9, 00, 0, ⌫; segurar ⌫ zera). Devolve os centavos, ou nulo se fechar.
/// v0.15: [expression] troca pelo teclado 4×4 com + − × ÷ e vírgula (mostra
/// "= R$ 57,50" enquanto a conta fecha; devolve o resultado); [signed] põe a
/// tecla ± (no modo conta, o "−" no começo já vale); [formats] é a moeda.
Future<int?> showSsAmountKeypad(
  BuildContext context, {
  int? initial,
  String? title,
  bool expression = false,
  bool signed = false,
  SsFormats? formats,
}) => showSsSheet<int>(
  context,
  title: title ?? SsStrings.of(context).amount,
  child: SsAmountKeypad(initial: initial, expression: expression, signed: signed, formats: formats),
);

/// O corpo do [showSsAmountKeypad]. Sem [onConfirm], fecha a rota com o valor.
class SsAmountKeypad extends StatefulWidget {
  const SsAmountKeypad({
    super.key,
    this.initial,
    this.onConfirm,
    this.expression = false,
    this.signed = false,
    this.formats,
  });

  final int? initial;
  final ValueChanged<int>? onConfirm;
  final bool expression;
  final bool signed;
  final SsFormats? formats;

  @override
  State<SsAmountKeypad> createState() => _SsAmountKeypadState();
}

class _SsAmountKeypadState extends State<SsAmountKeypad> {
  late int _c = widget.initial ?? 0;
  // Modo conta: o texto digitado ("45+12,5").
  late String _t = widget.initial == null || widget.initial == 0 ? '' : _semRs(widget.initial, _f);

  SsFormats get _f => widget.formats ?? SsFormats.of(context);

  static const _apaga = '⌫';

  void _tecla(String k) => setState(() {
    SsHaptics.tick();
    if (widget.expression) {
      if (k == _apaga) {
        if (_t.isNotEmpty) _t = _t.substring(0, _t.length - 1);
      } else {
        _t += k;
      }
      return;
    }
    if (k == _apaga) {
      _c ~/= 10;
    } else if (k == '±') {
      _c = -_c;
    } else if (_c.abs() < 1000000000) {
      final d = k == '00' ? 100 : 10;
      final soma = k == '00' ? 0 : int.parse(k);
      _c = _c < 0 ? _c * d - soma : _c * d + soma;
    }
  });

  void _limpa() => setState(() => widget.expression ? _t = '' : _c = 0);

  void _ok(int v) => widget.onConfirm != null ? widget.onConfirm!(v) : Navigator.pop(context, v);

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final s = SsStrings.of(context);
    final f = _f;
    final operador = RegExp(r'^[÷×−+±]$');
    Widget tecla(String k) => Expanded(
      child: Padding(
        padding: const EdgeInsets.all(SsSpace.fine),
        child: Semantics(
          button: true,
          label: k == _apaga ? s.backspaceHold : (k == '±' ? s.toggleSign : k),
          excludeSemantics: true,
          child: GestureDetector(
            onLongPress: k == _apaga ? _limpa : null,
            child: SsPressable(
              scale: .9,
              onTap: () => _tecla(k),
              child: Container(
                height: d.target(d.fieldHeight + 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: c.field, borderRadius: BorderRadius.circular(d.radiusField)),
                child: k == _apaga
                    ? Icon(Icons.backspace_outlined, color: c.ink2)
                    : Text(
                        k,
                        style: AppTheme.number(
                          context,
                          size: AppType.title,
                          color: operador.hasMatch(k) ? c.accentText : c.ink,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.expression) {
      final v = _t.isEmpty ? null : ssEvalAmount(_t, f);
      final vale = v != null && (widget.signed || v >= 0);
      final conta = ssIsAmountExpression(_t);
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Align(
              alignment: Alignment.centerRight,
              child: SsAmount('${f.prefix}${_t.isEmpty ? '0' : _t}${f.suffix}', size: 30),
            ),
          ),
          const SizedBox(height: SsSpace.fine),
          Text(
            vale && conta
                ? '= ${f.money(v)}'
                : (_t.isNotEmpty && !vale && !RegExp(r'[-+*/×÷−(]$').hasMatch(_t) ? s.invalidAmount : ' '),
            textAlign: TextAlign.right,
            style: TextStyle(color: vale ? c.muted : c.dangerText),
          ),
          const SizedBox(height: SsSpace.inGroup),
          for (final linha in [
            const ['7', '8', '9', '÷'],
            const ['4', '5', '6', '×'],
            const ['1', '2', '3', '−'],
            [f.decimalSeparator, '0', _apaga, '+'],
          ])
            Row(children: [for (final k in linha) tecla(k)]),
          const SizedBox(height: SsSpace.betweenItems),
          SsButton(label: s.confirm, icon: Icons.check_rounded, onPressed: vale ? () => _ok(v) : null),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(liveRegion: true, child: Center(child: SsAmount(money(_c, f), size: 44))),
        const SizedBox(height: SsSpace.standard),
        for (final linha in [
          const ['1', '2', '3'],
          const ['4', '5', '6'],
          const ['7', '8', '9'],
          [widget.signed ? '±' : '00', '0', _apaga],
        ])
          Row(children: [for (final k in linha) tecla(k)]),
        const SizedBox(height: SsSpace.betweenItems),
        SsButton(label: s.confirm, icon: Icons.check_rounded, onPressed: () => _ok(_c)),
      ],
    );
  }
}

/// Data por atalhos em chips: "Hoje", "Amanhã" e o próximo dia útil (Sex, ou
/// Seg quando amanhã já é sexta ou fim de semana); o calendário só abre em
/// "Outra…" (que passa a mostrar a data escolhida). [clearable] põe um ✕.
/// [initialDate] é onde o calendário abre sem valor (ex.: nascimento);
/// [showShortcuts] falso deixa só o chip do calendário. Com [validator], vale
/// dentro de [Form] e mostra o erro embaixo.
class SsDateField extends StatelessWidget {
  const SsDateField({
    super.key,
    this.label,
    required this.value,
    required this.onChanged,
    this.firstDate,
    this.lastDate,
    this.clearable = false,
    this.initialDate,
    this.validator,
    this.showShortcuts = true,
    this.helperText,
    this.adaptive = true,
    this.enabled = true,
    this.readOnly = false,
  }) : _hora = false;

  const SsDateField._hora({
    super.key,
    this.label,
    required this.value,
    required this.onChanged,
    this.firstDate,
    this.lastDate,
    this.clearable = false,
    this.initialDate,
    this.validator,
    this.showShortcuts = true,
    this.helperText,
    this.adaptive = true,
    this.enabled = true,
    this.readOnly = false,
  }) : _hora = true;

  final String? label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final bool clearable;
  final DateTime? initialDate;
  final String? Function(DateTime? value)? validator;
  final bool showShortcuts;

  /// Dica fixa embaixo dos chips (some enquanto há erro).
  final String? helperText;

  /// v1.11.0: no iOS, o calendário e o relógio viram a roda numa folha (ver [showSsDatePicker]).
  final bool adaptive;

  /// v1.18: falso deixa os chips sem toque e apagados (e some o ✕ de limpar).
  final bool enabled;

  /// v1.18: só para ler: a data (e a hora) num [SsTextField] somente leitura, selecionável e copiável,
  /// sem os chips.
  final bool readOnly;
  final bool _hora;

  /// Os 3 atalhos a partir de [today]: (rótulo, dia). Sem [strings], em
  /// português.
  static List<(String, DateTime)> shortcuts(DateTime today, [SsStrings? strings]) {
    final s = strings ?? SsStrings.pt;
    final d = DateUtils.dateOnly(today);
    final amanha = DateTime(d.year, d.month, d.day + 1);
    final sexta = amanha.weekday < DateTime.friday;
    final util = DateTime(
      amanha.year,
      amanha.month,
      amanha.day + (sexta ? DateTime.friday - amanha.weekday : 8 - amanha.weekday),
    );
    return [
      (s.today, d),
      (s.tomorrow, amanha),
      ('${s.weekdaysShort[util.weekday - 1]} ${s.formatDayMonth(util)}', util),
    ];
  }

  bool _noIntervalo(DateTime d) =>
      (firstDate == null || !d.isBefore(DateUtils.dateOnly(firstDate!))) &&
      (lastDate == null || !d.isAfter(DateUtils.dateOnly(lastDate!)));

  DateTime _comHora(DateTime d) => _hora ? DateTime(d.year, d.month, d.day, value?.hour ?? 9, value?.minute ?? 0) : d;

  Future<void> _outra(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final d = await showSsDatePicker(
      context,
      initialDate: value ?? initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      adaptive: adaptive,
    );
    if (d != null) onChanged(_comHora(d));
  }

  Future<void> _horario(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final t = await showSsTimePicker(
      context,
      initialTime: value == null ? const TimeOfDay(hour: 9, minute: 0) : TimeOfDay.fromDateTime(value!),
      adaptive: adaptive,
    );
    if (t == null) return;
    final d = value ?? DateTime.now();
    onChanged(DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final s = SsStrings.of(context);
    final atalhos = showShortcuts
        ? shortcuts(DateTime.now(), s).where((a) => _noIntervalo(a.$2)).toList()
        : <(String, DateTime)>[];
    final v = value;
    final outra = v != null && !atalhos.any((a) => DateUtils.isSameDay(a.$2, v));
    final rotulo = showShortcuts ? s.otherDate : s.pickDate;
    if (readOnly && enabled) {
      final texto = v == null ? '' : (_hora ? '${s.formatDate(v)} ${two(v.hour)}:${two(v.minute)}' : s.formatDate(v));
      return SsTextField(
        key: ValueKey(texto),
        label: label,
        initialValue: texto,
        icon: _hora ? Icons.event_available_outlined : Icons.event_outlined,
        readOnly: true,
        helperText: helperText,
      );
    }
    final campo = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) SsFieldLabel(label!),
        Wrap(
          spacing: d.gap - SsSpace.fine,
          runSpacing: d.gap - SsSpace.fine,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final (nome, dia) in atalhos)
              SsFilterChip(
                nome,
                selected: v != null && DateUtils.isSameDay(dia, v),
                onTap: enabled ? () => onChanged(_comHora(dia)) : null,
              ),
            SsFilterChip(
              outra ? s.formatDate(v) : rotulo,
              selected: outra,
              onTap: enabled ? () => _outra(context) : null,
            ),
            if (_hora)
              SsFilterChip(
                v == null ? s.time : '${two(v.hour)}:${two(v.minute)}',
                selected: v != null,
                onTap: enabled ? () => _horario(context) : null,
              ),
            if (clearable && v != null && enabled)
              IconButton(
                tooltip: s.clearDate,
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.close_rounded, size: 20, color: c.muted),
                onPressed: () => onChanged(null),
              ),
          ],
        ),
      ],
    );
    final dica = helperText;
    if (validator == null) {
      if (dica == null) return campo;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [campo, SsFieldHelper(dica)],
      );
    }
    return FormField<DateTime>(
      validator: (_) => validator!(value),
      builder: (f) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [campo, if (f.errorText != null) _ErrorLine(f.errorText!) else if (dica != null) SsFieldHelper(dica)],
      ),
    );
  }
}

/// [SsDateField] com um chip de hora a mais (abre o `showTimePicker`).
/// Trocar o dia mantém a hora (9:00 quando ainda não há).
class SsDateTimeField extends SsDateField {
  const SsDateTimeField({
    super.key,
    super.label,
    required super.value,
    required super.onChanged,
    super.firstDate,
    super.lastDate,
    super.clearable,
    super.initialDate,
    super.validator,
    super.showShortcuts,
    super.helperText,
    super.adaptive,
    super.enabled,
    super.readOnly,
  }) : super._hora();
}

/// Escolha de uma opção (no lugar do DropdownButtonFormField): o campo mostra
/// a escolhida e o toque abre uma folha com as [options] (a marcada com ✓;
/// com mais de 8, busca sem acento). É um [FormField]: [validator] funciona
/// dentro de [Form] (ex.: `SsValidators.required`).
class SsChoiceField<T> extends StatelessWidget {
  const SsChoiceField({
    super.key,
    this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.hint,
    this.icon,
    this.validator,
    this.enabled = true,
    this.readOnly = false,
    this.helperText,
  });

  final String? label;
  final T? value;

  /// Valor → texto, na ordem em que aparecem.
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  /// Padrão: [SsStrings.choose].
  final String? hint;
  final IconData? icon;
  final FormFieldValidator<T>? validator;
  final bool enabled;

  /// v1.18: só para ler: mostra a opção escolhida num [SsTextField] somente leitura (fundo apagado,
  /// texto selecionável e copiável), sem abrir a folha.
  final bool readOnly;

  /// Dica fixa embaixo do campo (some enquanto há erro).
  final String? helperText;

  Future<void> _abrir(BuildContext context, FormFieldState<T> field) async {
    // v0.24 (auditoria de UX, B18): solta o foco do campo de texto anterior antes de abrir a folha; senão,
    // ao fechar, a rota devolve o foco a ele e o teclado reabre sobre o formulário.
    FocusManager.instance.primaryFocus?.unfocus();
    final r = await showSsSheet<(T,)>(
      context,
      title: label ?? hint ?? SsStrings.of(context).choose,
      child: SsChoiceList<T>(options: options, selected: value),
    );
    if (r == null) return;
    field.didChange(r.$1);
    onChanged(r.$1);
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final hint = this.hint ?? SsStrings.of(context).choose;
    if (readOnly && enabled) {
      final texto = options[value] ?? '';
      return SsTextField(
        key: ValueKey(texto),
        label: label,
        initialValue: texto,
        icon: icon,
        readOnly: true,
        helperText: helperText,
      );
    }
    // Chave pelo valor: o estado do campo acompanha o valor que vem de fora.
    return FormField<T>(
      key: ValueKey(value),
      initialValue: value,
      validator: validator,
      builder: (field) {
        final texto = options[value];
        final erro = field.errorText;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (label != null) ExcludeSemantics(child: SsFieldLabel(label!)),
            SsTapTarget(
              semantics: true,
              minSize: Size(0, d.minTarget),
              child: Semantics(
                button: true,
                enabled: enabled,
                label: label,
                value: texto ?? hint,
                excludeSemantics: true,
                child: SsPressable(
                  enabled: enabled,
                  onTap: enabled ? () => _abrir(context, field) : null,
                  child: Container(
                    height: d.fieldHeight,
                    padding: EdgeInsets.symmetric(horizontal: d.padX),
                    decoration: BoxDecoration(
                      // v1.18: desabilitado com o fundo apagado do SsTextField(enabled: false).
                      color: enabled ? c.field : c.fieldOff,
                      borderRadius: BorderRadius.circular(d.radiusField),
                      border: Border.all(
                        color: erro != null ? c.danger.withValues(alpha: .55) : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Row(
                      children: [
                        if (icon != null) ...[Icon(icon, size: d.iconSize + 1, color: c.muted), SizedBox(width: d.gap)],
                        Expanded(
                          child: Text(
                            texto ?? hint,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: texto == null ? c.muted : (enabled ? c.ink : c.muted),
                              fontSize: d.font(AppType.body),
                              fontWeight: texto == null ? FontWeight.w500 : FontWeight.w600,
                            ),
                          ),
                        ),
                        Icon(Icons.unfold_more_rounded, size: d.iconSize, color: c.muted),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (erro != null) _ErrorLine(erro) else if (helperText != null) SsFieldHelper(helperText!),
          ],
        );
      },
    );
  }
}

/// A lista da folha do [SsChoiceField]: a opção marcada tem ✓ (que se desenha
/// com um pulinho ao trocar); com mais de 8,
/// aparece a busca. Sem [onSelect], fecha a rota com `(valor,)`.
class SsChoiceList<T> extends StatefulWidget {
  const SsChoiceList({super.key, required this.options, this.selected, this.onSelect});

  final Map<T, String> options;
  final T? selected;
  final ValueChanged<T>? onSelect;

  @override
  State<SsChoiceList<T>> createState() => _SsChoiceListState<T>();
}

class _SsChoiceListState<T> extends State<SsChoiceList<T>> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final q = foldAccents(_q.trim());
    final itens = widget.options.entries.where((e) => q.isEmpty || foldAccents(e.value).contains(q)).toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.options.length > 8) ...[
          SsSearchField(onChanged: (v) => setState(() => _q = v)),
          const SizedBox(height: SsSpace.inGroup),
        ],
        if (itens.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: SsSpace.betweenGroups),
            child: Text(
              SsStrings.of(context).nothingFound,
              textAlign: TextAlign.center,
              style: TextStyle(color: c.muted),
            ),
          ),
        for (final e in itens)
          Semantics(
            button: true,
            selected: e.key == widget.selected,
            child: InkWell(
              borderRadius: BorderRadius.circular(d.radiusField),
              onTap: () {
                HapticFeedback.selectionClick();
                widget.onSelect != null ? widget.onSelect!(e.key) : Navigator.pop(context, (e.key,));
              },
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: d.minTarget),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: SsSpace.inGroup, vertical: d.rowPadV),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          e.value,
                          style: TextStyle(
                            color: e.key == widget.selected ? c.accentText : c.ink,
                            fontSize: d.font(AppType.body),
                            fontWeight: e.key == widget.selected ? FontWeight.w800 : FontWeight.w600,
                          ),
                        ),
                      ),
                      // O ✓ se desenha na opção escolhida (e some da anterior).
                      SsPop(
                        active: e.key == widget.selected,
                        child: SsCheckMark(value: e.key == widget.selected, size: 22, strokeWidth: 2.6),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Linha com título, subtítulo e um [SsSwitch] na cor da marca; tocar em
/// qualquer lugar da linha alterna. [onChanged] nulo desabilita.
class SsSwitchRow extends StatelessWidget {
  const SsSwitchRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.icon,
    this.adaptive = true,
  });

  /// v1.11.0: no iOS, a chave é a do iOS (ver [SsSwitch.adaptive]) e a linha não espalha a tinta.
  final bool adaptive;

  /// Quadrado tonal à esquerda ([SsIconTile]).
  final IconData? icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final ios = SsPlatform.cupertino(context, adaptive: adaptive);
    return MergeSemantics(
      child: InkWell(
        borderRadius: BorderRadius.circular(d.radiusField),
        splashFactory: ios ? NoSplash.splashFactory : null,
        // O toque no próprio interruptor já dá o haptic (SsSwitch).
        onTap: onChanged == null
            ? null
            : () {
                SsHaptics.selection();
                onChanged!(!value);
              },
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: SsSpace.fine, vertical: d.rowPadV),
          child: Row(
            children: [
              if (icon != null) ...[SsIconTile(icon!, size: d.iconTile - 4), SizedBox(width: d.gap)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: onChanged == null ? c.muted : c.ink,
                        fontSize: d.font(AppType.body),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: SsSpace.fine),
                      Text(
                        subtitle!,
                        style: TextStyle(color: c.muted, fontSize: d.font(AppType.detail)),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(width: d.gap),
              SsSwitch(value: value, onChanged: onChanged, adaptive: adaptive),
            ],
          ),
        ),
      ),
    );
  }
}

/// Interruptor da suíte, "líquido": ao trocar, a bolinha **estica** no
/// caminho (até 1,45× a largura, a ponta de trás ficando para trás), bate no
/// fim, **amassa** (0,82 × 1,12) e volta com a mola ([SsMotion.bounce]). A
/// cor da marca **escorre** na trilha a partir de onde a bolinha saiu (um
/// círculo crescendo) e, ao desligar, escoa de volta. Ligado, um ✓ entra
/// girando na bolinha; ao bater no fim, um anel ([SsRipple]) se abre em volta.
/// Toque alterna (com haptic, sem arrasto); [onChanged] nulo desabilita
/// (apagado). [activeColor] troca a cor da marca (ex.: `colorScheme.primary`).
///
/// v1.11.0: no iOS (com [adaptive]), o desenho e o arrasto do `CupertinoSwitch`, com a trilha ligada na cor
/// da marca, o mesmo alvo de 48 e o mesmo haptic. `adaptive: false` fica com a chave líquida da suíte.
class SsSwitch extends StatefulWidget {
  const SsSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor,
    this.adaptive = true,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Color? activeColor;

  /// v1.27.1: o nome que o leitor de tela fala ("Luz da sala, chave, ligada"). Com ele, a chave vira um nó
  /// só (rótulo, estado e toque juntos); sem ele, como antes (o nome vem de quem a contém, como a
  /// [SsSwitchRow], que junta tudo). Um `Semantics(label:)` por fora não chegava no nó do toque.
  final String? semanticLabel;

  /// v1.11.0: a chave do iOS no iOS.
  final bool adaptive;

  @override
  State<SsSwitch> createState() => _SsSwitchState();
}

class _SsSwitchState extends State<SsSwitch> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: SsMotion.worm, value: 1);
  // De onde a bolinha e a cor saíram (0 desligado, 1 ligado).
  late double _from = widget.value ? 1 : 0;
  late double _cheio0 = _from;

  static const _w = 52.0, _h = 32.0, _thumb = 24.0, _pad = 4.0;

  /// Instante (0..1) em que a bolinha bate no fim; o resto é o amassado.
  static const _batida = .5;

  double get _to => widget.value ? 1 : 0;

  /// Viagem até a batida, acelerando e freando como líquido.
  double get _viagem => Curves.easeInOutCubic.transform((_c.value / _batida).clamp(0.0, 1.0));

  /// Posição da bolinha (0 desligado, 1 ligado).
  double get _pos => lerpDouble(_from, _to, _viagem)!;

  /// Quanto da trilha está cheio da cor (vem um pouco atrás da bolinha).
  double get _cheio => lerpDouble(_cheio0, _to, Curves.easeInOutCubic.transform((_c.value / .7).clamp(0.0, 1.0)))!;

  @override
  void didUpdateWidget(SsSwitch old) {
    super.didUpdateWidget(old);
    if (old.value == widget.value) return;
    // Sai de onde a bolinha e a cor estão (trocar de novo no meio não
    // teleporta): as contas abaixo ainda usam o alvo antigo.
    final alvoAntigo = old.value ? 1.0 : 0.0;
    final t = _c.value;
    final pos = lerpDouble(_from, alvoAntigo, Curves.easeInOutCubic.transform((t / _batida).clamp(0.0, 1.0)))!;
    final cheio = lerpDouble(_cheio0, alvoAntigo, Curves.easeInOutCubic.transform((t / .7).clamp(0.0, 1.0)))!;
    if (reduceMotion(context)) {
      _from = _cheio0 = _to;
      _c.value = 1;
      return;
    }
    _from = pos;
    _cheio0 = cheio;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _alterna() {
    SsHaptics.selection();
    widget.onChanged!(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final on = widget.onChanged != null;
    final accent = widget.activeColor ?? c.accent;
    if (SsPlatform.cupertino(context, adaptive: widget.adaptive)) {
      final ios = SizedBox(
        width: 60,
        height: 48,
        child: Center(
          child: CupertinoSwitch(
            value: widget.value,
            activeTrackColor: accent,
            onChanged: on
                ? (v) {
                    SsHaptics.selection();
                    widget.onChanged!(v);
                  }
                : null,
          ),
        ),
      );
      return widget.semanticLabel == null
          ? ios
          : Semantics(
              container: true,
              label: widget.semanticLabel,
              child: MergeSemantics(child: ios),
            );
    }
    const curso = _w - _pad * 2 - _thumb;
    final rotulo = widget.semanticLabel;
    return Semantics(
      container: rotulo != null,
      label: rotulo,
      excludeSemantics: rotulo != null,
      toggled: widget.value,
      enabled: on,
      onTap: on ? () => widget.onChanged!(!widget.value) : null,
      // v1.114.0: a chave recebe foco (D-pad da TV, teclado) e o OK alterna.
      child: SsFocusTarget(
        enabled: on,
        onActivate: _alterna,
        radius: BorderRadius.circular(AppRadius.pill),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: on ? _alterna : null,
          child: SizedBox(
            width: 60,
            height: 48,
            child: Center(
              child: Opacity(
                opacity: on ? 1 : .5,
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) {
                    final t = _c.value;
                    final p = _pos;
                    final k = _cheio.clamp(0.0, 1.0);
                    final dist = (_to - _from).abs();
                    final indo = _to >= _from;
                    // Gota: estica até 1,45× no caminho e volta a ser bola na batida.
                    final gota = t >= 1 ? 0.0 : math.sin(math.pi * (t / _batida).clamp(0.0, 1.0)) * dist;
                    // Amassado: chega rápido no máximo e volta com a mola (passa um tiquinho).
                    final v = ((t - _batida) / (1 - _batida)).clamp(0.0, 1.0);
                    final amassa = t >= 1 || v <= 0
                        ? 0.0
                        : (v < .12 ? v / .12 : 1 - SsMotion.bounce.transform((v - .12) / .88)) * dist;
                    final frente = _pad + p * curso;
                    final esticada = _thumb + _thumb * .45 * gota;
                    final w = esticada * (1 - .18 * amassa);
                    final hh = _thumb * (1 - .12 * gota) * (1 + .12 * amassa);
                    // A ponta de trás fica para trás; no amassado, encosta na parede.
                    final left = (indo ? frente + _thumb - w : frente).clamp(1.0, _w - w - 1);
                    // ✓: ligando, entra girando (−90° → 0) e pula depois da batida;
                    // desligando, some rápido.
                    final double icone, giro;
                    if (widget.value) {
                      final a = ((t - .4) / .6).clamp(0.0, 1.0);
                      icone = a <= 0 ? 0 : SsMotion.pop.transform(a);
                      giro = -math.pi / 2 * (1 - Curves.easeOutCubic.transform(a));
                    } else {
                      icone = t >= 1 ? 0 : (1 - t / .2).clamp(0.0, 1.0);
                      giro = 0;
                    }
                    return CustomPaint(
                      painter: _SwitchTrackPainter(
                        cheio: k,
                        centro: const Offset(_pad + _thumb / 2, _h / 2),
                        vazio: c.field,
                        bordaVazia: c.line,
                        cor: accent,
                      ),
                      child: SizedBox(
                        width: _w,
                        height: _h,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            // Halo: um anel se abre em volta da bolinha quando ela bate no fim.
                            Positioned(
                              left: _pad + _to * curso,
                              top: (_h - _thumb) / 2,
                              width: _thumb,
                              height: _thumb,
                              child: SsRipple(
                                trigger: widget.value,
                                delay: SsMotion.worm * _batida * .9,
                                duration: const Duration(milliseconds: 420),
                                begin: 1,
                                color: accent,
                                child: const SizedBox.shrink(),
                              ),
                            ),
                            Positioned(
                              left: left,
                              top: (_h - hh) / 2,
                              width: w,
                              height: hh,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Color.lerp(c.muted, AppColors.onDark, k),
                                  borderRadius: BorderRadius.circular(_thumb / 2),
                                  boxShadow: const [
                                    BoxShadow(color: Color(0x29000000), blurRadius: 3, offset: Offset(0, 1)),
                                  ],
                                ),
                                child: icone <= 0
                                    ? null
                                    : Center(
                                        child: Transform(
                                          alignment: Alignment.center,
                                          transform: Matrix4.rotationZ(giro)
                                            ..multiply(Matrix4.diagonal3Values(icone, icone, 1)),
                                          child: SsCheckMark(value: true, size: 14, color: accent, strokeWidth: 2.2),
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Trilha do [SsSwitch]: fundo vazio, a cor da marca num círculo que cresce
/// a partir de [centro] (recortado na pílula) e a borda que acompanha.
class _SwitchTrackPainter extends CustomPainter {
  _SwitchTrackPainter({
    required this.cheio,
    required this.centro,
    required this.vazio,
    required this.bordaVazia,
    required this.cor,
  });
  final double cheio;
  final Offset centro;
  final Color vazio, bordaVazia, cor;

  @override
  void paint(Canvas canvas, Size size) {
    final rr = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.height / 2));
    canvas.drawRRect(rr, Paint()..color = vazio);
    if (cheio > 0) {
      // Raio que cobre a pílula inteira a partir do centro de partida.
      final longe = Offset(size.width, 0) - centro;
      canvas.save();
      canvas.clipRRect(rr);
      canvas.drawCircle(centro, (longe.distance + 2) * cheio, Paint()..color = cor);
      canvas.restore();
    }
    canvas.drawRRect(
      rr.deflate(.75),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Color.lerp(bordaVazia, cor, cheio)!,
    );
  }

  @override
  bool shouldRepaint(_SwitchTrackPainter old) =>
      old.cheio != cheio || old.cor != cor || old.vazio != vazio || old.bordaVazia != bordaVazia;
}

/// Campo só de hora (lembrete, horário de treino): mostra "07:30" em DM Mono
/// e o toque abre o relógio do sistema (24 h). [clearable] põe um × para
/// voltar a "sem horário". Com [validator], vale dentro de [Form] e mostra o
/// erro embaixo (borda vermelha); [helperText] é a dica fixa embaixo.
class SsTimeField extends StatelessWidget {
  const SsTimeField({
    super.key,
    this.label,
    required this.value,
    required this.onChanged,
    this.hint,
    this.clearable = false,
    this.enabled = true,
    this.validator,
    this.helperText,
    this.adaptive = true,
  });

  /// v1.11.0: no iOS, a roda de hora numa folha (ver [showSsTimePicker]).
  final bool adaptive;

  final String? label;
  final TimeOfDay? value;
  final ValueChanged<TimeOfDay?> onChanged;

  /// Padrão: [SsStrings.noTime].
  final String? hint;
  final bool clearable;
  final bool enabled;

  /// Ex.: `(v) => SsValidators.required(v, SsStrings.of(context))`.
  final FormFieldValidator<TimeOfDay>? validator;

  /// Dica fixa embaixo do campo (some enquanto há erro).
  final String? helperText;

  /// "07:30".
  static String format(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _abrir(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final r = await showSsTimePicker(
      context,
      initialTime: value ?? const TimeOfDay(hour: 7, minute: 0),
      adaptive: adaptive,
    );
    if (r != null) onChanged(r);
  }

  @override
  Widget build(BuildContext context) {
    if (validator == null) return _campo(context, null);
    // Chave pelo valor: o estado do campo acompanha o valor que vem de fora.
    return FormField<TimeOfDay>(
      key: ValueKey(value),
      initialValue: value,
      validator: validator,
      builder: (f) => _campo(context, f.errorText),
    );
  }

  Widget _campo(BuildContext context, String? erro) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final texto = value == null ? null : format(value!);
    final hint = this.hint ?? SsStrings.of(context).noTime;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (label != null) ExcludeSemantics(child: SsFieldLabel(label!)),
        SsTapTarget(
          semantics: true,
          minSize: Size(0, d.minTarget),
          child: Semantics(
            button: true,
            enabled: enabled,
            label: label,
            value: texto ?? hint,
            excludeSemantics: true,
            child: SsPressable(
              enabled: enabled,
              onTap: enabled ? () => _abrir(context) : null,
              child: Container(
                height: d.fieldHeight,
                padding: EdgeInsets.only(left: d.padX, right: SsSpace.fine),
                decoration: BoxDecoration(
                  color: enabled ? c.field : c.fieldOff,
                  borderRadius: BorderRadius.circular(d.radiusField),
                  // Sem erro, sem borda: o campo fica igual ao de antes.
                  border: erro == null ? null : Border.all(color: c.danger.withValues(alpha: .55), width: 2),
                ),
                child: Row(
                  children: [
                    Icon(Icons.schedule_rounded, size: d.iconSize + 1, color: c.muted),
                    SizedBox(width: d.gap),
                    Expanded(
                      child: texto == null
                          ? Text(
                              hint,
                              style: TextStyle(color: c.muted, fontSize: d.font(AppType.body)),
                            )
                          : Text(
                              texto,
                              style: AppTheme.number(
                                context,
                                size: d.font(AppType.body),
                                color: enabled ? c.ink : c.muted,
                              ),
                            ),
                    ),
                    if (clearable && value != null && enabled)
                      IconButton(
                        tooltip: SsStrings.of(context).clearTime,
                        onPressed: () => onChanged(null),
                        icon: Icon(Icons.close_rounded, size: 18, color: c.muted),
                      )
                    else
                      const SizedBox(width: SsSpace.betweenItems),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (erro != null) _ErrorLine(erro) else if (helperText != null) SsFieldHelper(helperText!),
      ],
    );
  }
}

/// Linha com caixa de marcar (aceite, "lembrar"): toda a linha é o alvo do
/// toque. A caixa é um [SsCheckBox]: ao marcar, encolhe, pula com mola, a cor
/// inunda do centro, o ✓ se desenha e sai um estouro de risquinhos; ao
/// desmarcar, desfaz e balança. [child] no lugar de [title] para texto com
/// link.
class SsCheckRow extends StatelessWidget {
  const SsCheckRow({super.key, this.title, this.child, this.subtitle, required this.value, required this.onChanged})
    : assert(title != null || child != null);

  final String? title;
  final Widget? child;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final on = onChanged != null;
    return Semantics(
      checked: value,
      enabled: on,
      child: InkWell(
        borderRadius: BorderRadius.circular(d.radiusField),
        onTap: on
            ? () {
                HapticFeedback.selectionClick();
                onChanged!(!value);
              }
            : null,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: SsSpace.fine, vertical: d.rowPadV),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Marcou: a caixa encolhe, pula, a cor inunda do centro, o ✓ se
              // desenha e sai um estouro; desmarcou: desfaz e balança.
              SsCheckBox(value: value),
              SizedBox(width: d.gap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    child ??
                        Text(
                          title!,
                          style: TextStyle(
                            color: on ? c.ink : c.muted,
                            fontSize: d.font(AppType.body),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    if (subtitle != null) ...[
                      const SizedBox(height: SsSpace.fine),
                      Text(
                        subtitle!,
                        style: TextStyle(color: c.muted, fontSize: d.font(AppType.detail)),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// v0.20: grupo de opções (rádio) com o rótulo em cima, par do
/// `f.ss_radio_buttons(..., checked:)` do web. A marcada é [value] (sem
/// model: o estado é do app); [options] é valor → texto, na ordem. Em linha
/// ([inline], padrão) quebra quando não cabe; `inline: false` empilha. É um
/// [FormField]: [validator] funciona dentro de [Form]. [onChanged] nulo
/// desabilita. Cada opção tem alvo de 48 e é lida como "rádio, marcado".
///
/// `SsRadioGroup<String>(label: 'Tipo', value: _tipo, options: {'pf': 'Pessoa física', 'pj': 'Empresa'}, onChanged: (v) => setState(() => _tipo = v))`
class SsRadioGroup<T> extends StatelessWidget {
  const SsRadioGroup({
    super.key,
    this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.inline = true,
    this.validator,
    this.helperText,
    this.hideLabel = false,
  });

  final String? label;
  final T? value;
  final Map<T, String> options;
  final ValueChanged<T>? onChanged;
  final bool inline;
  final FormFieldValidator<T>? validator;
  final String? helperText;

  /// O [label] só para o leitor de tela.
  final bool hideLabel;

  @override
  Widget build(BuildContext context) {
    final d = SsDensity.of(context);
    return FormField<T>(
      key: ValueKey(value),
      initialValue: value,
      validator: validator,
      builder: (field) {
        final itens = [
          for (final e in options.entries)
            _SsRadio(
              text: e.value,
              selected: e.key == value,
              onTap: onChanged == null
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      field.didChange(e.key);
                      onChanged!(e.key);
                    },
            ),
        ];
        return Semantics(
          container: true,
          label: label,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (label != null && !hideLabel) ExcludeSemantics(child: SsFieldLabel(label!)),
              if (inline)
                Wrap(spacing: SsSpace.nearest(d.gap + SsSpace.fine), children: itens)
              else
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: itens),
              if (field.errorText != null)
                _ErrorLine(field.errorText!)
              else if (helperText != null)
                SsFieldHelper(helperText!),
            ],
          ),
        );
      },
    );
  }
}

class _SsRadio extends StatelessWidget {
  const _SsRadio({required this.text, required this.selected, this.onTap});

  final String text;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final dur = reduceMotion(context) ? Duration.zero : SsMotion.fast;
    final on = onTap != null;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      enabled: on,
      label: text,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(d.radiusField),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: d.minTarget),
          child: Opacity(
            opacity: on ? 1 : .5,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: SsSpace.fine),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: dur,
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c.surface,
                      border: Border.all(color: selected ? c.accent : c.muted2, width: selected ? 6 : 2),
                    ),
                  ),
                  SizedBox(width: d.gap - SsSpace.fine),
                  Flexible(
                    child: Text(
                      text,
                      style: TextStyle(
                        color: c.ink,
                        fontSize: d.font(AppType.body),
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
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
