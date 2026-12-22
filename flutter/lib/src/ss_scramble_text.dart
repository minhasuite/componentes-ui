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
/// v1.103.0: [mono] falso herda a fonte de quem está em volta (o `DefaultTextStyle` mesclado com o [style]), para
/// títulos na fonte de exibição: a reserva passa a ser uma cópia invisível da frase mais longa na mesma fonte, e a
/// camada animada fica por cima, com as mesmas quebras de linha da frase final (sem quebra extra) e sem mudar o
/// tamanho. [textAlign] alinha as duas (título centralizado).
///
/// ```dart
/// SsScrambleText('Detalhe faz o produto')
/// const SsScrambleText.cycle(['Detalhe faz o produto', 'Cuidado vira hábito'])
/// SsScrambleText('Entrar', mono: false, textAlign: TextAlign.center, style: AppTheme.display(context))
/// ```
class SsScrambleText extends StatefulWidget {
  /// Uma frase: resolve uma vez e para.
  SsScrambleText(
    String text, {
    super.key,
    this.duration = defaultDuration,
    this.pause = defaultPause,
    this.style,
    this.mono = true,
    this.textAlign,
  }) : phrases = [text],
       loop = false;

  /// Várias frases em ciclo. Com [loop] falso, para na última.
  const SsScrambleText.cycle(
    this.phrases, {
    super.key,
    this.duration = defaultDuration,
    this.pause = defaultPause,
    this.loop = true,
    this.style,
    this.mono = true,
    this.textAlign,
  });

  /// As frases, na ordem; vazia não mostra nada.
  final List<String> phrases;

  /// Tempo de embaralhar e resolver uma frase (a última letra assenta no fim).
  final Duration duration;

  /// Quanto cada frase fica parada antes de trocar.
  final Duration pause;

  /// Com várias frases: volta à primeira depois da última.
  final bool loop;

  /// Mesclado por cima do `AppTheme.number` (DM Mono, 16, tinta do tema) ou, com [mono] falso, do
  /// `DefaultTextStyle` de quem está em volta.
  final TextStyle? style;

  /// v1.103.0: verdadeiro (padrão) usa DM Mono e reserva a largura pela contagem; falso herda a fonte (ver acima).
  final bool mono;

  /// v1.103.0: alinhamento do texto (ex. [TextAlign.center] num título centralizado).
  final TextAlign? textAlign;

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
    final base = widget.mono
        ? AppTheme.number(context, color: c.ink).merge(widget.style)
        : DefaultTextStyle.of(context).style.merge(widget.style);
    final tons = [c.accentText, c.successText, c.aquecText, c.dangerText];
    if (_frases.isEmpty) return const SizedBox.shrink();
    final frase = _frases[_i];
    final maior = _frases.reduce((a, b) => b.length > a.length ? b : a);
    return Semantics(
      label: frase,
      container: true,
      child: ExcludeSemantics(
        child: widget.mono ? _mono(base, frase, maior, tons) : _herdada(base, frase, maior, tons),
      ),
    );
  }

  Widget _mono(TextStyle base, String frase, String maior, List<Color> tons) => Stack(
    alignment: AlignmentDirectional.topStart,
    children: [
      // Reserva a largura (e as quebras) da frase mais longa: mono, então só a contagem importa.
      Visibility(
        visible: false,
        maintainSize: true,
        maintainAnimation: true,
        maintainState: true,
        child: Text(maior.replaceAll(RegExp(r'\S'), '0'), style: base, textAlign: widget.textAlign),
      ),
      AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Text.rich(
          TextSpan(children: _spans(frase, _progresso, _passo, tons)),
          style: base,
          textAlign: widget.textAlign,
        ),
      ),
    ],
  );

  /// Fonte herdada: a frase mais longa, medida na mesma fonte e largura (a "cópia invisível", sem widget de texto a
  /// mais na árvore), dá o tamanho; por cima, a frase com as quebras da final e sem quebrar sozinha (glifo mais largo
  /// passa um pouco da linha, sem cortar e sem empurrar nada). Pronta, é igual a um `Text` comum.
  Widget _herdada(TextStyle base, String frase, String maior, List<Color> tons) => LayoutBuilder(
    builder: (context, box) {
      final m = _medida(context, base, frase, maior, box.maxWidth);
      final altura = DefaultTextStyle.of(context).textHeightBehavior;
      return SizedBox.fromSize(
        size: box.constrain(m.tamanho),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) => Text.rich(
                  TextSpan(
                    children: _spans(frase, _progresso, _passo, tons, quebras: m.quebras, omitir: m.omitir),
                  ),
                  style: base,
                  textAlign: widget.textAlign,
                  textHeightBehavior: altura,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  Object? _medidaChave;
  _Medida? _medidaCache;

  /// Tamanho da frase mais longa (como o `RenderParagraph` de um `Text` mediria) e, da frase atual, onde cada linha
  /// começa (fora a 1ª) e os espaços do fim de cada linha (que somem na quebra).
  _Medida _medida(BuildContext context, TextStyle base, String frase, String maior, double largura) {
    final escala = MediaQuery.textScalerOf(context);
    final dir = Directionality.of(context);
    final altura = DefaultTextStyle.of(context).textHeightBehavior;
    final alinha = widget.textAlign ?? TextAlign.start;
    final chave = (frase, maior, base, escala, dir, altura, alinha, largura);
    if (_medidaChave == chave && _medidaCache != null) return _medidaCache!;
    TextPainter mede(String t) => TextPainter(
      text: TextSpan(text: t, style: base),
      textAlign: alinha,
      textDirection: dir,
      textScaler: escala,
      textHeightBehavior: altura,
    )..layout(maxWidth: largura);
    final grande = mede(maior);
    final tamanho = grande.size;
    grande.dispose();
    final tp = mede(frase);
    final quebras = <int>{};
    final omitir = <int>{};
    var off = 0;
    while (off < frase.length) {
      final linha = tp.getLineBoundary(TextPosition(offset: off));
      if (linha.end <= off) break;
      var fim = linha.end;
      while (fim < frase.length && frase[fim].trim().isEmpty) {
        fim++;
      }
      if (fim < frase.length) {
        quebras.add(fim);
        for (var k = fim - 1; k >= off && frase[k].trim().isEmpty; k--) {
          omitir.add(k);
        }
      }
      off = fim;
    }
    tp.dispose();
    _medidaChave = chave;
    return _medidaCache = _Medida(tamanho, quebras, omitir);
  }

  List<InlineSpan> _spans(
    String frase,
    double p,
    int passo,
    List<Color> tons, {
    Set<int> quebras = const {},
    Set<int> omitir = const {},
  }) {
    if (p >= 1 && quebras.isEmpty) return [TextSpan(text: frase)];
    final n = frase.length;
    final out = <InlineSpan>[];
    final resolvido = StringBuffer();
    void fecha() {
      if (resolvido.isEmpty) return;
      out.add(TextSpan(text: resolvido.toString()));
      resolvido.clear();
    }

    for (var k = 0; k < n; k++) {
      if (omitir.contains(k)) continue;
      if (quebras.contains(k)) resolvido.write('\n');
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

class _Medida {
  const _Medida(this.tamanho, this.quebras, this.omitir);
  final Size tamanho;
  final Set<int> quebras;
  final Set<int> omitir;
}
