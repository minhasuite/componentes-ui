// v1.16 · Novidades depois de entrar (par do Ss::NewsDialogComponent).
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../density.dart';
import '../motion_view.dart';
import '../space.dart';
import '../ss_button.dart';
import '../ss_card.dart';
import '../ss_net_image.dart';
import '../ss_strings.dart';

/// Uma novidade do modal. [id] é estável (o produto guarda o "visto" por ele).
class SsNewsItem {
  const SsNewsItem({
    required this.id,
    required this.title,
    this.text,
    this.date,
    this.imageUrl,
    this.image,
    this.onWatch,
  });

  final String id;
  final String title;

  /// Uma frase.
  final String? text;
  final DateTime? date;

  /// Capa do vídeo (16:9). [image] vence a URL (imagem com sessão, teste).
  final String? imageUrl;
  final ImageProvider? image;

  /// Abre o vídeo (o `video_url:` do web). Sem ele, sem o "Ver vídeo" e a capa não é tocável.
  final VoidCallback? onWatch;
}

/// Mostra o modal de novidades depois de entrar: até 3 itens (capa, data, título, uma frase e "Ver vídeo"),
/// "Ver todas as novidades" ([onSeeAll]) e "Fechar". [items] do mais novo para o mais antigo; o que passar de 3
/// soma em [more] ("E mais N novidades…"). Volta quando a pessoa fecha (Fechar, voltar ou toque fora): é a hora de
/// o app marcar como visto. Lista vazia não abre nada. Par do `Ss::NewsDialogComponent`.
///
/// ```dart
/// await showSsNewsDialog(context, items: itens, more: r.more, onSeeAll: () => launchUrl(Uri.parse(r.allUrl)));
/// await api.post('/news/seen');
/// ```
Future<void> showSsNewsDialog(
  BuildContext context, {
  required List<SsNewsItem> items,
  int more = 0,
  VoidCallback? onSeeAll,
  String? title,
  String? subtitle,
}) async {
  if (items.isEmpty) return;
  await showDialog<void>(
    context: context,
    animationStyle: SsOverlayMotion.dialog(context),
    builder: (_) => SsRouteScale(
      child: SsNewsDialog(items: items, more: more, onSeeAll: onSeeAll, title: title, subtitle: subtitle),
    ),
  );
}

/// Conteúdo de [showSsNewsDialog] (público para o catálogo e para testes). Fecha com `Navigator.pop`.
class SsNewsDialog extends StatelessWidget {
  const SsNewsDialog({super.key, required this.items, this.more = 0, this.onSeeAll, this.title, this.subtitle});

  static const max = 3;

  final List<SsNewsItem> items;
  final int more;
  final VoidCallback? onSeeAll;

  /// Padrão: [SsStrings.helpNews] ("Novidades").
  final String? title;

  /// Padrão: [SsStrings.newsDialogSubtitle].
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final s = SsStrings.of(context);
    final shown = items.take(max).toList();
    final rest = more + (items.length > max ? items.length - max : 0);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(d.cardPad, d.cardPad, d.cardPad, d.gap),
              child: Semantics(
                header: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title ?? s.helpNews,
                      style: TextStyle(fontSize: d.font(AppType.title), fontWeight: FontWeight.w800, color: c.ink),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle ?? s.newsDialogSubtitle,
                      style: TextStyle(fontSize: d.font(AppType.detail), color: c.muted),
                    ),
                  ],
                ),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: d.cardPad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < shown.length; i++) ...[
                      if (i > 0) SizedBox(height: d.gap - SsSpace.fine),
                      _Item(shown[i]),
                    ],
                    if (rest > 0) ...[
                      SizedBox(height: d.gap),
                      Text(
                        s.newsMore(rest),
                        style: TextStyle(fontSize: d.font(AppType.detail), color: c.muted),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(d.cardPad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SsButton(label: s.close, autofocus: true, onPressed: () => Navigator.of(context).pop()),
                  if (onSeeAll != null) ...[
                    SizedBox(height: d.gap - SsSpace.fine),
                    SsButton.ghost(label: s.newsSeeAll, icon: Icons.open_in_new_rounded, onPressed: onSeeAll),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item(this.item);

  final SsNewsItem item;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final s = SsStrings.of(context);
    final hasCover = item.image != null || (item.imageUrl?.isNotEmpty ?? false);
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (item.date != null)
          Text(
            s.formatDate(item.date!),
            style: AppTheme.number(context, size: d.font(AppType.caption), color: c.muted),
          ),
        Text(
          item.title,
          style: TextStyle(fontSize: d.font(AppType.body), fontWeight: FontWeight.w800, color: c.ink, height: 1.3),
        ),
        if (item.text?.isNotEmpty ?? false) ...[
          const SizedBox(height: 4),
          Text(
            item.text!,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: d.font(AppType.detail), color: c.ink2, height: 1.4),
          ),
        ],
        if (item.onWatch != null)
          // O rótulo alinha com o texto de cima (o botão de texto tem o respiro dele por dentro).
          Transform.translate(
            offset: Offset(-(d.padX - SsSpace.fine), 0),
            child: SsButton.text(
              label: s.newsWatch,
              icon: Icons.play_circle_outline_rounded,
              small: true,
              onPressed: item.onWatch,
            ),
          ),
      ],
    );
    // Letra grande (acima de 1,3x): a capa vai para cima do texto, na largura do cartão; senão, ao lado.
    final stacked = MediaQuery.textScalerOf(context).scale(10) > 13;
    return SsCard(
      soft: true,
      padding: const EdgeInsets.all(12),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (hasCover) ...[_Cover(item, expand: true), const SizedBox(height: 12)],
                body,
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (hasCover) ...[_Cover(item), const SizedBox(width: 12)],
                Expanded(child: body),
              ],
            ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover(this.item, {this.expand = false});

  final SsNewsItem item;

  /// Na largura toda (letra grande); senão, 112 px ao lado do texto.
  final bool expand;

  static const width = 112.0;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final image = SsNetImage(
      item.imageUrl,
      image: item.image,
      width: expand ? null : width,
      height: expand ? null : width * 9 / 16,
      aspectRatio: 16 / 9,
      radius: 10,
    );
    final stack = Stack(
      fit: StackFit.expand,
      children: [
        image,
        if (item.onWatch != null)
          Center(
            child: DecoratedBox(
              decoration: BoxDecoration(color: c.ink.withValues(alpha: .62), shape: BoxShape.circle),
              child: Padding(
                padding: const EdgeInsets.all(SsSpace.inGroup),
                child: Icon(Icons.play_arrow_rounded, size: 20, color: c.page),
              ),
            ),
          ),
      ],
    );
    final cover = expand
        ? AspectRatio(aspectRatio: 16 / 9, child: stack)
        : SizedBox(width: width, height: width * 9 / 16, child: stack);
    // A capa também toca o vídeo, mas fica fora do leitor de tela (o "Ver vídeo" é o alvo).
    return ExcludeSemantics(
      child: item.onWatch == null ? cover : GestureDetector(onTap: item.onWatch, child: cover),
    );
  }
}
