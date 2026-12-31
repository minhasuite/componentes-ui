// v1.115.0: o aviso na tela da TV (minha-automacao-app#30): legível a 3 m, por cima do que está passando.
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../density.dart';
import '../ss_badge.dart';
import '../ss_button.dart';
import '../ss_strings.dart';

/// v1.118.0: um botão do [SsTvNotice] (resposta do aviso pelo controle da TV, minha-automacao-app#40).
@immutable
class SsTvNoticeAction {
  const SsTvNoticeAction({
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.danger = false,
  });

  final String label;

  /// O OK no botão. Enquanto algum botão do aviso está [loading], o OK em qualquer um é ignorado.
  final VoidCallback onPressed;
  final IconData? icon;

  /// Enviando: o botão gira e os outros ignoram o OK.
  final bool loading;

  /// Botão vermelho (o comando de risco).
  final bool danger;
}

/// Nível do [SsTvNotice]: o mesmo `priority` dos avisos (normal, importante, crítico).
enum SsTvNoticeLevel { normal, high, critical }

/// Aviso na tela da TV (10 pés): título e texto grandes, ícone e borda no tom do nível, imagem opcional
/// (quadro da câmera) e, conforme o nível:
///
/// - **normal e importante** ([display] não nulo): barra que esvazia no tempo de exibição e [onTimeout] no fim.
///   Não pega foco (a janela por cima não tira o controle do que está passando).
/// - **crítico** ([onAcknowledge]): fica até o OK no botão "Ciente" (com foco ao abrir e o anel do D-pad do
///   [SsButton]); [busy] enquanto envia; [error] mostra o erro em cima do botão, que passa a "Tentar de novo".
///   A dica embaixo lembra que o Voltar esconde sem dar ciência.
///
/// v1.118.0, **vários botões** ([actions], minha-automacao-app#40): o foco começa no primeiro (com o anel do D-pad do
/// [SsButton]), as setas andam entre eles e o OK aciona; enquanto um está carregando, o OK nos outros é ignorado e,
/// ao terminar, o foco volta ao botão que tinha. [error] aparece em cima dos botões (com [errorIcon]) e [note] é uma
/// linha neutra (ex. "Respondido: Abrir, por Ana"). Com [actions], [onAcknowledge] não é usado. A confirmação de um
/// botão de risco é o [SsTvConfirm], que quem chama põe no lugar do aviso. Sem botões, o [error] aparece sozinho.
///
/// `SsTvNotice(title: 'Campainha', body: 'Alguém no portão', display: Duration(seconds: 8), onTimeout: sumir)`
/// `SsTvNotice(title: 'Fumaça na cozinha', level: SsTvNoticeLevel.critical, onAcknowledge: ciente)`
class SsTvNotice extends StatefulWidget {
  const SsTvNotice({
    super.key,
    required this.title,
    this.body,
    this.level = SsTvNoticeLevel.normal,
    this.icon,
    this.image,
    this.time,
    this.display,
    this.onTimeout,
    this.onAcknowledge,
    this.acknowledgeLabel,
    this.busy = false,
    this.error,
    this.width = 560,
    this.actions,
    this.errorIcon,
    this.note,
  });

  final String title;
  final String? body;
  final SsTvNoticeLevel level;

  /// Padrão: um por nível (sino, alerta, erro).
  final IconData? icon;

  /// Quadro da câmera ou foto do aviso, 16:9 embaixo do texto.
  final Widget? image;

  /// Hora já formatada ("19:42").
  final String? time;

  /// Tempo na tela (o `display_s` do servidor). Nulo: sem barra e sem [onTimeout].
  final Duration? display;
  final VoidCallback? onTimeout;

  /// Crítico: o OK no botão. Nulo: sem botão.
  final VoidCallback? onAcknowledge;

  /// Padrão: [SsStrings.tvAcknowledge] ("Ciente").
  final String? acknowledgeLabel;
  final bool busy;

  /// Falha ao dar ciência (sem rede): a frase aparece em cima do botão.
  final String? error;

  /// Largura máxima do cartão em dp (a tela da TV tem 960 dp).
  final double width;

  /// v1.118.0: os botões do aviso (o primeiro cheio, os outros fantasma, [SsTvNoticeAction.danger] vermelho).
  /// Nulo ou vazio: o [onAcknowledge] de antes.
  final List<SsTvNoticeAction>? actions;

