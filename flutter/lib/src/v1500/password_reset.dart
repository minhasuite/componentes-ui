// v1.50.0: "Esqueci a senha" igual em todo app (minhasuite/issues#244). Antes, o Vendas e o Gestor tinham cópias
// quase iguais de "Esqueci a senha"/"Senha nova" (com "o link vale 30 minutos" fixo no texto) e o Financeiro abria o
// site. O pacote não conhece a API: pedir o link e trocar a senha são do app, por callback, no contrato de erro da
// folha de senha da v1.48 (null = deu certo; mapa campo → mensagem; exceção = SsStrings.genericError).
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../illustrations.dart';
import '../ss_badge.dart' show SsTone;
import '../ss_button.dart';
import '../ss_fields.dart';
import '../ss_strings.dart';
import '../ss_toast.dart';
import '../app_theme.dart';
import '../v10/tela_barra.dart' show SsTopBar;
import '../v14/pecas.dart' show SsNote;
import '../v1480/account.dart' show ssPasswordMinLength, SsPasswordFields;

/// Chaves de campo que os callbacks de [SsForgotPasswordScreen] e [SsResetPasswordScreen] devolvem (os nomes da
/// API). Outra chave qualquer (ex. `base`) aparece como aviso acima do botão.
abstract final class SsPasswordResetFields {
  static const email = 'email';
  static const token = 'token';
  static const password = SsPasswordFields.password;
  static const confirmation = SsPasswordFields.confirmation;
}

/// O token do link de redefinição: aceita o link inteiro (`https://…/redefinir-senha?token=abc`) ou só o token.
/// Espaços e quebras de linha das pontas saem (quem cola do e-mail costuma trazer).
String ssResetToken(String input) {
  final t = input.trim();
  final uri = Uri.tryParse(t);
  final query = uri?.queryParameters['token'];
  return (query == null || query.isEmpty) ? t : query.trim();
}

/// A regra de e-mail das telas de entrada: algo antes do @ e um domínio com ponto.
final RegExp _emailShape = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Abre "Esqueci a senha" ([SsForgotPasswordScreen]) numa rota nova. Devolve `true` quando a senha foi trocada no
/// app ("Senha nova" deu certo): as rotas da peça já fecharam, saiu o aviso [SsStrings.resetDone] e o app está de
/// volta à tela de onde abriu (o login). `false` se a pessoa voltou sem trocar (inclusive quando só pediu o link e
/// vai trocar pelo site).
///
/// ```dart
/// final trocou = await showSsForgotPassword(
///   context,
///   email: _email.text,
///   linkValidity: const Duration(minutes: 30),
///   onRequest: (email) async {
///     try {
///       await repo.forgotPassword(email);
///       return null;
///     } on ApiException catch (e) {
///       return {'base': e.message};
///     }
///   },
///   onReset: (token, password) async { … },
/// );
/// ```
Future<bool> showSsForgotPassword(
  BuildContext context, {
  required Future<Map<String, String>?> Function(String email) onRequest,
  required Future<Map<String, String>?> Function(String token, String password) onReset,
  String email = '',
  Duration? linkValidity,
  int minLength = ssPasswordMinLength,
}) async {
  final ok = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      builder: (_) => SsForgotPasswordScreen(
        email: email,
        linkValidity: linkValidity,
        minLength: minLength,
        onRequest: onRequest,
        onReset: onReset,
      ),
    ),
  );
  return ok == true;
}

/// Abre direto "Senha nova" ([SsResetPasswordScreen]), com o [token] já preenchido (ex. o app abriu pelo link do
/// e-mail). Devolve `true` quando trocou; o aviso [SsStrings.resetDone] já saiu.
Future<bool> showSsResetPassword(
  BuildContext context, {
  required Future<Map<String, String>?> Function(String token, String password) onReset,
  String token = '',
  int minLength = ssPasswordMinLength,
}) async {
  final ok = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      builder: (_) => SsResetPasswordScreen(token: token, minLength: minLength, onReset: onReset),
    ),
  );
  if (ok == true && context.mounted) _avisaTrocou(context);
  return ok == true;
}

void _avisaTrocou(BuildContext context) =>
    showSsToast(context, SsStrings.of(context).resetDone, icon: Icons.check_circle_outline);

/// Passo 1 de "Esqueci a senha": o e-mail (pré-preenchido com [email]) e "Enviar link". Depois do envio, o estado
/// "Confira seu e-mail" com "Colar o link aqui no app" (abre [SsResetPasswordScreen]) e "Reenviar".
///
/// - E-mail vazio ou sem @ é erro embaixo do campo, sem chamar o app.
/// - [onRequest] devolve `null` (enviou), um mapa com `email` (o erro fica no campo) ou outra chave (aviso acima do
///   botão). Exceção vira [SsStrings.genericError].
/// - [linkValidity] diz quanto tempo o link vale; a frase "Ele vale por …" só aparece quando vem.
/// - Quando a senha nova é salva, esta tela fecha com `true` (ver [showSsForgotPassword]).
class SsForgotPasswordScreen extends StatefulWidget {
  const SsForgotPasswordScreen({
    super.key,
    required this.onRequest,
    required this.onReset,
    this.email = '',
    this.linkValidity,
    this.minLength = ssPasswordMinLength,
    this.initialSent = false,
    this.initialSending = false,
    this.initialErrors,
  });

