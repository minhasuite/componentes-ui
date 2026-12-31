// v1.50.0: escolher e entrar em empresa igual em todo app multiempresa (minhasuite/issues#244). Antes, o Gestor tinha
// a tela com convites (Aceitar/Recusar na linha), a última usada no topo e a busca; o Vendas, outra tela, com os
// convites num seletor. O pacote não conhece a API nem os modelos dos apps: recebe a lista pronta e devolve as ações
// por callback, no contrato de erro da v1.48 (null = deu certo; mapa campo → mensagem; exceção = genericError).
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../motion_view.dart';
import '../safe_list_padding.dart';
import '../section.dart';
import '../ss_badge.dart' show SsTone;
import '../ss_button.dart';
import '../ss_card.dart';
import '../ss_controls.dart' show SsSearchField;
import '../ss_dialogs.dart' show ssRunBlocking;
import '../ss_empty_state.dart';
import '../ss_fields.dart';
import '../ss_list.dart';
import '../ss_strings.dart';
import '../ss_toast.dart';
import '../v10/tela_barra.dart' show SsTopBar, SsIconButton;
import '../v10/tela_lista.dart' show SsCallout;
import '../v14/pecas.dart' show SsNote;
import '../v19/paridade_app/skeleton.dart';

/// Uma empresa da pessoa, no modelo do pacote (o app converte o dele).
@immutable
class SsCompanyOption {
  const SsCompanyOption({
    required this.id,
    required this.name,
    this.tradeName,
    this.document,
    this.detail,
    this.lastUsedAt,
  });

  final String id;

  /// Razão social (ou o nome que a API manda).
  final String name;

  /// Nome fantasia (o rótulo da empresa na tela, quando vem).
  final String? tradeName;

  /// CPF/CNPJ (só dígitos ou pontuado): entra na busca por documento.
  final String? document;

  /// A linha de baixo pronta do app (ex. "CNPJ 35.437.276/0001-16 · Gestor").
  final String? detail;

  /// Última vez que a pessoa entrou nela: a mais recente vai para o topo, destacada.
  final DateTime? lastUsedAt;

  /// O rótulo: como a pessoa conhece a empresa (o [tradeName], senão o [name]).
  String get label => (tradeName?.isNotEmpty ?? false) ? tradeName! : name;
}

/// Convite pendente para uma empresa: [title] ("Loja X convidou você") e [detail] ("Como vendedor · por Ana").
@immutable
class SsCompanyInvite {
  const SsCompanyInvite({required this.id, required this.company, required this.title, this.detail});

  final String id;
  final SsCompanyOption company;
  final String title;
  final String? detail;
}

/// Chaves de campo dos callbacks de empresa (o nome do campo na API). Nos prompts de código e de nome, qualquer chave
/// aparece embaixo do campo (é o único); nas ações da lista, a mensagem sai num aviso.
abstract final class SsCompanyFields {
  static const code = 'code';
  static const name = 'name';
}

/// Callback de ação do pacote: `null` = deu certo; mapa campo → mensagem = erro para mostrar.
typedef SsCompanyAction<T> = Future<Map<String, String>?> Function(T value);

/// Com mais empresas que isso, a escolha ganha a busca por nome ou CNPJ.
const int ssCompanySearchFrom = 8;

/// As empresas pela última usada (mais recente primeiro; sem data, ficam na ordem em que vieram, depois das datadas).
List<SsCompanyOption> ssCompaniesByLastUsed(List<SsCompanyOption> list) {
  final indexed = list.indexed.toList();
  indexed.sort((a, b) {
    final da = a.$2.lastUsedAt, db = b.$2.lastUsedAt;
    if (da != null && db != null && da != db) return db.compareTo(da);
    if (da != null && db == null) return -1;
    if (da == null && db != null) return 1;
    return a.$1.compareTo(b.$1);
  });
  return [for (final (_, c) in indexed) c];
}

/// A busca da escolha: pelo nome (fantasia ou razão) ou pelos dígitos do documento.
bool ssCompanyMatches(SsCompanyOption c, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;
  final digits = q.replaceAll(RegExp(r'\D'), '');
  return '${c.label} ${c.name}'.toLowerCase().contains(q) ||
      (digits.isNotEmpty && (c.document ?? '').replaceAll(RegExp(r'\D'), '').contains(digits));
}

String? _firstError(Map<String, String>? errors) => (errors == null || errors.isEmpty) ? null : errors.values.first;

