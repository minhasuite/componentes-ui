// v1.89.0 o texto que se decifra ([comV1890], minhasuite/issues#336): SsScrambleText / SsScrambleText.cycle, par do
// Ss::ScrambleTextComponent (Stimulus ss-scramble-text).
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1890(List<Componente> base) => [...base, _scramble];

const _frases = ['Detalhe faz o produto', 'Cuidado vira hábito'];
const _tamanho = Size(360, 72);

Widget _caixa(Widget child) => Padding(padding: const EdgeInsets.all(16), child: child);

final _scramble = Componente(
  'ss-scramble-text',
  'SsScrambleText',
  'Texto que se decifra (v1.89.0, par do Ss::ScrambleTextComponent): a frase em DM Mono começa em caracteres '
      'aleatórios coloridos e se resolve letra a letra; com várias frases, embaralha de novo e passa para a próxima.',
  comportamentos: const [
    'Resolve da esquerda para a direita: o 1º quarto do tempo é só embaralhado; letra resolvida não muda mais; espaço fica espaço.',
    'Caracteres aleatórios (letras, dígitos, #%&*@\$!?<>/=+) trocam a cada 60 ms, na cor da marca e nas semânticas (accentText, successText, aquecText, dangerText).',
    'SsScrambleText(texto): resolve uma vez e para. SsScrambleText.cycle(frases): pausa (2,4 s) e embaralha a próxima; loop: false para na última.',
    'Largura da frase mais longa reservada desde o 1º quadro: trocar a frase não empurra o layout.',
    'duration: (1,2 s) é o tempo de resolver; style: mescla por cima do AppTheme.number (DM Mono, 16).',
    'Reduzir movimento: a frase final aparece direto; com várias, troca direta depois da mesma pausa.',
    'Leitor de tela: Semantics(label: frase atual), glifos em ExcludeSemantics, sem liveRegion (a troca não é anunciada sozinha).',
  ],
  estados: [
    Estado(
      'resolvida',
      'frase única, resolvida',
      (_) => _caixa(SsScrambleText('Detalhe faz o produto', style: const TextStyle(fontSize: 22))),
      tamanho: _tamanho,
      aguarde: 1600,
    ),
    Estado(
      'embaralhada',
      'começo: tudo embaralhado',
      (_) => _caixa(SsScrambleText('Detalhe faz o produto', style: const TextStyle(fontSize: 22))),
      tamanho: _tamanho,
      aguarde: 120,
    ),
    Estado(
      'decifrando',
      'no meio da resolução (letras à esquerda já resolvidas)',
      (_) => _caixa(SsScrambleText('Detalhe faz o produto', style: const TextStyle(fontSize: 22))),
      tamanho: _tamanho,
      aguarde: 760,
    ),
    Estado(
      'ciclo',
      'duas frases em ciclo (largura da mais longa)',
      (_) => _caixa(const SsScrambleText.cycle(_frases, style: TextStyle(fontSize: 22))),
      tamanho: _tamanho,
      aguarde: 1600,
    ),
    Estado(
      'reduzido',
      'Reduzir movimento: a frase final no 1º quadro',
      (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: _caixa(SsScrambleText('Detalhe faz o produto', style: const TextStyle(fontSize: 22))),
      ),
      tamanho: _tamanho,
      aguarde: 0,
    ),
  ],
);
