// v1.75.0 (minhasuite/issues#253): o bloqueio por biometria/PIN do app (SsLockGate) e a confirmação ao ligar a chave
// (ssConfirmLockToggle). Veio do LockGate do meu-financeiro-app, sem plugin nativo: quem autentica é o app (local_auth
// no pubspec dele), por callback. Só app: no web quem protege é o login e a sessão.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../ss_button.dart';
import '../ss_toast.dart';
import 'strings.dart';

/// O resultado de uma tentativa de autenticar (o app traduz o plugin para isto).
enum SsLockResult {
  /// Autenticou (digital, rosto ou PIN).
  ok,

  /// A pessoa cancelou ou errou: continua trancado.
  cancelled,

  /// O aparelho não tem biometria nem PIN, ou o plugin não existe: não há com o que trancar, então destranca
  /// (prender a pessoa fora do próprio app é pior).
  unavailable,
}

/// Bloqueio por biometria/PIN na área logada do app. Vai no `builder:` do `MaterialApp.router`, por dentro do
/// [SsTextScaleClamp]:
///
/// ```dart
/// builder: (context, child) => SsTextScaleClamp(
///   child: SsLockGate(
///     enabled: ref.watch(biometricLockProvider),
///     authenticate: unlockWithDevice, // local_auth do app → SsLockResult
///     onSecure: setWindowSecure,      // FLAG_SECURE pelo canal <produto>/window
///     title: 'Minhas Vendas bloqueado',
///     child: child!,
///   ),
/// ),
/// ```
///
/// - **Abertura a frio:** com [enabled], tranca só na primeira vez que o gate é montado no processo. Quem acabou de
///   entrar com a senha (o gate é recriado a cada sessão) não autentica de novo.
/// - **Volta do segundo plano:** tranca de novo se ficou fora mais que [grace] (padrão 1 min). `inactive` (puxar a
///   cortina, chamada) não marca a saída, e o próprio diálogo de biometria, enquanto autentica, não conta como saída.
/// - **Recentes:** fora do primeiro plano, com o bloqueio ligado, uma capa (fundo da página e cadeado) esconde a tela.
/// - **Estado:** o app fica montado por baixo (`Stack` + `Offstage`): trancar não recria telas nem a navegação.
/// - [enabled] é reativo: desligar destranca na hora; ligar não tranca até a próxima saída longa.
/// - [onSecure] é chamado na montagem e a cada mudança de [enabled] (o app liga/limpa o FLAG_SECURE).
/// - [authenticate] que lança conta como [SsLockResult.unavailable].
class SsLockGate extends StatefulWidget {
  const SsLockGate({
    super.key,
    required this.enabled,
    required this.authenticate,
    required this.title,
    required this.child,
    this.onSecure,
    this.grace = const Duration(minutes: 1),
    this.unlockLabel,
  });

  /// A chave "Bloquear com biometria" do aparelho.
  final bool enabled;

  /// Pede a biometria/PIN do aparelho (o app usa o plugin dele).
  final Future<SsLockResult> Function() authenticate;

  /// O título da tela trancada ("Minhas Vendas bloqueado").
  final String title;

  /// Recebe o valor de [enabled] na montagem e a cada mudança.
  final void Function(bool secure)? onSecure;

  /// Quanto tempo fora do app ainda volta sem pedir de novo.
  final Duration grace;

  /// O rótulo do botão (padrão [SsLockStrings.unlock], "Desbloquear").
  final String? unlockLabel;

  final Widget child;

  static bool _coldStart = true;

  /// Volta ao estado de processo novo (a próxima montagem conta como abertura a frio). Só para teste.
  @visibleForTesting
  static void debugResetColdStart() => _coldStart = true;

  @override
  State<SsLockGate> createState() => SsLockGateState();
}

/// O estado do [SsLockGate]. [locked] e [covered] para teste e catálogo.
class SsLockGateState extends State<SsLockGate> with WidgetsBindingObserver {
  late bool _locked;
  bool _covered = false;
  bool _authing = false;
  DateTime? _leftAt;

  /// A tela trancada está à frente do app.
  bool get locked => _locked;

  /// A capa dos recentes está à frente do app.
  bool get covered => _covered;

