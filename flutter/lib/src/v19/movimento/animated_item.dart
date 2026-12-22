// v1.93.0 · movimento: item de lista que entra abrindo espaço e sai encolhendo (par do controller `ss-animated-list` do
// web, Ss::AnimatedListComponent). Origem: minhasuite/issues#343.
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../../motion.dart';

/// Monta o item com a função que o tira ([SsAnimatedItem.builder]).
typedef SsAnimatedItemBuilder = Widget Function(BuildContext context, VoidCallback remove);

/// Item de lista que **entra abrindo espaço** e **sai encolhendo**, com as linhas vizinhas descendo ou subindo
/// junto. Fica em volta de cada item do `ListView`/`Column` que o app já usa (não troca a lista).
///
/// - Entrada: só com [animateIn] (padrão `false`). Altura de 0 ao tamanho, opacidade 0 → 1 e escala .94 → 1,
///   [SsMotion.medium] na curva [SsMotion.enter]. Marque só o item que acabou de nascer (duplicar, adicionar): a
///   lista que carrega não anima. A entrada roda uma vez por `State`; com `key`, fica guardada no `PageStorage` e
///   não repete quando o `ListView.builder` recicla o item ao rolar, mesmo que o app ainda passe a marca.
/// - Saída sem aviso nem desfazer: `remove()` (pelo [builder] ou por `GlobalKey<SsAnimatedItemState>`) encolhe
///   ([SsMotion.medium], [SsMotion.exit]) e só depois chama [onRemoved], para o app tirar da lista. Com desfazer, use
///   o [SsUndoableRemoval].
///
/// ```dart
/// ListView.builder(
///   itemCount: itens.length,
///   itemBuilder: (context, i) => SsAnimatedItem(
///     key: ValueKey(itens[i].id),
///     animateIn: novos.contains(itens[i].id),
///     onRemoved: () => setState(() => itens.removeAt(i)),
///     builder: (context, remove) => SsListItem(title: itens[i].nome, trailing: SsIconButton(onPressed: remove, ...)),
///   ),
/// )
/// ```
///
/// Leitor de tela e foco: o item que sai fica fora do toque e da semântica (`IgnorePointer` + `ExcludeSemantics`) e,
/// se o foco estava nele, passa ao vizinho (o próximo item ou, no fim, o anterior). O que entra não pega o foco nem
/// cria região viva (o anúncio é do aviso do app). Reduzir movimento: entra e sai direto.
class SsAnimatedItem extends StatefulWidget {
  const SsAnimatedItem({super.key, this.child, this.builder, this.animateIn = false, this.onRemoved})
    : assert(child != null || builder != null, 'SsAnimatedItem precisa de child ou builder');

  /// O item (sem a função de tirar; aí o `remove()` vem pela `GlobalKey`).
  final Widget? child;

  /// O item com a função que o tira encolhendo. Ganha do [child].
  final SsAnimatedItemBuilder? builder;

  /// O item acabou de nascer: entra abrindo espaço. Só vale ao montar (uma vez por `State`).
  final bool animateIn;

  /// Terminou de sair: o app tira o item da lista.
  final VoidCallback? onRemoved;

  @override
  State<SsAnimatedItem> createState() => SsAnimatedItemState();
}

/// Estado do [SsAnimatedItem]; [remove] também serve por `GlobalKey`.
class SsAnimatedItemState extends State<SsAnimatedItem> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    value: widget.animateIn ? 0 : 1,
    duration: SsMotion.medium,
  );
  final _foco = FocusNode(debugLabel: 'SsAnimatedItem', skipTraversal: true, canRequestFocus: false);
  bool _montou = false;
  bool _saindo = false;

  /// O item está saindo (ou já saiu e espera o app tirar da lista).
  bool get removing => _saindo;

  Object? get _marca => widget.key == null ? null : ('SsAnimatedItem.entrou', widget.key);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_montou) return;
    _montou = true;
    if (!widget.animateIn) return;
    final storage = PageStorage.maybeOf(context);
    final marca = _marca;
    final jaEntrou = marca != null && storage?.readState(context, identifier: marca) == true;
    if (jaEntrou || reduceMotion(context)) {
      _c.value = 1;
    } else {
      _c.animateTo(1, curve: SsMotion.enter).orCancel.catchError((_) {});
    }
    if (marca != null) storage?.writeState(context, true, identifier: marca);
  }

  @override
  void dispose() {
    _c.dispose();
    _foco.dispose();
    super.dispose();
  }

  bool _dentro(FocusNode n) => n == _foco || n.ancestors.contains(_foco);

  /// O foco estava no item: passa ao próximo focável depois dele na ordem da tela; sem próximo, ao anterior.
  void _passaFoco() {
    final atual = FocusManager.instance.primaryFocus;
    final escopo = _foco.nearestScope;
    if (atual == null || escopo == null || !_foco.hasFocus) return;
    // Ordem de leitura pela posição na tela: de cima para baixo e, na mesma linha, do começo para o fim.
    final rtl = Directionality.maybeOf(context) == TextDirection.rtl;
    int ordem(FocusNode a, FocusNode b) {
      final dy = a.rect.top.compareTo(b.rect.top);
      if (dy != 0) return dy;
      return rtl ? b.rect.left.compareTo(a.rect.left) : a.rect.left.compareTo(b.rect.left);
    }

    final item = _foco.rect;
    final fora =
        escopo.traversalDescendants
            .where((n) => n.canRequestFocus && !n.skipTraversal && n.context != null && !_dentro(n))
            .toList()
          ..sort(ordem);
    final vizinho =
        fora.where((n) => n.rect.top >= item.bottom - .5).firstOrNull ??
        fora.where((n) => n.rect.bottom <= item.top + .5).lastOrNull;
    if (vizinho != null) {
      vizinho.requestFocus();
    } else {
      atual.unfocus();
    }
  }

  /// Tira o item encolhendo e, no fim, chama [SsAnimatedItem.onRemoved]. Chamar de novo enquanto ele sai não faz
  /// nada.
  Future<void> remove() async {
    if (_saindo || !mounted) return;
    _passaFoco();
    setState(() => _saindo = true);
    if (reduceMotion(context)) {
      _c.value = 0;
    } else {
      await _c.animateTo(0, curve: SsMotion.exit).orCancel.catchError((_) {});
    }
    if (mounted) widget.onRemoved?.call();
  }

  @override
  Widget build(BuildContext context) {
    final filho = widget.builder?.call(context, remove) ?? widget.child!;
    return Focus(
      focusNode: _foco,
      skipTraversal: true,
      canRequestFocus: false,
      descendantsAreFocusable: !_saindo,
      descendantsAreTraversable: !_saindo,
      child: IgnorePointer(
        ignoring: _saindo,
        child: ExcludeSemantics(
          excluding: _saindo,
          child: SizeTransition(
            sizeFactor: _c,
            alignment: AlignmentDirectional.topStart,
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, child) => Opacity(
                opacity: _c.value.clamp(0.0, 1.0),
                child: Transform.scale(scale: lerpDouble(.94, 1, _c.value), child: child),
              ),
              child: filho,
            ),
          ),
        ),
      ),
    );
  }
}