/// Escolher a empresa: depois do login com 2+ empresas, conta sem empresa, acesso perdido ou "Sair desta empresa".
///
/// Ordem: [notice] (acesso perdido, texto do app) ou a explicação de quem não tem empresa; os [invites] acima de
/// tudo com Aceitar e Recusar visíveis na linha; as [companies] com a última usada no topo e destacada; a busca por
/// nome ou CNPJ a partir de [searchFrom] empresas; embaixo "Entrar com código" e "Criar outra empresa" (só com
/// [onCreate]). Com [loading] e nada na lista, o esqueleto.
///
/// Ações por callback (o app fala com a API e troca a sessão): [onEnter] entra na empresa; [onAccept] aceita o
/// convite e, se deu certo, a peça entra nela pelo [onEnter]; [onDecline] recusa (aviso "Convite de X recusado.");
/// [onJoin] recebe o código ([showSsJoinCompanyCode]) e [onCreate] o nome ([showSsCreateCompany]): o app soma a
/// empresa e já entra nela. Erro devolvido vira aviso; exceção vira [SsStrings.genericError].
class SsCompanyChooseScreen extends StatefulWidget {
  const SsCompanyChooseScreen({
    super.key,
    required this.companies,
    required this.onEnter,
    required this.onJoin,
    this.invites = const [],
    this.onAccept,
    this.onDecline,
    this.onCreate,
    this.onLogout,
    this.notice,
    this.footnote,
    this.loading = false,
    this.searchFrom = ssCompanySearchFrom,
  });

  final List<SsCompanyOption> companies;
  final List<SsCompanyInvite> invites;
  final SsCompanyAction<SsCompanyOption> onEnter;
  final SsCompanyAction<SsCompanyInvite>? onAccept;
  final SsCompanyAction<SsCompanyInvite>? onDecline;
  final SsCompanyAction<String> onJoin;

  /// Sem ele, "Criar empresa" não aparece (ex. o app do Vendas, em que criar é do computador).
  final SsCompanyAction<String>? onCreate;

  /// "Sair da conta" no topo.
  final VoidCallback? onLogout;

  /// Acesso perdido (403 do servidor): a frase do app; a peça completa com o que fazer.
  final String? notice;

  /// Nota no pé (ex. "Para criar uma empresa, use o computador").
  final String? footnote;
  final bool loading;
  final int searchFrom;

  @override
  State<SsCompanyChooseScreen> createState() => _SsCompanyChooseScreenState();
}

class _SsCompanyChooseScreenState extends State<SsCompanyChooseScreen> {
  String _query = '';

  void _avisa(String message) => showSsToast(context, message, icon: Icons.error_outline, tone: AppColors.danger);

  /// Roda a ação com a tela bloqueada; devolve true se deu certo (o erro já virou aviso).
  Future<bool> _run(Future<Map<String, String>?> Function() task, {String? label}) async {
    final s = SsStrings.of(context);
    Map<String, String>? errors;
    try {
      errors = await ssRunBlocking(context, task, label: label);
    } catch (_) {
      errors = {'base': s.genericError};
    }
    if (!mounted) return false;
    final msg = _firstError(errors);
    if (msg != null) _avisa(msg);
    return msg == null;
  }

  Future<void> _enter(SsCompanyOption c) async =>
      _run(() => widget.onEnter(c), label: SsStrings.of(context).companyEntering(c.label));

  Future<void> _accept(SsCompanyInvite inv) async {
    if (await _run(() => widget.onAccept!(inv)) && mounted) await _enter(inv.company);
  }

  Future<void> _decline(SsCompanyInvite inv) async {
    final s = SsStrings.of(context);
    if (await _run(() => widget.onDecline!(inv)) && mounted) {
      showSsToast(context, s.companyDeclined(inv.company.label));
    }
  }

  Future<void> _join() => showSsJoinCompanyCode(context, onJoin: widget.onJoin);

  Future<void> _create() => showSsCreateCompany(context, onCreate: widget.onCreate!);

