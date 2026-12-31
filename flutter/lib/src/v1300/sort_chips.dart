// v1.30.0: fichas de ordenação ("Ordenar por  Nome ↑  Saldo") para lista que não é tabela (SsListItem, linhas de
// relatório). São as mesmas fichas que o SsDataTable mostra no celular, agora públicas; o par web é o cabeçalho que
// ordena do Ss::DataTableComponent. Pedido do meu-financeiro (#111: Pessoas, Carteira e Relatórios).
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../density.dart';
import '../motion.dart';
import '../space.dart';
import '../ss_strings.dart';

/// Uma opção do [SsSortChips]. [descendingFirst]: o 1º toque já ordena do maior para o menor (valor, saldo,
/// quantidade), como se espera de um total; nome começa de A a Z.
class SsSortOption {
  const SsSortOption(this.label, {this.descendingFirst = false});

  final String label;
  final bool descendingFirst;
}

/// Fichas de ordenação: rótulo "Ordenar por" e uma ficha por opção, com a seta do sentido na escolhida.
///
/// Tocar noutra ficha escolhe ela no sentido inicial (crescente, ou decrescente com
/// [SsSortOption.descendingFirst]); tocar na escolhida inverte o sentido. [selected] nulo = nenhuma escolhida (a
/// ordem padrão da tela). A ordenação em si é do app (lista local ou parâmetro da API): o widget só avisa em
/// [onChanged] com o índice e o sentido novo (true = crescente).
///
/// Leitor de tela: cada ficha é um botão "Ordenar por Nome, crescente" com o estado de selecionada.
///
/// ```dart
/// SsSortChips(
///   options: const [SsSortOption('Nome'), SsSortOption('Saldo', descendingFirst: true)],
///   selected: ordem.coluna,
///   ascending: ordem.crescente,
///   onChanged: (i, asc) => ref.read(ordemProvider.notifier).state = (coluna: i, crescente: asc),
/// )
/// ```
class SsSortChips extends StatelessWidget {
  const SsSortChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.ascending = true,
    this.label,
    this.ascendingLabel,
    this.descendingLabel,
    this.padding,
  });

  final List<SsSortOption> options;
  final int? selected;
  final bool ascending;
  final void Function(int index, bool ascending) onChanged;

  /// Textos (padrão: os do [SsStrings] do idioma: "Ordenar por", "crescente", "decrescente").
  final String? label;
  final String? ascendingLabel;
  final String? descendingLabel;

  /// Respiro em volta (padrão: nenhum).
  final EdgeInsetsGeometry? padding;

  void _toca(int i) {
    SsHaptics.tick();
    onChanged(i, selected == i ? !ascending : !options[i].descendingFirst);
  }

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final s = SsStrings.of(context);
    final rotulo = label ?? s.sortBy;
    final sentido = ascending ? ascendingLabel ?? s.ascending : descendingLabel ?? s.descending;
    final fichas = Wrap(
      spacing: d.space(6),
      runSpacing: d.space(6),
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ExcludeSemantics(
          child: Text(
            rotulo,
            style: TextStyle(fontSize: d.font(AppType.caption), color: c.muted, fontWeight: FontWeight.w600),
          ),
        ),
        // Ficha de 29 px no desenho, alvo de 48 no toque e no leitor de tela (SsTapTarget).
        for (var i = 0; i < options.length; i++)
          SsTapTarget(
            semantics: true,
            child: Semantics(
              button: true,
              selected: selected == i,
              label: '$rotulo ${options[i].label}${selected == i ? ', $sentido' : ''}',
              excludeSemantics: true,
              onTap: () => _toca(i),
              child: SsPressable(
                onTap: () => _toca(i),
                child: AnimatedContainer(
                  duration: reduceMotion(context) ? Duration.zero : SsMotion.fast,
                  padding: EdgeInsets.fromLTRB(d.space(10), d.space(5), d.space(8), d.space(5)),
                  decoration: BoxDecoration(
                    color: selected == i ? c.accentSoft : c.surface,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(color: selected == i ? AppColors.transparent : c.line),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        options[i].label,
                        style: TextStyle(
                          fontSize: d.font(AppType.caption),
                          fontWeight: FontWeight.w700,
                          color: selected == i ? c.accentText : c.ink2,
                        ),
                      ),
                      const SizedBox(width: SsSpace.fine),
                      SsSortArrow(active: selected == i, ascending: ascending),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    return padding == null ? fichas : Padding(padding: padding!, child: fichas);
  }
}

/// Seta da ordenação: gira com a mola quando o sentido troca; apagada (↕) se não é a ordem escolhida. A mesma do
/// cabeçalho do [SsDataTable].
class SsSortArrow extends StatelessWidget {
  const SsSortArrow({super.key, required this.active, required this.ascending});

  final bool active;
  final bool ascending;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    return AnimatedRotation(
      turns: active && !ascending ? .5 : 0,
      duration: reduceMotion(context) ? Duration.zero : SsMotion.indicator,
      curve: SsMotion.bounce,
      child: Icon(
        active ? Icons.arrow_upward_rounded : Icons.unfold_more_rounded,
        size: 14,
        color: active ? c.accentText : c.muted2,
      ),
    );
  }
}
