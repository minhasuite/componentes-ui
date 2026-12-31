// v1.123.0: hierarquia da tela inicial (ui-design 4b, minhasuite/issues#438).
//
// - [SsHeroSlot]: a marca do herói (sem efeito visual) que o teste da tela inicial acha.
// - [SsFabScaffold]/[SsFabScope]: o respiro do botão flutuante dado pelo pacote, sem padding fixo no produto.
// - [SsAttentionLine]: a linha que resume os avisos ("3 coisas pedem atenção ›") e a folha com a lista.
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../density.dart';
import '../motion.dart';
import '../space.dart';
import '../ss_badge.dart' show SsTone;
import '../ss_button.dart';
import '../ss_sheet.dart';
import '../ss_strings.dart';

/// Marca do herói da tela (o número ou a coisa principal: resultado do mês, próxima viagem). Não desenha nada:
/// devolve o [child] como está. Serve para o `ssHomeScreenCheck` (de `package:componentes_ui/testing.dart`)
/// conferir que o primeiro bloco depois do cabeçalho é o herói (ui-design 4b).
///
/// ```dart
/// SsHeroSlot(child: SsAuroraCard(child: ...))
/// ```
class SsHeroSlot extends StatelessWidget {
  const SsHeroSlot({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Quem está de pé dentro de um [SsFabScope] (o [SsFab] se registra sozinho).
class _SsFabPresence extends ChangeNotifier {
  int _count = 0;
  double _clearance = 0;
  bool _pending = false;
  bool _disposed = false;

  double get clearance => _count > 0 ? _clearance : 0;

  void add(double clearance) {
    _count++;
    _clearance = clearance;
    _changed();
  }

  void update(double clearance) {
    if (clearance == _clearance) return;
    _clearance = clearance;
    _changed();
  }

  void remove() {
    _count--;
    _changed();
  }

  // O botão monta junto com o corpo (no mesmo quadro): avisar no fim do quadro evita marcar sujo quem já montou.
  void _changed() {
    if (_pending) return;
    _pending = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _pending = false;
      if (!_disposed) notifyListeners();
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class _SsFabInherited extends InheritedNotifier<_SsFabPresence> {
  const _SsFabInherited({required _SsFabPresence presence, required super.child}) : super(notifier: presence);
}

/// Dentro dele, o respiro já foi dado por quem rola (o [SsScreenHeader]): o `safeListPadding` não soma de novo.
class _SsFabConsumed extends InheritedWidget {
  const _SsFabConsumed({required super.child});

  @override
  bool updateShouldNotify(_SsFabConsumed oldWidget) => false;
}

/// v1.123.0 (ui-design 4b): escopo de tela com botão flutuante. O [SsFab] de dentro se registra, e o fim da
/// rolagem do [SsScreenHeader] (e das listas com `safeListPadding`) sobe pelo [SsFab.clearance] sem o produto
/// somar nada. Sem o botão na tela (quem só lê, seleção ativa), o respiro some.
///
/// Opcional: tela fora do escopo continua como antes. Prefira o [SsFabScaffold], que já monta o escopo em volta
/// do `Scaffold`.
class SsFabScope extends StatefulWidget {
  const SsFabScope({super.key, required this.child});

  final Widget child;

  /// O respiro do botão para este ponto da árvore: 0 fora do escopo, sem o botão na tela ou onde quem rola já deu o
  /// respiro (dentro do [SsScreenHeader]). Reconstrói quem chama quando o botão aparece ou some.
  static double clearanceOf(BuildContext context) {
    final presence = context.dependOnInheritedWidgetOfExactType<_SsFabInherited>()?.notifier;
    if (presence == null) return 0;
    if (context.getInheritedWidgetOfExactType<_SsFabConsumed>() != null) return 0;
    return presence.clearance;
  }

  /// Se há um escopo acima (sem depender dele).
  static bool isIn(BuildContext context) => context.getInheritedWidgetOfExactType<_SsFabInherited>() != null;

  /// Para quem monta a rolagem (o [SsScreenHeader]): o fim da rolagem com o respiro do botão (uma fatia vazia da
  /// altura do respiro), ou nulo fora do escopo. Os filhos de [child] passam a ver o respiro como já dado.
  static Widget? sliverEnd(BuildContext context) => isIn(context) ? const _SsFabClearanceSliver() : null;

  /// Marca a rolagem que já recebeu o [sliverEnd]: o `safeListPadding` de dentro não soma de novo.
  static Widget consumed({required Widget child}) => _SsFabConsumed(child: child);

  @override
  State<SsFabScope> createState() => _SsFabScopeState();
}

class _SsFabScopeState extends State<SsFabScope> {
  final _presence = _SsFabPresence();

  @override
  void dispose() {
    _presence.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _SsFabInherited(presence: _presence, child: widget.child);
}

/// Uso interno do [SsFab]: registra o botão no [SsFabScope] enquanto ele está montado.
class SsFabRegistration extends StatefulWidget {
  const SsFabRegistration({super.key, required this.clearance, required this.child});

  final double clearance;
  final Widget child;

  @override
  State<SsFabRegistration> createState() => _SsFabRegistrationState();
}

class _SsFabRegistrationState extends State<SsFabRegistration> {
  _SsFabPresence? _presence;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = context.getInheritedWidgetOfExactType<_SsFabInherited>()?.notifier;
    if (p == _presence) return;
    _presence?.remove();
    _presence = p?..add(widget.clearance);
  }

  @override
  void didUpdateWidget(SsFabRegistration oldWidget) {
    super.didUpdateWidget(oldWidget);
    _presence?.update(widget.clearance);
  }

  @override
  void dispose() {
    _presence?.remove();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _SsFabClearanceSliver extends StatelessWidget {
  const _SsFabClearanceSliver();

  @override
  Widget build(BuildContext context) {
    final presence = context.dependOnInheritedWidgetOfExactType<_SsFabInherited>()?.notifier;
    return SliverToBoxAdapter(child: SizedBox(height: presence?.clearance ?? 0));
  }
}

/// v1.123.0 (ui-design 4b): o `Scaffold` da tela com botão flutuante, com o [SsFabScope] em volta. O fim da
/// rolagem do [SsScreenHeader] e das listas com `safeListPadding` ganha o respiro do botão sozinho; tire o
/// padding fixo de baixo (96, 112, 128) da tela.
///
/// ```dart
/// SsFabScaffold(
///   floatingActionButton: SsFab(icon: Icons.add, tooltip: 'Novo', onPressed: novo),
///   body: SsScreenHeader(title: 'Início', slivers: [...]),
/// )
/// ```
class SsFabScaffold extends StatelessWidget {
  const SsFabScaffold({
    super.key,
    required this.body,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.backgroundColor,
    this.resizeToAvoidBottomInset,
  });

  final Widget body;

  /// O [SsFab] (ou quem o monte, como um `Consumer` que devolve `SizedBox.shrink()` para quem só lê).
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final Color? backgroundColor;
  final bool? resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) => SsFabScope(
    child: Scaffold(
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
      backgroundColor: backgroundColor,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      body: body,
    ),
  );
}

/// Um botão do aviso na folha do [SsAttentionLine]. A folha fecha antes de chamar [onPressed].
class SsAttentionAction {
  const SsAttentionAction(this.label, this.onPressed, {this.primary = false});

  final String label;
  final VoidCallback onPressed;

  /// Botão cheio (a ação principal do aviso); senão, o contorno.
  final bool primary;
}

/// Um aviso do [SsAttentionLine]: título curto, detalhe opcional, o tom (perigo, atenção, sucesso, informação) e
/// o que fazer com ele: o toque ([onTap]) e/ou os botões ([actions]).
class SsAttentionItem {
  const SsAttentionItem({
    required this.title,
    this.subtitle,
    this.tone = SsTone.warning,
    this.icon,
    this.onTap,
    this.actions = const [],
  });

  final String title;
  final String? subtitle;
  final SsTone tone;

  /// Nulo: o do tom (perigo, atenção, sucesso, informação).
  final IconData? icon;

  /// O toque no aviso (abre o detalhe). A folha fecha antes.
  final VoidCallback? onTap;
  final List<SsAttentionAction> actions;
}

int _gravidade(SsTone t) => switch (t) {
  SsTone.danger => 3,
  SsTone.warning => 2,
  _ => 1,
};

IconData _iconeDo(SsTone t) => switch (t) {
  SsTone.danger => Icons.error_outline_rounded,
  SsTone.warning => Icons.warning_amber_rounded,
  SsTone.success => Icons.check_circle_outline_rounded,
  _ => Icons.info_outline_rounded,
};

/// v1.123.0 (ui-design 4b): a linha que resume os avisos da tela, logo abaixo do herói. Sem aviso não ocupa
/// espaço; com um, mostra o título dele; com dois ou mais, "N coisas pedem atenção ›". No máximo 2 linhas, numa
/// cor só (o tom do aviso mais grave: perigo > atenção > sucesso/informação). O toque abre a folha com todos os
/// avisos, cada um com o toque ou os botões dele, e o [footer] no fim (ex.: "Ver todos os alertas").
class SsAttentionLine extends StatelessWidget {
  const SsAttentionLine({super.key, required this.items, this.sheetTitle, this.footer = const [], this.padding});

  final List<SsAttentionItem> items;

  /// Título da folha (padrão: [SsStrings.attentionTitle], "Pedem atenção").
  final String? sheetTitle;

  /// Links no fim da folha (texto), para as telas que listam tudo.
  final List<SsAttentionAction> footer;

  /// Em volta da linha, quando há aviso (some junto com ela).
  final EdgeInsetsGeometry? padding;

  /// O tom da linha: o do aviso mais grave (o primeiro deles, no empate).
  static SsTone toneOf(List<SsAttentionItem> items) {
    var tone = items.first.tone;
    for (final i in items) {
      if (_gravidade(i.tone) > _gravidade(tone)) tone = i.tone;
    }
    return tone;
  }

  /// O texto da linha: o título do aviso ou "N coisas pedem atenção".
  static String textOf(BuildContext context, List<SsAttentionItem> items) =>
      items.length == 1 ? items.first.title : SsStrings.of(context).attentionCount(items.length);

  /// O corpo da folha (a lista dos avisos com os toques, as ações e o [footer]), para quem monta a folha à mão,
  /// como o catálogo. Dentro de uma rota: o toque num item fecha a rota antes de agir.
  static Widget list(List<SsAttentionItem> items, {List<SsAttentionAction> footer = const []}) =>
      _SsAttentionList(items: items, footer: footer);

  /// Abre a folha com os avisos (o mesmo que o toque na linha).
  static Future<void> open(
    BuildContext context,
    List<SsAttentionItem> items, {
    String? title,
    List<SsAttentionAction> footer = const [],
  }) => showSsSheet<void>(
    context,
    title: title ?? SsStrings.of(context).attentionTitle,
    child: _SsAttentionList(items: items, footer: footer),
  );

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final s = SsStrings.of(context);
    final d = SsDensity.of(context);
    final tone = toneOf(items);
    final cor = tone.colors(context);
    final texto = textOf(context, items);
    void abrir() => open(context, items, title: sheetTitle, footer: footer);
    Widget linha = Semantics(
      button: true,
      label: texto,
      hint: s.attentionOpenHint,
      excludeSemantics: true,
      onTap: abrir,
      child: SsPressable(
        onTap: abrir,
        excludeFromSemantics: true,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: EdgeInsets.symmetric(horizontal: d.padX, vertical: SsSpace.betweenItems),
          decoration: BoxDecoration(color: cor.soft, borderRadius: BorderRadius.circular(AppRadius.field)),
          child: Row(
            children: [
              Icon(_iconeDo(tone), color: cor.solid, size: d.iconSize),
              const SizedBox(width: SsSpace.betweenItems),
              Expanded(
                child: Text(
                  texto,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: cor.text, fontWeight: FontWeight.w700, fontSize: d.font(AppType.body)),
                ),
              ),
              const SizedBox(width: SsSpace.inGroup),
              Icon(Icons.chevron_right_rounded, color: cor.text, size: d.iconSize),
            ],
          ),
        ),
      ),
    );
    if (padding != null) linha = Padding(padding: padding!, child: linha);
    return linha;
  }
}

class _SsAttentionList extends StatelessWidget {
  const _SsAttentionList({required this.items, required this.footer});

  final List<SsAttentionItem> items;
  final List<SsAttentionAction> footer;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    void fechaE(VoidCallback f) {
      Navigator.of(context).pop();
      f();
    }

    Widget item(SsAttentionItem i) {
      final cor = i.tone.colors(context);
      final corpo = Padding(
        padding: const EdgeInsets.symmetric(vertical: SsSpace.betweenItems),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: cor.soft, borderRadius: BorderRadius.circular(AppRadius.thumb)),
              child: Icon(i.icon ?? _iconeDo(i.tone), color: cor.solid, size: d.iconSize),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    i.title,
                    style: TextStyle(color: c.ink, fontWeight: FontWeight.w700, fontSize: d.font(AppType.body)),
                  ),
                  if (i.subtitle != null && i.subtitle!.isNotEmpty) ...[
                    const SizedBox(height: SsSpace.fine),
                    Text(
                      i.subtitle!,
                      style: TextStyle(color: c.muted, fontSize: d.font(AppType.caption)),
                    ),
                  ],
                ],
              ),
            ),
            if (i.onTap != null) Icon(Icons.chevron_right_rounded, color: c.muted, size: d.iconSize),
          ],
        ),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (i.onTap == null)
            corpo
          else
            Semantics(
              button: true,
              child: SsPressable(onTap: () => fechaE(i.onTap!), child: corpo),
            ),
          if (i.actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 48, bottom: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final a in i.actions)
                    SsButton(
                      label: a.label,
                      expand: false,
                      variant: a.primary ? SsButtonVariant.primary : SsButtonVariant.ghost,
                      onPressed: () => fechaE(a.onPressed),
                    ),
                ],
              ),
            ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (n, i) in items.indexed) ...[if (n > 0) Divider(height: 1, color: c.line), item(i)],
        if (footer.isNotEmpty)
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            children: [for (final a in footer) SsButton.text(label: a.label, onPressed: () => fechaE(a.onPressed))],
          ),
      ],
    );
  }
}
