// v1.98.0 o menu que nasce do botão ([comV1980], minhasuite/issues#350): o SsOverflowMenu com o menu do vídeo
// (Renomear, Duplicar, Mover para…, Apagar) num ⋮ e num +, aberto para baixo e para cima, e no meio da entrada (o
// painel ainda pequeno, saindo do botão). Par do .ss-menu e do .ss-popover do web (rails/catalogo/index.html).
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1980(List<Componente> base) => [...base, _menu, _balao];

void _nada() {}

const _video = [
  SsMenuAction(Icons.edit_outlined, 'Renomear', _nada),
  SsMenuAction(Icons.copy_rounded, 'Duplicar', _nada),
  SsMenuAction(Icons.drive_file_move_outline, 'Mover para…', _nada),
  SsMenuAction(Icons.delete_outline, 'Apagar', _nada, destructive: true),
];

/// Um Navigator próprio (o menu abre dentro da captura) com o botão em [lugar], que se toca sozinho depois do 1º
/// quadro.
class _Aberto extends StatelessWidget {
  const _Aberto(this.lugar, {this.mais = false});
  final Alignment lugar;
  final bool mais;

  @override
  Widget build(BuildContext context) => Navigator(
    onGenerateRoute: (_) => PageRouteBuilder<void>(
      pageBuilder: (_, _, _) => Align(
        alignment: lugar,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: _Toca(mais: mais),
        ),
      ),
    ),
  );
}

class _Toca extends StatefulWidget {
  const _Toca({required this.mais});
  final bool mais;

  @override
  State<_Toca> createState() => _TocaState();
}

class _TocaState extends State<_Toca> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      void acha(Element e) {
        final w = e.widget;
        if (w is IconButton) {
          w.onPressed?.call();
        } else {
          e.visitChildElements(acha);
        }
      }

      if (mounted) context.visitChildElements(acha);
    });
  }

  @override
  Widget build(BuildContext context) => widget.mais
      ? const SsOverflowMenu(icon: Icons.add_rounded, tooltip: 'Novo', items: _video)
      : const SsOverflowMenu(items: _video);
}

final _menu = Componente(
  'ss-overflow-menu-nasce',
  'SsOverflowMenu (nasce do botão)',
  'O menu ⋮/+ que nasce do botão (v1.98.0, par do .ss-menu e do .ss-popover): abre crescendo a partir do centro do '
      'botão, com fade junto, e fecha encolhendo de volta para ele.',
  comportamentos: const [
    'Entrada: escala de 0,2 a 1 com SsMotion.spring e fade junto, com a origem no centro do botão (⋮, + ou child:).',
    'Saída (escolha, toque fora, voltar do Android, Esc): encolhe de volta para o botão com SsMotion.exit e some.',
    'Embaixo do botão; na metade direita da tela alinha pelo fim; sem espaço embaixo, abre para cima (a origem segue o botão).',
    'Reduzir movimento (MediaQuery.disableAnimations): aparece e some direto, pronto no 1º quadro.',
    'Iguais: cascata das linhas, toque leve ao abrir, uma ação só vira o ícone dela, child: como âncora, folha de ação no iOS.',
    'Teclado e leitor de tela: Tab e setas entre as linhas (botões), Enter escolhe; tooltip do botão; linha de 48 no mínimo.',
    'Apagar (destructive:) em vermelho.',
  ],
  estados: [
    Estado(
      'mais-baixo',
      '⋮ aberto para baixo',
      (_) => const _Aberto(Alignment.topRight),
      tamanho: const Size(360, 300),
    ),
    Estado(
      'mais-cima',
      '⋮ aberto para cima',
      (_) => const _Aberto(Alignment.bottomRight),
      tamanho: const Size(360, 300),
    ),
    Estado(
      'novo-baixo',
      '+ aberto para baixo',
      (_) => const _Aberto(Alignment.topLeft, mais: true),
      tamanho: const Size(360, 300),
    ),
    Estado(
      'novo-cima',
      '+ aberto para cima',
      (_) => const _Aberto(Alignment.bottomLeft, mais: true),
      tamanho: const Size(360, 300),
    ),
    Estado(
      'nascendo',
      '⋮ no meio da entrada (saindo do botão)',
      (_) => const _Aberto(Alignment.topRight),
      tamanho: const Size(360, 300),
      aguarde: 70,
    ),
  ],
);

/// O balão aberto por código no Navigator de dentro (o raiz fica fora da captura), com o botão em [lugar].
class _Balao extends StatelessWidget {
  const _Balao(this.lugar, this.placement);
  final Alignment lugar;
  final SsPopoverPlacement placement;

  @override
  Widget build(BuildContext context) => Navigator(
    onGenerateRoute: (_) => PageRouteBuilder<void>(
      pageBuilder: (_, _, _) => Align(
        alignment: lugar,
        child: Padding(padding: const EdgeInsets.all(16), child: _AbreBalao(placement)),
      ),
    ),
  );
}

class _AbreBalao extends StatefulWidget {
  const _AbreBalao(this.placement);
  final SsPopoverPlacement placement;

  @override
  State<_AbreBalao> createState() => _AbreBalaoState();
}

class _AbreBalaoState extends State<_AbreBalao> {
  final _k = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => showSsPopover<void>(
        _k.currentContext!,
        placement: widget.placement,
        title: 'Aula 3 · Cadastro',
        useRootNavigator: false,
        child: const Text('Enviado hoje às 10:42, 4 min 12 s.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      SsIconButton(key: _k, icon: Icons.more_vert_rounded, tooltip: 'Mais ações do vídeo', onPressed: _nada);
}

final _balao = Componente(
  'ss-popover-nasce',
  'SsPopover (nasce da seta)',
  'O balão que nasce do botão (v1.98.0, par do .ss-popover): cresce a partir da ponta da seta (o centro do botão) e '
      'volta para ela ao fechar.',
  comportamentos: const [
    'Entrada: escala de 0,2 a 1 com SsMotion.spring e fade junto, com a origem na ponta da seta (borda de cima ou de baixo).',
    'Saída (toque fora, voltar do Android, Esc, SsPopover.close): encolhe de volta para a seta com SsMotion.exit.',
    'Vale para SsPopover (label, icon, triggerBuilder) e showSsPopover; topStart abre em cima, e sem espaço o balão vira.',
    'Reduzir movimento (MediaQuery.disableAnimations): aparece e some direto.',
  ],
  estados: [
    Estado(
      'bottom-start',
      'bottomStart: embaixo do ⋮',
      (_) => const _Balao(Alignment.topLeft, SsPopoverPlacement.bottomStart),
      tamanho: const Size(360, 220),
    ),
    Estado(
      'top-start',
      'topStart: em cima do ⋮',
      (_) => const _Balao(Alignment.bottomLeft, SsPopoverPlacement.topStart),
      tamanho: const Size(360, 220),
    ),
  ],
);
