// v1.59.0 SsPagedList.fetch ([comV1590], minhasuite/issues#249): a lista paginada que busca as páginas sozinha e
// monta a tela (cabeçalho, grupos por dia com total, estados e o rodapé de erro). Dados de exemplo, sem pessoas reais.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1590(List<Componente> base) => [...base, _fetch];

class _Rede implements Exception {}

const _dias = [
  ('Hoje', 'Mercado Central', -18450),
  ('Hoje', 'Padaria do Bairro', -1290),
  ('Ontem', 'Salário', 520000),
  ('Ontem', 'Posto Avenida', -21000),
];

String _reais(int c) => '${c < 0 ? '-' : '+'}R\$ ${(c.abs() / 100).toStringAsFixed(2).replaceAll('.', ',')}';

Widget _lista(Future<SsPage<(String, String, int)>> Function(int) fetch, {String titulo = 'Lançamentos'}) =>
    SsPagedList<(String, String, int)>.fetch(
      title: titulo,
      fetch: fetch,
      isOffline: (e) => e is _Rede,
      emptyIllustration: SsIllustration.empty,
      emptyTitle: 'Nenhum lançamento neste mês',
      emptySubtitle: 'As despesas e receitas que você registrar aparecem aqui, por dia.',
      emptyActionLabel: 'Novo lançamento',
      onEmptyAction: () {},
      sectionOf: (it) => it.$1,
      sectionTotal: (l) => _reais(l.fold(0, (s, it) => s + it.$3)),
      itemBuilder: (_, it) => SsListItem(icon: Icons.receipt_long_outlined, title: it.$2, value: _reais(it.$3)),
    );

final _fetch = Componente(
  'ss-paged-list-fetch',
  'SsPagedList.fetch',
  'Lista paginada que busca as páginas sozinha (v1.59.0) e monta a tela inteira: SsScreenHeader com título, ações e '
      'chips, grupos por dia com total, esqueleto, erro com "Tentar de novo", sem conexão e vazio com ação.',
  comportamentos: const [
    'Pede a página seguinte sozinha a 400 px do fim; sem mais páginas, não pede de novo.',
    'reloadKey mudou (filtro, busca): recarrega do zero sem recriar o cabeçalho; a resposta de um filtro antigo é descartada.',
    'sectionOf/sectionTotal: SsGroupHeader com o total do grupo, recalculado quando a página seguinte traz mais do mesmo dia.',
    'Pela GlobalKey<SsPagedListState>: refresh() sem perder a rolagem e removeLocal/removeWhereLocal/insertLocal/indexOf para o "Desfazer".',
    'Erro da 1ª página: SsErrorView com "Tentar de novo"; sem conexão (isOffline): a ilustração de sem rede; errorBuilder põe a tela do app (plano exigido).',
    'hiddenWhere esconde sem ir ao servidor o que o app marcou (Desfazer esperando o aviso sumir); vazio, grupos e totais contam só o que aparece.',
    'Erro ao carregar mais: o que já veio fica e o rodapé mostra o erro com "Tentar de novo".',
    'Vazio: SsEmptyState com o título do que falta, a frase do que aparece ali e a ação (emptyActionLabel/onEmptyAction).',
    'onFirstPage recebe a 1ª página de cada carga (totais do filtro em SsPage.meta).',
    'O construtor antigo (items/hasMore/onLoadMore) não muda.',
  ],
  estados: [
    Estado(
      'agrupado',
      'grupos por dia com total',
      (_) => _lista((p) async => const SsPage(_dias, hasMore: false)),
      tamanho: const Size(360, 520),
    ),
    Estado(
      'vazio',
      'vazio com ação',
      (_) => _lista((p) async => const SsPage([], hasMore: false)),
      tamanho: const Size(360, 560),
    ),
    Estado(
      'erro',
      'erro com Tentar de novo',
      (_) => _lista((p) async => throw StateError('falhou')),
      tamanho: const Size(360, 420),
    ),
    Estado('sem-conexao', 'sem conexão', (_) => _lista((p) async => throw _Rede()), tamanho: const Size(360, 520)),
    Estado(
      'erro-rodape',
      'erro ao carregar mais',
      (_) => _lista((p) async => p == 1 ? const SsPage(_dias, hasMore: true) : throw StateError('falhou')),
      tamanho: const Size(360, 600),
    ),
  ],
);
