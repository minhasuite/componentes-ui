// v1.118.0 responder aviso pelo controle da TV ([comV11180], minha-automacao-app#40): o SsTvNotice com vários botões
// (foco no primeiro, setas entre eles, carregando, erro e quem já respondeu) e a SsTvConfirm do botão de risco.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV11180(List<Componente> base) => [
  for (final c in base) c.slug == 'ss-tv-notice' ? _comBotoes(c) : c,
  _confirm,
];

const _tamanho = Size(960, 540);

Widget _tela(Widget aviso) => Align(
  alignment: Alignment.topRight,
  child: Padding(padding: const EdgeInsets.all(32), child: aviso),
);

List<SsTvNoticeAction> _botoes({int? loading}) => [
  SsTvNoticeAction(label: 'Abrir o portão', icon: Icons.lock_open_rounded, onPressed: () {}, loading: loading == 0),
  SsTvNoticeAction(label: 'Agora não', onPressed: () {}, loading: loading == 1),
];

Componente _comBotoes(Componente c) => Componente(
  c.slug,
  c.nome,
  '${c.descricao} v1.118.0: vários botões pelo controle (actions:).',
  comportamentos: [
    ...c.comportamentos,
    'actions: vários botões; o foco começa no primeiro (anel do D-pad), as setas andam entre eles e o OK aciona.',
    'Enquanto um botão carrega, o OK nos outros é ignorado; ao terminar, o foco volta ao botão que tinha.',
    'error: a frase em cima dos botões (errorIcon troca o ícone, ex. o cadeado no "Sem permissão"); note: uma linha neutra (quem já respondeu).',
  ],
  estados: [
    ...c.estados,
    Estado(
      'botoes',
      'com botões, foco no primeiro',
      (_) =>
          _tela(SsTvNotice(title: 'Alguém no portão', body: 'Campainha da frente.', time: '19:42', actions: _botoes())),
      tamanho: _tamanho,
    ),
    Estado(
      'enviando',
      'botão carregando',
      (_) => _tela(SsTvNotice(title: 'Alguém no portão', time: '19:42', actions: _botoes(loading: 0))),
      tamanho: _tamanho,
    ),
    Estado(
      'sem-permissao',
      'erro sem permissão',
      (_) => _tela(
        SsTvNotice(
          title: 'Alguém no portão',
          time: '19:42',
          error: 'Sem permissão para isso.',
          errorIcon: Icons.lock_outline_rounded,
          actions: _botoes(),
        ),
      ),
      tamanho: _tamanho,
    ),
    Estado(
      'respondido',
      'já respondido por outra pessoa',
      (_) => _tela(
        const SsTvNotice(title: 'Alguém no portão', time: '19:42', note: 'Já respondido: Abrir o portão, por Ana.'),
      ),
      tamanho: _tamanho,
    ),
  ],
);

final _confirm = Componente(
  'ss-tv-confirm',
  'SsTvConfirm',
  'Confirmação na tela da TV (v1.118.0): título e texto de quem chama, Cancelar e Confirmar; o portão não abre com um OK '
      'sem querer.',
  comportamentos: const [
    'O foco começa em Cancelar (pedido à mão, mesmo vindo de um botão focado do aviso).',
    'Setas andam entre Cancelar e Confirmar, presas na caixa; só o OK em Confirmar chama onConfirm.',
    'Voltar ou Esc cancelam; timeout (10 s) sem tecla cancela sozinho, com a barra que esvazia; cada tecla recomeça.',
    'Uma resposta só: Confirmar, Cancelar, Voltar e o tempo não somam.',
    'danger (padrão): Confirmar vermelho e a borda de alerta; falso: o tom da marca.',
  ],
  estados: [
    Estado(
      'aberta',
      'aberta com o foco em Cancelar',
      (_) => _tela(SsTvConfirm(title: 'Crítico', message: 'Acionar Portão?', onConfirm: () {}, onCancel: () {})),
      tamanho: _tamanho,
    ),
    Estado(
      'neutra',
      'sem risco (tom da marca)',
      (_) => _tela(SsTvConfirm(message: 'Ligar a irrigação agora?', danger: false, onConfirm: () {}, onCancel: () {})),
      tamanho: _tamanho,
    ),
  ],
);
