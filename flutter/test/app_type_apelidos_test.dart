// v1.130.0 (minhasuite/issues#457): os nomes antigos do AppType são apelidos @Deprecated do degrau novo, por uma
// versão. Único arquivo do pacote que usa os apelidos, e só para conferir o valor deles; sai junto com eles.
// ignore_for_file: deprecated_member_use_from_same_package
import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('os apelidos valem o degrau novo', () {
    expect(AppType.micro, AppType.caption);
    expect(AppType.label, AppType.caption);
    expect(AppType.meta, AppType.caption);
    expect(AppType.sub, AppType.detail);
    expect(AppType.set, AppType.detail);
    expect(AppType.md, AppType.body);
    expect(AppType.lg, AppType.title);
    expect(AppType.headerTitle, AppType.title);
    expect(AppType.label, 12);
    expect(AppType.body, 16);
  });
}
