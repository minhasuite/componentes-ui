import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_theme.dart';
import 'motion.dart';
import 'space.dart';
import 'ss_strings.dart';

/// Pílula escura (igual nos dois temas) com ícone, texto curto e uma ação
/// ("Desfazer") na cor da marca. Use [showSsToast]; o widget é público para o
/// catálogo e para testes. Com ação e [countdown], uma borda fina se esvazia
/// durante o tempo do aviso (a "contagem do desfazer"; parada com menos
/// movimento).
class SsToast extends StatelessWidget {
  const SsToast(this.message, {super.key, this.icon, this.tone, this.actionLabel, this.onAction, this.countdown})
    : _contagem = null,
      _live = true;

  /// v1.83.0: o aviso dentro da pilha do [showSsToast]: a contagem vem de fora (pausa com a pilha aberta) e só o
  /// mais novo é região viva (o leitor de tela anuncia cada aviso uma vez).
  const SsToast._pilha(
    this.message, {
    this.icon,
    this.tone,
    this.actionLabel,
    this.onAction,
    this._contagem,
    this._live = true,
  }) : countdown = null;

  final String message;
  final IconData? icon;

  /// Cor do ícone (sucesso, erro); sem ela, a da marca.
  final Color? tone;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Tempo do aviso, para a borda de contagem (só com [actionLabel]).
  final Duration? countdown;

  /// Progresso da contagem (0 = cheia, 1 = vazia), quando a pilha controla o tempo.
  final Animation<double>? _contagem;
  final bool _live;

  static const background = Color(0xFF1A1826);

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    Widget pilula = Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.fromLTRB(SsSpace.standard, SsSpace.inGroup, SsSpace.inGroup, SsSpace.inGroup),
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.pill)),
        border: Border.all(color: Colors.white.withValues(alpha: .08)),
        boxShadow: const [BoxShadow(color: Color(0x40000000), offset: Offset(0, 10), blurRadius: 30, spreadRadius: -8)],
      ),
      child: Material(
        type: MaterialType.transparency,
        // v1.83.0: atrás na pilha fechada, só a pílula aparece (o texto de baixo não vaza pelo de cima, que desbota).
        child: AnimatedOpacity(
          opacity: _Atras.of(context) ? 0 : 1,
          duration: reduceMotion(context) ? Duration.zero : SsMotion.short,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: tone ?? c.brand.accentDark),
                const SizedBox(width: SsSpace.betweenItems),
              ],
              Flexible(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: AppColors.onDark,
                    fontSize: AppType.detail,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (actionLabel != null) ...[
                const SizedBox(width: SsSpace.inGroup),
                TextButton(
                  onPressed: onAction,
                  style: TextButton.styleFrom(
                    foregroundColor: c.brand.accentDark,
                    shape: const StadiumBorder(),
                    textStyle: GoogleFonts.manrope(fontWeight: FontWeight.w800, fontSize: AppType.detail),
                  ),
                  child: Text(actionLabel!),
                ),
              ] else
                const SizedBox(width: SsSpace.inGroup),
            ],
          ),
        ),
      ),
    );
    final borda = c.brand.accentDark.withValues(alpha: .85);
    final contagem = _contagem;
    if (actionLabel != null && contagem != null) {
      pilula = reduceMotion(context)
          ? CustomPaint(foregroundPainter: _Contagem(1, borda), child: pilula)
          : AnimatedBuilder(
              animation: contagem,
              builder: (_, child) => CustomPaint(foregroundPainter: _Contagem(1 - contagem.value, borda), child: child),
              child: pilula,
            );
    } else if (actionLabel != null && countdown != null) {
      pilula = reduceMotion(context)
          ? CustomPaint(foregroundPainter: _Contagem(1, borda), child: pilula)
          : TweenAnimationBuilder<double>(
              tween: Tween(begin: 1, end: 0),
              duration: countdown!,
              builder: (_, t, child) => CustomPaint(foregroundPainter: _Contagem(t, borda), child: child),
              child: pilula,
            );
    }
    return Semantics(liveRegion: _live, child: pilula);
  }
}

