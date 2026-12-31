# Família de ícones da suíte

Fonte única dos ícones dos produtos, aprovada em 29/12/2026, versão final de 30/12 (minhasuite/issues#431); o Meu
Contador entrou por escolha do usuário em 31/12/2026 (minhasuite/issues#527): um SVG de 100×100 por produto e a prévia
`familia.png`. Os PNG **não** moram aqui: o gerador refaz tudo a qualquer momento e cada produto commita só o que usa.

| Arquivo | Glifo |
|---|---|
| `meu-financeiro.svg` | carteira com moeda no fecho |
| `minhas-vendas.svg` | linha subindo, com o ponto da ponta no tom claro |
| `meu-gestor.svg` | raias com cartão (em linhas) |
| `minha-eva.svg` | balão com sorriso |
| `meu-personal.svg` | dois halteres cruzados (o do tom claro por baixo, o branco por cima) |
| `minha-automacao.svg` | telhado com interruptor |
| `meu-cultivo.svg` | broto |
| `minhas-compras.svg` | etiqueta |
| `minhas-viagens.svg` | bilhete |
| `meu-tempo.svg` | adulto e criança |
| `meu-contador.svg` | guia com selo (documento com a dobra no canto e o visto no tom claro) |

## Regras da família

- **Uma cor por produto**, nenhuma repete. A cor sólida (splash, `theme-color`, manifest) é o meio do degradê de base,
  e o gerador a escreve no `cores.json`.
- **Traço 5,5 com pontas e junções redondas, sem preenchimento** (versão final de 30/12/2026; o teste com
  preenchimento foi descartado). Glifo em branco e **um elemento no tom claro** do produto. No Meu Personal, os dois
  halteres se cruzam: o do tom claro por baixo, cortado por máscara no cruzamento, e o branco por cima.
- **Ponto da suíte** no canto de cima (círculo de raio 3,2 em 82,18), no tom claro.
- **Acabamento B:** degradê vertical leve (base + escurecido de 60% para baixo), sombra do glifo (`feDropShadow`
  dy 3,5, desvio 2,6, 32%) e **fio de luz** na borda **só no ícone cheio** (fundo do adaptativo, loja, apple-touch e
  maskable saem sem ele).
- **Adaptativo do Android:** a composição inteira, ponto incluído, cabe no círculo seguro de 66 de 108 (escala
  uniforme em torno do centro, a mesma na frente e no monocromático); o fundo é o degradê, sem fio e sem canto.
  O **monocromático** é glifo e ponto numa cor só sobre transparente, sem sombra e sem tom claro (o corte
  por máscara do Personal continua vazado).
- **Ids únicos com o prefixo do produto** (v1.134.1, minhasuite/issues#522): dois ícones inline na mesma página
  dividem os ids do documento, e um id repetido faz um ícone pegar a cor ou a sombra do outro. Todo id começa com o
  nome do produto sem hífen e um `-` (`minhasvendas-`, `meupersonal-`), nenhum se repete dentro do arquivo nem entre
  os ícones, e toda referência (`url(#…)`, `href="#…"`, `xlink:href="#…"`) aponta para um id do próprio arquivo. Id
  sem uso pode ficar (o degradê `-2` de 7 ícones, que o desenho aprovado não usa). A CI trava: o job `gerados` roda
  `python3 scripts/conferir-ids-svg.py` (pasta por argumento, padrão `marca/icones`), que reprova id repetido, id
  sem o prefixo e referência órfã dizendo arquivo e id, e o `scripts/test_conferir_ids_svg.py`.
- Desenho novo ou ajuste de glifo é decisão do usuário: o gerador só exporta.

## Gerar

```bash
marca/icones/gerar meu-financeiro                    # sai em marca/icones/saida/meu-financeiro/ (ignorada)
marca/icones/gerar --todos                           # uma pasta por produto em marca/icones/saida/
marca/icones/gerar meu-financeiro --saida /tmp/mf    # direto na pasta pedida
```

Roda só em container: `podman` com `mcr.microsoft.com/playwright:v1.56.1-noble` (troque com `IMAGEM=`), o Chromium
renderiza o SVG (respeita o `feDropShadow`) e o `gerar.mjs` monta as variantes. Precisa de rede para o `npm` baixar o
`playwright@1.56.1`. Leva segundos; não é job pesado. Confira o `previa.png` ao lado do `familia.png`.

## O que sai (por produto)

| Arquivo | Tamanho | Uso |
|---|---|---|
| `android/icon.png` | 1024, cantos transparentes | ícone cheio igual ao SVG: `image_path` do `flutter_launcher_icons` (ícone legado, antes do Android 8) |
| `android/icon_fg.png` | 432, transparente | frente do adaptativo (glifo + sombra + ponto no círculo seguro): `adaptive_icon_foreground` |
| `android/splash.png` | 1152, transparente | a mesma frente no tamanho do ícone do splash do Android 12 (288 dp, conteúdo no círculo de 768): `image` e `android_12.image` do `flutter_native_splash` (a de 432 sai borrada) |
| `android/icon_bg.png` | 432, opaco | fundo do adaptativo (os dois degradês, sem fio, sem canto): `adaptive_icon_background` |
| `android/icon_mono.png` | 432, transparente | monocromático (Android 13, ícones temáticos): `adaptive_icon_monochrome` |
| `play/icon-512.png` | 512, PNG 32 bits opaco | ícone da ficha da Play: quadrado cheio, sem canto e sem fio (a Play põe a máscara) |
| `web/favicon.svg` | vetor | aba do navegador (`public/icon.svg`) |
| `web/favicon.ico` | 16, 32 e 48 | aba dos navegadores sem SVG (`public/favicon.ico`) |
| `web/apple-touch-icon.png` | 180, opaco | atalho do iPhone (`public/apple-touch-icon.png`) |
| `web/icon-192.png`, `web/icon-512.png` | 192 e 512, cantos transparentes | manifest do PWA, `purpose: any` |
| `web/icon-maskable-192.png`, `web/icon-maskable-512.png` | 192 e 512, opacos | manifest, `purpose: maskable` (composição na zona segura de 80%) |
| `cores.json` | — | `cor` (sólida), `degrade` (as duas paradas), `tom_claro` e as escalas usadas |
| `previa.png` | — | conferência: cheio, loja, camadas com o círculo seguro, máscaras redonda/quadrada/gota e ícones temáticos |

## Aplicar num produto

1. `marca/icones/gerar <produto> --saida /tmp/<produto>`.
2. **App** (`assets/branding/`): `icon.png`, `icon_fg.png`, `icon_bg.png`, `icon_mono.png` e `splash.png` do `android/`. No
   `pubspec.yaml`: `adaptive_icon_background: "assets/branding/icon_bg.png"`, `adaptive_icon_foreground:
   "assets/branding/icon_fg.png"`, `adaptive_icon_foreground_inset: 0` (a frente já vem na zona segura),
   `adaptive_icon_monochrome: "assets/branding/icon_mono.png"`; no `flutter_native_splash`, `image` e
   `android_12.image` com o `splash.png`, `color` e `android_12.color` com a `cor` do `cores.json`. Regere em container, pelo `minha-infra/bin/pesado`:
   `dart run flutter_launcher_icons` e `dart run flutter_native_splash:create`. Confira o `git diff` do
   `AndroidManifest.xml` depois: o `flutter_launcher_icons` 0.14 troca o `android:icon` de outros componentes (no Meu
   Financeiro, o do bloco de Configurações rápidas) pelo `@mipmap/ic_launcher`; desfaça essa troca.
3. **Play** (`play/`): `icon-512.png`; a capa 1024×500 usa o degradê e o `android/icon.png`.
4. **Web** (`public/`): `favicon.svg` vira `icon.svg`, mais `favicon.ico`, `apple-touch-icon.png`, `icon-192.png`,
   `icon-512.png`, `icon-maskable-192.png`, `icon-maskable-512.png` e um `manifest.webmanifest` estático com a `cor`
   em `theme_color`/`background_color`. No `<head>`, `<%= ss_app_icons_tag %>` da gem (v1.122.0) no lugar do
   `ss_favicon_tag`.

O piloto foi o Meu Financeiro (app, web e Play); os outros produtos seguem o mesmo passo a passo.
