// v1.70.0 o voto "Útil / Não útil" ([comV1700], meu-gestor#205): SsFeedbackVote, o par de botões com polegar e
// rótulo em texto embaixo de um aviso da IA, nos estados normal, marcado, enviando e erro.
import 'dart:async';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1700(List<Componente> base) => [...base, _voto];

/// Monta o voto e, com [toca], vota logo depois do 1º quadro (o enviando e o erro só aparecem depois de um toque).
class _Voto extends StatefulWidget {
  const _Voto({this.value, this.toca, this.falha = false, this.enabled = true});

  final String? value;
  final String? toca;
  final bool falha;
  final bool enabled;

  @override
  State<_Voto> createState() => _VotoState();
}

class _VotoState extends State<_Voto> {
  final _chave = GlobalKey<SsFeedbackVoteState>();
  // Envio que não volta: segura o estado enviando na captura.
  final _pendente = Completer<void>();

  @override
  void initState() {
    super.initState();
    final v = widget.toca;
    if (v != null) WidgetsBinding.instance.addPostFrameCallback((_) => _chave.currentState?.vote(v));
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Align(
      alignment: AlignmentDirectional.topStart,
      child: SsFeedbackVote(
        key: _chave,
        value: widget.value,
        enabled: widget.enabled,
        onVote: (_) => widget.falha ? Future.error(StateError('sem rede')) : _pendente.future,
      ),
    ),
  );
}

final _voto = Componente(
  'ss-feedback-vote',
  'SsFeedbackVote',
  'Voto "Útil / Não útil" num aviso da IA (v1.70.0, par do Ss::FeedbackVoteComponent): dois botões com polegar e '
      'rótulo em texto, a pergunta opcional antes e os estados marcado, enviando e erro com "Tentar de novo".',
  comportamentos: const [
    'Dois botões lado a lado com ícone (polegar para cima/baixo) e rótulo em texto: nunca só ícone.',
    'value: o voto atual (util, nao_util ou nulo); onVote(valor) é um Future que o produto completa ao gravar.',
    'Marcado: o botão do voto atual na cor da marca, com o polegar cheio e Semantics(selected: true).',
    'Tocar de novo no voto marcado não faz nada; tocar no outro troca o voto.',
    'Enviando: os dois botões desligados e o carregando no lugar do polegar do tocado (sem duplo envio).',
    'Erro (onVote lançou): "Não deu para enviar seu voto." e "Tentar de novo", que repete o último voto.',
    'question: a pergunta antes dos botões (padrão "Este aviso ajudou?"); "" tira a visível, que segue no leitor de tela.',
    'Rótulos pelo idioma (SsFeedbackStrings: pt, en, es); usefulLabel/notUsefulLabel/question ganham.',
    'enabled: false desliga os dois (o voto marcado continua visível). Alvo de toque de 48.',
  ],
  estados: [
    Estado('normal', 'sem voto', (_) => const _Voto(), tamanho: const Size(390, 90)),
    Estado(
      'marcado',
      'marcado em Útil',
      (_) => const _Voto(value: SsFeedbackVote.useful),
      tamanho: const Size(390, 90),
    ),
    Estado(
      'enviando',
      'enviando Não útil: os dois desligados, carregando no tocado',
      (_) => const _Voto(value: SsFeedbackVote.useful, toca: SsFeedbackVote.notUseful),
      tamanho: const Size(390, 90),
    ),
    Estado(
      'erro',
      'erro ao enviar, com Tentar de novo',
      (_) => const _Voto(toca: SsFeedbackVote.useful, falha: true),
      tamanho: const Size(390, 130),
    ),
    Estado(
      'desligado',
      'enabled: false, com o voto marcado',
      (_) => const _Voto(value: SsFeedbackVote.notUseful, enabled: false),
      tamanho: const Size(390, 90),
    ),
  ],
);
