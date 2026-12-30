/// v1.0.1: ajudas de teste para os apps (só em `test/`, nunca em `lib/`).
///
/// ```dart
/// import 'package:componentes_ui/testing.dart';
///
/// await tester.tap(find.ssTooltip('Editar'));
/// ```
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'src/ss_odometer.dart' show SsOdometer;

export 'src/v100/fonts.dart' show ssPreloadFonts;
// v1.9: a auditoria de acessibilidade para os testes de tela dos apps.
export 'src/v19/paridade_web/a11y_audit.dart';
// v1.123.0: o teste da tela inicial (ui-design 4b): herói primeiro, nada sob o botão flutuante, 4 modos e PNG.
export 'src/v11230/home_check.dart' show ssHomeScreenCheck, ssHeroFirstProblems, ssFabOverlapProblems, SsHomeMode;
// v1.125.0: o teste das áreas do sistema (ui-design 6b): 3 botões e gestos, claro e escuro, nada sob as barras, PNG.
export 'src/v11250/system_area_check.dart' show ssSystemAreaCheck, ssSystemAreaProblems, SsSystemAreaMode;

/// Finders que entendem o `material_ui` (Flutter 3.50).
extension SsFinders on CommonFinders {
  /// Par do `find.byTooltip` (mesmo comportamento) que acha também o `Tooltip`
  /// do `material_ui`: o do `flutter_test` olha o `RawTooltip` pela semântica e,
  /// quando o tooltip tem `excludeFromSemantics: true` (o `SsHeaderAction`, por
  /// exemplo), só o `Tooltip` do Material do SDK, outro tipo desde o 3.50.
  Finder ssTooltip(Pattern message, {bool skipOffstage = true}) {
    bool bate(String? t) => t != null && (message is RegExp ? message.hasMatch(t) : t == message);
    // A mesma regra do find.byTooltip (um alvo só por tooltip): o RawTooltip pela
    // semântica; o Tooltip só quando ele não vai à semântica ou não tem mensagem.
    return byWidgetPredicate(
      (w) {
        if (w is Tooltip) {
          final texto = w.message ?? w.richMessage?.toPlainText() ?? '';
          if ((w.excludeFromSemantics ?? false) || texto.isEmpty) return bate(texto);
        }
        return w is RawTooltip && bate(w.semanticsTooltip);
      },
      description: 'tooltip "$message"',
      skipOffstage: skipOffstage,
    );
  }

  /// v1.14.1: acha um valor na tela com ou sem o odômetro da v1.14.0 (o `SsKpiCard`, o `SsStatCard`, o
  /// `SsAmount(animate: true)` e o `SsPeriodCompare` desenham cada dígito numa coluna, e o `find.text` deixa de
  /// achar). Casa o [SsOdometer] com esse texto e qualquer `Text`/`Text.rich` com o mesmo texto, então o teste
  /// não muda se o app passar a usar `animate: false`.
  ///
  /// ```dart
  /// expect(find.ssValue('R\$ 4.870,00'), findsOneWidget);
  /// ```
  Finder ssValue(Pattern value, {bool skipOffstage = true}) {
    bool bate(String? t) => t != null && (value is RegExp ? value.hasMatch(t) : t == value);
    return byWidgetPredicate(
      (w) {
        if (w is SsOdometer) return bate(w.text);
        if (w is Text) {
          // O Text dentro do odômetro é um dígito só: não conta (quem conta é o SsOdometer).
          return bate(w.data ?? w.textSpan?.toPlainText());
        }
        return false;
      },
      description: 'valor "$value"',
      skipOffstage: skipOffstage,
    );
  }
}
