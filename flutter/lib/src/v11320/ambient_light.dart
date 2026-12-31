import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../motion.dart';
import '../v11250/system_bars.dart';

/// v1.132.0 (minhasuite/issues#465, ui-design 6b): a luz ambiente da foto de destaque. A cor dominante da foto,
/// menos saturada e com a luminância limitada, misturada ao fundo do tema, num degradê **parado** do alto (a cor) até
/// o fundo da tela. Vai no topo da tela de detalhe com foto real (planta, destino, progresso), normalmente pela opção
/// `ambient:` do [SsSliverHeader], que pinta a faixa da barra de status e da barra com ela.
///
/// - [image]: o mesmo `ImageProvider` da capa (no app com cache em disco, o `CachedNetworkImageProvider` dela), para
///   usar o mesmo cache. A cor sai uma vez por imagem, fora do build: a imagem reduzida a 32 px, a cor que mais
///   aparece (quantização simples) e um cache de memória com limite ([cacheSize]) pela chave da imagem.
/// - [color]: a cor já conhecida (a média que veio da API); com ela, nada é calculado.
/// - Enquanto carrega, se a foto falhar ou sem [image] e [color]: a cor da marca ([SsColors.accent]), pela mesma conta.
/// - Ao chegar a cor da foto, um fade curto ([SsMotion.short]); sem fade com "reduzir movimento".
/// - O estilo dos ícones da barra de status sai da luminância da cor final, por um
///   `AnnotatedRegion<SystemUiOverlayStyle>` aqui dentro: o produto não monta `SystemUiOverlayStyle`.
/// - Sem animação contínua, sem `BackdropFilter`, sem desfoque.
///
/// Só com foto real do conteúdo, só no topo da tela de detalhe; nunca em lista, atrás de texto longo ou na tela
/// inteira (ui-design 6b). Quem não usa a peça não vê mudança.
///
/// ```dart
/// SsSliverHeader(
///   title: planta.apelido,
///   background: capa,
///   ambient: SsAmbientLight(image: CachedNetworkImageProvider(planta.fotoUrl)),
/// )
/// ```
class SsAmbientLight extends StatefulWidget {
  const SsAmbientLight({super.key, this.image, this.color, this.child});

  /// A foto de destaque (o mesmo provider da capa).
  final ImageProvider? image;

  /// A cor da foto, já conhecida: pula o cálculo.
  final Color? color;

  /// Por cima do degradê (opcional). Sem ele, a peça ocupa o espaço que recebe.
  final Widget? child;

  /// Saturação máxima da cor da foto (0 a 1).
  static const maxSaturation = .35;

  /// A luminosidade (HSL) da cor da foto fica entre estes dois, para foto quase branca ou quase preta.
  static const minLightness = .30;
  static const maxLightness = .70;

  /// Quanto da cor da foto entra no fundo do tema, no claro e no escuro (antes da trava de contraste).
  static const strengthLight = .34;
  static const strengthDark = .38;

  /// Contraste mínimo do texto da barra e dos ícones da barra de status sobre a cor final (com folga sobre o 4,5).
  static const minContrast = 4.6;

  /// Quantas cores de foto ficam no cache de memória.
  static const cacheSize = 64;

  static final _cache = <Object, Color>{}; // em ordem de inserção: o primeiro é o mais antigo
  static final _pending = <Object, Future<Color?>>{};

  /// Limpa o cache de cores (testes).
  @visibleForTesting
  static void clearCache() {
    _cache.clear();
    _pending.clear();
  }

