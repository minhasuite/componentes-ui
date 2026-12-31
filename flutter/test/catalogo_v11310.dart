// v1.131.0 a escala de fontes de 6 degraus ([comV11310], minhasuite/issues#457, ui-design §4): o nome, o tamanho e
// o uso de cada degrau do AppType, os mesmos do web (--ss-text-* e text-caption … text-stat-num).
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV11310(List<Componente> base) => [...base, _escala];

const degrausDaEscala = <(String, String, double, String)>[
  ('AppType.caption', 'text-caption', AppType.caption, 'legenda e selo'),
  ('AppType.detail', 'text-detail', AppType.detail, 'texto secundário e meta'),
  ('AppType.body', 'text-body', AppType.body, 'corpo, campo e botão'),
  ('AppType.title', 'text-title', AppType.title, 'título de seção e de card'),
  ('AppType.screenTitle', 'text-screen-title', AppType.screenTitle, 'título de tela'),
  ('AppType.statNum', 'text-stat-num', AppType.statNum, 'número de destaque'),
];

class _Escala extends StatelessWidget {
  const _Escala();

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    return ListView(
      padding: const EdgeInsets.all(SsSpace.standard),
      children: [
        for (final (nome, web, tamanho, uso) in degrausDaEscala)
          Padding(
            padding: const EdgeInsets.only(bottom: SsSpace.betweenItems),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aa ${tamanho.round()}',
                  style: TextStyle(color: c.ink, fontSize: tamanho, fontWeight: FontWeight.w800, height: AppType.tight),
                ),
                Text(
                  '$nome · $web · $uso',
                  style: TextStyle(color: c.muted, fontSize: AppType.caption, height: AppType.snug),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

final _escala = Componente(
  'ss-escala-fontes',
  'AppType (escala de fontes)',
  'Os 6 degraus de fonte da suíte, pelo uso: caption 12, detail 14, body 16, title 20, screenTitle 28 e statNum 34. '
      'Os mesmos no web: --ss-text-caption … --ss-text-stat-num e as utilitárias text-caption … text-stat-num.',
  comportamentos: [
    'Nada abaixo de 12; o valor no meio de dois degraus sobe pelo papel (13→14, 15→16, 18→20).',
    'A densidade multiplica todos igualmente: d.font(AppType.x) no app e --ss-font-scale no web.',
    'micro, label e meta viram caption; sub e set, detail; md, body; lg e headerTitle, title: apelidos '
        '@Deprecated por uma versão.',
    'A trava scripts/conferir-fontes.sh reprova fontSize com número no pacote e font-size literal no CSS da gem.',
  ],
  estados: [Estado('degraus', 'os 6 degraus', (_) => const _Escala(), tamanho: const Size(360, 560))],
);
