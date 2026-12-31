import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'app_theme.dart';
import 'motion.dart';
import 'space.dart';
import 'ss_strings.dart';
import 'v10/casa_aviso.dart' show SsMicButton, SsMicState;
import 'v16/input_chip.dart' show SsInputChip;

/// Situação de uma mensagem da pessoa no [SsChatBubble]. v0.26: [delivered]
/// (✓✓) e [read] (✓✓ na tinta da marca), para conversa entre pessoas.
enum SsChatStatus { sending, sent, delivered, read, failed }

/// Bolha de conversa. Da pessoa ([fromMe]): cor da marca, à direita.
/// Da IA: superfície, à esquerda, com o ✦. Entra com mola. [text] aceita
/// **negrito**; para outra coisa (cartão, lista, foto), passe [child].
///
/// v0.26, conversa entre pessoas (cliente e atendente): [aiMark] falso tira o
/// ✦ das bolhas da outra pessoa (não é a IA); [author] é a legenda pequena no
/// alto da bolha ("Ana · pelo celular"); [status] ganhou entregue e lida.
///
/// `SsChatBubble(text: 'Chegou?', fromMe: false, aiMark: false, author: 'Cliente', time: '14:02')`
class SsChatBubble extends StatelessWidget {
  const SsChatBubble({
    super.key,
    this.text,
    this.child,
    required this.fromMe,
    this.time,
    this.status,
    this.author,
    this.aiMark = true,
  }) : assert(text != null || child != null);

  final String? text;
  final Widget? child;
  final bool fromMe;

  /// Já formatada ("14:32").
  final String? time;
  final SsChatStatus? status;

  /// v0.26: quem escreveu, no alto da bolha ("Ana · pelo celular").
  final String? author;

  /// v0.26: o ✦ ao lado das bolhas que não são minhas. Falso numa conversa
  /// entre pessoas (a bolha é de alguém, não da IA).
  final bool aiMark;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final fg = fromMe ? AppColors.onDark : c.ink;
    const r = Radius.circular(18);
    const cauda = Radius.circular(6);
    final marca = !fromMe && aiMark;
    final conteudo =
        child ??
        Text.rich(
          TextSpan(children: ssBoldSpans(text!)),
          style: TextStyle(color: fg, fontSize: AppType.body, height: 1.4),
        );
    final bolha = Container(
      padding: const EdgeInsets.symmetric(horizontal: SsSpace.standard, vertical: SsSpace.betweenItems),
      decoration: BoxDecoration(
        color: fromMe ? c.accent : c.surface,
        borderRadius: BorderRadius.only(
          topLeft: r,
          topRight: r,
          bottomLeft: fromMe ? r : cauda,
          bottomRight: fromMe ? cauda : r,
        ),
        border: !fromMe && c.isDark ? Border.all(color: c.line) : null,
        boxShadow: !fromMe && !c.isDark ? AppShadows.card : null,
      ),
      child: author == null
          ? conteudo
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  author!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fromMe ? AppColors.onDark.withValues(alpha: .85) : c.muted,
                    fontSize: AppType.caption,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: SsSpace.fine),
                conteudo,
              ],
            ),
    );

    final rodape = [
      if (time != null)
        Text(
          time!,
          style: TextStyle(color: c.muted, fontSize: AppType.caption),
        ),
      if (status != null) ...[const SizedBox(width: SsSpace.fine), _Status(status!)],
    ];

    return _Entrada(
      alignment: fromMe ? Alignment.bottomRight : Alignment.bottomLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: SsSpace.fine),
        child: Column(
          crossAxisAlignment: fromMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: fromMe ? MainAxisAlignment.end : MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (marca) ...[const SsAiMark(), const SizedBox(width: SsSpace.inGroup)],
                Flexible(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: math.min(MediaQuery.sizeOf(context).width * .78, 520)),
                    child: bolha,
                  ),
                ),
              ],
            ),
            if (rodape.isNotEmpty)
              Padding(
                // Com o ✦, o horário alinha com a bolha (28 + 8).
                padding: EdgeInsets.only(
                  top: SsSpace.fine,
                  // ss-space: ok alinha o rodapé com a bolha: o ✦ tem 28 px (medida de desenho) + o vão
                  left: marca ? 28 + SsSpace.inGroup : SsSpace.fine,
                  right: SsSpace.fine,
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: rodape),
              ),
          ],
        ),
      ),
    );
  }
}

