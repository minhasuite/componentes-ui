// v1.47.0 primeira abertura única ([comV1470], minhasuite/issues#216): SsFirstRun.run encadeia o modal de
// novidades do portal, a folha "O que mudou" e o passeio. As duas primeiras etapas aparecem aqui como estados; o
// passeio é o do SsTour. Dados de exemplo, sem pessoas reais.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1470(List<Componente> base) => [...base, _firstRun];

void _nada() {}

final _firstRun = Componente(
  'ss-first-run',
  'SsFirstRun.run',
  'Primeira abertura única dos apps (v1.47.0): 1) modal de novidades do portal, só logo depois de entrar; '
      '2) folha "O que mudou" com as notas da versão não vistas; 3) o passeio, se ainda não foi visto. Uma etapa de '
      'cada vez, cada uma pulada em silêncio quando não tem o que mostrar.',
  comportamentos: const [
    'Ordem fixa: modal (showSsNewsDialog) → folha (showSsSheet + SsWhatsNewList) → passeio (SsTour); nunca dois ao mesmo tempo.',
    'Modal só com o Future do feed (news:), que o app passa só depois do login; nulo = abriu com a sessão salva.',
    'Feed com tempo-limite de 4 s; erro, sem rede ou lista vazia pulam a etapa em silêncio.',
    'markNewsSeen roda uma vez só: no primeiro "Ver vídeo"/"Ver todas as novidades" ou ao fechar; depois, onNewsSeen.',
    'Folha só com itens fora de ss-whats-new:<id>; grava todos os ids antes de abrir.',
    'Passeio se ss-tour:<id> não é "1": espera o quadro assentar, abre pela GlobalKey<SsTourState> ou pelos passos e grava "1" ao concluir ou pular.',
    'canShow() é conferido antes de cada etapa: falso pula a etapa sem marcar nada (a guarda de cada app).',
    'Segunda execução com o mesmo SsSeenStore e sem o feed: nada aparece.',
  ],
  estados: [
    Estado(
      'modal',
      '1. novidades do portal (depois de entrar)',
      (_) => SsNewsDialog(
        items: [
          SsNewsItem(
            id: 'pix',
            title: 'Pix automático no caixa',
            text: 'A venda entra sozinha quando o banco confirma.',
            date: DateTime(2026, 12, 1),
            onWatch: _nada,
          ),
        ],
        more: 2,
        onSeeAll: _nada,
      ),
      tamanho: const Size(390, 520),
    ),
    Estado(
      'o-que-mudou',
      '2. o que mudou nesta versão',
      (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: SsWhatsNewList(
          items: [
            SsWhatsNewItem(
              id: 'menu',
              date: DateTime(2026, 12, 10),
              title: 'Ajuda no menu',
              text: 'Aprenda e Novidades no menu lateral.',
            ),
            SsWhatsNewItem(id: 'busca', date: DateTime(2026, 11, 24), title: 'Busca no menu'),
          ],
          seen: const {'busca'},
        ),
      ),
      tamanho: const Size(390, 220),
    ),
  ],
);
