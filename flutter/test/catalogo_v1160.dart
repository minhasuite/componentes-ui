// v1.16.0 novidades depois de entrar ([comV1160]): o modal curto com até 3 itens (par do Ss::NewsDialogComponent).
// Dados de exemplo, sem pessoas reais.
import 'dart:typed_data';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1160(List<Componente> base) => [...base, ..._v1160];

void _nada() {}

final _capa = MemoryImage(Uint8List(0));

final _itens = [
  SsNewsItem(
    id: 'pix',
    title: 'Pix automático no caixa',
    text: 'O caixa gera o Pix do valor e a venda entra sozinha quando o banco confirma.',
    date: DateTime(2026, 11, 26),
    image: _capa,
    onWatch: _nada,
  ),
  SsNewsItem(
    id: 'whatsapp',
    title: 'Vender pelo WhatsApp',
    text: 'A conversa vira pedido com o carrinho, o Pix e o acompanhamento da entrega.',
    date: DateTime(2026, 11, 26),
    image: _capa,
    onWatch: _nada,
  ),
  SsNewsItem(
    id: 'itens',
    title: 'Itens do pedido com cabeçalho único',
    text: 'O nome das colunas só no alto; o preço vem sozinho e os totais mudam na hora.',
    date: DateTime(2026, 11, 11),
    image: _capa,
    onWatch: _nada,
  ),
];

final _v1160 = <Componente>[
  Componente(
    'ss-news-dialog',
    'showSsNewsDialog',
    'Novidades depois de entrar (v1.16, par do Ss::NewsDialogComponent): modal curto com até 3 itens (capa do vídeo, data, título, uma frase e Ver vídeo), Ver todas as novidades e Fechar.',
    comportamentos: const [
      'O app chama logo depois do login (nunca no meio do trabalho); lista vazia não abre nada.',
      'Mostra só os 3 primeiros itens; o resto soma em more: e vira "E mais N novidades em Ver todas as novidades.".',
      'Fechar, voltar ou tocar fora fecham; o Future volta e o app marca como visto.',
      'A capa e o Ver vídeo chamam onWatch (o app abre o vídeo); a capa fica fora do leitor de tela.',
    ],
    estados: [
      Estado(
        'tres',
        '3 novidades e mais 2',
        (_) => SsNewsDialog(items: _itens, more: 2, onSeeAll: _nada),
        tamanho: const Size(390, 760),
      ),
      Estado(
        'uma',
        'uma novidade',
        (_) => SsNewsDialog(items: _itens.take(1).toList(), onSeeAll: _nada),
        tamanho: const Size(390, 420),
      ),
    ],
  ),
];