  final Future<Map<String, String>?> Function(String email) onRequest;
  final Future<Map<String, String>?> Function(String token, String password) onReset;
  final String email;
  final Duration? linkValidity;
  final int minLength;

  /// Catálogo e capturas: abre já no estado "Confira seu e-mail", "Enviando" ou com erros do servidor.
  final bool initialSent;
  final bool initialSending;
  final Map<String, String>? initialErrors;

  @override
  State<SsForgotPasswordScreen> createState() => _SsForgotPasswordScreenState();
}

class _SsForgotPasswordScreenState extends State<SsForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email.trim());
  late bool _sent = widget.initialSent;
  late bool _sending = widget.initialSending;
  late final Map<String, String> _server = {...?widget.initialErrors};

  @override
  void initState() {
    super.initState();
    if (_server.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _form.currentState?.validate());
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  String? get _general => _server.entries.where((e) => e.key != SsPasswordResetFields.email).firstOrNull?.value;

  String? _emailError(String? v, SsStrings s) {
    final email = (v ?? '').trim();
    if (email.isEmpty) return s.emailRequired;
    if (!_emailShape.hasMatch(email)) return s.emailInvalid;
    return null;
  }

  Future<void> _send() async {
    if (_sending) return;
    setState(() => _server.clear());
    if (_sent) {
      // "Reenviar": o e-mail já passou pela regra.
    } else if (!(_form.currentState?.validate() ?? false)) {
      return;
    }
    setState(() => _sending = true);
    Map<String, String>? errors;
    try {
      errors = await widget.onRequest(_email.text.trim());
    } catch (_) {
      if (mounted) errors = {'base': SsStrings.of(context).genericError};
    }
    if (!mounted) return;
    final s = SsStrings.of(context);
    setState(() {
      _sending = false;
      if (errors == null || errors.isEmpty) {
        if (_sent) showSsToast(context, s.forgotResent, icon: Icons.mark_email_read_outlined);
        _sent = true;
      } else {
        // Erro no reenvio volta ao formulário, com a mensagem no lugar certo.
        _sent = false;
        _server.addAll(errors);
      }
    });
    if (!_sent) WidgetsBinding.instance.addPostFrameCallback((_) => _form.currentState?.validate());
  }

  Future<void> _pasteLink() async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => SsResetPasswordScreen(minLength: widget.minLength, onReset: widget.onReset),
      ),
    );
    if (ok == true && mounted) {
      final nav = Navigator.of(context);
      _avisaTrocou(context);
      nav.pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = SsStrings.of(context);
    final c = SsColors.of(context);
    final general = _general;
    return Scaffold(
      appBar: SsTopBar(title: s.forgotTitle),
      body: SafeArea(
        top: false,
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (!_sent) ...[
                Text(
                  [s.forgotIntro, if (widget.linkValidity case final d?) s.forgotLinkValidity(d)].join(' '),
                  style: TextStyle(color: c.ink2, fontSize: AppType.body, height: AppType.leading),
                ),
                const SizedBox(height: 24),
                SsTextField(
                  key: const ValueKey('ss-forgot-email'),
                  controller: _email,
                  label: s.forgotEmail,
                  icon: Icons.mail_outline,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.send,
                  autocorrect: false,
                  enableSuggestions: false,
                  autofillHints: const [AutofillHints.email],
                  autofocus: widget.email.trim().isEmpty,
                  onChanged: (_) {
                    if (_server.remove(SsPasswordResetFields.email) != null) setState(() {});
                  },
                  onSubmitted: (_) => unawaited(_send()),
                  validator: (v) => _server[SsPasswordResetFields.email] ?? _emailError(v, s),
                ),
                if (general != null) ...[
                  const SizedBox(height: 16),
                  SsNote(general, icon: Icons.error_outline, tone: SsTone.danger),
                ],
                const SizedBox(height: 24),
                SsButton(label: s.forgotSend, loading: _sending, onPressed: _sending ? null : _send),
              ] else ...[
                const Center(child: EmptyIllustration(icon: Icons.mark_email_read_outlined)),
                const SizedBox(height: 16),
                Semantics(
                  header: true,
                  child: Text(
                    s.forgotSentTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: c.ink, fontSize: AppType.title, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  s.forgotSentMessage(_email.text.trim()),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.ink2, height: AppType.leading),
                ),
                if (widget.linkValidity case final d?) ...[
                  const SizedBox(height: 8),
                  Text(
                    s.forgotLinkValidity(d),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: c.muted, fontSize: AppType.detail),
                  ),
                ],
                const SizedBox(height: 24),
                SsButton(
                  label: s.forgotPasteLink,
                  variant: SsButtonVariant.ghost,
                  icon: Icons.content_paste,
                  onPressed: _pasteLink,
                ),
                const SizedBox(height: 8),
                SsButton.text(label: s.forgotResend, onPressed: _sending ? null : _send),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Passo 2: "Senha nova" com o link (ou o token) do e-mail, a senha nova e a confirmação. Valida no aparelho: link
/// preenchido, senha com [minLength] ou mais e confirmação igual. [onReset] recebe o token já extraído do link
/// ([ssResetToken]) e devolve `null` (trocou: a tela fecha com `true`), um mapa com `token`, `password` ou
/// `password_confirmation` (o erro fica no campo) ou outra chave (aviso acima do botão). Exceção vira
/// [SsStrings.genericError].
class SsResetPasswordScreen extends StatefulWidget {
  const SsResetPasswordScreen({
    super.key,
    required this.onReset,
    this.token = '',
    this.minLength = ssPasswordMinLength,
    this.initialErrors,
  });

  final Future<Map<String, String>?> Function(String token, String password) onReset;
  final String token;
  final int minLength;

  /// Catálogo e capturas: erros do servidor já na abertura.
  final Map<String, String>? initialErrors;

  @override
  State<SsResetPasswordScreen> createState() => _SsResetPasswordScreenState();
}

class _SsResetPasswordScreenState extends State<SsResetPasswordScreen> {
  final _form = GlobalKey<FormState>();
  late final _token = TextEditingController(text: widget.token);
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  late final Map<String, String> _server = {...?widget.initialErrors};
  bool _saving = false;

  static const _fields = {
    SsPasswordResetFields.token,
    SsPasswordResetFields.password,
    SsPasswordResetFields.confirmation,
  };

  @override
  void initState() {
    super.initState();
    if (_server.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _form.currentState?.validate());
  }

  @override
  void dispose() {
    _token.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? get _general => _server.entries.where((e) => !_fields.contains(e.key)).firstOrNull?.value;

  void _clear(String key) {
    if (_server.remove(key) != null) setState(() {});
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _server.clear());
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    Map<String, String>? errors;
    try {
      errors = await widget.onReset(ssResetToken(_token.text), _password.text);
    } catch (_) {
      if (mounted) errors = {'base': SsStrings.of(context).genericError};
    }
    if (!mounted) return;
    if (errors == null || errors.isEmpty) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _saving = false;
      _server.addAll(errors!);
    });
    _form.currentState?.validate();
  }

  @override
  Widget build(BuildContext context) {
    final s = SsStrings.of(context);
    final general = _general;
    return Scaffold(
      appBar: SsTopBar(title: s.resetTitle),
      body: SafeArea(
        top: false,
        child: Form(
          key: _form,
          child: AutofillGroup(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                SsTextField(
                  key: const ValueKey('ss-reset-token'),
                  controller: _token,
                  label: s.resetLink,
                  icon: Icons.link,
                  maxLines: 2,
                  minLines: 1,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  enableSuggestions: false,
                  helperText: s.resetLinkHelp,
                  onChanged: (_) => _clear(SsPasswordResetFields.token),
                  validator: (v) =>
                      _server[SsPasswordResetFields.token] ??
                      (ssResetToken(v ?? '').isEmpty ? s.resetLinkRequired : null),
                ),
                const SizedBox(height: 16),
                SsTextField(
                  key: const ValueKey('ss-reset-password'),
                  controller: _password,
                  label: s.passwordNew,
                  icon: Icons.lock_outline,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.next,
                  helperText: s.passwordMinLength(widget.minLength),
                  autofillHints: const [AutofillHints.newPassword],
                  onChanged: (_) => _clear(SsPasswordResetFields.password),
                  validator: (v) =>
                      _server[SsPasswordResetFields.password] ??
                      ((v ?? '').length < widget.minLength ? s.passwordMinLength(widget.minLength) : null),
                ),
                const SizedBox(height: 16),
                SsTextField(
                  key: const ValueKey('ss-reset-confirm'),
                  controller: _confirm,
                  label: s.passwordConfirm,
                  icon: Icons.lock_outline,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.newPassword],
                  onChanged: (_) => _clear(SsPasswordResetFields.confirmation),
                  onSubmitted: (_) => unawaited(_save()),
                  validator: (v) =>
                      _server[SsPasswordResetFields.confirmation] ?? (v != _password.text ? s.passwordMismatch : null),
                ),
                if (general != null) ...[
                  const SizedBox(height: 16),
                  SsNote(general, icon: Icons.error_outline, tone: SsTone.danger),
                ],
                const SizedBox(height: 24),
                SsButton(label: s.passwordSave, loading: _saving, onPressed: _saving ? null : _save),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
