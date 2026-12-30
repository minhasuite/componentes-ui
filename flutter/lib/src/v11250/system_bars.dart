import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart' show SsColors;

/// v1.125.0 (minhasuite/issues#462, ui-design 6b): liga a tela de ponta a ponta. Chame no `main`, antes do
/// `runApp`, e de novo ao sair de uma tela cheia (`immersiveSticky`) para voltar ao normal.
///
/// Faz o `SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge)` e deixa as barras de status e de
/// navegação transparentes, sem o véu que o Android põe sob os 3 botões (quem pinta a faixa é o
/// [SsSystemBars]). Pode ser chamada quantas vezes quiser: repete o mesmo estado. Fora do Android, e nos testes
/// (sem o canal da plataforma), não faz nada.
///
/// ```dart
/// void main() {
///   ssEdgeToEdge();
///   runApp(const MeuApp());
/// }
/// ```
Future<void> ssEdgeToEdge() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  final dark = WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
  try {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(SsSystemBars.styleFor(dark ? Brightness.dark : Brightness.light));
  } on MissingPluginException {
    // Teste de widget sem o canal da plataforma: nada a ligar.
  } on PlatformException {
    // Aparelho que recusa o modo: fica como está, sem derrubar o boot.
  }
}

/// v1.125.0: as barras do sistema pelo tema. Vai no `builder:` do `MaterialApp`:
///
/// ```dart
/// MaterialApp.router(
///   builder: (context, child) => SsSystemBars(child: child!),
/// )
/// ```
///
/// - **Ícones** escuros no tema claro e claros no escuro (status e navegação), por um
///   `AnnotatedRegion<SystemUiOverlayStyle>` que segue o brilho do tema efetivo. O `systemOverlayStyle` que uma tela
///   pede (o `AppBar` em cor, o cabeçalho da `SsTelaBarra`) continua valendo: a região de dentro ganha da de fora.
/// - **3 botões** (navegação de [threeButtonMin] dp ou mais embaixo, ou do lado no modo paisagem): uma faixa da cor da
///   superfície ([SsColors.surface], a mesma da `SsNavBar` e das folhas) atrás dos botões, sem toque e fora do
///   leitor de tela. **Gestos** (a alça, ~24 dp): sem faixa, a tela passa por trás.
///
/// O produto não monta `SystemUiOverlayStyle` nem `SystemChrome` à mão (ui-design 6b, regra "área do sistema é do
/// scaffold"); só a tela cheia legítima esconde as barras e volta pelo [ssEdgeToEdge].
class SsSystemBars extends StatelessWidget {
  const SsSystemBars({super.key, required this.child});

  final Widget child;

  /// Altura (dp) a partir da qual a barra de navegação é a de 3 botões (48 dp). A de gestos fica em ~16–24 dp.
  static const threeButtonMin = 40.0;

  /// O estilo das barras para o brilho do tema: transparentes, ícones que contrastam e sem o véu do sistema.
  static SystemUiOverlayStyle styleFor(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final icons = dark ? Brightness.light : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: icons,
      // iOS: o "brightness" do fundo, ao contrário do Android.
      statusBarBrightness: brightness,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: icons,
      systemNavigationBarContrastEnforced: false,
      systemStatusBarContrastEnforced: false,
    );
  }

  /// A barra de navegação é a de 3 botões (para quem monta uma tela cheia e precisa saber).
  static bool isThreeButton(BuildContext context) {
    final p = MediaQuery.viewPaddingOf(context);
    return p.bottom >= threeButtonMin || p.left >= threeButtonMin || p.right >= threeButtonMin;
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final p = MediaQuery.viewPaddingOf(context);
    Widget faixa({double? left, double? right, double? top, double? bottom, double? width, double? height}) =>
        Positioned(
          left: left,
          right: right,
          top: top,
          bottom: bottom,
          width: width,
          height: height,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: ColoredBox(key: const ValueKey('ss-system-bars-faixa'), color: c.surface),
            ),
          ),
        );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: styleFor(Theme.of(context).brightness),
      child: Stack(
        textDirection: TextDirection.ltr,
        children: [
          Positioned.fill(child: child),
          if (p.bottom >= threeButtonMin) faixa(left: 0, right: 0, bottom: 0, height: p.bottom),
          // Paisagem com 3 botões: a barra vai para o lado (a esquerda, se a esquerda for do trilho, fica com ele).
          if (p.right >= threeButtonMin) faixa(top: 0, bottom: 0, right: 0, width: p.right),
        ],
      ),
    );
  }
}