  /// A cor que vai no alto do degradê: [photo] com a saturação até [maxSaturation] e a luminosidade entre
  /// [minLightness] e [maxLightness], misturada ao [background] (o `scaffoldBackgroundColor`). A mistura desce até
  /// que [ink] (o texto da barra, `SsColors.ink`) e os ícones da barra de status passem [minContrast]:1 em toda a
  /// faixa do degradê, do fundo à cor final, seja qual for a cor da foto.
  static Color tone(Color photo, {required Color background, required Color ink}) {
    final hsl = HSLColor.fromColor(photo.withValues(alpha: 1));
    final calma = hsl
        .withSaturation(math.min(hsl.saturation, maxSaturation))
        .withLightness(hsl.lightness.clamp(minLightness, maxLightness))
        .toColor();
    final fundo = background.withValues(alpha: 1);
    final escuro = fundo.computeLuminance() < .5;
    var forca = escuro ? strengthDark : strengthLight;
    while (forca > 0 && !_faixaPassa(fundo, calma, forca, ink)) {
      forca -= .02;
    }
    return ssMix(fundo, calma, math.max(0, forca));
  }

  static bool _faixaPassa(Color fundo, Color cor, double forca, Color ink) {
    for (var i = 0; i <= 10; i++) {
      final c = ssMix(fundo, cor, forca * i / 10);
      if (ssContrast(ink, c) < minContrast) return false;
      if (ssContrast(_icone(iconBrightnessFor(c)), c) < minContrast) return false;
    }
    return true;
  }

  static Color _icone(Brightness b) => b == Brightness.dark ? AppColors.scrim : AppColors.onDark;

  /// O brilho dos ícones da barra de status sobre [color]: escuros ou claros, o que contrastar mais.
  static Brightness iconBrightnessFor(Color color) =>
      ssContrast(AppColors.scrim, color) >= ssContrast(AppColors.onDark, color) ? Brightness.dark : Brightness.light;

  /// O estilo das barras sobre [color] (o do [SsSystemBars] para um fundo daquele brilho).
  static SystemUiOverlayStyle overlayStyleFor(Color color) =>
      SsSystemBars.styleFor(iconBrightnessFor(color) == Brightness.dark ? Brightness.light : Brightness.dark);

  /// A cor dominante de [image] (nula se a foto falhar), uma vez por imagem: reduzida a 32 px, quantizada e
  /// guardada no cache. Da segunda vez em diante volta na hora (`SynchronousFuture`).
  static Future<Color?> dominantColor(ImageProvider image) {
    final hit = _cache.remove(image);
    if (hit != null) {
      _cache[image] = hit; // a mais recente vai para o fim
      return SynchronousFuture(hit);
    }
    return _pending[image] ??= _calcular(image).catchError((Object _) => null).then((cor) {
      _pending.remove(image);
      if (cor != null) {
        _cache[image] = cor;
        while (_cache.length > cacheSize) {
          _cache.remove(_cache.keys.first);
        }
      }
      return cor;
    });
  }

  static Future<Color?> _calcular(ImageProvider image) async {
    final pronto = Completer<ui.Image?>();
    final stream = ResizeImage(image, width: 32, height: 32).resolve(ImageConfiguration.empty);
    late final ImageStreamListener ouvinte;
    ouvinte = ImageStreamListener(
      (info, _) {
        if (!pronto.isCompleted) pronto.complete(info.image.clone());
        info.dispose();
        stream.removeListener(ouvinte);
      },
      onError: (_, _) {
        if (!pronto.isCompleted) pronto.complete(null);
        stream.removeListener(ouvinte);
      },
    );
    stream.addListener(ouvinte);
    final img = await pronto.future;
    if (img == null) return null;
    try {
      final dados = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      return dados == null ? null : dominantFromRgba(dados.buffer.asUint8List());
    } finally {
      img.dispose();
    }
  }