/// Quebra `**negrito**` em spans (o resto vira texto simples).
List<TextSpan> ssBoldSpans(String s) {
  final partes = s.split('**');
  // Número par de partes = um ** sem par: não formata.
  if (partes.length.isEven) return [TextSpan(text: s)];
  return [
    for (var i = 0; i < partes.length; i++)
      if (partes[i].isNotEmpty)
        TextSpan(
          text: partes[i],
          style: i.isOdd ? const TextStyle(fontWeight: FontWeight.w800) : null,
        ),
  ];
}

class _Status extends StatelessWidget {
  const _Status(this.s);
  final SsChatStatus s;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    return switch (s) {
      SsChatStatus.sending => Icon(
        Icons.schedule_rounded,
        size: 13,
        color: c.muted,
        semanticLabel: SsStrings.of(context).chatSending,
      ),
      SsChatStatus.sent => Icon(
        Icons.check_rounded,
        size: 14,
        color: c.muted,
        semanticLabel: SsStrings.of(context).chatSent,
      ),
      SsChatStatus.delivered => Icon(
        Icons.done_all_rounded,
        size: 14,
        color: c.muted,
        semanticLabel: SsStrings.of(context).chatDelivered,
      ),
      // Lida: o mesmo ✓✓ na tinta da marca (texto legível sobre a página).
      SsChatStatus.read => Icon(
        Icons.done_all_rounded,
        size: 14,
        color: c.accentText,
        semanticLabel: SsStrings.of(context).chatRead,
      ),
      SsChatStatus.failed => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline_rounded, size: 14, color: AppColors.danger),
          const SizedBox(width: SsSpace.fine),
          Text(
            SsStrings.of(context).chatNotSent,
            style: TextStyle(color: c.dangerText, fontSize: AppType.caption, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    };
  }
}

/// v0.26: separador de dia numa conversa ("Hoje", "Ontem", "12/11"): rótulo
/// pequeno numa pílula, centrado entre duas linhas finas. Par do
/// Ss::ChatDividerComponent do web.
///
/// `SsChatDivider(label: 'Hoje')`
class SsChatDivider extends StatelessWidget {
  const SsChatDivider({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final linha = Expanded(child: Container(height: 1, color: c.line));
    return Semantics(
      container: true,
      label: label,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: SsSpace.betweenItems),
          child: Row(
            children: [
              linha,
              const SizedBox(width: SsSpace.betweenItems),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: SsSpace.betweenItems, vertical: SsSpace.fine),
                decoration: BoxDecoration(color: c.field, borderRadius: BorderRadius.circular(999)),
                child: Text(
                  label,
                  style: TextStyle(color: c.muted, fontSize: AppType.caption, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: SsSpace.betweenItems),
              linha,
            ],
          ),
        ),
      ),
    );
  }
}

/// O ✦ da IA: círculo tonal da marca (28 px) ao lado das bolhas dela.
class SsAiMark extends StatelessWidget {
  const SsAiMark({super.key});

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    return ExcludeSemantics(
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(color: c.accentSoft, shape: BoxShape.circle),
        child: Icon(Icons.auto_awesome_rounded, size: 15, color: c.accentText),
      ),
    );
  }
}

class _Entrada extends StatelessWidget {
  const _Entrada({required this.child, required this.alignment});
  final Widget child;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: SsMotion.base,
      curve: SsMotion.spring,
      builder: (_, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.scale(scale: .85 + .15 * t, alignment: alignment, child: child),
      ),
      child: child,
    );
  }
}

/// A IA "pensando": três pontos que ondulam numa bolha (a única animação
/// contínua da suíte) e, opcional, um [text] ("Pensando…").
class SsThinking extends StatefulWidget {
  const SsThinking({super.key, this.text});

