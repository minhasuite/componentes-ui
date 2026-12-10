// v1.51.0 tela de Sessões ([comV1510], minhasuite/issues#243): SsSessionsView com a lista, o aparelho atual, o
// "Encerrar as outras", o vazio e o erro. Igual no Financeiro, no Vendas e no Gestor.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1510(List<Componente> base) => [...base, _sessoes];

Future<void> _nada([SsSession? _]) async {}

final _lista = [
  SsSession(
    id: '1',
    deviceName: 'Motorola moto g54',
    createdAt: DateTime(2026, 11, 2, 9, 10),
    lastUsedAt: DateTime(2026, 12, 10, 14, 5),
    current: true,
  ),
  SsSession(
    id: '2',
    deviceName: 'Samsung SM-A155M',
    createdAt: DateTime(2026, 10, 20, 18, 30),
    lastUsedAt: DateTime(2026, 12, 9, 21, 40),
  ),
  SsSession(id: '3', createdAt: DateTime(2026, 9, 5, 8)),
];

Widget _tela(AsyncValue<List<SsSession>> v) =>
    SsSessionsView(value: v, onRevoke: _nada, onRevokeOthers: _nada, onRetry: () {}, onRefresh: _nada);

final _sessoes = Componente(
  'ss-sessions',
  'SsSessionsView',
  'Tela de Sessões (v1.51.0): aparelhos com a conta aberta no app, um card por aparelho com nome, último uso e desde '
      'quando. O atual fica destacado e sem botão; os outros têm "Encerrar". Os dados e as ações vêm do app por '
      'callback (SsSession é uma linha do GET /api/v1/me/sessions). Corpo comum sob o SsTopBar ou .sliver no '
      'SsScreenHeader. Só app: o web ainda não lista as sessões do app.',
  comportamentos: const [
    'Aparelho atual: SsCard ativo, selo "este aparelho" e sem botão de encerrar.',
    '"Encerrar" (ícone de perigo) confirma com showSsConfirm(danger) e só então chama onRevoke; Cancelar não chama.',
    '"Encerrar as outras sessões" só aparece com 2 ou mais outras sessões e também confirma antes de onRevokeOthers.',
    'Enquanto o callback roda: fio de progresso no topo e botões desligados; se lançar, aviso com errorMessage ou '
        'genericError.',
    'Sem nome do aparelho: "Aparelho sem nome". Datas pelo format.dart no idioma (último uso com hora, desde só a data).',
    'Carregando, erro com "Tentar de novo", sem conexão e vazio pelo SsAsyncBody/SsAsyncSliver; puxar para atualizar '
        '(onRefresh no corpo comum, onRefresh do cabeçalho no .sliver). Textos em pt/en/es.',
  ],
  estados: [
    Estado('lista', 'três aparelhos, o atual primeiro', (_) => _tela(AsyncData(_lista)), tamanho: const Size(390, 520)),
    Estado('so-este', 'só este aparelho', (_) => _tela(AsyncData([_lista.first])), tamanho: const Size(390, 260)),
    Estado('vazio', 'nenhuma sessão', (_) => _tela(const AsyncData([])), tamanho: const Size(390, 360)),
    Estado(
      'erro',
      'erro ao carregar',
      (_) => _tela(AsyncError(Exception('x'), StackTrace.empty)),
      tamanho: const Size(390, 360),
    ),
    Estado('carregando', 'carregando', (_) => _tela(const AsyncLoading()), tamanho: const Size(390, 360)),
  ],
);