  /// A cor que mais aparece em [rgba] (pixels RGBA de 8 bits): cada pixel cai numa caixa de 4 bits por canal, a
  /// caixa com mais peso ganha (pixel com cor pesa mais que cinza, para o fundo branco ou o céu não engolir a
  /// planta) e a cor é a média dos pixels dela. Transparente não conta; sem pixel, nula.
  static Color? dominantFromRgba(Uint8List rgba) {
    final peso = <int, double>{};
    final soma = <int, List<double>>{};
    for (var i = 0; i + 3 < rgba.length; i += 4) {
      if (rgba[i + 3] < 128) continue;
      final r = rgba[i], g = rgba[i + 1], b = rgba[i + 2];
      final maior = math.max(r, math.max(g, b)), menor = math.min(r, math.min(g, b));
      final w = 1 + 2 * (maior - menor) / 255;
      final caixa = (r >> 4) << 8 | (g >> 4) << 4 | (b >> 4);
      peso[caixa] = (peso[caixa] ?? 0) + w;
      final s = soma[caixa] ??= [0, 0, 0, 0];
      s[0] += r;
      s[1] += g;
      s[2] += b;
      s[3] += 1;
    }
    if (peso.isEmpty) return null;
    final ganha = peso.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    final s = soma[ganha]!;
    return Color.fromARGB(255, (s[0] / s[3]).round(), (s[1] / s[3]).round(), (s[2] / s[3]).round());
  }

  @override
  State<SsAmbientLight> createState() => _SsAmbientLightState();
}

class _SsAmbientLightState extends State<SsAmbientLight> {
  Color? _foto;
  ImageProvider? _pedida;

  @override
  void initState() {
    super.initState();
    _buscar();
  }

  @override
  void didUpdateWidget(SsAmbientLight old) {
    super.didUpdateWidget(old);
    if (old.image != widget.image || old.color != widget.color) _buscar();
  }

  void _buscar() {
    final image = widget.image;
    if (widget.color != null || image == null) {
      _pedida = null;
      _foto = null;
      return;
    }
    if (image == _pedida) return;
    _pedida = image;
    _foto = null;
    // Já no cache, a cor volta na hora (dentro do initState/didUpdateWidget): vai direto, sem setState.
    var naHora = true;
    SsAmbientLight.dominantColor(image).then((cor) {
      if (!mounted || _pedida != image || cor == null) return;
      if (naHora) {
        _foto = cor;
      } else {
        setState(() => _foto = cor);
      }
    });
    naHora = false;
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final fundo = Theme.of(context).scaffoldBackgroundColor;
    final fonte = widget.color ?? _foto ?? c.accent;
    final alvo = SsAmbientLight.tone(fonte, background: fundo, ink: c.ink);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SsAmbientLight.overlayStyleFor(alvo),
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: alvo),
        duration: reduceMotion(context) ? Duration.zero : SsMotion.short,
        curve: SsMotion.standard,
        builder: (context, cor, child) => DecoratedBox(
          key: const ValueKey('ss-ambient-light'),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [cor ?? alvo, fundo],
            ),
          ),
          child: child,
        ),
        child: widget.child ?? const SizedBox.expand(),
      ),
    );
  }
}

/// v1.132.0 (minhasuite/issues#465, ui-design 6b): o halo discreto na cor do produto atrás do número de destaque,
/// **só no tema escuro**. Um brilho radial parado na cor primária ([SsColors.accent], ou [color]) com alfa baixo,
/// pintado por trás do [child] sem mudar o tamanho nem o layout dele. No tema claro devolve o [child] como está.
/// Sem animação.
///
/// Só atrás de um número de destaque (o valor do [SsHeroCard] com `halo: true`, o total da tela de progresso):
/// nunca atrás de texto longo nem em item de lista.
class SsHalo extends StatelessWidget {
  const SsHalo({super.key, required this.child, this.color});

  final Widget child;

  /// A cor do brilho (padrão: a primária do produto).
  final Color? color;

  /// Alfa do brilho no centro.
  static const alpha = .30;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    if (!c.isDark) return child;
    return CustomPaint(key: const ValueKey('ss-halo'), painter: _HaloPainter(color ?? c.accent), child: child);
  }
}

class _HaloPainter extends CustomPainter {
  _HaloPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final centro = size.center(Offset.zero);
    final raio = size.longestSide * .7;
    final area = Rect.fromCircle(center: centro, radius: raio);
    canvas.drawCircle(
      centro,
      raio,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: SsHalo.alpha),
            color.withValues(alpha: 0),
          ],
        ).createShader(area),
    );
  }

  @override
  bool shouldRepaint(_HaloPainter old) => old.color != color;
}
