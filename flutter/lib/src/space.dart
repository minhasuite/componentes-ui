/// v1.124.0: a escala de espaçamento da suíte (grade de 8, com o 4 só para ajuste fino).
///
/// Todo respiro de tela (`EdgeInsets`, `SizedBox`, `Gap`, `spacing:`/`runSpacing:`) sai daqui,
/// pelo nome do uso, e não de número solto:
///
/// ```dart
/// Padding(padding: const EdgeInsets.all(SsSpace.standard), child: ...)
/// const SizedBox(height: SsSpace.betweenGroups)
/// Wrap(spacing: SsSpace.inGroup, runSpacing: SsSpace.inGroup, children: ...)
/// ```
///
/// No web são os mesmos px na escala do Tailwind (4 px por passo): `p-1` 4, `p-2` 8,
/// `p-3` 12, `p-4` 16, `p-6` 24, `p-8` 32, `p-12` 48. A densidade (`SsDensity`) também
/// só usa valores daqui, e `SsDensity.space(v)` devolve sempre um deles.
///
/// A trava `dart run componentes_ui:conferir_espacamento <pasta>` acusa literal fora da
/// escala; exceção por linha com `// ss-space: ok <motivo>`.
abstract final class SsSpace {
  /// 4: ajuste fino (ícone e texto colados, selo junto do título, fio entre linhas de um
  /// mesmo bloco). Nunca como respiro entre peças.
  static const double fine = 4;

  /// 8: dentro do grupo (rótulo e campo, ícone e texto, chips lado a lado, linhas de um
  /// mesmo item).
  static const double inGroup = 8;

  /// 12: entre itens de uma lista ou de um formulário (um campo e o seguinte).
  static const double betweenItems = 12;

  /// 16: o padrão (margem da tela no celular, respiro do card, entre cards).
  static const double standard = 16;

  /// 24: entre grupos (um bloco de campos e o seguinte, card e o título da próxima
  /// seção).
  static const double betweenGroups = 24;

  /// 32: entre seções de uma tela.
  static const double betweenSections = 32;

  /// 48: bloco (topo de tela vazia, ilustração e o texto do estado, fim da rolagem).
  static const double block = 48;

  /// A escala inteira, em ordem crescente e sem repetidos.
  static const List<double> values = [fine, inGroup, betweenItems, standard, betweenGroups, betweenSections, block];

  /// O valor da escala mais perto de [v]: ≤ 0 vira 0, empate vai para o maior (10 → 12)
  /// e acima de 48 vai para o múltiplo de 8 mais perto (60 → 64, empate para cima).
  static double nearest(double v) {
    if (v.isNaN || v <= 0) return 0;
    if (v > block) return (v / 8).roundToDouble() * 8;
    var melhor = values.first;
    for (final s in values) {
      if ((s - v).abs() <= (melhor - v).abs()) melhor = s;
    }
    return melhor;
  }
}
