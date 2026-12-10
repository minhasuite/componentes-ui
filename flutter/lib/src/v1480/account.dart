// v1.48.0: peças de conta iguais em todo app (minhasuite/issues#213). Antes, a folha de trocar senha, o "Sair" e o
// "Excluir conta" eram cópias no Vendas, no Gestor e no Financeiro, e já divergiam (senha mínima 6 × 8, sair que
// confirmava de três jeitos, excluir sem a palavra). O pacote não conhece a API: o envio é do app, por callback.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../ss_button.dart';
import '../ss_dialogs.dart';
import '../ss_fields.dart';
import '../ss_sheet.dart';
import '../ss_strings.dart';
import '../ss_toast.dart';
import '../v14/pecas.dart' show SsNote;
import '../ss_badge.dart' show SsTone;

/// O que a folha de senha manda ao app: a senha atual (vazia no modo "Criar senha") e a nova, já conferida com a
/// confirmação.
@immutable
class SsPasswordChange {
  const SsPasswordChange({required this.currentPassword, required this.password});

  final String currentPassword;
  final String password;

  /// A confirmação já bateu na folha; vai igual à [password] para a API que pede `password_confirmation`.
  String get passwordConfirmation => password;
}

/// Chaves de campo que o callback da folha de senha devolve (os nomes da API). Outra chave qualquer (ex. `base`)
/// aparece como aviso acima do botão.
abstract final class SsPasswordFields {
  static const current = 'current_password';
  static const password = 'password';
  static const confirmation = 'password_confirmation';
}

/// Tamanho mínimo da senha na suíte (o servidor de todos os produtos exige 8).
const int ssPasswordMinLength = 8;

/// Folha "Trocar senha" (ou "Criar senha", com [hasPassword] falso: conta que só entra pelo Google).
///
/// Campos: senha atual (some no modo criar), nova e confirmar. Valida no aparelho: nova com [minLength] ou mais
/// caracteres e confirmação igual. Ao salvar chama [onSubmit], que fala com a API do app e devolve:
/// - `null`: deu certo. A folha fecha, sai o aviso "Senha salva." e a função devolve `true`;
/// - um mapa campo → mensagem ([SsPasswordFields]): a folha continua aberta e cada mensagem aparece embaixo do
///   campo certo (`current_password`, `password`, `password_confirmation`); outra chave vira aviso acima do botão.
///
/// Se [onSubmit] lançar erro, a folha mostra [SsStrings.genericError] acima do botão: o app traduz o erro da API
/// dele em mapa (ex. `{'base': e.message}`) e o pacote fica com o inesperado.
///
/// ```dart
/// final ok = await showSsChangePasswordSheet(
///   context,
///   hasPassword: me.hasPassword,
///   onSubmit: (c) async {
///     try {
///       await api.patch('/me', {'current_password': c.currentPassword, 'password': c.password});
///       return null;
///     } on ApiException catch (e) {
///       return e.code == 'invalid_password' ? {SsPasswordFields.current: e.message} : {'base': e.message};
///     }
///   },
/// );
/// ```
Future<bool> showSsChangePasswordSheet(
  BuildContext context, {
  required Future<Map<String, String>?> Function(SsPasswordChange change) onSubmit,
  bool hasPassword = true,
  int minLength = ssPasswordMinLength,
  String? title,
}) async {
  final s = SsStrings.of(context);
  final ok = await showSsSheet<bool>(
    context,
    title: title ?? (hasPassword ? s.passwordChangeTitle : s.passwordCreateTitle),
    icon: Icons.password_outlined,
    child: SsChangePasswordForm(hasPassword: hasPassword, minLength: minLength, onSubmit: onSubmit),
  );
  if (ok == true && context.mounted) showSsToast(context, s.passwordSaved, icon: Icons.check_circle_outline);
  return ok == true;
}

/// O miolo de [showSsChangePasswordSheet] (público para o catálogo e para quem monta a folha à mão). Fecha a rota
/// com `true` quando [onSubmit] devolve `null`.
class SsChangePasswordForm extends StatefulWidget {
  const SsChangePasswordForm({
    super.key,
    required this.onSubmit,
    this.hasPassword = true,
    this.minLength = ssPasswordMinLength,
    this.initialErrors,
  });

  final Future<Map<String, String>?> Function(SsPasswordChange change) onSubmit;
  final bool hasPassword;
  final int minLength;

  /// Erros já na abertura (catálogo e capturas: o estado "erro do servidor no campo").
  final Map<String, String>? initialErrors;

  @override
  State<SsChangePasswordForm> createState() => _SsChangePasswordFormState();
}

