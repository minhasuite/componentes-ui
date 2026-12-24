// v1.115.0 o aviso na tela da TV ([comV11150], minha-automacao-app#30): SsTvNotice, legível a 3 m, normal com a barra do
// tempo de exibição e crítico com o "Ciente" pelo OK do controle.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV11150(List<Componente> base) => [...base, _tv];

const _tamanho = Size(960, 540);

Widget _tela(Widget aviso) => Align(
  alignment: Alignment.topRight,
  child: Padding(padding: const EdgeInsets.all(32), child: aviso),
);

final _tv = Componente(
  'ss-tv-notice',
  'SsTvNotice',
  'Aviso na tela da TV (v1.115.0): título e texto grandes, tom pelo nível, imagem opcional; normal some sozinho com a '
      'barra do tempo, crítico fica até o OK no "Ciente".',
  comportamentos: const [
    'Nível normal (informação), importante (alerta) ou crítico (perigo, borda de 3 px).',
    'display: barra embaixo que esvazia no tempo de exibição e chama onTimeout no fim; o mesmo aviso de novo recomeça a contagem.',
    'Normal não pega foco: a janela por cima não tira o controle do que está passando.',
    'Crítico com onAcknowledge: botão "Ciente" com o foco ao abrir (anel do D-pad); OK ou Enter dão ciência.',
    'busy: o botão carregando e desligado; error: a frase em cima do botão, que vira "Tentar de novo".',
    'A dica "Voltar esconde o aviso" lembra que o Voltar não dá ciência.',
    'Leitor de tela anuncia o aviso (liveRegion).',
  ],
  estados: [
    Estado(
      'normal',
      'normal com a barra do tempo',
      (_) => _tela(
        const SsTvNotice(
          title: 'Campainha',
          body: 'Alguém tocou no portão da frente.',
          time: '19:42',
          display: Duration(seconds: 8),
        ),
      ),
      tamanho: _tamanho,
    ),
    Estado(
      'critico',
      'crítico esperando o OK',
      (_) => _tela(
        SsTvNotice(
          title: 'Fumaça na cozinha',
          body: 'O sensor da cozinha detectou fumaça.',
          level: SsTvNoticeLevel.critical,
          time: '19:43',
          onAcknowledge: () {},
        ),
      ),
      tamanho: _tamanho,
    ),
    Estado(
      'erro',
      'crítico com falha ao dar ciência',
      (_) => _tela(
        SsTvNotice(
          title: 'Fumaça na cozinha',
          level: SsTvNoticeLevel.critical,
          error: 'Sem conexão com o servidor.',
          onAcknowledge: () {},
        ),
      ),
      tamanho: _tamanho,
    ),
  ],
);