  @override
  void initState() {
    super.initState();
    _locked = widget.enabled && SsLockGate._coldStart;
    SsLockGate._coldStart = false;
    WidgetsBinding.instance.addObserver(this);
    widget.onSecure?.call(widget.enabled);
    if (_locked) WidgetsBinding.instance.addPostFrameCallback((_) => unlock());
  }

  @override
  void didUpdateWidget(SsLockGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled == widget.enabled) return;
    widget.onSecure?.call(widget.enabled);
    if (!widget.enabled) {
      _locked = false;
      _covered = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // O próprio diálogo de biometria tira a activity do primeiro plano: não conta como saída.
    if (_authing) return;
    final on = widget.enabled;
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        if (state != AppLifecycleState.inactive) _leftAt ??= DateTime.now();
        if (on && !_covered) setState(() => _covered = true);
      case AppLifecycleState.resumed:
        final away = _leftAt == null ? Duration.zero : DateTime.now().difference(_leftAt!);
        _leftAt = null;
        setState(() {
          _covered = false;
          if (on && away > widget.grace) _locked = true;
        });
        if (_locked) unlock();
      case AppLifecycleState.detached:
        break;
    }
  }

  /// Pede a biometria/PIN e destranca com [SsLockResult.ok] ou [SsLockResult.unavailable].
  Future<void> unlock() async {
    if (_authing || !_locked) return;
    setState(() => _authing = true);
    SsLockResult result;
    try {
      result = await widget.authenticate();
    } catch (_) {
      result = SsLockResult.unavailable;
    }
    if (!mounted) return;
    setState(() {
      _authing = false;
      if (result != SsLockResult.cancelled) _locked = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final s = SsLockStrings.of(context);
    // Árvore sempre igual (Stack + Offstage): trancar ou cobrir não recria o app.
    return Stack(
      children: [
        Offstage(offstage: _locked, child: widget.child),
        if (_covered && !_locked)
          Positioned.fill(
            child: Semantics(
              label: s.covered,
              child: ColoredBox(
                color: c.page,
                child: Center(child: Icon(Icons.lock_outline, size: 56, color: c.accent)),
              ),
            ),
          ),
        if (_locked)
          Positioned.fill(
            child: Material(
              color: c.page,
              child: SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ExcludeSemantics(child: Icon(Icons.lock_outline, size: 56, color: c.accent)),
                          const SizedBox(height: 16),
                          Semantics(
                            header: true,
                            child: Text(
                              widget.title,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: AppType.title, fontWeight: FontWeight.w800, color: c.ink),
                            ),
                          ),
                          const SizedBox(height: 24),
                          SsButton(
                            label: widget.unlockLabel ?? s.unlock,
                            icon: Icons.fingerprint,
                            loading: _authing,
                            onPressed: _authing ? null : unlock,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// A chave "Bloquear com biometria" (o `onChanged` do [SsMenuSwitch]): ligar só vale depois de uma autenticação
/// que deu certo, para não trancar ninguém fora do app num aparelho sem biometria/PIN. Devolve se o app grava [on].
///
/// - desligar: `true`, sem autenticar;
/// - ligar com [SsLockResult.ok]: `true`;
/// - ligar com [SsLockResult.unavailable] (ou [authenticate] que lança): o aviso
///   "Configure uma biometria ou PIN no aparelho primeiro." ([SsLockStrings.unavailable]) e `false`;
/// - ligar com [SsLockResult.cancelled]: `false`, sem aviso.
///
/// ```dart
/// onChanged: (on) async {
///   if (await ssConfirmLockToggle(context, on: on, authenticate: confirmWithDevice)) {
///     await ref.read(biometricLockProvider.notifier).set(on);
///   }
/// },
/// ```
Future<bool> ssConfirmLockToggle(
  BuildContext context, {
  required bool on,
  required Future<SsLockResult> Function() authenticate,
}) async {
  if (!on) return true;
  final message = SsLockStrings.of(context).unavailable;
  SsLockResult result;
  try {
    result = await authenticate();
  } catch (_) {
    result = SsLockResult.unavailable;
  }
  switch (result) {
    case SsLockResult.ok:
      return true;
    case SsLockResult.cancelled:
      return false;
    case SsLockResult.unavailable:
      if (context.mounted) showSsToast(context, message);
      return false;
  }
}