  @override
  Widget build(BuildContext context) {
    final s = SsStrings.of(context);
    final c = SsColors.of(context);
    final companies = ssCompaniesByLastUsed(widget.companies);
    final none = companies.isEmpty;
    final canCreate = widget.onCreate != null;
    final waiting = widget.loading && none && widget.invites.isEmpty;
    final shown = companies.where((e) => ssCompanyMatches(e, _query)).toList();
    final highlight = companies.length > 1 ? companies.first.id : null;

    return Scaffold(
      appBar: SsTopBar(
        title: none && !waiting ? s.companyNoneTitle : s.companyChooseTitle,
        automaticallyImplyLeading: false,
        actions: [
          if (widget.onLogout != null)
            SsIconButton(icon: Icons.logout_rounded, tooltip: s.companyLogout, onPressed: widget.onLogout),
        ],
      ),
      body: waiting
          ? Padding(
              padding: safeListPadding(context),
              child: const SsSkeleton(shape: SsSkeletonShape.list),
            )
          : ListView(
              padding: safeListPadding(context),
              children: [
                if (widget.notice case final notice?)
                  SsCallout(
                    tone: SsTone.warning,
                    message: '$notice ${none ? s.companyNoneNext(canCreate) : s.companyPickOther}',
                  )
                else if (none)
                  SsCallout(message: s.companyNoneMessage(canCreate)),
                if (widget.notice != null || none) const SizedBox(height: 16),
                if (widget.invites.isNotEmpty) ...[
                  SsSection(s.companyInvites),
                  for (final inv in widget.invites)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: SsCard(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SsListItem(
                              icon: Icons.mail_outline_rounded,
                              tone: c.accent,
                              title: inv.title,
                              maxLines: 3,
                              subtitle: inv.detail,
                              subtitleMaxLines: 3,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                if (widget.onDecline != null)
                                  Expanded(
                                    child: SsButton.ghost(label: s.companyDecline, onPressed: () => _decline(inv)),
                                  ),
                                if (widget.onDecline != null && widget.onAccept != null) const SizedBox(width: 12),
                                if (widget.onAccept != null)
                                  Expanded(
                                    child: SsButton(
                                      label: s.companyAccept,
                                      icon: Icons.check_rounded,
                                      onPressed: () => _accept(inv),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                ],
                if (!none) ...[
                  SsSection(s.companyYours),
                  if (companies.length > widget.searchFrom) ...[
                    SsSearchField(
                      key: const ValueKey('ss-company-search'),
                      hint: s.companySearch,
                      onChanged: (v) => setState(() => _query = v),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (shown.isEmpty)
                    SsEmptyState(compact: true, icon: Icons.search_off_rounded, title: s.companySearchEmpty),
                  for (final co in shown)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: SsCard(
                        // A última usada (a primeira, com 2+) fica destacada: um toque entra nela.
                        active: co.id == highlight,
                        padding: EdgeInsets.zero,
                        child: SsListItem(
                          icon: Icons.storefront_outlined,
                          tone: co.id == highlight ? c.accent : null,
                          title: co.label,
                          maxLines: 2,
                          subtitle: [
                            if (co.id == highlight) s.companyLastUsed,
                            if (co.detail case final d? when d.isNotEmpty) d,
                          ].join(' · '),
                          subtitleMaxLines: 3,
                          onTap: () => _enter(co),
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                ],
                // Sem empresa, o caminho principal é criar (se o app deixa) ou entrar com código; com empresas, as
                // duas ações são secundárias.
                if (none && canCreate) ...[
                  SsButton(label: s.companyCreate, icon: Icons.add_business_outlined, onPressed: _create),
                  const SizedBox(height: 12),
                ],
                if (none && !canCreate)
                  SsButton(label: s.companyJoin, icon: Icons.key_outlined, onPressed: _join)
                else
                  SsButton.ghost(label: s.companyJoin, icon: Icons.key_outlined, onPressed: _join),
                if (!none && canCreate) ...[
                  const SizedBox(height: 12),
                  SsButton.ghost(label: s.companyCreateOther, icon: Icons.add_business_outlined, onPressed: _create),
                ],
                if (widget.footnote case final f?) ...[const SizedBox(height: 16), SsNote(f)],
              ],
            ),
    );
  }
}

/// "Entrar com código": pede o código do convite e chama [onJoin] (o app soma a empresa e entra nela). Com [code]
/// (o link do convite), o campo já vem preenchido e o texto avisa que a empresa entra na conta conectada. O erro do
/// servidor fica embaixo do campo, com o diálogo aberto. Devolve `true` se entrou.
Future<bool> showSsJoinCompanyCode(
  BuildContext context, {
  required SsCompanyAction<String> onJoin,
  String? code,
}) async {
  final s = SsStrings.of(context);
  final fromLink = code != null && code.trim().isNotEmpty;
  final ok = await showDialog<bool>(
    context: context,
    animationStyle: SsOverlayMotion.dialog(context),
    builder: (_) => SsCompanyPromptDialog(
      key: const ValueKey('ss-company-join'),
      title: fromLink ? s.companyJoinLinkTitle : s.companyJoinTitle,
      message: fromLink ? s.companyJoinLinkMessage : s.companyJoinMessage,
      label: s.companyJoinCode,
      hint: 'ABCDEFGH23',
      initial: code?.trim() ?? '',
      icon: Icons.key_outlined,
      confirmLabel: s.companyJoinConfirm,
      requiredMessage: s.companyJoinRequired,
      textCapitalization: TextCapitalization.characters,
      onSubmit: (v) => onJoin(v.trim()),
    ),
  );
  return ok == true;
}

/// "Criar outra empresa": pede o nome e chama [onCreate] (o app cria e entra nela como dono). Devolve `true` se criou.
Future<bool> showSsCreateCompany(BuildContext context, {required SsCompanyAction<String> onCreate}) async {
  final s = SsStrings.of(context);
  final ok = await showDialog<bool>(
    context: context,
    animationStyle: SsOverlayMotion.dialog(context),
    builder: (_) => SsCompanyPromptDialog(
      key: const ValueKey('ss-company-create'),
      title: s.companyCreateOther,
      message: s.companyCreateMessage,
      label: s.companyCreateName,
      hint: s.companyCreateHint,
      icon: Icons.add_business_outlined,
      confirmLabel: s.companyCreateConfirm,
      requiredMessage: s.companyCreateRequired,
      minLength: 2,
      textCapitalization: TextCapitalization.words,
      onSubmit: (v) => onCreate(v.trim()),
    ),
  );
  return ok == true;
}

/// O diálogo de um campo de [showSsJoinCompanyCode] e [showSsCreateCompany] (público para o catálogo): envia com o
/// carregando no botão, mantém aberto com o erro do servidor embaixo do campo e fecha com `true` quando dá certo.
class SsCompanyPromptDialog extends StatefulWidget {
  const SsCompanyPromptDialog({
    super.key,
    required this.title,
    required this.label,
    required this.confirmLabel,
    required this.requiredMessage,
    required this.onSubmit,
    this.message,
    this.hint,
    this.initial = '',
    this.icon,
    this.minLength = 1,
    this.textCapitalization = TextCapitalization.sentences,
    this.initialError,
  });

  final String title;
  final String label;
  final String confirmLabel;
  final String requiredMessage;
  final Future<Map<String, String>?> Function(String value) onSubmit;
  final String? message;
  final String? hint;
  final String initial;
  final IconData? icon;
  final int minLength;
  final TextCapitalization textCapitalization;

  /// Catálogo e capturas: o erro do servidor já na abertura.
  final String? initialError;

  @override
  State<SsCompanyPromptDialog> createState() => _SsCompanyPromptDialogState();
}

class _SsCompanyPromptDialogState extends State<SsCompanyPromptDialog> {
  final _form = GlobalKey<FormState>();
  late final _text = TextEditingController(text: widget.initial);
  late String? _server = widget.initialError;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    if (_server != null) WidgetsBinding.instance.addPostFrameCallback((_) => _form.currentState?.validate());
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_sending) return;
    setState(() => _server = null);
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _sending = true);
    Map<String, String>? errors;
    try {
      errors = await widget.onSubmit(_text.text.trim());
    } catch (_) {
      if (mounted) errors = {'base': SsStrings.of(context).genericError};
    }
    if (!mounted) return;
    final msg = _firstError(errors);
    if (msg == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _sending = false;
      _server = msg;
    });
    _form.currentState?.validate();
  }

  @override
  Widget build(BuildContext context) {
    final s = SsStrings.of(context);
    return SsRouteScale(
      child: AlertDialog(
        title: Text(widget.title),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.message != null) ...[
                Text(
                  widget.message!,
                  style: TextStyle(color: SsColors.of(context).ink2, fontSize: AppType.detail),
                ),
                const SizedBox(height: 16),
              ],
              SsTextField(
                key: const ValueKey('ss-company-prompt-field'),
                controller: _text,
                label: widget.label,
                hint: widget.hint,
                icon: widget.icon,
                autofocus: true,
                autocorrect: false,
                textCapitalization: widget.textCapitalization,
                textInputAction: TextInputAction.done,
                onChanged: (_) {
                  if (_server != null) setState(() => _server = null);
                },
                onSubmitted: (_) => unawaited(_submit()),
                validator: (v) =>
                    _server ?? ((v ?? '').trim().length < widget.minLength ? widget.requiredMessage : null),
              ),
            ],
          ),
        ),
        actions: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SsButton(label: widget.confirmLabel, loading: _sending, onPressed: _sending ? null : _submit),
              const SizedBox(height: 8),
              SsButton(
                label: s.cancel,
                variant: SsButtonVariant.ghost,
                onPressed: _sending ? null : () => Navigator.of(context).pop(false),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
