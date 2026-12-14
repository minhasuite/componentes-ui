// v1.58.0 paginação em sliver ([comV1580], minhasuite/meu-gestor-app#67): SsAsyncSliver(hasMore:, onLoadMore:) é a
// lista paginada debaixo do SsScreenHeader, com o comportamento do SsPagedList. Dados de exemplo, sem pessoas reais.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1580(List<Componente> base) => [...base, _paginada];

const _tamanho = Size(360, 260);

Widget _lista({required bool hasMore}) => SizedBox(
  height: 260,
  child: CustomScrollView(
    slivers: [
      SsAsyncSliver<List<String>>(
        value: const AsyncValue.data(['Conferir nota 4512', 'Pedido de compra 88', 'Troca de folga']),
        data: (l) => [for (final t in l) SsListItem(icon: Icons.inbox_outlined, title: t)],
        hasMore: hasMore,
        onLoadMore: () async {},
      ),
    ],
  ),
);

final _paginada = Componente(
  'ss-async-sliver-paginada',
  'SsAsyncSliver (paginada)',
  'Paginação em sliver (v1.58.0): SsAsyncSliver(hasMore:, onLoadMore:) pagina a lista debaixo do SsScreenHeader '
      '(ou de um herói), como o SsPagedList faz numa lista que rola sozinha.',
  comportamentos: const [
    'Pede a próxima página sozinha quando a rolagem chega a 400 px do fim, enquanto hasMore.',
    'Rodapé SsLoadMore: carregando enquanto a página vem, "Carregar mais" quando há mais, "Fim da lista" no fim (endLabel troca).',
    'A página seguinte falha (onLoadMore lança): o que já veio fica, para de pedir sozinha e o "Carregar mais" tenta de novo; o aviso do erro é do app.',
    'Lista vazia e sem mais páginas: sem rodapé (o vazio é o empty: de sempre).',
    'Recarregar do começo (puxar para atualizar, filtro novo) volta a pedir sozinho.',
    'Carregando, erro e vazio da 1ª página são os do SsAsyncSliver.',
  ],
  estados: [
    Estado('com-mais', 'há mais páginas ("Carregar mais")', (_) => _lista(hasMore: true), tamanho: _tamanho),
    Estado('fim', 'fim da lista', (_) => _lista(hasMore: false), tamanho: _tamanho),
  ],
);