  final String? text;

  @override
  State<SsThinking> createState() => _SsThinkingState();
}

class _SsThinkingState extends State<SsThinking> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    return Semantics(
      liveRegion: true,
      label: widget.text ?? SsStrings.of(context).chatThinking,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: SsSpace.fine),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const SsAiMark(),
              const SizedBox(width: SsSpace.inGroup),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: SsSpace.standard, vertical: SsSpace.betweenItems),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(18),
                    topRight: Radius.circular(18),
                    bottomRight: Radius.circular(18),
                    bottomLeft: Radius.circular(6),
                  ),
                  border: c.isDark ? Border.all(color: c.line) : null,
                  boxShadow: c.isDark ? null : AppShadows.card,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _c,
                      builder: (_, _) => Row(
                        children: [
                          for (var i = 0; i < 3; i++) ...[
                            if (i > 0) const SizedBox(width: SsSpace.fine),
                            _ponto(c, (_c.value - i * .15) % 1),
                          ],
                        ],
                      ),
                    ),
                    if (widget.text != null) ...[
                      const SizedBox(width: SsSpace.betweenItems),
                      Text(
                        widget.text!,
                        style: TextStyle(color: c.muted, fontSize: AppType.detail, fontWeight: FontWeight.w600),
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

  // Sobe e clareia na primeira metade do ciclo; descansa na segunda.
  Widget _ponto(SsColors c, double fase) {
    final onda = fase < .5 ? math.sin(fase * 2 * math.pi) : 0.0;
    return Transform.translate(
      offset: Offset(0, -4 * onda),
      child: Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: Color.lerp(c.muted2, c.accent, onda), shape: BoxShape.circle),
      ),
    );
  }
}

/// Campo da conversa + botão de enviar redondo que acende quando há texto.
/// [onSend] recebe o texto sem espaços nas pontas; limpar o campo é do app
/// (para devolver o texto se o envio falhar). [sending] troca o ícone por
/// carregando e trava o envio. [enabled] falso trava campo e botão (sem
/// cota, sem rede). [leading] vai antes do campo (anexar foto, microfone).
/// [maxLength] corta a digitação no limite e mostra a contagem quando passa
/// de 80%; [sendTooltip] é a dica do botão (padrão: [SsStrings.send]).
///
/// Mensagem de voz (v0.10.3): com [onMicHoldStart], o campo vazio mostra um
/// [SsMicButton] compacto de segurar para falar no lugar do enviar; escrever
/// devolve o enviar. [onMicHoldEnd] ao soltar, [onMicHoldCancel] ao arrastar
/// para longe. O app passa [micState] e [micLevel] (anéis do nível); fora de
/// `idle`, o microfone fica mesmo com texto.
///
/// Anexos (v1.5.0): [attachments] aparecem como chips acima do campo, cada um
/// com o × que chama o seu `onRemove`. Com anexo, enviar vale com o campo
/// vazio (o `onSend` recebe ''), e o anexo vai junto com o texto, só no toque
/// do enviar (anexar não manda nada sozinho).
///
/// `SsChatInput(controller: c, onSend: enviar, onMicHoldStart: rec.start, onMicHoldEnd: rec.stop, micState: st, micLevel: lv)`
class SsChatInput extends StatelessWidget {
  const SsChatInput({
    super.key,
    required this.controller,
    required this.onSend,
    this.hint,
    this.sending = false,
    this.enabled = true,
    this.leading,
    this.maxLength,
    this.sendTooltip,
    this.onMicHoldStart,
    this.onMicHoldEnd,
    this.onMicHoldCancel,
    this.micState = SsMicState.idle,
    this.micLevel = 0,
    this.attachments = const [],
  });

  final TextEditingController controller;
  final ValueChanged<String> onSend;

  /// Arquivos que vão junto na próxima mensagem (chips removíveis acima do campo).
  final List<SsChatAttachment> attachments;

