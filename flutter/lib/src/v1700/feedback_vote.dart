// v1.70.0 (meu-gestor#205): o voto "Útil / Não útil" num aviso da IA (insight, sugestão, relatório). Par do
// Ss::FeedbackVoteComponent da gem (.ss-feedback-vote).
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../density.dart';
import '../motion.dart';
import '../ss_button.dart';
import '../v10/tela_barra.dart' show SsSpinner;
import 'strings.dart';

/// O par de botões "Útil / Não útil" (polegar para cima e para baixo, sempre com o rótulo em texto), com a pergunta
/// opcional antes ([question], padrão "Este aviso ajudou?"; `''` tira a pergunta visível, que continua como nome do
/// grupo no leitor de tela).
///
/// [value] é o voto atual ([useful] = `'util'`, [notUseful] = `'nao_util'` ou nulo); [onVote] recebe o valor tocado e
/// devolve quando o produto terminou de gravar. O widget cuida dos estados:
/// - **marcado**: o botão do voto atual fica na cor da marca, com o polegar cheio e `Semantics(selected: true)`.
///   Tocar de novo no mesmo voto não faz nada; tocar no outro troca o voto (chama [onVote] com o outro valor).
/// - **enviando**: enquanto o [onVote] não volta, os dois botões ficam desligados e o tocado mostra o carregando no
///   lugar do polegar (sem duplo envio).
/// - **erro**: se o [onVote] lançar, a linha "Não deu para enviar seu voto." com "Tentar de novo", que repete o
///   último voto. O voto marcado continua o de antes.
///
/// Depois de um envio que deu certo o voto fica marcado mesmo que o pai ainda não tenha trocado o [value]; quando o
/// [value] muda, ele manda. [enabled] `false` desliga os dois botões (o voto marcado continua visível).
///
/// Rótulos: [usefulLabel], [notUsefulLabel] e [question] ganham dos textos do idioma ([SsFeedbackStrings]).
class SsFeedbackVote extends StatefulWidget {
  const SsFeedbackVote({
    super.key,
    this.value,
    required this.onVote,
    this.question,
    this.usefulLabel,
    this.notUsefulLabel,
    this.enabled = true,
  });

  /// O valor do voto "Útil" (o mesmo `value=util` do form do web).
  static const useful = 'util';

  /// O valor do voto "Não útil" (`value=nao_util` no web).
  static const notUseful = 'nao_util';

  final String? value;
  final Future<void> Function(String value) onVote;
  final String? question;
  final String? usefulLabel;
  final String? notUsefulLabel;
  final bool enabled;

  @override
  State<SsFeedbackVote> createState() => SsFeedbackVoteState();
}

/// O estado do [SsFeedbackVote]. [vote] faz o mesmo que tocar no botão (o catálogo e o teste usam).
class SsFeedbackVoteState extends State<SsFeedbackVote> {
  String? _confirmed;
  bool _hasConfirmed = false;
  String? _sending;
  String? _failed;

  /// O voto marcado: o último que deu certo aqui ou, sem ele, o [SsFeedbackVote.value].
  String? get current => _hasConfirmed ? _confirmed : widget.value;

  /// O valor em envio (nulo fora do envio).
  String? get sending => _sending;

  /// O valor cujo envio falhou (nulo sem erro).
  String? get failed => _failed;

