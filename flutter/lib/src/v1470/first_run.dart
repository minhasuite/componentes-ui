// v1.47 · Primeira abertura única dos apps: novidades do portal → "O que mudou" → passeio.
import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../ss_sheet.dart';
import '../ss_strings.dart';
import '../v1160/news_dialog.dart';
import '../v19/paridade_app/comum.dart';
import '../v19/paridade_app/tour.dart';
import '../v19/paridade_app/whats_new.dart';

/// O que o modal de novidades do portal mostra (a resposta de `GET /news` já convertida). [items] do mais novo
/// para o mais antigo; o modal mostra até 3 e [more] vira "E mais N". [onSeeAll] abre "Ver todas as novidades".
class SsFirstRunFeed {
  const SsFirstRunFeed({this.items = const [], this.more = 0, this.onSeeAll});

  /// Nada a mostrar (o que o app devolve em erro, se preferir não lançar).
  static const empty = SsFirstRunFeed();

  final List<SsNewsItem> items;
  final int more;
  final VoidCallback? onSeeAll;
}

/// A rotina única da primeira abertura dos apps da suíte. Ordem fixa, uma etapa de cada vez (nunca uma por cima
/// da outra), cada uma pulada em silêncio quando não tem o que mostrar:
///
/// 1. **Novidades do portal** ([showSsNewsDialog]): só com [news] (o app passa o Future só quando a pessoa acabou
///    de entrar; nulo = abriu com a sessão salva). Espera até [newsTimeout]; erro, tempo esgotado ou lista vazia
///    pulam. Marca como visto ([markNewsSeen], o `POST /news/seen` do app) **uma vez só**: no primeiro "Ver vídeo"
///    ou "Ver todas as novidades", ou ao fechar; depois chama [onNewsSeen] (a Ajuda atualiza o selo). Falha ao
///    marcar é silenciosa.
/// 2. **O que mudou** (folha com [SsWhatsNewList]): só os [whatsNew] fora de `ss-whats-new:<whatsNewId>`; grava
///    todos os ids como vistos antes de abrir (como o [SsWhatsNew]).
/// 3. **Passeio**: se `ss-tour:<tourId>` não é `"1"`. Espera o quadro assentar ([settle]) e abre pela [tour]
///    (`GlobalKey<SsTourState>` do [SsTour] da tela) ou pelos passos de [tourSteps] ([SsTour.show]); grava `"1"`
///    ao concluir ou pular.
///
/// [canShow] é conferido antes de cada etapa (falso pula a etapa sem marcar nada como visto): é onde o app põe as
/// guardas dele (só na tela inicial, sem rota por cima, sem a tela larga…). Termina quando a última etapa fecha.
///
/// ```dart
/// SsFirstRun.run(
///   context,
///   store: seenStore,
///   news: acabouDeEntrar ? repo.unseen().then(toFeed) : null,
///   markNewsSeen: repo.markSeen,
///   onNewsSeen: () => ref.invalidate(portalProvider),
///   whatsNew: whatsNewItems,
///   whatsNewId: 'meu-financeiro',
///   tourId: 'meu-financeiro-casca-v19',
///   tourSteps: () => passos,
///   canShow: () => mounted,
/// );
/// ```
class SsFirstRun {
  SsFirstRun._();

  /// Prazo padrão para o feed do modal chegar.
  static const newsTimeout = Duration(seconds: 4);

  /// Espera padrão antes do passeio (a tela inicial terminar de montar os alvos).
  static const settle = Duration(milliseconds: 600);

  /// Ver [SsFirstRun].
  static Future<void> run(
    BuildContext context, {
    required SsSeenStore store,
    Future<SsFirstRunFeed>? news,
    Future<void> Function()? markNewsSeen,
    VoidCallback? onNewsSeen,
    List<SsWhatsNewItem> whatsNew = const [],
    String? whatsNewId,
    String? whatsNewTitle,
    IconData whatsNewIcon = Icons.auto_awesome_outlined,
    String? tourId,
    GlobalKey<SsTourState>? tour,
    List<SsTourStep> Function()? tourSteps,
    bool Function()? canShow,
    Duration newsTimeout = SsFirstRun.newsTimeout,
    Duration settle = SsFirstRun.settle,
  }) async {
    bool ok() => context.mounted && (canShow?.call() ?? true);
    {
      // 1. Modal de novidades do portal.
      if (news != null) {
        SsFirstRunFeed feed;
        try {
          feed = await news.timeout(newsTimeout);
        } catch (_) {
          feed = SsFirstRunFeed.empty;
        }
        if (feed.items.isNotEmpty && context.mounted && ok()) {
          await _news(context, feed, markNewsSeen, onNewsSeen);
        }
      }

      // 2. O que mudou nesta versão do app.
      if (whatsNewId != null && whatsNew.isNotEmpty && context.mounted) {
        final seen = await SsWhatsNew.seenIds(store, whatsNewId);
        if (whatsNew.any((i) => !seen.contains(i.id)) && ok()) {
          await store.write(SsWhatsNew.keyFor(whatsNewId), jsonEncode([for (final i in whatsNew) i.id]));
          if (context.mounted) {
            await showSsSheet<void>(
              context,
              title: whatsNewTitle ?? SsStrings.of(context).helpNews,
              icon: whatsNewIcon,
              child: SsWhatsNewList(items: whatsNew, seen: seen),
            );
          }
        }
      }

      // 3. Passeio.
      if (tourId != null && (tour != null || tourSteps != null) && context.mounted) {
        if (await store.read(SsTour.keyFor(tourId)) == '1') return;
        if (settle > Duration.zero) await Future<void>.delayed(settle);
        await WidgetsBinding.instance.endOfFrame;
        if (!context.mounted || !ok()) return;
        final state = tour?.currentState;
        if (state != null) {
          await state.start();
        } else if (tourSteps != null) {
          await SsTour.show(context, steps: tourSteps());
        } else {
          return; // o SsTour ainda não está na tela: fica para a próxima abertura
        }
        await store.write(SsTour.keyFor(tourId), '1');
      }
    }
  }

  static Future<void> _news(
    BuildContext context,
    SsFirstRunFeed feed,
    Future<void> Function()? markNewsSeen,
    VoidCallback? onNewsSeen,
  ) async {
    var marked = false;
    void seen() {
      if (marked) return;
      marked = true;
      final mark = markNewsSeen;
      if (mark == null) {
        onNewsSeen?.call();
        return;
      }
      unawaited(Future<void>.sync(mark).then((_) => onNewsSeen?.call()).catchError((Object _) {}));
    }

    VoidCallback? wrap(VoidCallback? open) => open == null
        ? null
        : () {
            seen();
            open();
          };

    await showSsNewsDialog(
      context,
      items: [
        for (final n in feed.items)
          SsNewsItem(
            id: n.id,
            title: n.title,
            text: n.text,
            date: n.date,
            imageUrl: n.imageUrl,
            image: n.image,
            onWatch: wrap(n.onWatch),
          ),
      ],
      more: feed.more,
      onSeeAll: wrap(feed.onSeeAll),
    );
    seen();
  }
}
