// v1.124.0: a trava da escala de espaçamento (SsSpace).
//   dart run componentes_ui:conferir_espacamento lib               (sai com 1 se achar algo)
//   dart run componentes_ui:conferir_espacamento --relatorio lib   (lista e conta por pasta, sai com 0)
// Exceção por linha: // ss-space: ok <motivo>. Detalhe na seção v1.124.0 do README.
import 'dart:io';

import 'package:componentes_ui/src/conferir_espacamento.dart';

void main(List<String> args) {
  exitCode = ssSpaceMain(args, stdout);
}
