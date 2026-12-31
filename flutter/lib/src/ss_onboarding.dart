import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'illustrations.dart';
import 'motion.dart';
import 'space.dart';
import 'ss_button.dart';
import 'ss_progress.dart';
import 'ss_strings.dart';
import 'v11030/titulo.dart';
import 'v192/pecas.dart' show SsPageDots;

/// Uma página do [SsOnboarding]: [illustration] (qualquer widget) ou, sem
/// ela, a [EmptyIllustration] com [icon]. [action] fica embaixo do texto
/// ("Permitir notificações", "Entrar com Google").
class SsOnboardingPage {
  const SsOnboardingPage({
    required this.title,
    required this.text,
    this.icon = Icons.auto_awesome_outlined,
    this.illustration,
    this.action,
  });

  final String title;
  final String text;
  final IconData icon;
  final Widget? illustration;
  final Widget? action;
}

/// Boas-vindas em páginas: desliza entre [pages], indicador em pílula que
/// estica na página atual, "Pular" no topo e botão que vira [doneLabel] na
/// última. [onDone] é chamado ao pular ou terminar (o app grava que já viu).
///
/// v1.103.0: o título de cada página se decifra ([SsScrambleText] na fonte do título) quando ela fica atual pela
/// primeira vez (a inicial ao abrir; as outras no `onPageChanged`); voltar a uma página já vista mostra o título
/// pronto. [scrambleTitles] falso: o `Text` de antes.
class SsOnboarding extends StatefulWidget {
  const SsOnboarding({
    super.key,
    required this.pages,
    required this.onDone,
    this.doneLabel,
    this.nextLabel,
    this.skipLabel,
    this.initialPage = 0,
    this.scrambleTitles = true,
  });

  final List<SsOnboardingPage> pages;
  final VoidCallback onDone;

  /// Padrões: [SsStrings.start], [SsStrings.next] e [SsStrings.skip].
  final String? doneLabel;
  final String? nextLabel;
  final String? skipLabel;
  final int initialPage;

  /// v1.103.0: os títulos se decifram na primeira vez que cada página fica atual (ver acima).
  final bool scrambleTitles;

  @override
  State<SsOnboarding> createState() => _SsOnboardingState();
}

class _SsOnboardingState extends State<SsOnboarding> {
  late final _pc = PageController(initialPage: widget.initialPage);
  late int _i = widget.initialPage;

  /// Páginas que já ficaram atuais nesta abertura e a que está se decifrando agora (só na 1ª vez de cada uma).
  late final Set<int> _vistas = {widget.initialPage};
  late int? _decifrando = widget.initialPage;

  bool get _last => _i == widget.pages.length - 1;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _next() {
    if (_last) return widget.onDone();
    _pc.nextPage(
      duration: reduceMotion(context) ? const Duration(milliseconds: 1) : SsMotion.slow,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    return SafeArea(
      child: Column(
        children: [
          SizedBox(
            height: 48,
            child: Align(
              alignment: Alignment.centerRight,
              child: AnimatedOpacity(
                opacity: _last ? 0 : 1,
                duration: SsMotion.fast,
                child: _last
                    ? const SizedBox.shrink()
                    : TextButton(onPressed: widget.onDone, child: Text(widget.skipLabel ?? SsStrings.of(context).skip)),
              ),
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pc,
              itemCount: widget.pages.length,
              onPageChanged: (v) {
                SsHaptics.tick();
                setState(() {
                  _i = v;
                  _decifrando = _vistas.add(v) ? v : null;
                });
              },
              itemBuilder: (_, i) {
                final p = widget.pages[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: SsSpace.betweenSections),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      p.illustration ?? EmptyIllustration(icon: p.icon, size: 168),
                      const SizedBox(height: SsSpace.betweenSections),
                      ssTituloQueDecifra(
                        p.title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: c.ink,
                          fontSize: AppType.screenTitle,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                        scramble: widget.scrambleTitles && i == _decifrando,
                      ),
                      const SizedBox(height: SsSpace.betweenItems),
                      Text(
                        p.text,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: c.muted, fontSize: AppType.body, height: 1.45),
                      ),
                      if (p.action != null) ...[const SizedBox(height: SsSpace.betweenGroups), p.action!],
                    ],
                  ),
                );
              },
            ),
          ),
          SsPageDots(count: widget.pages.length, index: _i),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              SsSpace.betweenGroups,
              SsSpace.betweenGroups,
              SsSpace.betweenGroups,
              SsSpace.standard,
            ),
            child: SsButton(
              label: _last
                  ? widget.doneLabel ?? SsStrings.of(context).start
                  : widget.nextLabel ?? SsStrings.of(context).next,
              onPressed: _next,
            ),
          ),
        ],
      ),
    );
  }
}

