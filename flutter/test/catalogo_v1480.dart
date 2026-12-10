// v1.48.0 peças de conta ([comV1480], minhasuite/issues#213): a folha de trocar/criar senha, o "Sair" com itens sem
// enviar e o "Excluir conta" com a palavra de conta. Iguais no Financeiro, no Vendas e no Gestor.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1480(List<Componente> base) => [...base, _senha, _sair, _excluir];

Widget _pad(Widget w) => Padding(padding: const EdgeInsets.all(20), child: w);

Future<Map<String, String>?> _envia(SsPasswordChange _) async => null;

final _senha = Componente(
  'ss-change-password',
  'SsChangePasswordForm',
  'Folha "Trocar senha" (v1.48.0), aberta por showSsChangePasswordSheet: senha atual, nova e confirmar. No modo '
      '"Criar senha" (hasPassword: false, conta só Google) a senha atual some e entra a dica. O envio é do app, por '
      'callback; o pacote não conhece a API. No web a troca é a página de senha do Devise de cada produto.',
  comportamentos: const [
    'Valida no aparelho: nova com 8 ou mais caracteres (minLength) e confirmação igual; a mensagem fica embaixo do campo.',
    'O callback onSubmit devolve null (salvou: a folha fecha e sai o aviso "Senha salva.") ou o mapa campo → mensagem '
        '(current_password, password, password_confirmation) para o erro do servidor aparecer no campo certo.',
    'Outra chave do mapa (ex. base) vira aviso acima do botão; exceção no callback mostra o genericError do SsStrings.',
    'Digitar no campo apaga o erro do servidor dele; "Salvar senha" mostra o carregando e não envia duas vezes.',
    'Autopreenchimento: senha atual (password) e nova (newPassword); Enter na confirmação envia. Textos em pt/en/es.',
  ],
  estados: [
    Estado(
      'trocar',
      'Trocar senha',
      (_) => _pad(SsChangePasswordForm(onSubmit: _envia)),
      tamanho: const Size(390, 420),
    ),
    Estado(
      'erro-servidor',
      'senha atual recusada pelo servidor',
      (_) => _pad(
        SsChangePasswordForm(
          onSubmit: _envia,
          initialErrors: const {SsPasswordFields.current: 'Senha atual incorreta.'},
        ),
      ),
      tamanho: const Size(390, 440),
    ),
    Estado(
      'criar',
      'Criar senha (conta só Google)',
      (_) => _pad(SsChangePasswordForm(onSubmit: _envia, hasPassword: false)),
      tamanho: const Size(390, 400),
    ),
  ],
);

final _sair = Componente(
  'ss-confirm-logout',
  'ssConfirmLogout',
  'Sair padrão (v1.48.0): sem pendências sai direto, sem diálogo; com itens sem enviar confirma com perigo, '
      '"Sair com N itens sem enviar?" e "Sair mesmo assim". O texto é do produto (padrão logoutPendingMessage).',
  comportamentos: const [
    'pending: 0 chama onLogout sem perguntar.',
    'pending ≥ 1: showSsConfirm(danger: true), título no singular ou no plural; Cancelar não sai.',
    'Devolve true se saiu.',
  ],
  estados: [
    Estado(
      'um-item',
      '1 item sem enviar',
      (ctx) => SsConfirmDialog(
        title: SsStrings.of(ctx).logoutPendingTitle(1),
        message: '1 lançamento ainda não foi enviado e será descartado.',
        icon: Icons.cloud_off_outlined,
        confirmLabel: SsStrings.of(ctx).logoutAnyway,
        danger: true,
      ),
      tamanho: const Size(360, 420),
    ),
  ],
);

final _excluir = Componente(
  'ss-delete-account',
  'showSsDeleteAccount',
  'Excluir conta (v1.48.0): a confirmação irreversível que sempre pede a palavra de conta (EXCLUIR, DELETE, '
      'ELIMINAR), sem mexer no irreversibleWord das outras ações. Título e mensagem são do produto.',
  comportamentos: const [
    'O botão "Excluir conta" só libera depois de digitar a palavra (sem diferenciar maiúscula).',
    'Devolve true se confirmou; a exclusão em si é do app.',
  ],
  estados: [
    Estado(
      'padrao',
      'pede EXCLUIR',
      (ctx) => SsConfirmDialog(
        title: 'Excluir sua conta?',
        message: 'Sua conta é apagada. Se você for a última pessoa da empresa, a empresa inteira vai junto.',
        icon: Icons.warning_amber_rounded,
        danger: true,
        word: SsStrings.of(ctx).deleteAccountWord,
        confirmLabel: SsStrings.of(ctx).deleteAccountConfirm,
      ),
      tamanho: const Size(360, 560),
    ),
  ],
);