  /// Padrão: [SsStrings.chatHint].
  final String? hint;
  final bool sending;
  final bool enabled;
  final Widget? leading;

  /// Limite de caracteres da mensagem.
  final int? maxLength;

  /// Dica do botão de enviar (toque longo / mouse por cima).
  final String? sendTooltip;

  /// Segurar para falar (sem ele, não há microfone).
  final VoidCallback? onMicHoldStart;
  final VoidCallback? onMicHoldEnd;
  final VoidCallback? onMicHoldCancel;
  final SsMicState micState;

  /// Nível do áudio 0..1 enquanto ouve.
  final double micLevel;

  bool get _temConteudo => controller.text.trim().isNotEmpty || attachments.isNotEmpty;

  void _enviar() {
    final t = controller.text.trim();
    if (!_temConteudo || sending || !enabled) return;
    SsHaptics.tick();
    onSend(t);
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(SsSpace.betweenItems, SsSpace.inGroup, SsSpace.inGroup, SsSpace.inGroup),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (attachments.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: SsSpace.inGroup),
                child: Wrap(
                  spacing: SsSpace.inGroup,
                  runSpacing: SsSpace.inGroup,
                  children: [
                    for (final a in attachments)
                      SsInputChip(a.name, icon: a.icon, onDeleted: sending ? null : a.onRemove),
                  ],
                ),
              ),
            _linha(context, c),
          ],
        ),
      ),
    );
  }

  Widget _linha(BuildContext context, SsColors c) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      ?leading,
      Expanded(
        child: TextField(
          controller: controller,
          enabled: enabled,
          minLines: 1,
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.send,
          onSubmitted: (_) => _enviar(),
          maxLength: maxLength,
          maxLengthEnforcement: MaxLengthEnforcement.enforced,
          // A contagem só aparece perto do limite (sem ocupar espaço antes).
          buildCounter: maxLength == null
              ? null
              : (context, {required currentLength, required isFocused, required maxLength}) =>
                    maxLength == null || currentLength < maxLength * .8
                    ? null
                    : Text(
                        '$currentLength/$maxLength',
                        style: AppTheme.number(
                          context,
                          size: AppType.caption,
                          color: currentLength >= maxLength ? c.dangerText : c.muted,
                        ),
                      ),
          decoration: InputDecoration(
            hintText: hint ?? SsStrings.of(context).chatHint,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: BorderSide(color: c.accent, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: SsSpace.standard, vertical: SsSpace.standard),
          ),
        ),
      ),
      const SizedBox(width: SsSpace.inGroup),
      ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final pode = enabled && _temConteudo && !sending;
          final mic = onMicHoldStart != null && (micState != SsMicState.idle || (!_temConteudo && !sending));
          if (mic) {
            return SsMicButton(
              key: const ValueKey('ss-chat-mic'),
              holdToTalk: true,
              compact: true,
              size: 44,
              state: micState,
              level: micLevel,
              onHoldStart: enabled ? onMicHoldStart : null,
              onHoldEnd: onMicHoldEnd,
              onHoldCancel: onMicHoldCancel,
            );
          }
          return Semantics(
            button: true,
            enabled: pode,
            label: SsStrings.of(context).send,
            child: ExcludeSemantics(
              child: Tooltip(
                message: sendTooltip ?? SsStrings.of(context).send,
                child: AnimatedScale(
                  scale: pode || reduceMotion(context) ? 1 : .9,
                  duration: SsMotion.fast,
                  curve: SsMotion.spring,
                  child: Material(
                    color: pode ? c.accent : c.field,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: pode ? _enviar : null,
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Center(
                          child: sending
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: c.muted),
                                )
                              : Icon(Icons.arrow_upward_rounded, color: pode ? AppColors.onDark : c.muted),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ],
  );
}

/// Anexo pendente no [SsChatInput] (vai na próxima mensagem).
class SsChatAttachment {
  const SsChatAttachment(this.name, {this.icon = Icons.attach_file, this.onRemove});
  final String name;
  final IconData icon;

  /// × do chip; nulo = sem ×.
  final VoidCallback? onRemove;
}