class _SsChangePasswordFormState extends State<SsChangePasswordForm> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  late final Map<String, String> _server = {...?widget.initialErrors};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (_server.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _form.currentState?.validate());
  }

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? get _general {
    final rest = _server.entries.where(
      (e) =>
          e.key != SsPasswordFields.current &&
          e.key != SsPasswordFields.password &&
          e.key != SsPasswordFields.confirmation,
    );
    return rest.isEmpty ? null : rest.first.value;
  }

  void _clear(String key) {
    if (_server.remove(key) != null) setState(() {});
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() => _server.clear());
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    Map<String, String>? errors;
    try {
      errors = await widget.onSubmit(
        SsPasswordChange(currentPassword: widget.hasPassword ? _current.text : '', password: _next.text),
      );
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
      _server
        ..clear()
        ..addAll(errors!);
    });
    _form.currentState?.validate();
  }

  @override
  Widget build(BuildContext context) {
    final s = SsStrings.of(context);
    final general = _general;
    return Form(
      key: _form,
      child: AutofillGroup(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.hasPassword) ...[
              SsTextField(
                key: const ValueKey('ss-password-current'),
                label: s.passwordCurrent,
                controller: _current,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.password],
                onChanged: (_) => _clear(SsPasswordFields.current),
                validator: (v) =>
                    _server[SsPasswordFields.current] ?? ((v ?? '').isEmpty ? s.passwordCurrentRequired : null),
              ),
              const SizedBox(height: 16),
            ] else ...[
              SsNote(s.passwordCreateHint, icon: Icons.info_outline),
              const SizedBox(height: 16),
            ],
            SsTextField(
              key: const ValueKey('ss-password-new'),
              label: s.passwordNew,
              controller: _next,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.next,
              helperText: s.passwordMinLength(widget.minLength),
              autofillHints: const [AutofillHints.newPassword],
              onChanged: (_) => _clear(SsPasswordFields.password),
              validator: (v) =>
                  _server[SsPasswordFields.password] ??
                  ((v ?? '').length < widget.minLength ? s.passwordMinLength(widget.minLength) : null),
            ),
            const SizedBox(height: 16),
            SsTextField(
              key: const ValueKey('ss-password-confirm'),
              label: s.passwordConfirm,
              controller: _confirm,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              onChanged: (_) => _clear(SsPasswordFields.confirmation),
              onSubmitted: (_) => unawaited(_submit()),
              validator: (v) => _server[SsPasswordFields.confirmation] ?? (v != _next.text ? s.passwordMismatch : null),
            ),
            if (general != null) ...[
              const SizedBox(height: 16),
              SsNote(general, icon: Icons.error_outline, tone: SsTone.danger),
            ],
            const SizedBox(height: 24),
            SsButton(label: s.passwordSave, loading: _saving, onPressed: _saving ? null : _submit),
          ],
        ),
      ),
    );
  }
}

/// "Sair" padrão da suíte. Sem pendências ([pending] = 0) chama [onLogout] direto, sem perguntar. Com 1 ou mais
/// itens sem enviar (fila offline do app), confirma antes com [showSsConfirm] (perigo): "Sair com N itens sem
/// enviar?", o [message] do produto (padrão [SsStrings.logoutPendingMessage]) e o botão "Sair mesmo assim".
/// Devolve `true` se saiu.
Future<bool> ssConfirmLogout(
  BuildContext context, {
  required int pending,
  required FutureOr<void> Function() onLogout,
  String? message,
}) async {
  if (pending > 0) {
    final s = SsStrings.of(context);
    final ok = await showSsConfirm(
      context,
      danger: true,
      icon: Icons.cloud_off_outlined,
      title: s.logoutPendingTitle(pending),
      message: message ?? s.logoutPendingMessage,
      confirmLabel: s.logoutAnyway,
    );
    if (!ok) return false;
  }
  await onLogout();
  return true;
}

/// "Excluir conta": a confirmação irreversível ([showSsConfirmIrreversible]) que sempre pede a palavra de conta
/// ([SsStrings.deleteAccountWord]: EXCLUIR, DELETE, ELIMINAR), não o [SsStrings.irreversibleWord] das outras ações.
/// [title] e [message] são do produto (o que se perde lá); o botão é "Excluir conta". Devolve `true` se confirmou;
/// a exclusão em si é do app.
Future<bool> showSsDeleteAccount(
  BuildContext context, {
  required String title,
  required String message,
  String? confirmLabel,
}) {
  final s = SsStrings.of(context);
  return showSsConfirmIrreversible(
    context,
    title: title,
    message: message,
    word: s.deleteAccountWord,
    confirmLabel: confirmLabel ?? s.deleteAccountConfirm,
  );
}
