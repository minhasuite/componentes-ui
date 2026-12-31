# componentes-ui — guia rápido

Design system Lista Clara compartilhado: `flutter/` (pacote) e `rails/` (gem com
CSS para Tailwind 4). Uso no README. Proposta em `../docs/PROPOSTA.md`.

| Pasta | O que é |
|---|---|
| `flutter/` | pacote `componentes_ui` (tema e `Ss*`), sem rede |
| `rails/` | gem `componentes_ui` (CSS para Tailwind 4 e `Ss::*Component`) |
| `meulog/` | pacote `meulog`: cliente do meulog para os apps, sem tela; separado do `componentes_ui` (nenhum depende do outro). No app: `git: { url: …/componentes-ui.git, path: meulog, ref: vX.Y.Z }`. Um arquivo só (`lib/meulog.dart`), que o `sdk_flutter_test.rb` do meu-log lê: não renomeie os `static` (`track`, `corpoDoEvento`, `frames`, `heartbeat`, `janelaDe`, `install`, `postarPorHttp`) |
| `marca/icones/` | família de ícones dos produtos: fonte única (um SVG 100×100 por produto + `familia.png`; a marca-mãe tem `minhasuite.svg` e `minhasuite-favicon.svg`) e o gerador `marca/icones/gerar`. Detalhe em `marca/icones/README.md` |

- **Só o que é comum.** Componente de um produto só fica no produto.
- **Nada de cor fixa da marca nos componentes.** No Flutter a marca vem de
  `SsColors.of(context)` (que lê o `SsBrand` do tema); no CSS, de `var(--accent)`
  e `var(--grad)`. Cores semânticas (sucesso, erro, aviso) são da suíte e não mudam.
- **Mudou, cria tag.** Os produtos apontam para `vX.Y.Z`; nunca para `main`.
  Quebrou a API de um componente: sobe o X e anota na seção "Versões" do README.
- **Componente novo ou mudado = entrada no catálogo** (`flutter/test/catalogo.dart`,
  `rails/catalogo/index.html`) na mesma mudança. A skill `componentes` exporta em SVG.
- Não é deploy: push aqui não publica nada. O produto só muda quando sobe a tag dele.
- Flutter roda só em container (comando no README); não há Flutter no host.

## Ícones dos produtos (`marca/icones/`)

- **Fonte única** dos ícones da suíte: `marca/icones/<produto>.svg` (família aprovada em 29/12/2026, versão final de 30/12). Não mude o
  desenho sem o usuário; os PNG gerados **não** se commitam aqui (`marca/icones/saida/` é ignorada).
- **Gerar:** `marca/icones/gerar <produto>|--todos [--saida <pasta>]` (podman + `mcr.microsoft.com/playwright:v1.56.1-noble`;
  nada no host). Sai `android/` (cheio, frente, fundo em degradê, monocromático, splash de 1152), `play/icon-512.png`, `web/`
  (favicon SVG/.ico, apple-touch, PWA normal e maskable), `cores.json` (cor sólida) e `previa.png` (máscaras e ícones
  temáticos).
- **Ids dos SVGs:** únicos com o prefixo do produto (`minhasvendas-…`), nenhum repetido no arquivo nem entre os ícones,
  referências só para o próprio arquivo; `scripts/conferir-ids-svg.py` trava na CI (v1.134.1).
- **Regras:** uma cor por produto; traço 5,5 com pontas redondas, sem preenchimento (versão final de 30/12); glifo em
  branco e um elemento no tom claro; ponto da suíte no canto de cima; acabamento B (degradê vertical leve, sombra do glifo, fio
  de luz só no ícone cheio); no adaptativo, tudo no círculo seguro de 66/108 e o monocromático numa cor só.
- **Marca-mãe** (`minhasuite.svg` + `minhasuite-favicon.svg`, issues#528): grade nas cores dos produtos, fora da regra de dois
  tons. O favicon em blocos cheios vira o `web/favicon.svg`/`.ico`; a cor fixa é `#1E1A38`; sai também
  `perfil/avatar-512.png` e `avatar-800.png` (GitHub, YouTube, Play). Usa no `minhasuite-site`.
- **Aplicar num produto:** `android/*` → `assets/branding/` do app (pubspec: fundo em PNG, `adaptive_icon_monochrome`,
  `adaptive_icon_foreground_inset: 0`, splash com o `splash.png` (1152) e a `cor`; regerar por `minha-infra/bin/pesado`), `play/icon-512.png` →
  `play/`, `web/*` → `public/` (`favicon.svg` vira `icon.svg`) com um `manifest.webmanifest` estático, e
  `<%= ss_app_icons_tag %>` no `<head>`. Passo a passo no README da pasta.
