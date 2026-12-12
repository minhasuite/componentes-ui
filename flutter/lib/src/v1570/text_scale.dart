// v1.57.0: o teto da fonte do sistema nos apps (o "fonte grande" do Android passa de 1,6 e quebra as telas densas).
import 'package:flutter/widgets.dart';

/// O maior tamanho de fonte que os apps da suíte aceitam do sistema: 1,6×, o "fonte grande" do Android.
///
/// É o mesmo valor que a auditoria de acessibilidade usa (`ssA11yAudit` e `ssA11yLargeText`, no
/// `package:componentes_ui/testing.dart`): o teto e o teste não se afastam.
const double ssMaxTextScale = 1.6;

/// Limita a fonte do sistema a [ssMaxTextScale] para tudo abaixo dele. Entre 1,0 e 1,6 nada muda; acima, o
/// texto fica em 1,6× (a escala menor que 1 do sistema também passa como está).
///
/// Vai no `builder:` de **todo** `MaterialApp` do app (o `.router` e os simples de splash e login), por fora do
/// resto que o app põe ali:
///
/// ```dart
/// MaterialApp.router(
///   builder: (context, child) => SsTextScaleClamp(child: child ?? const SizedBox.shrink()),
/// );
/// ```
class SsTextScaleClamp extends StatelessWidget {
  const SsTextScaleClamp({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(maxScaleFactor: ssMaxTextScale, child: child);
}
