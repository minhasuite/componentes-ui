// v1.70.0 (meu-gestor#205): os textos do voto "Útil / Não útil" ([SsFeedbackVote]). As mesmas chaves, em snake_case,
// estão no `componentes_ui.feedback_vote.*` da gem. O idioma segue o do [SsStrings].
import 'package:material_ui/material_ui.dart';

import '../ss_strings.dart';

/// Textos da v1.68: `SsFeedbackStrings.of(context)` (pt, en ou es pelo idioma do [SsStrings]). O rótulo passado ao
/// widget sempre ganha destes.
class SsFeedbackStrings {
  const SsFeedbackStrings({
    required this.question,
    required this.useful,
    required this.notUseful,
    required this.sending,
    required this.error,
    required this.retry,
  });

  /// A pergunta ao lado dos botões ("Este aviso ajudou?"); também é o nome do grupo no leitor de tela.
  final String question;

  /// O rótulo do polegar para cima ("Útil").
  final String useful;

  /// O rótulo do polegar para baixo ("Não útil").
  final String notUseful;

  /// O nome do carregando no botão tocado, no leitor de tela ("Enviando…").
  final String sending;

  /// A mensagem curta quando o envio do voto falha.
  final String error;

  /// A ação que repete o último voto ("Tentar de novo").
  final String retry;

  static SsFeedbackStrings of(BuildContext context) => forLocale(SsStrings.of(context).locale);

  static SsFeedbackStrings forLocale(Locale l) => switch (l.languageCode) {
    'en' => en,
    'es' => es,
    _ => pt,
  };

  static const pt = SsFeedbackStrings(
    question: 'Este aviso ajudou?',
    useful: 'Útil',
    notUseful: 'Não útil',
    sending: 'Enviando…',
    error: 'Não deu para enviar seu voto.',
    retry: 'Tentar de novo',
  );

  static const en = SsFeedbackStrings(
    question: 'Was this notice helpful?',
    useful: 'Helpful',
    notUseful: 'Not helpful',
    sending: 'Sending…',
    error: "Couldn't send your vote.",
    retry: 'Try again',
  );

  static const es = SsFeedbackStrings(
    question: '¿Te ayudó este aviso?',
    useful: 'Útil',
    notUseful: 'No útil',
    sending: 'Enviando…',
    error: 'No se pudo enviar tu voto.',
    retry: 'Reintentar',
  );
}
