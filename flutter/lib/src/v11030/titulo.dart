import 'package:material_ui/material_ui.dart';

import '../ss_scramble_text.dart';

/// v1.103.0 (minhasuite/issues#354): o título da tela de entrada e do onboarding. Com [scramble], o texto se decifra
/// ao aparecer ([SsScrambleText] com a fonte herdada, mesma fonte, tamanho e cor do [style]); o leitor de tela lê
/// um cabeçalho só, com o texto final. Sem [scramble], igual ao de antes da v1.103.0 (`Semantics` + `Text`).
/// Interno: os apps usam pelos parâmetros `scrambleTitle`/`scrambleTitles` das peças.
Widget ssTituloQueDecifra(String text, {required TextStyle style, TextAlign? textAlign, bool scramble = true}) {
  if (!scramble) {
    return Semantics(
      header: true,
      child: Text(text, textAlign: textAlign, style: style),
    );
  }
  return Semantics(
    header: true,
    container: true,
    label: text,
    child: ExcludeSemantics(
      child: SsScrambleText(text, mono: false, textAlign: textAlign, style: style),
    ),
  );
}
