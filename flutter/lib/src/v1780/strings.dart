// v1.78.0 (minha-eva#1): os textos do cartão de aprovação no chat ([SsChatActionCard] com Editar, validade e os
// estados Venceu e Substituído). As mesmas chaves, em snake_case, estão no `componentes_ui.chat_approval.*` da gem.
// O idioma segue o do [SsStrings].
import 'package:material_ui/material_ui.dart';

import '../ss_strings.dart';

/// Textos da v1.78: `SsChatApprovalStrings.of(context)` (pt, en ou es pelo idioma do [SsStrings]).
class SsChatApprovalStrings {
  const SsChatApprovalStrings({required this.edit, required this.expired, required this.replaced});

  /// O botão que pede um ajuste antes de confirmar ("Editar").
  final String edit;

  /// A frase do cartão que passou da validade sem resposta ("Venceu").
  final String expired;

  /// A frase do cartão que um cartão novo (o ajuste pedido) tomou o lugar ("Substituído").
  final String replaced;

  static SsChatApprovalStrings of(BuildContext context) => forLocale(SsStrings.of(context).locale);

  static SsChatApprovalStrings forLocale(Locale l) => switch (l.languageCode) {
    'en' => en,
    'es' => es,
    _ => pt,
  };

  static const pt = SsChatApprovalStrings(edit: 'Editar', expired: 'Venceu', replaced: 'Substituído');
  static const en = SsChatApprovalStrings(edit: 'Edit', expired: 'Expired', replaced: 'Replaced');
  static const es = SsChatApprovalStrings(edit: 'Editar', expired: 'Venció', replaced: 'Reemplazado');
}
