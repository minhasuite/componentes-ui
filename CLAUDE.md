# componentes-ui — guia rápido

Design system Lista Clara compartilhado: `flutter/` (pacote) e `rails/` (gem com
CSS para Tailwind 4). Uso no README. Proposta em `../docs/PROPOSTA.md`.

| Pasta | O que é |
|---|---|
| `flutter/` | pacote `componentes_ui` (tema e `Ss*`), sem rede |
| `rails/` | gem `componentes_ui` (CSS para Tailwind 4 e `Ss::*Component`) |
| `meulog/` | pacote `meulog`: cliente do meulog para os apps, sem tela; separado do `componentes_ui` (nenhum depende do outro). No app: `git: { url: …/componentes-ui.git, path: meulog, ref: vX.Y.Z }`. Um arquivo só (`lib/meulog.dart`), que o `sdk_flutter_test.rb` do meu-log lê: não renomeie os `static` (`track`, `corpoDoEvento`, `frames`, `heartbeat`, `janelaDe`, `install`, `postarPorHttp`) |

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
