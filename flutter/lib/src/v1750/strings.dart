// v1.75.0 (minhasuite/issues#253): os textos do bloqueio por biometria/PIN ([SsLockGate], [ssConfirmLockToggle]).
// O idioma segue o do [SsStrings].
import 'package:material_ui/material_ui.dart';

import '../ss_strings.dart';

/// Textos da v1.75: `SsLockStrings.of(context)` (pt, en ou es pelo idioma do [SsStrings]). O rótulo passado ao
/// widget sempre ganha destes.
class SsLockStrings {
  const SsLockStrings({required this.unlock, required this.unavailable, required this.covered});

  /// O botão da tela trancada ("Desbloquear").
  final String unlock;

  /// O aviso ao ligar a chave num aparelho sem biometria nem PIN.
  final String unavailable;

  /// O nome da capa que esconde o app fora do primeiro plano, no leitor de tela.
  final String covered;

  static SsLockStrings of(BuildContext context) => forLocale(SsStrings.of(context).locale);

  static SsLockStrings forLocale(Locale l) => switch (l.languageCode) {
    'en' => en,
    'es' => es,
    _ => pt,
  };

  static const pt = SsLockStrings(
    unlock: 'Desbloquear',
    unavailable: 'Configure uma biometria ou PIN no aparelho primeiro.',
    covered: 'App bloqueado',
  );

  static const en = SsLockStrings(
    unlock: 'Unlock',
    unavailable: 'Set up a fingerprint, face or PIN on this device first.',
    covered: 'App locked',
  );

  static const es = SsLockStrings(
    unlock: 'Desbloquear',
    unavailable: 'Configura una huella, rostro o PIN en el dispositivo primero.',
    covered: 'App bloqueada',
  );
}