/// Um passo do [SsChecklistCard]. [onTap] leva à tela que faz o passo.
class SsChecklistItem {
  const SsChecklistItem(this.label, {this.done = false, this.onTap});

  final String label;
  final bool done;
  final VoidCallback? onTap;
}

/// "Primeiros passos": barra de progresso e itens que ganham ✓ e são riscados
/// (com animação) quando [SsChecklistItem.done] vira verdadeiro. Quando o
/// último é feito, solta confete e oferece fechar ([onDismiss]).
class SsChecklistCard extends StatefulWidget {
  const SsChecklistCard({super.key, this.title, required this.items, this.onDismiss});

  /// Padrão: [SsStrings.firstSteps].
  final String? title;
  final List<SsChecklistItem> items;
  final VoidCallback? onDismiss;

  @override
  State<SsChecklistCard> createState() => _SsChecklistCardState();
}

class _SsChecklistCardState extends State<SsChecklistCard> {
  static bool _all(List<SsChecklistItem> l) => l.isNotEmpty && l.every((e) => e.done);

  @override
  void didUpdateWidget(SsChecklistCard old) {
    super.didUpdateWidget(old);
    if (!_all(old.items) && _all(widget.items)) {
      SsHaptics.success();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showSsConfetti(context);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final feitos = widget.items.where((e) => e.done).length;
    final total = widget.items.length;
    final pronto = _all(widget.items);
    final s = SsStrings.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(SsSpace.standard, SsSpace.standard, SsSpace.standard, SsSpace.inGroup),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: c.isDark ? Border.all(color: c.line) : null,
        boxShadow: c.isDark ? null : AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title ?? s.firstSteps,
                  style: TextStyle(color: c.ink, fontSize: AppType.body, fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                s.countOf(feitos, total),
                style: AppTheme.number(context, size: AppType.detail, color: pronto ? c.successText : c.muted),
              ),
            ],
          ),
          const SizedBox(height: SsSpace.betweenItems),
          SsProgress(total == 0 ? 0 : feitos / total, height: 6),
          const SizedBox(height: SsSpace.inGroup),
          for (final it in widget.items) _Passo(it),
          AnimatedSize(
            duration: reduceMotion(context) ? Duration.zero : SsMotion.base,
            curve: Curves.easeOutCubic,
            child: pronto
                ? Semantics(
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsets.only(top: SsSpace.fine, bottom: SsSpace.inGroup),
                      child: Row(
                        children: [
                          const Icon(Icons.celebration_rounded, color: AppColors.success, size: 20),
                          const SizedBox(width: SsSpace.inGroup),
                          Expanded(
                            child: Text(
                              s.allDone,
                              style: TextStyle(color: c.successText, fontWeight: FontWeight.w800),
                            ),
                          ),
                          if (widget.onDismiss != null) TextButton(onPressed: widget.onDismiss, child: Text(s.close)),
                        ],
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _Passo extends StatelessWidget {
  const _Passo(this.it);
  final SsChecklistItem it;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = reduceMotion(context) ? Duration.zero : SsMotion.base;
    return Semantics(
      button: it.onTap != null,
      checked: it.done,
      child: InkWell(
        onTap: it.onTap,
        borderRadius: BorderRadius.circular(AppRadius.field),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            children: [
              AnimatedContainer(
                duration: d,
                curve: SsMotion.spring,
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: it.done ? AppColors.success : Colors.transparent,
                  border: Border.all(color: it.done ? AppColors.success : c.muted2, width: 2),
                ),
                child: AnimatedScale(
                  scale: it.done ? 1 : 0,
                  duration: d,
                  curve: SsMotion.spring,
                  child: const Icon(Icons.check_rounded, size: 14, color: AppColors.onDark),
                ),
              ),
              const SizedBox(width: SsSpace.betweenItems),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: it.done ? 1 : 0),
                    duration: d,
                    curve: Curves.easeOutCubic,
                    builder: (_, t, _) => Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Text(
                          it.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Color.lerp(c.ink, c.muted, t),
                            fontSize: AppType.detail,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        // O risco corre da esquerda para a direita.
                        Positioned.fill(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: t,
                              child: Container(height: 1.5, color: c.muted),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (!it.done && it.onTap != null) Icon(Icons.chevron_right_rounded, color: c.muted2),
            ],
          ),
        ),
      ),
    );
  }
}
