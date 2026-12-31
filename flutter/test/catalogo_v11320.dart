// v1.132.0 a luz ambiente da foto de destaque e o halo do número no escuro ([comV11320], minhasuite/issues#465,
// ui-design 6b): SsAmbientLight nos estados carregando, foto clara, foto escura, foto muito saturada e falha da foto,
// o SsSliverHeader com a luz, e o SsHalo solto e no SsHeroCard.
import 'dart:typed_data';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV11320(List<Componente> base) => [...base, _luz, _halo];

void _nada() {}

// As "fotos" do catálogo: a cor média de cada uma (o caminho do `color:`, sem decodificar imagem no teste).
const _fotoClara = Color(0xFFE9E2CF); // céu claro, vaso branco
const _fotoEscura = Color(0xFF1C2A1A); // folhagem à sombra
const _fotoSaturada = Color(0xFFA6FF00); // verde-limão puro

/// Uma foto que nunca decodifica (bytes que não são imagem): a peça fica na cor da marca.
final _fotoQuebrada = MemoryImage(Uint8List.fromList(const [0, 1, 2, 3]));

/// A capa de mentira: o degradê da "foto" com o escurecido de baixo, como a capa de verdade.
Widget _capa(Color foto) => DecoratedBox(
  decoration: BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [foto, Color.lerp(foto, AppColors.scrim, .55)!],
    ),
  ),
);

/// O topo do celular (barra de status de 24) com o cabeçalho e a luz por cima da capa.
Widget _topo(BuildContext context, {Color? foto, ImageProvider? image, bool luz = true}) => MediaQuery(
  data: MediaQuery.of(context)
      .copyWith(padding: const EdgeInsets.only(top: 24), viewPadding: const EdgeInsets.only(top: 24)),
  child: CustomScrollView(
    slivers: [
      SsSliverHeader(
        title: 'Jiboia da sala',
        leading: SsHeaderAction(icon: Icons.arrow_back_rounded, tooltip: 'Voltar', onPressed: _nada),
        actions: [SsHeaderAction(icon: Icons.more_vert_rounded, tooltip: 'Mais ações', onPressed: _nada)],
        background: _capa(foto ?? SsColors.of(context).field),
        backgroundHeight: 120,
        ambient: luz ? SsAmbientLight(image: image, color: foto) : null,
      ),
      const SliverToBoxAdapter(child: SizedBox(height: 400)),
    ],
  ),
);

const _tam = Size(360, 220);

final _luz = Componente(
  'ss-ambient-light',
  'SsAmbientLight',
  'Luz ambiente da foto de destaque (v1.132.0, ui-design 6b): a cor dominante da foto real, menos saturada e '
      'misturada ao fundo do tema, num degradê parado no topo da tela de detalhe e na barra de status. Vai pela '
      'opção ambient: do SsSliverHeader, com o mesmo ImageProvider da capa.',
  comportamentos: const [
    'A cor sai uma vez por imagem, fora do build: a foto reduzida a 32 px, quantizada, num cache de memória de 64.',
    'Com color: (a cor já conhecida), não calcula nada.',
    'Saturação até 35% e luminosidade entre 30% e 70%; a mistura baixa até o texto da barra e os ícones da barra '
        'de status passarem 4,5:1 com qualquer foto.',
    'Ícones da barra de status claros ou escuros pela cor final (AnnotatedRegion dentro da peça).',
    'Carregando ou falha da foto: a cor da marca pela mesma conta, nunca uma cor fixa.',
    'Fade curto ao chegar a cor da foto; sem fade com "reduzir movimento". Sem animação contínua e sem desfoque.',
    'Só com foto real, no topo da tela de detalhe; sem foto, o produto não passa a peça e o topo fica como sempre.',
  ],
  estados: [
    Estado('carregando', 'carregando: a cor da marca', (c) => _topo(c), tamanho: _tam),
    Estado('foto-clara', 'foto clara', (c) => _topo(c, foto: _fotoClara), tamanho: _tam),
    Estado('foto-escura', 'foto escura', (c) => _topo(c, foto: _fotoEscura), tamanho: _tam),
    Estado('foto-saturada', 'foto muito saturada (verde-limão)', (c) => _topo(c, foto: _fotoSaturada), tamanho: _tam),
    Estado('falha', 'a foto falhou: a cor da marca', (c) => _topo(c, image: _fotoQuebrada), tamanho: _tam),
    Estado('sem-luz', 'o mesmo cabeçalho sem a opção (como antes)', (c) => _topo(c, luz: false), tamanho: _tam),
  ],
);

final _halo = Componente(
  'ss-halo',
  'SsHalo',
  'Halo discreto na cor do produto atrás do número de destaque, só no tema escuro (v1.132.0, ui-design 6b). '
      'Solto em volta do número ou pela opção halo: do SsHeroCard.',
  comportamentos: const [
    'Brilho radial parado na cor primária do produto, alfa .30, pintado por trás sem mudar o tamanho do filho.',
    'No tema claro devolve o filho como está.',
    'Sem animação. Não vai atrás de texto longo nem em item de lista.',
  ],
  estados: [
    Estado(
      'numero',
      'atrás do número de destaque',
      (c) => Padding(
        padding: const EdgeInsets.all(SsSpace.betweenGroups),
        child: Align(
          alignment: Alignment.centerLeft,
          child: SsHalo(
            child: Text('18 treinos', style: AppTheme.number(c, size: AppType.statNum)),
          ),
        ),
      ),
      tamanho: const Size(360, 120),
    ),
    Estado(
      'hero',
      'SsHeroCard(halo: true)',
      (_) => const Padding(
        padding: EdgeInsets.all(SsSpace.standard),
        child: SsHeroCard(label: 'Treinos no mês', value: '18', caption: '4 a mais que em novembro', halo: true),
      ),
      tamanho: const Size(360, 180),
    ),
  ],
);
