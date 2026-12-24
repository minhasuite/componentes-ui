// v1.115.0: o aviso na tela da TV (minha-automacao-app#30): legível a 3 m, por cima do que está passando.
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../density.dart';
import '../ss_badge.dart';
import '../ss_button.dart';
import '../ss_strings.dart';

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

  @override
  State<SsTvNotice> createState() => _SsTvNoticeState();
}

class _SsTvNoticeState extends State<SsTvNotice> with SingleTickerProviderStateMixin {
  AnimationController? _clock;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(SsTvNotice old) {
    super.didUpdateWidget(old);
    // O reenvio do mesmo aviso (mesma tag) recomeça a contagem.
    if (old.display != widget.display || old.title != widget.title || old.body != widget.body) _start();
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

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final s = SsStrings.of(context);
    final t = _tone.colors(context);
    final critical = widget.level == SsTvNoticeLevel.critical;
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
                          style: AppTheme.number(context, size: d.font(AppType.lg), color: c.muted),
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
                      style: TextStyle(color: c.ink2, fontSize: d.font(AppType.headerTitle), height: AppType.snug),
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
                if (widget.onAcknowledge != null) ...[
                  if (error != null)
                    Padding(
                      padding: EdgeInsets.only(top: d.space(16)),
                      child: Semantics(
                        liveRegion: true,
                        child: Row(
                          children: [
                            Icon(Icons.wifi_off_rounded, color: c.dangerText, size: 24),
                            SizedBox(width: d.space(8)),
                            Expanded(
                              child: Text(
                                error,
                                style: TextStyle(
                                  color: c.dangerText,
                                  fontSize: d.font(AppType.lg),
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
                          style: TextStyle(color: c.muted, fontSize: d.font(AppType.md)),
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