  /// v1.118.0: o ícone do [error] (padrão: sem rede). Ex.: `Icons.lock_outline_rounded` no "Sem permissão".
  final IconData? errorIcon;

  /// v1.118.0: uma linha neutra em cima dos botões (ou no lugar deles), ex. quem já respondeu.
  final String? note;

  @override
  State<SsTvNotice> createState() => _SsTvNoticeState();
}

class _SsTvNoticeState extends State<SsTvNotice> with SingleTickerProviderStateMixin {
  AnimationController? _clock;
  final _nodes = <FocusNode>[];

  /// O botão que tinha o foco quando o envio começou (o carregando tira o foco dele).
  int? _lastFocused;

  List<SsTvNoticeAction> get _actions => widget.actions ?? const [];
  bool get _busy => _actions.any((a) => a.loading);

  void _syncNodes() {
    while (_nodes.length < _actions.length) {
      _nodes.add(FocusNode(debugLabel: 'ss-tv-notice-${_nodes.length}'));
    }
    while (_nodes.length > _actions.length) {
      _nodes.removeLast().dispose();
    }
  }

  @override
  void initState() {
    super.initState();
    _syncNodes();
    _start();
  }

  @override
  void didUpdateWidget(SsTvNotice old) {
    super.didUpdateWidget(old);
    // O reenvio do mesmo aviso (mesma tag) recomeça a contagem.
    if (old.display != widget.display || old.title != widget.title || old.body != widget.body) _start();
    final wasBusy = (old.actions ?? const []).any((a) => a.loading);
    if (!wasBusy && _busy) {
      final i = _nodes.indexWhere((n) => n.hasFocus);
      if (i >= 0) _lastFocused = i;
    }
    _syncNodes();
    // Terminou de enviar: o foco volta ao botão que tinha (o carregando o tirou).
    if (wasBusy && !_busy && _nodes.isNotEmpty) {
      final i = (_lastFocused ?? 0).clamp(0, _nodes.length - 1);
      _lastFocused = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_nodes.any((n) => n.hasFocus)) _nodes[i].requestFocus();
      });
    }
  }

  void _press(int i) {
    if (_busy) return; // um envio por vez: o segundo OK não faz nada
    _lastFocused = i;
    _actions[i].onPressed();
  }

  void _start() {
    _clock?.dispose();
    _clock = null;
    final d = widget.display;
    if (d == null || d <= Duration.zero) return;
    _clock = AnimationController(vsync: this, duration: d)
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) widget.onTimeout?.call();
      })
      ..forward();
  }

  @override
  void dispose() {
    _clock?.dispose();
    for (final n in _nodes) {
      n.dispose();
    }
    super.dispose();
  }

  SsTone get _tone => switch (widget.level) {
    SsTvNoticeLevel.normal => SsTone.info,
    SsTvNoticeLevel.high => SsTone.warning,
    SsTvNoticeLevel.critical => SsTone.danger,
  };

  IconData get _icon =>
      widget.icon ??
      switch (widget.level) {
        SsTvNoticeLevel.normal => Icons.notifications_none_rounded,
        SsTvNoticeLevel.high => Icons.warning_amber_rounded,
        SsTvNoticeLevel.critical => Icons.error_outline_rounded,
      };

  Widget _actionButton(int i, SsTvNoticeAction a) {
    final busy = _busy;
    final variant = a.danger
        ? SsButtonVariant.danger
        : i == 0
        ? SsButtonVariant.primary
        : SsButtonVariant.ghost;
    return SsButton(
      label: a.label,
      icon: a.icon,
      variant: variant,
      loading: a.loading,
      // Enquanto envia, os outros botões não aceitam OK (e ficam com o foco, sem desligar).
      onPressed: () => _press(i),
      expand: false,
      autofocus: i == 0 && !busy,
      focusNode: _nodes[i],
    );
  }

  Widget _error(BuildContext context, String error) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    return Padding(
      padding: EdgeInsets.only(top: d.space(16)),
      child: Semantics(
        liveRegion: true,
        child: Row(
          children: [
            Icon(widget.errorIcon ?? Icons.wifi_off_rounded, color: c.dangerText, size: 24),
            SizedBox(width: d.space(8)),
            Expanded(
              child: Text(
                error,
                style: TextStyle(color: c.dangerText, fontSize: d.font(AppType.title), fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final s = SsStrings.of(context);
    final t = _tone.colors(context);
    final critical = widget.level == SsTvNoticeLevel.critical;
    _syncNodes();
    final pad = d.space(24);
    final error = widget.error;
    final clock = _clock;

    final content = Padding(
      padding: EdgeInsets.all(pad),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(d.radiusField)),
            child: Icon(_icon, color: t.text, size: 32),
          ),
          SizedBox(width: d.space(16)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: c.ink,
                          fontWeight: FontWeight.w800,
                          fontSize: d.font(AppType.screenTitle),
                          height: AppType.tight,
                        ),
                      ),
                    ),
                    if (widget.time != null)
                      Padding(
                        padding: EdgeInsets.only(left: d.space(16), top: 4),
                        child: Text(
                          widget.time!,
                          style: AppTheme.number(context, size: d.font(AppType.title), color: c.muted),
                        ),
                      ),
                  ],
                ),
                if ((widget.body ?? '').isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: d.space(8)),
                    child: Text(
                      widget.body!,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: c.ink2, fontSize: d.font(AppType.title), height: AppType.snug),
                    ),
                  ),
                if (widget.image != null)
                  Padding(
                    padding: EdgeInsets.only(top: d.space(16)),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.thumb),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 220),
                        child: AspectRatio(aspectRatio: 16 / 9, child: widget.image),
                      ),
                    ),
                  ),
                // Sem botões (ex. depois de um "Sem permissão"): o erro sozinho.
                if (_actions.isEmpty && widget.onAcknowledge == null && error != null) _error(context, error),
                if (widget.note != null && widget.note!.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: d.space(16)),
                    child: Semantics(
                      liveRegion: true,
                      child: Row(
                        children: [
                          Icon(Icons.info_outline_rounded, color: c.ink2, size: 24),
                          SizedBox(width: d.space(8)),
                          Expanded(
                            child: Text(
                              widget.note!,
                              style: TextStyle(
                                color: c.ink,
                                fontSize: d.font(AppType.title),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (_actions.isNotEmpty) ...[
                  if (error != null) _error(context, error),
                  Padding(
                    padding: EdgeInsets.only(top: d.space(16)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Uma linha: as setas esquerda/direita andam entre os botões.
                        Wrap(
                          spacing: d.space(12),
                          runSpacing: d.space(12),
                          children: [for (final (i, a) in _actions.indexed) _actionButton(i, a)],
                        ),
                        SizedBox(height: d.space(8)),
                        Text(
                          s.tvActionsHint,
                          style: TextStyle(color: c.muted, fontSize: d.font(AppType.body)),
                        ),
                      ],
                    ),
                  ),
                ] else if (widget.onAcknowledge != null) ...[
                  if (error != null)
                    Padding(
                      padding: EdgeInsets.only(top: d.space(16)),
                      child: Semantics(
                        liveRegion: true,
                        child: Row(
                          children: [
                            Icon(widget.errorIcon ?? Icons.wifi_off_rounded, color: c.dangerText, size: 24),
                            SizedBox(width: d.space(8)),
                            Expanded(
                              child: Text(
                                error,
                                style: TextStyle(
                                  color: c.dangerText,
                                  fontSize: d.font(AppType.title),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Padding(
                    padding: EdgeInsets.only(top: d.space(16)),
                    child: Wrap(
                      spacing: d.space(16),
                      runSpacing: d.space(8),
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SsButton(
                          label: error != null ? s.retry : (widget.acknowledgeLabel ?? s.tvAcknowledge),
                          icon: error != null ? Icons.refresh_rounded : Icons.check_rounded,
                          onPressed: widget.busy ? null : widget.onAcknowledge,
                          loading: widget.busy,
                          expand: false,
                          autofocus: true,
                        ),
                        Text(
                          s.tvBackHint,
                          style: TextStyle(color: c.muted, fontSize: d.font(AppType.body)),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    return Semantics(
      container: true,
      liveRegion: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.width),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(d.radiusCard + 4),
            border: Border.all(color: critical ? t.solid : c.line, width: critical ? 3 : 1),
            boxShadow: c.tintedShadow(t.solid, strength: 1.5),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(d.radiusCard + 3),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                content,
                if (clock != null && !critical)
                  AnimatedBuilder(
                    animation: clock,
                    builder: (_, _) => Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: 1 - clock.value,
                        child: Container(height: 6, color: t.solid),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
