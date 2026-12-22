import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'motion.dart';

/// v1.89.0: texto que se decifra. A frase, em DM Mono, começa como caracteres
/// aleatórios (letras, dígitos e símbolos como `#%&`) coloridos com a marca e
/// as cores semânticas, e se resolve letra a letra da esquerda para a direita
/// até o texto final; letra resolvida não muda mais e espaço fica espaço. Com
/// várias frases ([SsScrambleText.cycle]), depois da [pause] embaralha de novo
/// e resolve a próxima, em ciclo ([loop]). Par do `Ss::ScrambleTextComponent`.
///
/// A largura é a da frase mais longa desde o primeiro quadro (fonte mono): o
/// texto não pula nem empurra o que está em volta quando a frase troca.
///
/// "Reduzir movimento": a frase final aparece direto; com várias, a troca é
/// direta depois da mesma pausa. Leitor de tela: só a frase atual (nunca os
/// caracteres aleatórios) e sem anúncio automático a cada troca.
///
/// ```dart
/// SsScrambleText('Detalhe faz o produto')
/// const SsScrambleText.cycle(['Detalhe faz o produto', 'Cuidado vira hábito'])
/// ```
class SsScrambleText extends StatefulWidget {
  /// Uma frase: resolve uma vez e para.
  SsScrambleText(String text, {super.key, this.duration = defaultDuration, this.pause = defaultPause, this.style})
    : phrases = [text],
      loop = false;

  /// Várias frases em ciclo. Com [loop] falso, para na última.
  const SsScrambleText.cycle(
    this.phrases, {
    super.key,
    this.duration = defaultDuration,
    this.pause = defaultPause,
    this.loop = true,
    this.style,
  });

  /// As frases, na ordem; vazia não mostra nada.
  final List<String> phrases;

  /// Tempo de embaralhar e resolver uma frase (a última letra assenta no fim).
  final Duration duration;

  /// Quanto cada frase fica parada antes de trocar.
  final Duration pause;

  /// Com várias frases: volta à primeira depois da última.
  final bool loop;

  /// Mesclado por cima do `AppTheme.number` (DM Mono, 16, tinta do tema).
  final TextStyle? style;

  static const defaultDuration = Duration(milliseconds: 1200);
  static const defaultPause = Duration(milliseconds: 2400);

  /// Troca dos caracteres aleatórios (o "chiado"): a cada 60 ms.
  static const glyphStep = Duration(milliseconds: 60);

  /// Caracteres do embaralhado (igual ao web).
  static const glyphs = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789#%&*@\$!?<>/=+';

  /// Primeiro quarto da resolução: tudo embaralhado; depois, uma letra por vez.
  static const scrambleHead = .25;

  @override
  State<SsScrambleText> createState() => _SsScrambleTextState();
}

class _SsScrambleTextState extends State<SsScrambleText> with SingleTickerProviderStateMixin {
  // preserve: a pausa vale o tempo certo mesmo com a animação do sistema desligada.
  late final AnimationController _c = AnimationController(vsync: this, animationBehavior: AnimationBehavior.preserve)
    ..addStatusListener(_status);
  int _i = 0;
  bool? _reduzido;

  List<String> get _frases => widget.phrases;
  bool get _temProxima => _frases.length > 1 && (widget.loop || _i < _frases.length - 1);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final r = reduceMotion(context);
    if (r == _reduzido) return;
    _reduzido = r;
    _comecar();
  }

  @override
  void didUpdateWidget(SsScrambleText old) {
    super.didUpdateWidget(old);
    if (listEquals(old.phrases, widget.phrases) &&
        old.duration == widget.duration &&
        old.pause == widget.pause &&
        old.loop == widget.loop) {
      return;
    }
    _i = 0;
    _comecar();
  }

  /// Começa a frase [_i]: resolve (sem reduzir) e espera a pausa se houver próxima.
  void _comecar() {
    _c.stop();
    final reduzido = _reduzido ?? false;
    final total = _frases.isEmpty
        ? Duration.zero
        : (reduzido ? Duration.zero : widget.duration) + (_temProxima ? widget.pause : Duration.zero);
    if (total == Duration.zero) {
      _c.value = 1;
      return;
    }
    _c.duration = total;
    _c.forward(from: 0);
  }

  void _status(AnimationStatus s) {
    if (s != AnimationStatus.completed || !_temProxima) return;
    setState(() => _i = (_i + 1) % _frases.length);
    _comecar();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// Quanto da resolução já passou (0..1); 1 com movimento reduzido.
  double get _progresso {
    if (_reduzido ?? false) return 1;
    final total = _c.duration?.inMicroseconds ?? 0;
    final res = widget.duration.inMicroseconds;
    if (total == 0 || res == 0) return 1;
    return (_c.value * total / res).clamp(0.0, 1.0);
  }

  int get _passo {
    final total = _c.duration?.inMicroseconds ?? 0;
    return (_c.value * total) ~/ SsScrambleText.glyphStep.inMicroseconds;
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final base = AppTheme.number(context, color: c.ink).merge(widget.style);
    final tons = [c.accentText, c.successText, c.aquecText, c.dangerText];
    if (_frases.isEmpty) return const SizedBox.shrink();
    final frase = _frases[_i];
    final maior = _frases.reduce((a, b) => b.length > a.length ? b : a);
    return Semantics(
      label: frase,
      container: true,
      child: ExcludeSemantics(
        child: Stack(
          alignment: AlignmentDirectional.topStart,
          children: [
            // Reserva a largura (e as quebras) da frase mais longa: mono, então só a contagem importa.
            Visibility(
              visible: false,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: Text(maior.replaceAll(RegExp(r'\S'), '0'), style: base),
            ),
            AnimatedBuilder(
              animation: _c,
              builder: (context, _) =>
                  Text.rich(TextSpan(children: _spans(frase, _progresso, _passo, tons)), style: base),
            ),
          ],
        ),
      ),
    );
  }

  List<InlineSpan> _spans(String frase, double p, int passo, List<Color> tons) {
    if (p >= 1) return [TextSpan(text: frase)];
    final n = frase.length;
    final out = <InlineSpan>[];
    final resolvido = StringBuffer();
    void fecha() {
      if (resolvido.isEmpty) return;
      out.add(TextSpan(text: resolvido.toString()));
      resolvido.clear();
    }

    for (var k = 0; k < n; k++) {
      final ch = frase[k];
      final limite = SsScrambleText.scrambleHead + (1 - SsScrambleText.scrambleHead) * (k + 1) / n;
      if (ch.trim().isEmpty || p >= limite) {
        resolvido.write(ch);
        continue;
      }
      fecha();
      final h = _hash(k, passo, _i);
      out.add(
        TextSpan(
          text: SsScrambleText.glyphs[h % SsScrambleText.glyphs.length],
          style: TextStyle(color: tons[(h ~/ 7) % tons.length]),
        ),
      );
    }
    fecha();
    return out;
  }
}

/// Pseudoaleatório determinístico (mesmo quadro, mesmo caractere): captura e teste estáveis.
int _hash(int k, int passo, int frase) {
  var x = (k * 73856093) ^ (passo * 19349663) ^ (frase * 83492791);
  x = (x ^ (x >> 13)) * 1274126177;
  return (x ^ (x >> 16)) & 0x7fffffff;
}
