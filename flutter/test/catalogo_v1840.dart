// v1.84.0 a troca de tema em círculo ([comV1840], minhasuite/issues#334): o seletor de tema dentro de um
// SsThemeReveal, parado e no meio da revelação, par do ss-theme do web.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1840(List<Componente> base) => [...base, _revelacao];

/// Um trecho de configurações com o seletor de tema, num SsThemeReveal próprio. Com [revelar], logo depois do 1º
/// quadro troca para o brilho oposto a partir do segmento tocado (o catálogo captura no meio do círculo).
class _Demo extends StatefulWidget {
  const _Demo({this.revelar = false});

  final bool revelar;

  @override
  State<_Demo> createState() => _DemoState();
}

class _DemoState extends State<_Demo> {
  final _alvo = GlobalKey();
  ThemeMode? _modo;

  @override
  void initState() {
    super.initState();
    if (!widget.revelar) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _alvo.currentContext;
      if (!mounted || ctx == null) return;
      final escuro = Theme.of(context).brightness == Brightness.dark;
      SsThemeReveal.maybeOf(ctx)
          ?.revealFrom(ctx, change: () => setState(() => _modo = escuro ? ThemeMode.light : ThemeMode.dark));
    });
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final modo = _modo ?? (escuro ? ThemeMode.dark : ThemeMode.light);
    final tema = modo == ThemeMode.dark ? AppTheme.dark : AppTheme.light;
    return SsThemeReveal(
      child: Theme(
        data: tema,
        child: Builder(
          builder: (context) {
            final c = SsColors.of(context);
            return ColoredBox(
              color: c.page,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SsCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SsFieldLabel('Tema', icon: Icons.brightness_6_outlined),
                          const SizedBox(height: 8),
                          // A origem: o centro do seletor (o segmento do meio).
                          KeyedSubtree(
                            key: _alvo,
                            child: SsSegmented<ThemeMode>(
                              segments: const [
                                (ThemeMode.light, 'Claro'),
                                (ThemeMode.dark, 'Escuro'),
                                (ThemeMode.system, 'Sistema'),
                              ],
                              value: modo,
                              onChanged: (_) {},
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SsCard(
                      child: Text(
                        'O novo tema se espalha em círculo a partir do toque.',
                        style: TextStyle(color: c.ink2, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

final _revelacao = Componente(
  'ss-theme-reveal',
  'SsThemeReveal · troca de tema em círculo',
  'Claro ↔ escuro se espalha em círculo a partir do toque até cobrir a tela (v1.84.0, par do ss-theme do web). O app '
      'envolve tudo com SsThemeReveal no builder do MaterialApp; o SsAppearancePanel e o seletor de tema do SsMenuView '
      'usam a revelação sozinhos.',
  comportamentos: const [
    'Captura a tela no tema antigo, aplica a troca e abre o novo num círculo que cresce do ponto tocado até o canto '
        'mais distante (SsMotion.long, SsMotion.standard).',
    'Sem o ponto do toque (teclado, leitor de tela), a origem é o centro do seletor.',
    'Só anima quando o brilho na tela muda: Sistema com o sistema no mesmo brilho, OLED, paleta e densidade trocam '
        'direto.',
    'Toque no meio da animação recomeça da tela atual; a captura não recebe toque e é solta no fim.',
    'Reduzir movimento: troca direto, sem captura.',
    'Sem o SsThemeReveal acima, o SsAppearancePanel e o SsMenuView trocam como antes.',
  ],
  estados: [
    Estado('parado', 'seletor de tema num SsThemeReveal', (_) => const _Demo(), tamanho: const Size(360, 230)),
    Estado(
      'meio',
      'no meio da revelação (o tema oposto abrindo do segmento)',
      (_) => const _Demo(revelar: true),
      tamanho: const Size(360, 230),
      aguarde: 180,
    ),
  ],
);