/// Marca o aviso que está atrás na pilha fechada (o [SsToast] esconde o conteúdo e deixa só a pílula).
class _Atras extends InheritedWidget {
  const _Atras({required this.atras, required super.child});
  final bool atras;

  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_Atras>()?.atras ?? false;

  @override
  bool updateShouldNotify(_Atras old) => old.atras != atras;
}

/// Borda da pílula desenhada só na fração [t] (1 = cheia), a partir do topo.
class _Contagem extends CustomPainter {
  const _Contagem(this.t, this.cor);
  final double t;
  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final r = Radius.circular(size.height / 2);
    final rect = (Offset.zero & size).deflate(1);
    // Começa no meio do topo e anda no sentido horário.
    final path = Path()
      ..moveTo(rect.center.dx, rect.top)
      ..lineTo(rect.right - r.x, rect.top)
      ..arcToPoint(Offset(rect.right - r.x, rect.bottom), radius: r)
      ..lineTo(rect.left + r.x, rect.bottom)
      ..arcToPoint(Offset(rect.left + r.x, rect.top), radius: r)
      ..close();
    final m = path.computeMetrics().first;
    canvas.drawPath(
      m.extractPath(0, m.length * t),
      Paint()
        ..color = cor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_Contagem old) => old.t != t || old.cor != cor;
}

/// v1.83.0: os números da pilha de avisos, iguais aos do CSS da gem (`--ss-toast-stack-*` no v09_feedback.css).
/// Do mais novo (índice 0) ao mais antigo.
abstract final class SsToastStackSpec {
  /// Avisos visíveis ao mesmo tempo; o próximo fecha o mais antigo.
  static const int max = 3;

  /// Escala de cada aviso, do mais novo ao mais antigo.
  static const List<double> scales = [1, .94, .88];

  /// Opacidade de cada aviso, do mais novo ao mais antigo.
  static const List<double> opacities = [1, .7, .4];

  /// Quanto cada aviso de trás aparece acima do da frente (pilha fechada).
  static const double step = 12;

  /// Espaço entre os avisos com a pilha aberta em lista.
  static const double gap = 8;

  /// Pilha aberta sem toque por este tempo fecha e os tempos voltam a correr.
  static const Duration openIdle = Duration(seconds: 3);
}

/// v1.83.0: a pilha de avisos como o [showSsToast] desenha (do mais antigo ao mais novo em [children]): fechada, os
/// de trás aparecem [SsToastStackSpec.step] acima, menores e mais apagados; [expanded] abre em lista. Mudou a pilha,
/// cada aviso desliza com a mola para o lugar novo (direto com menos movimento). Público para o catálogo e testes;
/// no app, chame o [showSsToast]/[showSsUndo], que montam a pilha no overlay. Par do `Ss::ToastStackComponent`.
class SsToastStack extends StatelessWidget {
  const SsToastStack({super.key, required this.children, this.expanded = false});

  /// Os avisos ([SsToast]), do mais antigo ao mais novo.
  final List<Widget> children;
  final bool expanded;

  @override
  Widget build(BuildContext context) => _PilhaLayout(
    expanded: expanded,
    itens: [for (final (i, w) in children.indexed) _ItemPilha(key: w.key ?? ValueKey(i), child: w)],
  );
}

class _ItemPilha {
  const _ItemPilha({required this.key, required this.child, this.saindo = false});
  final Key key;
  final Widget child;

  /// Está saindo: não conta na profundidade e fica onde estava.
  final bool saindo;
}

/// Posição de um aviso na pilha: deslocamento (para cima é negativo), escala e opacidade.
class _Pose {
  const _Pose(this.dy, this.scale, this.opacity);
  final double dy, scale, opacity;

  static _Pose lerp(_Pose a, _Pose b, double t) =>
      _Pose(a.dy + (b.dy - a.dy) * t, a.scale + (b.scale - a.scale) * t, a.opacity + (b.opacity - a.opacity) * t);

  @override
  bool operator ==(Object other) =>
      other is _Pose && other.dy == dy && other.scale == scale && other.opacity == opacity;

