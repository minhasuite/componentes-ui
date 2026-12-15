// v1.75.0 o bloqueio por biometria/PIN ([comV1750], minhasuite/issues#253): SsLockGate trancado, autenticando, a capa
// dos recentes e destrancado (o app por baixo).
import 'dart:async';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1750(List<Componente> base) => [...base, _gate];

/// Monta o gate como abertura a frio ([trancado]) e, com [capa], simula o app indo para os recentes.
class _Gate extends StatefulWidget {
  const _Gate({this.trancado = true, this.espera = false, this.capa = false});

  final bool trancado;
  final bool espera;
  final bool capa;

  @override
  State<_Gate> createState() => _GateState();
}

class _GateState extends State<_Gate> {
  final _chave = GlobalKey<SsLockGateState>();
  final _pendente = Completer<SsLockResult>();

  @override
  void initState() {
    super.initState();
    if (widget.trancado) SsLockGate.debugResetColdStart();
    if (widget.capa) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _chave.currentState?.didChangeAppLifecycleState(AppLifecycleState.paused),
      );
    }
  }

  @override
  Widget build(BuildContext context) => SsLockGate(
    key: _chave,
    enabled: true,
    title: 'Minhas Vendas bloqueado',
    authenticate: () async => widget.espera ? _pendente.future : SsLockResult.cancelled,
    child: Scaffold(
      appBar: AppBar(title: const Text('Carteira')),
      body: const Padding(padding: EdgeInsets.all(16), child: Text('Mercado Central · R\$ 1.234,56 em aberto')),
    ),
  );
}

final _gate = Componente(
  'ss-lock-gate',
  'SsLockGate',
  'Bloqueio por biometria/PIN da área logada do app (v1.75.0, só app): tela trancada com o título do produto e '
      '"Desbloquear", capa nos recentes e o app montado por baixo. O app autentica pelo plugin dele (callback).',
  comportamentos: const [
    'Vai no builder: do MaterialApp.router (área logada), por dentro do SsTextScaleClamp.',
    'Tranca só na abertura a frio: quem acabou de entrar com a senha não autentica de novo.',
    'Volta do segundo plano depois de mais que grace (padrão 1 min): tranca e pede de novo; inactive não conta.',
    'O diálogo de biometria, enquanto autentica, não conta como saída do app.',
    'Fora do primeiro plano, com o bloqueio ligado, a capa (fundo da página e cadeado) esconde a tela nos recentes.',
    'authenticate devolve SsLockResult: ok destranca; cancelled fica trancado; unavailable destranca (nunca prende).',
    'enabled é reativo: desligar destranca na hora; onSecure(bool) na montagem e a cada mudança (FLAG_SECURE).',
    'O app fica montado (Stack + Offstage): trancar não recria telas nem a navegação.',
    'ssConfirmLockToggle: ligar a chave só com ok; unavailable mostra "Configure uma biometria ou PIN no aparelho '
        'primeiro."; desligar não autentica.',
    'Textos SsLockStrings (pt, en, es); unlockLabel ganha. Botão com carregando enquanto autentica.',
  ],
  estados: [
    Estado('trancado', 'trancado (autenticação cancelada)', (_) => const _Gate(), tamanho: const Size(390, 420)),
    Estado(
      'autenticando',
      'autenticando: botão com o carregando',
      (_) => const _Gate(espera: true),
      tamanho: const Size(390, 420),
    ),
    Estado(
      'capa',
      'capa nos recentes (fora do primeiro plano)',
      (_) => const _Gate(trancado: false, capa: true),
      tamanho: const Size(390, 420),
    ),
    Estado(
      'destrancado',
      'destrancado: o app por baixo',
      (_) => const _Gate(trancado: false),
      tamanho: const Size(390, 420),
    ),
  ],
);