  @override
  void didUpdateWidget(SsFeedbackVote oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) _hasConfirmed = false;
  }

  /// Vota [value]: não faz nada desligado, durante um envio ou no voto que já está marcado.
  Future<void> vote(String value) async {
    if (!widget.enabled || _sending != null || value == current) return;
    setState(() {
      _sending = value;
      _failed = null;
    });
    try {
      await widget.onVote(value);
      if (!mounted) return;
      setState(() {
        _sending = null;
        _confirmed = value;
        _hasConfirmed = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _sending = null;
        _failed = value;
      });
    }
  }

  /// Repete o voto que falhou.
  Future<void> retry() async {
    final v = _failed;
    if (v != null) await vote(v);
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final s = SsFeedbackStrings.of(context);
    final pergunta = widget.question ?? s.question;
    final livre = widget.enabled && _sending == null;

    final botoes = Wrap(
      spacing: d.space(8),
      runSpacing: d.space(8),
      children: [
        _VoteButton(
          label: widget.usefulLabel ?? s.useful,
          icon: Icons.thumb_up_outlined,
          iconSelected: Icons.thumb_up_rounded,
          selected: current == SsFeedbackVote.useful,
          sending: _sending == SsFeedbackVote.useful,
          sendingLabel: s.sending,
          onTap: livre ? () => vote(SsFeedbackVote.useful) : null,
        ),
        _VoteButton(
          label: widget.notUsefulLabel ?? s.notUseful,
          icon: Icons.thumb_down_outlined,
          iconSelected: Icons.thumb_down_rounded,
          selected: current == SsFeedbackVote.notUseful,
          sending: _sending == SsFeedbackVote.notUseful,
          sendingLabel: s.sending,
          onTap: livre ? () => vote(SsFeedbackVote.notUseful) : null,
        ),
      ],
    );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: pergunta.isEmpty ? s.question : pergunta,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: d.space(12),
            runSpacing: d.space(8),
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (pergunta.isNotEmpty)
                ExcludeSemantics(
                  child: Text(
                    pergunta,
                    style: TextStyle(fontSize: d.font(AppType.detail), fontWeight: FontWeight.w600, color: c.ink2),
                  ),
                ),
              botoes,
            ],
          ),
          if (_failed != null) ...[
            SizedBox(height: d.space(8)),
            Wrap(
              spacing: d.space(8),
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.error_outline_rounded, size: 16, color: c.dangerText),
                      SizedBox(width: d.space(6)),
                      Flexible(
                        child: Text(
                          s.error,
                          style: TextStyle(fontSize: d.font(AppType.detail), color: c.dangerText),
                        ),
                      ),
                    ],
                  ),
                ),
                SsButton.text(
                  label: s.retry,
                  icon: Icons.refresh_rounded,
                  small: true,
                  onPressed: widget.enabled ? retry : null,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Um botão do voto: pílula com o polegar e o rótulo; marcado na cor da marca com o polegar cheio.
class _VoteButton extends StatelessWidget {
  const _VoteButton({
    required this.label,
    required this.icon,
    required this.iconSelected,
    required this.selected,
    required this.sending,
    required this.sendingLabel,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData iconSelected;
  final bool selected;
  final bool sending;
  final String sendingLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final enabled = onTap != null;
    final fg = selected || sending ? c.accentText : c.ink2;
    final bg = selected ? c.accentSoft : c.field;
    final borda = selected ? c.accent : c.line;
    final radius = BorderRadius.circular(999);
    final tamIcone = d.iconSize - 2;

    final marca = sending
        ? SsSpinner(size: tamIcone, strokeWidth: 2, color: fg, semanticsLabel: sendingLabel)
        : Icon(selected ? iconSelected : icon, size: tamIcone, color: fg);

    return SsTapTarget(
      semantics: true,
      minSize: Size(d.minTarget, d.minTarget),
      child: Semantics(
        container: true,
        button: true,
        selected: selected,
        enabled: enabled,
        child: SsPressable(
          enabled: enabled,
          child: Opacity(
            // Desligado apaga; o tocado que está enviando fica inteiro (o carregando é o sinal).
            opacity: enabled || sending ? 1 : .5,
            child: Container(
              height: d.controlHeightSmall,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: radius,
                border: Border.all(color: borda),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: radius,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: d.space(14)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        marca,
                        SizedBox(width: d.space(6)),
                        Text(
                          label,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: d.font(AppType.detail),
                            fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                            color: fg,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