  @override
  int get hashCode => Object.hash(dy, scale, opacity);
}

class _PoseTween extends Tween<_Pose> {
  _PoseTween(_Pose p) : super(begin: p, end: p);

  @override
  _Pose lerp(double t) => _Pose.lerp(begin!, end!, t);
}

class _PilhaLayout extends StatefulWidget {
  const _PilhaLayout({required this.itens, required this.expanded});
  final List<_ItemPilha> itens;
  final bool expanded;

  @override
  State<_PilhaLayout> createState() => _PilhaLayoutState();
}

class _PilhaLayoutState extends State<_PilhaLayout> {
  static const _alturaPadrao = 52.0;
  final _alturas = <Key, double>{};
  final _poses = <Key, _Pose>{};

  void _mediu(Key k, Size s) {
    if (!mounted || _alturas[k] == s.height) return;
    setState(() => _alturas[k] = s.height);
  }

  @override
  Widget build(BuildContext context) {
    final semMov = reduceMotion(context);
    final itens = widget.itens;
    final ficam = [
      for (final i in itens)
        if (!i.saindo) i,
    ];
    double h(_ItemPilha i) => _alturas[i.key] ?? _alturaPadrao;
    final h0 = ficam.isEmpty ? _alturaPadrao : h(ficam.last);
    final frente = ficam.isEmpty ? null : ficam.last;
    _alturas.removeWhere((k, _) => !itens.any((i) => i.key == k));
    _poses.removeWhere((k, _) => !itens.any((i) => i.key == k));

    var altura = 0.0;
    var acima = 0.0; // pilha aberta: quanto já ocupam os mais novos
    for (var d = 0; d < ficam.length; d++) {
      final it = ficam[ficam.length - 1 - d];
      final hi = h(it);
      final _Pose p;
      if (widget.expanded) {
        p = _Pose(-acima, 1, 1);
        acima += hi + SsToastStackSpec.gap;
      } else {
        final n = SsToastStackSpec.scales.length;
        final scale = SsToastStackSpec.scales[d.clamp(0, n - 1)];
        final opacity = d < SsToastStackSpec.opacities.length ? SsToastStackSpec.opacities[d] : 0.0;
        // O topo de cada um fica `step` acima do topo do da frente (escala a partir do topo).
        final dy = -(h0 + SsToastStackSpec.step * d.clamp(0, n - 1) - hi);
        p = _Pose(dy > 0 ? 0 : dy, scale, opacity);
      }
      _poses[it.key] = p;
      altura = altura > hi - p.dy ? altura : hi - p.dy;
    }

    return SizedBox(
      height: altura,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final it in itens)
            Positioned(
              key: it.key,
              left: 0,
              right: 0,
              bottom: 0,
              child: TweenAnimationBuilder<_Pose>(
                tween: _PoseTween(_poses[it.key] ?? const _Pose(0, 1, 1)),
                duration: semMov ? Duration.zero : SsMotion.indicator,
                curve: SsMotion.bounce,
                builder: (_, p, child) => Transform.translate(
                  offset: Offset(0, p.dy),
                  child: Transform.scale(
                    scale: p.scale,
                    alignment: Alignment.topCenter,
                    child: Opacity(opacity: p.opacity.clamp(0.0, 1.0), child: child),
                  ),
                ),
                child: _Medida(
                  onSize: (s) => _mediu(it.key, s),
                  child: Center(
                    child: _Atras(atras: !widget.expanded && !it.saindo && !identical(it, frente), child: it.child),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Avisa o tamanho do filho depois do layout (a altura de cada aviso, para empilhar).
class _Medida extends SingleChildRenderObjectWidget {
  const _Medida({required this.onSize, super.child});
  final ValueChanged<Size> onSize;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMedida(onSize);

  @override
  void updateRenderObject(BuildContext context, _RenderMedida renderObject) => renderObject.onSize = onSize;
}

class _RenderMedida extends RenderProxyBox {
  _RenderMedida(this.onSize);
  ValueChanged<Size> onSize;
  Size? _ultimo;

  @override
  void performLayout() {
    super.performLayout();
    if (size == _ultimo) return;
    _ultimo = size;
    final s = size;
    WidgetsBinding.instance.addPostFrameCallback((_) => onSize(s));
  }
}

/// Mostra um [SsToast] subindo de baixo com mola, acima da barra de abas, por
/// [duration]. v1.83.0: avisos seguidos **empilham** (uma pilha por overlay, no
/// `bottom` do mais novo): os antigos sobem, encolhem e desbotam, no máximo
/// [SsToastStackSpec.max] (o seguinte fecha o mais antigo) e cada um sai no seu
/// tempo. Aviso sem ação com o mesmo texto e tom de um que ainda está na tela não
/// duplica: reinicia o tempo dele e o traz para a frente. Tocar num aviso de trás
/// abre a pilha em lista e pausa todos (fecha ao tocar fora ou após
/// [SsToastStackSpec.openIdle] sem toque). Tocar na ação fecha o aviso; arrastar
/// para baixo ou para o lado dispensa (no [showSsUndo], dispensar conta como não
/// desfeito).
void showSsToast(
  BuildContext context,
  String message, {
  IconData? icon,
  Color? tone,
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration = const Duration(seconds: 4),
  double bottom = 104,
}) => _mostrar(
  Overlay.of(context, rootOverlay: true),
  message,
  icon: icon,
  tone: tone,
  actionLabel: actionLabel,
  onAction: onAction,
  duration: duration,
  bottom: bottom,
);

/// v0.18: o navegador do app, para avisar sem o `BuildContext` de uma tela
/// (push com o app aberto, serviço, fim de upload em segundo plano). Ponha a
/// mesma chave no `MaterialApp(navigatorKey:)` (ou no `GoRouter(navigatorKey:)`)
/// e chame [showSsToastGlobal] / [showSsUndoGlobal] de qualquer lugar:
///
/// ```dart
/// final rootKey = GlobalKey<NavigatorState>();
/// SsToastHost.navigatorKey = rootKey; // no main(), antes do runApp
/// GoRouter(navigatorKey: rootKey, ...);
/// showSsToastGlobal('Fatura fechou', actionLabel: 'Abrir', onAction: abrir);
/// ```
abstract final class SsToastHost {
  /// Chave do navegador de cima do app. Sem ela (ou antes da 1ª tela), os
  /// avisos globais não aparecem e devolvem `false`.
  static GlobalKey<NavigatorState>? navigatorKey;

  static OverlayState? get _overlay => navigatorKey?.currentState?.overlay;
}

/// [showSsToast] sem `BuildContext`, pelo [SsToastHost.navigatorKey]. Devolve
/// `false` (e não mostra nada) se o navegador ainda não existe. Cai na mesma
/// pilha do [showSsToast] quando o overlay é o mesmo.
bool showSsToastGlobal(
  String message, {
  IconData? icon,
  Color? tone,
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration = const Duration(seconds: 4),
  double bottom = 104,
}) {
  final overlay = SsToastHost._overlay;
  if (overlay == null || !overlay.mounted) return false;
  _mostrar(
    overlay,
    message,
    icon: icon,
    tone: tone,
    actionLabel: actionLabel,
    onAction: onAction,
    duration: duration,
    bottom: bottom,
  );
  return true;
}

/// [showSsUndo] sem `BuildContext`, pelo [SsToastHost.navigatorKey]. Sem o
/// navegador, volta `false` na hora (não desfeito).
Future<bool> showSsUndoGlobal(
  String message, {
  String? label,
  IconData? icon = Icons.delete_outline,
  Duration duration = const Duration(seconds: 5),
  double bottom = 104,
}) {
  final overlay = SsToastHost._overlay;
  if (overlay == null || !overlay.mounted) return Future.value(false);
  return _desfazer(
    overlay,
    message,
    label: label ?? SsStrings.of(overlay.context).undo,
    icon: icon,
    duration: duration,
    bottom: bottom,
  );
}

/// Aviso com "Desfazer" e a contagem na borda. Devolve `true` se a pessoa
/// desfez: quem chama só executa a exclusão de verdade quando volta `false`.
/// v1.83.0: volta `false` só quando o próprio aviso sai (fim do tempo, arrasto
/// ou corte pelo limite de [SsToastStackSpec.max] avisos); outro aviso que chega
/// empilha e não o fecha. Desfazer sempre empilha (cada um desfaz um item).
///
/// `if (!await showSsUndo(context, 'Pedido excluído')) await api.excluir(p);`
Future<bool> showSsUndo(
  BuildContext context,
  String message, {
  String? label,
  IconData? icon = Icons.delete_outline,
  Duration duration = const Duration(seconds: 5),
  double bottom = 104,
}) {
  return _desfazer(
    Overlay.of(context, rootOverlay: true),
    message,
    label: label ?? SsStrings.of(context).undo,
    icon: icon,
    duration: duration,
    bottom: bottom,
  );
}

Future<bool> _desfazer(
  OverlayState overlay,
  String message, {
  required String label,
  IconData? icon,
  required Duration duration,
  required double bottom,
}) {
  final r = Completer<bool>();
  _mostrar(
    overlay,
    message,
    icon: icon,
    actionLabel: label,
    onAction: () {},
    duration: duration,
    bottom: bottom,
    onClosed: r.complete,
  );
  return r.future;
}

void _mostrar(
  OverlayState overlay,
  String message, {
  IconData? icon,
  Color? tone,
  String? actionLabel,
  VoidCallback? onAction,
  required Duration duration,
  required double bottom,
  void Function(bool acted)? onClosed,
}) {
  var p = _pilhas[overlay];
  if (p == null || p.descartada) p = _pilhas[overlay] = _Pilha(overlay);
  p.mostrar(
    message,
    icon: icon,
    tone: tone,
    actionLabel: actionLabel,
    onAction: onAction,
    duration: duration,
    bottom: bottom,
    onClosed: onClosed,
  );
  // v1.9: aviso de erro vibra (o mapa do SsHaptics).
  if (tone == AppColors.danger) SsHaptics.error();
}

/// Uma pilha por overlay: o [showSsToast] com contexto e o global caem na mesma quando o overlay é o mesmo.
final _pilhas = Expando<_Pilha>('ss-toast');

/// Um aviso da pilha: o conteúdo e o tempo (que pausa com a pilha aberta ou no arrasto).
class _Aviso {
  _Aviso(
    this.id, {
    required this.message,
    this.icon,
    this.tone,
    this.actionLabel,
    this.onAction,
    required this.duration,
    this.onClosed,
  }) : restante = duration;

  final int id;
  final String message;
  final IconData? icon;
  final Color? tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  Duration duration;
  final void Function(bool acted)? onClosed;

  /// Sem ação: o mesmo texto e tom renova em vez de empilhar.
  bool get renovavel => actionLabel == null && onClosed == null;

  /// Já foi anunciado e voltou para a frente pela repetição: não é região viva de novo.
  bool renovado = false;
  bool saindo = false, fechado = false, arrastando = false;

  /// Pede a saída animada ao widget (fim do tempo ou corte pelo limite).
  final saida = ValueNotifier<bool>(false);

  /// A borda da contagem (só com ação), posta pelo widget.
  AnimationController? conta;

  Duration restante;
  Timer? _timer;
  final _relogio = Stopwatch();
  bool get correndo => _timer != null;

  void retomar(VoidCallback fim) {
    if (_timer != null || saindo || fechado) return;
    _relogio
      ..reset()
      ..start();
    _timer = Timer(restante, fim);
    final c = conta;
    if (c != null && !c.isAnimating) c.forward();
  }

  void pausar() {
    final t = _timer;
    if (t == null) return;
    t.cancel();
    _timer = null;
    _relogio.stop();
    final r = restante - _relogio.elapsed;
    restante = r.isNegative ? Duration.zero : r;
    conta?.stop();
  }

  void reiniciar(Duration d, VoidCallback fim, {required bool rodar}) {
    pausar();
    duration = restante = d;
    conta
      ?..duration = d
      ..value = 0;
    if (rodar) retomar(fim);
  }

  void parar() {
    _timer?.cancel();
    _timer = null;
    conta?.stop();
  }
}

class _Pilha extends ChangeNotifier {
  _Pilha(this.overlay);

  final OverlayState overlay;
  OverlayEntry? _entry;

  /// Do mais antigo ao mais novo, com os que estão saindo.
  final avisos = <_Aviso>[];
  double bottom = 104;
  bool aberta = false, descartada = false;
  Timer? _ocioso;
  int _seq = 0;

  List<_Aviso> get ficam => [
    for (final a in avisos)
      if (!a.saindo) a,
  ];

  void mostrar(
    String message, {
    IconData? icon,
    Color? tone,
    String? actionLabel,
    VoidCallback? onAction,
    required Duration duration,
    required double bottom,
    void Function(bool acted)? onClosed,
  }) {
    this.bottom = bottom;
    if (actionLabel == null && onClosed == null) {
      for (final a in ficam) {
        if (a.renovavel && a.message == message && a.tone == tone) {
          avisos
            ..remove(a)
            ..add(a);
          a.renovado = true;
          a.reiniciar(duration, () => _venceu(a), rodar: !aberta);
          notifyListeners();
          return;
        }
      }
    }
    final a = _Aviso(
      _seq++,
      message: message,
      icon: icon,
      tone: tone,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration,
      onClosed: onClosed,
    );
    avisos.add(a);
    final vivos = ficam;
    if (vivos.length > SsToastStackSpec.max) sair(vivos.first);
    if (!aberta) a.retomar(() => _venceu(a));
    if (_entry == null) {
      // Uma entrada por pilha (o mounted só vira true no quadro seguinte: não serve para saber se já entrou).
      _entry = OverlayEntry(builder: (_) => _PilhaView(this));
      overlay.insert(_entry!);
    }
    notifyListeners();
  }

  void _venceu(_Aviso a) {
    a._timer = null;
    if (a.arrastando) return; // sai quando soltar
    sair(a);
  }

  /// Saída animada (o widget chama [remover] no fim; sem o widget, sai direto).
  void sair(_Aviso a) {
    if (a.saindo || a.fechado) return;
    a.saindo = true;
    a.parar();
    a.saida.value = true;
    notifyListeners();
  }

  /// O aviso está indo embora pelo arrasto: os outros já tomam o lugar.
  void saindoPorArrasto(_Aviso a) {
    if (a.saindo) return;
    a.saindo = true;
    a.parar();
    notifyListeners();
  }

  void remover(_Aviso a, {bool acted = false}) {
    if (a.fechado) return;
    a.fechado = true;
    a.saindo = true;
    a.parar();
    avisos.remove(a);
    if (avisos.isEmpty) _descartar();
    a.onClosed?.call(acted);
    if (!descartada) notifyListeners();
  }

  void _descartar() {
    descartada = true;
    aberta = false;
    _ocioso?.cancel();
    final e = _entry;
    _entry = null;
    if (e != null && overlay.mounted) e.remove();
    if (identical(_pilhas[overlay], this)) _pilhas[overlay] = null;
  }

  /// Sem a árvore: para tudo e esquece a pilha (a próxima chamada cria outra).
  void encerrar() {
    for (final a in avisos) {
      a.parar();
    }
    _ocioso?.cancel();
    _entry = null;
    if (!descartada) {
      descartada = true;
      if (identical(_pilhas[overlay], this)) _pilhas[overlay] = null;
    }
  }

  void arrastou(_Aviso a) {
    a.arrastando = true;
    a.pausar();
  }

  void soltou(_Aviso a) {
    a.arrastando = false;
    if (a.saindo || a.fechado) return;
    if (a.restante <= Duration.zero) return sair(a);
    if (!aberta) a.retomar(() => _venceu(a));
  }

  /// Abre em lista e pausa todos (tocar num aviso de trás).
  void abrir() {
    if (!aberta) {
      aberta = true;
      for (final a in ficam) {
        a.pausar();
      }
      notifyListeners();
    }
    tocou();
  }

  /// Toque com a pilha aberta: reinicia a espera para fechar.
  void tocou() {
    if (!aberta) return;
    _ocioso?.cancel();
    _ocioso = Timer(SsToastStackSpec.openIdle, fechar);
  }

  /// Fecha a lista e os tempos voltam a correr.
  void fechar() {
    if (!aberta) return;
    aberta = false;
    _ocioso?.cancel();
    for (final a in ficam) {
      if (!a.arrastando) a.retomar(() => _venceu(a));
    }
    notifyListeners();
  }
}

class _PilhaView extends StatefulWidget {
  const _PilhaView(this.pilha);
  final _Pilha pilha;

  @override
  State<_PilhaView> createState() => _PilhaViewState();
}

class _PilhaViewState extends State<_PilhaView> {
  _Pilha get pilha => widget.pilha;

  /// O overlay saiu da árvore (tela ou app fechou): os tempos param junto, como quando cada aviso tinha o seu.
  @override
  void dispose() {
    pilha.encerrar();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: pilha,
      builder: (context, _) {
        final ficam = pilha.ficam;
        final frente = ficam.isEmpty ? null : ficam.last;
        return Stack(
          children: [
            // Aberta: tocar fora fecha (o toque segue para a tela de baixo).
            if (pilha.aberta)
              Positioned.fill(
                child: Listener(behavior: HitTestBehavior.translucent, onPointerDown: (_) => pilha.fechar()),
              ),
            Positioned(
              left: 16,
              right: 16,
              bottom: pilha.bottom + MediaQuery.viewPaddingOf(context).bottom,
              child: Listener(
                onPointerDown: (_) => pilha.tocou(),
                onPointerMove: (_) => pilha.tocou(),
                child: _PilhaLayout(
                  expanded: pilha.aberta,
                  itens: [
                    for (final a in pilha.avisos)
                      _ItemPilha(
                        key: ValueKey(a.id),
                        saindo: a.saindo,
                        child: _item(a, frente: identical(a, frente)),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _item(_Aviso a, {required bool frente}) {
    final livre = frente || pilha.aberta;
    Widget w = _Entrada(
      aviso: a,
      pilha: pilha,
      builder: (contagem) => SsToast._pilha(
        a.message,
        icon: a.icon,
        tone: a.tone,
        actionLabel: a.actionLabel,
        contagem: contagem,
        live: frente && !a.renovado,
        onAction: a.onAction == null
            ? null
            : () {
                pilha.remover(a, acted: true);
                a.onAction!();
              },
      ),
    );
    // Fechada: o de trás não recebe foco nem toque; tocar nele abre a lista. A árvore é a mesma nos dois casos
    // (só os flags mudam), senão o aviso que vai para trás perderia o estado (entrada e contagem de novo).
    final atras = !livre && !a.saindo;
    return GestureDetector(
      behavior: atras ? HitTestBehavior.opaque : HitTestBehavior.deferToChild,
      onTap: atras ? pilha.abrir : null,
      child: IgnorePointer(
        ignoring: !livre || a.saindo,
        child: ExcludeFocus(
          excluding: !livre,
          child: ExcludeSemantics(excluding: !livre || a.saindo, child: w),
        ),
      ),
    );
  }
}

/// Entrada com mola de baixo, saída quando a pilha pede e arrasto para
/// dispensar: puxar para baixo ou para o lado além do limite (ou com
/// velocidade) joga o aviso para fora; soltar antes volta com mola.
class _Entrada extends StatefulWidget {
  const _Entrada({required this.aviso, required this.pilha, required this.builder});

  final _Aviso aviso;
  final _Pilha pilha;
  final Widget Function(Animation<double>? contagem) builder;

  @override
  State<_Entrada> createState() => _EntradaState();
}

class _EntradaState extends State<_Entrada> with TickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: SsMotion.indicator);

  /// Volta (ou saída) depois de soltar o arrasto: de [_de] até [_para].
  late final _solta = AnimationController(vsync: this, duration: SsMotion.indicator);

  /// A borda da contagem do desfazer (pausa com a pilha).
  AnimationController? _conta;
  Offset _drag = Offset.zero;
  Offset _de = Offset.zero, _para = Offset.zero;
  Curve _curva = SsMotion.bounce;
  bool _saindo = false, _iniciou = false;

  _Aviso get _a => widget.aviso;

  @override
  void initState() {
    super.initState();
    _solta.addListener(() => setState(() => _drag = Offset.lerp(_de, _para, _curva.transform(_solta.value))!));
    _a.saida.addListener(_pedeSaida);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_iniciou) return;
    _iniciou = true;
    if (reduceMotion(context)) {
      _c.value = 1;
    } else {
      _c.forward();
      if (_a.actionLabel != null) {
        final conta = _conta = AnimationController(vsync: this, duration: _a.duration);
        _a.conta = conta;
        if (_a.correndo) conta.forward();
      }
    }
    if (_a.saida.value) _pedeSaida();
  }

  void _pedeSaida() {
    if (_a.saida.value) _sai();
  }

  Future<void> _sai() async {
    if (!mounted || _saindo) return;
    _saindo = true;
    if (!reduceMotion(context)) await _c.reverse();
    if (mounted) widget.pilha.remover(_a);
  }

  void _move(DragUpdateDetails d) {
    if (_saindo) return;
    if (!_a.arrastando) widget.pilha.arrastou(_a);
    _solta.stop();
    var n = _drag + d.delta;
    // Para cima resiste (não é para onde ele vai).
    if (n.dy < 0) n = Offset(n.dx, _drag.dy + d.delta.dy * .2);
    setState(() => _drag = n);
  }

  void _larga(DragEndDetails d) {
    if (_saindo) {
      _a.arrastando = false;
      return;
    }
    final v = d.velocity.pixelsPerSecond;
    final w = MediaQuery.sizeOf(context).width;
    final lado = _drag.dx.abs() > 90 || v.dx.abs() > 700;
    final baixo = _drag.dy > 36 || v.dy > 600;
    _de = _drag;
    if (lado || baixo) {
      // Sai na direção do gesto e fecha.
      _saindo = true;
      _a.arrastando = false;
      widget.pilha.saindoPorArrasto(_a);
      _para = lado ? Offset(_drag.dx.sign * w, _drag.dy) : Offset(_drag.dx, 160);
      _curva = Curves.easeIn;
      _solta.duration = SsMotion.short;
      _solta.forward(from: 0).whenComplete(() {
        if (mounted) widget.pilha.remover(_a);
      });
      return;
    }
    _para = Offset.zero;
    _curva = SsMotion.bounce;
    _solta.duration = SsMotion.indicator;
    _solta.forward(from: 0);
    widget.pilha.soltou(_a);
  }

  @override
  void dispose() {
    _a.saida.removeListener(_pedeSaida);
    if (identical(_a.conta, _conta)) _a.conta = null;
    _conta?.dispose();
    _c.dispose();
    _solta.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final semMov = reduceMotion(context);
    final w = MediaQuery.sizeOf(context).width;
    // Some conforme se afasta (no lado conta mais que para baixo).
    final longe = (_drag.dx.abs() / (w * .6) + _drag.dy.clamp(0, 400) / 160).clamp(0.0, 1.0);
    Widget child = GestureDetector(
      onPanUpdate: _move,
      onPanEnd: _larga,
      onPanCancel: () => _larga(DragEndDetails()),
      child: Transform.translate(
        offset: _drag,
        child: Transform.rotate(
          angle: semMov ? 0 : _drag.dx / w * .12,
          child: Opacity(opacity: 1 - longe * .8, child: widget.builder(_conta)),
        ),
      ),
    );
    if (semMov) return child;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) {
        // Entra com mola (passa um pouco e assenta); sai em linha reta.
        final t = _c.status == AnimationStatus.reverse
            ? Curves.easeIn.transform(_c.value)
            : SsMotion.bounce.transform(_c.value);
        return Opacity(
          opacity: (_c.value * 1.6).clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 48 * (1 - t)),
            child: Transform.scale(scale: .9 + .1 * t, child: child),
          ),
        );
      },
      child: child,
    );
  }
}
