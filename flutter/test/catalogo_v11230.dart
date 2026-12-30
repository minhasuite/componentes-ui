// v1.123.0 a hierarquia da tela inicial ([comV11230], minhasuite/issues#438, ui-design 4b): a linha que resume os
// avisos (SsAttentionLine) e a folha da lista, o Scaffold com o respiro do botão flutuante (SsFabScaffold) e a marca
// do herói (SsHeroSlot).
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV11230(List<Componente> base) => [...base, _linha, _fab, _heroi];

void _nada() {}

const _sugestao = SsAttentionItem(
  title: 'Compra de R\$ 23,90 na padaria',
  subtitle: 'Cartão Roxinho · Alimentação',
  tone: SsTone.info,
);
const _alerta = SsAttentionItem(
  title: 'Gasto fora do padrão: Fatura Itau',
  subtitle: 'R\$ 290,00, mais que o dobro do normal',
);
final _acerto = SsAttentionItem(
  title: 'Parece o pagamento de Rebeca (R\$ 250,00)',
  subtitle: 'Entrou R\$ 250,00 em 11/11 · Bradesco Conta',
  tone: SsTone.success,
  actions: [SsAttentionAction('Marcar como acertado', _nada, primary: true), SsAttentionAction('Não é', _nada)],
);

Widget _pad(Widget w) => Padding(
  padding: const EdgeInsets.all(16),
  child: Center(child: w),
);

final _linha = Componente(
  'ss-attention-line',
  'SsAttentionLine',
  'A linha que resume os avisos logo abaixo do herói (v1.123.0, ui-design 4b) e a folha com a lista.',
  comportamentos: const [
    'Sem aviso não ocupa espaço (SizedBox.shrink, o padding some junto).',
    'Um aviso: o título dele. Dois ou mais: "N coisas pedem atenção ›". No máximo 2 linhas, com reticências.',
    'Uma cor só: o tom do aviso mais grave (perigo > atenção > sucesso/informação), pelo SsTone.',
    'O toque abre a folha com todos os avisos; cada um com o toque (›) e/ou os botões; o footer vira links no fim.',
    'A folha fecha antes de chamar o toque ou o botão.',
    'Leitor de tela: o texto da linha e "Abre a lista de avisos".',
  ],
  estados: [
    Estado('um', 'um aviso (o título dele)', (_) => _pad(const SsAttentionLine(items: [_alerta]))),
    Estado(
      'varios',
      'três avisos, o mais grave é atenção',
      (_) => _pad(SsAttentionLine(items: [_sugestao, _alerta, _acerto])),
    ),
    Estado(
      'perigo',
      'com um aviso de perigo',
      (_) => _pad(
        SsAttentionLine(
          items: [
            _acerto,
            const SsAttentionItem(title: 'Saldo fica negativo dia 12', tone: SsTone.danger),
          ],
        ),
      ),
    ),
    Estado(
      'fonte-1-6',
      'um aviso longo com fonte 1,6 (2 linhas e reticências)',
      (c) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.6)),
        child: _pad(SsAttentionLine(items: [_acerto])),
      ),
      tamanho: const Size(360, 120),
    ),
    Estado(
      'folha',
      'a folha com os avisos',
      (_) => SsSheet(
        title: 'Pedem atenção',
        child: Builder(
          builder: (context) => Column(
            children: [
              for (final i in [_sugestao, _alerta, _acerto])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SsAttentionLine(items: [i]),
                ),
            ],
          ),
        ),
      ),
      tamanho: const Size(360, 360),
    ),
  ],
);

Widget _telaFab({required bool botao}) => SsFabScaffold(
  floatingActionButton: botao ? SsFab(icon: Icons.add_rounded, tooltip: 'Novo lançamento', onPressed: _nada) : null,
  body: SsScreenHeader(
    title: 'Início',
    slivers: [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        sliver: SliverList.list(
          children: [
            const SsHeroSlot(
              child: SsAuroraCard(child: SizedBox(height: 96, child: Text('Resultado do mês'))),
            ),
            const SizedBox(height: 12),
            SsAttentionLine(items: [_sugestao, _alerta]),
            for (var i = 1; i <= 4; i++)
              SsListItem(title: 'Lançamento $i', subtitle: 'Hoje · Conta', icon: Icons.receipt_long_outlined),
          ],
        ),
      ),
    ],
  ),
);

final _fab = Componente(
  'ss-fab-scaffold',
  'SsFabScaffold',
  'O Scaffold com o SsFabScope (v1.123.0): o fim da rolagem do SsScreenHeader sobe pelo respiro do botão flutuante.',
  comportamentos: const [
    'O SsFab de dentro se registra; o fim da rolagem ganha o SsFab.clearance (botão + 16 + 16).',
    'Sem o botão na tela (quem só lê, seleção ativa), o respiro some.',
    'O safeListPadding dentro do escopo usa o respiro do escopo e não dobra dentro do SsScreenHeader.',
    'Fora do escopo (o Scaffold de sempre), nada muda.',
  ],
  estados: [
    Estado('com-botao', 'com o botão', (_) => _telaFab(botao: true), tamanho: const Size(360, 640)),
    Estado('sem-botao', 'sem o botão (quem só lê)', (_) => _telaFab(botao: false), tamanho: const Size(360, 640)),
  ],
);

final _heroi = Componente(
  'ss-hero-slot',
  'SsHeroSlot',
  'A marca do herói (v1.123.0): não desenha nada; o ssHomeScreenCheck do testing.dart confere que ele vem primeiro.',
  comportamentos: const [
    'Devolve o filho como está (sem efeito visual).',
    'O ssHomeScreenCheck reprova a tela com aviso, sugestão ou banner antes dele.',
  ],
  estados: [
    Estado(
      'padrao',
      'em volta do herói',
      (_) => _pad(
        const SsHeroSlot(
          child: SsAuroraCard(child: SizedBox(height: 80, child: Text('Resultado do mês'))),
        ),
      ),
      tamanho: const Size(360, 160),
    ),
  ],
);
