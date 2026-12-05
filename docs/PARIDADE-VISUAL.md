# Paridade visual: Meu Financeiro × Meu Gestor × Minhas Vendas

Levantamento tela a tela do web e do app dos três produtos que servem de padrão para a suíte
(minhasuite/issues#88). Cada divergência traz o aspecto, onde aparece, o que muda em cada produto, a
referência e onde se corrige, com captura de cada lado em [`paridade-visual/`](paridade-visual/).
Cada correção virou **um** card da Esteira, cujo número está ao lado da divergência.

- **Data do levantamento:** 05/12/2026
- **Commit do principal comparado** (o worktree da esteira a partir de `origin/<principal>`):

| Repo | Principal | Commit | componentes-ui |
|---|---|---|---|
| meu-financeiro (web) | master | `2d42c4a` | gem **v1.19.1** |
| meu-gestor (web) | master | `d43e1e5` | gem **v1.19.1** |
| minhas-vendas (web) | master | `85e6be9` | gem **v1.19.1** |
| meu-financeiro-app | main | `b38f42e` | pacote **v1.16.2** |
| meu-gestor-app | master | `fda17d0` | pacote **v1.16.2** |
| minhas-vendas-app | master | `90fa13a` | pacote **v1.16.1** ← diferente dos outros dois (D18, #111) |

## Como foi feito

- **Web:** cada produto subiu do worktree com Postgres próprio em container e Puma em porta livre
  (`minha-infra/esteira/bin/com-api-rails`), `db:prepare` + `db:seed` e os dados de demonstração
  (`db/seeds/test_user.rb` no Financeiro, `db/seeds/demo.rb` no Gestor, `db/seeds/demo.rb mercado 7` no
  Vendas), login `teste@teste.com`. Captura com Playwright em container (`mcr.microsoft.com/playwright:v1.56.1-noble`),
  1440×900, claro e escuro. O diálogo de confirmação foi aberto pelo mesmo `data-turbo-confirm` nos três
  (o diálogo global de cada layout).
- **App:** build `--profile --target-platform android-x64` de cada app pelo `minha-infra/bin/pesado` (container
  `ms-flutter:3.50.0`, teto de 10 GB), apontado para a API local do worktree (`API_BASE_URL=http://10.0.2.2:<porta>/api/v1`),
  um app por vez no emulador `mf_pixel` (1080×2400, sem janela, `-read-only`). Nenhum dado real, nenhum login
  de produção.
- **Claro e escuro:** todas as telas comparadas foram capturadas nos dois temas (web) e por amostra nos três apps.
  Nenhuma divergência muda com o tema, por isso só o claro está salvo (`-escuro` não aparece na pasta).
- **Regra de referência (decisão 1 da aprovação):** vence o produto que usa a peça do componentes-ui sem
  sobrescrever e segue as skills `ui-design`/`ux-design`; se nenhum ou todos seguem, vence o Minhas Vendas; se a
  causa é o próprio componentes-ui, a correção é lá.

## Telas comparadas

`—` = sem equivalente no produto. As rotas do app são as do `go_router` (`lib/routing/app_router.dart`).

### Web

| Tipo | Meu Financeiro | Meu Gestor | Minhas Vendas | Capturas |
|---|---|---|---|---|
| Lista | `/web/transactions` (Lançamentos) | `/tarefas` (Tarefas avulsas) e `/fluxos/:id?view=lista` | `/pessoas` (Clientes e fornecedores) | `lista-*-web.png`, `lista-ges-web-fluxo.png` |
| Detalhe | `/web/credit_cards/:id` (fatura) | `/fluxos/:id` (quadro do fluxo; o Gestor não tem ficha de cadastro) | `/pessoas/:id` | `detalhe-*-web.png` |
| Formulário | `/web/transactions/new` | `/checklists/new` | `/pessoas/new` | `formulario-*-web.png` |
| Painel | `/web/dashboard` | `/` | `/` | `painel-*-web.png` (só citado: #79, #87) |
| Configurações | `/web/empresa-e-pix` | `/configuracoes/empresa` | `/configuracoes/empresa` | `configuracoes-*-web.png` |
| Perfil | `/web/perfil` | `/configuracoes/conta` | `/configuracoes/conta` | `perfil-*-web.png` |
| Modal de confirmação | diálogo global (`Ss::ConfirmDialogComponent`) | idem | idem, com `tone: :warn` | `confirmacao-*-web.png` |
| Estado vazio | `/web/transactions?search=…` (busca sem resultado) e `/web/cobrancas-pix` | `/fluxos/:id?view=lista` (fluxo sem pedidos) | `/pessoas?q=…` e `/transferencias` | `busca-vazia-*-web.png`, `vazio-*-web.png` |
| Não encontrado (registro de outra empresa) | `/web/credit_cards/<uuid inexistente>` | `/cards/<uuid de outra empresa>` | `/pessoas/<uuid de outra empresa>` | `nao-encontrado-*-web.png` |
| Escolha da empresa (busca sem resultado) | — (um usuário tem um espaço só) | `/empresas?q=…` | `/empresas?q=…` | `escolha-empresa-*-web.png` |

Telas sem par (PDV web do Vendas, motor de fluxos do Gestor, OCR de fatura do Financeiro) entram só pela casca:
as três usam a mesma moldura (`Ss::AppShellComponent`) e o mesmo cabeçalho de página de cada produto, então o
que vale para elas são as divergências D1 (respiro) e D2 (cabeçalho). O quadro do fluxo do Gestor
(`detalhe-ges-web.png`) é a amostra dessa casca.

### App

| Tipo | meu-financeiro-app | meu-gestor-app | minhas-vendas-app | Capturas |
|---|---|---|---|---|
| Lista | `/transactions` (aba Lançamentos) | `/fluxos` (aba Fluxos) | `/carteira` (aba Carteira) | `lista-*-app.png` |
| Detalhe | — (o toque no lançamento abre a edição, `/transactions/:id`) | `/cards/:id` | `/carteira/:id` | `detalhe-ges-app.png`, `detalhe-ven-app.png` |
| Formulário | `/transactions/:id` (Editar lançamento) | `/tarefas` › Passar tarefa (Tarefas avulsas) | `/carteira/novo` (Pré-cadastro) | `formulario-*-app.png` |
| Painel | `/dashboard` (Início) | `/hoje` | — (abre na Carteira; `/relatorios` é outra coisa) | `painel-fin-app.png`, `painel-ges-app.png` (só citado: #87) |
| Configurações | `/more` (Conta e configurações) | `/mais` | `/mais` | `configuracoes-*-app.png` |
| Perfil | `/profile` — **não capturado**: o toque automatizado no cartão do usuário não abriu a tela; o cartão em si está em `configuracoes-fin-app.png` | diálogo "Seu nome" a partir do cartão | — (só o cartão do usuário) | `perfil-ges-app.png` |
| Modal de confirmação | Excluir lançamento (`showSsConfirm`) | Sair da empresa | Sair da empresa | `confirmacao-*-app.png` |
| Estado vazio | busca sem resultado em Lançamentos | Minhas tarefas sem checklist hoje | busca sem resultado na Carteira | `vazio-*-app.png` |
| Novidades | menu › Novidades | idem | idem | `novidades-*-app.png` |
| Menu lateral | gaveta | gaveta | gaveta | `menu-*-app.png` (só citado: #86) |

Os três apps buildaram e rodaram no emulador: nenhum ficou de fora do levantamento.

## Divergências

Aspectos: layout, sidebar/navegação, cabeçalho de página, tabelas/listas, formulários, botões, estados
vazios, modais, tipografia, espaçamento, rótulos/texto.

### D1 · Espaçamento · respiro da moldura no Financeiro web → [#94](https://github.com/minhasuite/issues/issues/94)

- **Onde:** todas as telas logadas, web.
- **O que muda:** o Financeiro passa `main_class: "px-4 pt-6 pb-24 md:px-6"` e `main_max: "80rem"` ao
  `Ss::AppShellComponent`; o conteúdo começa em x=288/y=84. Gestor e Vendas usam a moldura sem sobrescrever:
  x=296/y=92 (32 px).
- **Referência:** Gestor e Vendas (peça sem sobrescrever). ui-design §1: margem da página fixa por plataforma.
- **Corrige em:** produto (meu-financeiro, layout).
- **Capturas:** [lista-fin-web](paridade-visual/lista-fin-web.png) × [lista-ven-web](paridade-visual/lista-ven-web.png), [lista-ges-web](paridade-visual/lista-ges-web.png).

### D2 · Cabeçalho de página · Financeiro web sem subtítulo e sem "Voltar" → [#95](https://github.com/minhasuite/issues/issues/95)

- **Onde:** Lançamentos, Meu perfil, fatura do cartão, Novo lançamento; web.
- **O que muda:** Financeiro: título sem subtítulo em várias páginas; o detalhe usa trilha "Cartões › Bradesco Visa"
  e um botão "Cartões" na barra de ações; o Novo lançamento aberto pela URL é um painel com "×", sem título de
  página. Gestor e Vendas: título + subtítulo, "← Voltar" acima do título no detalhe e no formulário, formulário
  num card com a barra fixa Salvar/Cancelar.
- **Referência:** Vendas (e Gestor, iguais). ux-design §4: a pessoa sabe onde está e como voltar.
- **Corrige em:** produto (meu-financeiro).
- **Capturas:** [detalhe-fin-web](paridade-visual/detalhe-fin-web.png), [formulario-fin-web](paridade-visual/formulario-fin-web.png) × [detalhe-ven-web](paridade-visual/detalhe-ven-web.png), [formulario-ven-web](paridade-visual/formulario-ven-web.png), [formulario-ges-web](paridade-visual/formulario-ges-web.png).

### D3 · Tabelas/listas · busca larga e situação em ponto no Financeiro web → [#96](https://github.com/minhasuite/issues/issues/96)

- **Onde:** Lançamentos e Cobranças Pix; web.
- **O que muda:** Financeiro: busca da largura toda dentro de um card com "Mais filtros" recolhível; a coluna
  Situação/Status é ponto colorido + texto. Vendas e Gestor: busca de ~380 px com o chip "+ Filtro" ao lado;
  situação e papel em badge com tom.
- **Referência:** Vendas. ui-design §2 (busca ocupa 2–3 colunas, nunca a linha) e §5 (status como badge com tom).
- **Corrige em:** produto (meu-financeiro).
- **Capturas:** [lista-fin-web](paridade-visual/lista-fin-web.png), [vazio-fin-web](paridade-visual/vazio-fin-web.png) × [lista-ven-web](paridade-visual/lista-ven-web.png), [detalhe-ven-web](paridade-visual/detalhe-ven-web.png).

### D4 · Estados vazios · tabela vazia sem título nem ação no Gestor e no Vendas web → [#97](https://github.com/minhasuite/issues/issues/97)

- **Onde:** listas vazias e busca sem resultado; web.
- **O que muda:** Vendas e Gestor usam `Ss::DataTableComponent(empty: "…")`: o cabeçalho da tabela fica, com
  ilustração e uma frase ("Nenhum cadastro encontrado."), sem título e sem ação. O Financeiro troca a tabela por
  `Ss::EmptyStateComponent` com título ("Nenhum lançamento aqui"), texto e o botão "Limpar filtros".
- **Referência:** Financeiro pela ux-design §2 (vazio = frase do que fazer + ação). A causa é a peça: o `empty:`
  do DataTable só aceita texto.
- **Corrige em:** **componentes-ui** (DataTable com título/ação no vazio, ou slot com o EmptyState) e depois Gestor e Vendas.
- **Capturas:** [busca-vazia-fin-web](paridade-visual/busca-vazia-fin-web.png) × [busca-vazia-ven-web](paridade-visual/busca-vazia-ven-web.png), [vazio-ven-web](paridade-visual/vazio-ven-web.png), [vazio-ges-web](paridade-visual/vazio-ges-web.png).

### D5 · Estados vazios · "Não encontrado" diferente nos três → [#98](https://github.com/minhasuite/issues/issues/98)

- **Onde:** registro inexistente ou de outra empresa; web.
- **O que muda:** Gestor: `rescue_from ActiveRecord::RecordNotFound` com `Ss::EmptyStateComponent` (ilustração,
  título, texto, "Voltar ao início" primário, sem card). Vendas: partial feito à mão (`ss-card ss-empty`, h1 grande,
  botão ghost). Financeiro: não trata o `RecordNotFound` no web (página de erro do Rails em desenvolvimento, 404
  padrão fora da moldura em produção).
- **Referência:** Gestor (peça sem sobrescrever).
- **Corrige em:** produto (meu-financeiro e minhas-vendas).
- **Capturas:** [nao-encontrado-ges-web](paridade-visual/nao-encontrado-ges-web.png) × [nao-encontrado-ven-web](paridade-visual/nao-encontrado-ven-web.png), [nao-encontrado-fin-web](paridade-visual/nao-encontrado-fin-web.png).

### D6 · Modais · tom de aviso no diálogo de confirmação do Vendas web → [#99](https://github.com/minhasuite/issues/issues/99)

- **Onde:** toda confirmação por `data-turbo-confirm`; web.
- **O que muda:** o Vendas renderiza o `Ss::ConfirmDialogComponent` global com `tone: :warn` (triângulo âmbar);
  Financeiro e Gestor usam o padrão da peça (interrogação). O resto do diálogo é igual nos três.
- **Referência:** Financeiro e Gestor (peça sem sobrescrever). ux-design §3: a destrutiva pede o tom de perigo no
  próprio botão (`data-turbo-confirm-tone="danger"`), não um tom fixo no diálogo.
- **Corrige em:** produto (minhas-vendas, layout).
- **Capturas:** [confirmacao-ven-web](paridade-visual/confirmacao-ven-web.png) × [confirmacao-fin-web](paridade-visual/confirmacao-fin-web.png), [confirmacao-ges-web](paridade-visual/confirmacao-ges-web.png).

### D7 · Botões · salvar das Configurações solto no card no Financeiro e no Vendas web → [#100](https://github.com/minhasuite/issues/issues/100)

- **Onde:** Configurações (Empresa e Pix e Meu perfil no Financeiro; Empresa e Minha conta no Vendas); web.
- **O que muda:** o Gestor passa `form:` e `save_label:` à seção do `Ss::SettingsLayoutComponent`, e o salvar
  aparece na barra fixa (`StickyActionBarComponent`) quando algo muda. Financeiro e Vendas montam o formulário à
  mão com um "Salvar"/"Salvar conta" dentro do card.
- **Referência:** Gestor (peça sem sobrescrever). ux-design §1: não perder o que foi digitado.
- **Corrige em:** produto (meu-financeiro e minhas-vendas).
- **Capturas:** [configuracoes-ges-web](paridade-visual/configuracoes-ges-web.png), [perfil-ges-web](paridade-visual/perfil-ges-web.png) × [configuracoes-fin-web](paridade-visual/configuracoes-fin-web.png), [perfil-fin-web](paridade-visual/perfil-fin-web.png), [perfil-ven-web](paridade-visual/perfil-ven-web.png).

### D8 · Rótulos/texto, tipografia e formulários · Minha conta e Empresa e Pix do Financeiro web → [#101](https://github.com/minhasuite/issues/issues/101)

- **Onde:** Configurações › Meu perfil e Empresa e Pix; web.
- **O que muda:** (1) rótulos: a área se chama "Meu perfil" (Gestor e Vendas: "Minha conta"); (2) tipografia: um
  quadro chave/valor mostra nome, e-mail, perfil e espaço em fonte mono alinhada à direita, e os grupos usam
  sobretítulo em caixa alta ("MEI", "PIX PARA COBRAR", "EDITAR DADOS", "SENHA") onde o Vendas usa o título de
  card ("Dados da empresa", "Pix"); (3) formulário: "Limite anual (R$)" mostra `81000.0` cru, à esquerda, sem
  máscara de dinheiro.
- **Referência:** Vendas. ux-design §6 (mesmo nome para a mesma coisa); ui-design §4 (título de seção =
  `SsCardHeader` 14/800; mono só para número) e §2 (dinheiro formatado, à direita).
- **Corrige em:** produto (meu-financeiro).
- **Capturas:** [perfil-fin-web](paridade-visual/perfil-fin-web.png), [configuracoes-fin-web](paridade-visual/configuracoes-fin-web.png) × [perfil-ven-web](paridade-visual/perfil-ven-web.png), [configuracoes-ven-web](paridade-visual/configuracoes-ven-web.png).

### D9 · Estados vazios · nome do ícone aparece como texto no `Ss::NoteComponent` → [#102](https://github.com/minhasuite/issues/issues/102)

- **Onde:** Escolha a empresa com busca sem resultado (`/empresas?q=…`); web; Gestor e Vendas.
- **O que muda:** o `NoteComponent` espera o SVG pronto em `icon:`, enquanto as outras peças `Ss::` aceitam o
  nome. O Gestor passa `icon: "search"` e o Vendas `icon: "magnifying-glass"`, e a palavra sai como texto por cima
  de "Nenhuma empresa com …". Os dois estão errados do mesmo jeito.
- **Referência:** o ícone desenhado. ui-design §8: texto sobreposto reprova.
- **Corrige em:** **componentes-ui** (o `NoteComponent` aceitar o nome, como o `ButtonComponent`).
- **Capturas:** [escolha-empresa-ges-web](paridade-visual/escolha-empresa-ges-web.png), [escolha-empresa-ven-web](paridade-visual/escolha-empresa-ven-web.png).

### D10 · Layout · formulário de página esticado no Financeiro e no Vendas web → [#103](https://github.com/minhasuite/issues/issues/103)

- **Onde:** Novo lançamento (Financeiro), Novo cliente (Vendas); web.
- **O que muda:** os campos vão até ~1100 px em 1440 (CPF, RG e data com meia linha cada); no Gestor o formulário
  de checklist fica numa coluna de ~900 px alinhada à esquerda.
- **Referência:** Gestor. ui-design §1 (formulário até ~720–960 px no web) e §2 (campo curto não estica).
- **Corrige em:** produto (meu-financeiro e minhas-vendas).
- **Capturas:** [formulario-ges-web](paridade-visual/formulario-ges-web.png) × [formulario-fin-web](paridade-visual/formulario-fin-web.png), [formulario-ven-web](paridade-visual/formulario-ven-web.png).

### D11 · Cabeçalho de página · app do Vendas sem `SsScreenHeader` → [#104](https://github.com/minhasuite/issues/issues/104)

- **Onde:** telas de aba (Carteira, Pedidos, Agenda, Relatórios); app.
- **O que muda:** o minhas-vendas-app não usa `SsScreenHeader` em nenhuma tela (0 arquivos): o título da aba é
  pequeno, na barra do alto, com a empresa embaixo. Financeiro (30 arquivos) e Gestor (22) usam o título grande do
  `SsScreenHeader` nas telas de aba ("Lançamentos", "Fluxos").
- **Referência:** Financeiro e Gestor (usam a peça). ui-design §4: título da tela = `SsScreenHeader`.
- **Corrige em:** produto (minhas-vendas-app).
- **Capturas:** [lista-ven-app](paridade-visual/lista-ven-app.png) × [lista-fin-app](paridade-visual/lista-fin-app.png), [lista-ges-app](paridade-visual/lista-ges-app.png).

### D12 · Botões · duas ações flutuantes no Gestor e no Vendas app → [#105](https://github.com/minhasuite/issues/issues/105)

- **Onde:** Fluxos (Gestor), Carteira (Vendas); app.
- **O que muda:** Gestor: "Novo fluxo" e "Criar com IA" flutuando lado a lado. Vendas: "+" no meio da barra e
  "Pré-cadastro" flutuando por cima da lista. Financeiro: um "+" só.
- **Referência:** Financeiro. ux-design §3: uma ação primária por tela.
- **Corrige em:** produto (meu-gestor-app e minhas-vendas-app).
- **Capturas:** [lista-ges-app](paridade-visual/lista-ges-app.png), [lista-ven-app](paridade-visual/lista-ven-app.png) × [lista-fin-app](paridade-visual/lista-fin-app.png).

### D13 · Estados vazios · vazio da Carteira sem ação no Vendas app → [#106](https://github.com/minhasuite/issues/issues/106)

- **Onde:** Carteira com busca sem resultado; app.
- **O que muda:** Vendas: "Ninguém encontrado" + frase, sem botão. Financeiro, no mesmo estado: "Nada com esses
  filtros" + frase + "Limpar filtros". (No app a peça é a mesma e já aceita a ação.)
- **Referência:** Financeiro. ux-design §2.
- **Corrige em:** produto (minhas-vendas-app).
- **Capturas:** [vazio-ven-app](paridade-visual/vazio-ven-app.png) × [vazio-fin-app](paridade-visual/vazio-fin-app.png).

### D14 · Rótulos/texto · CPF sem máscara no detalhe do cliente do Vendas app → [#107](https://github.com/minhasuite/issues/issues/107)

- **Onde:** detalhe do cliente (`/carteira/:id`); app.
- **O que muda:** "98765432029 · Brasília/DF"; no web o mesmo cliente mostra 987.654.320-29.
- **Referência:** o web do próprio Vendas. ux-design §1 e §6 (máscara pelo tipo, mesmo texto nas pontas).
- **Corrige em:** produto (minhas-vendas-app).
- **Capturas:** [detalhe-ven-app](paridade-visual/detalhe-ven-app.png) × [detalhe-ven-web](paridade-visual/detalhe-ven-web.png).

### D15 · Sidebar/navegação · sem "Conta e segurança" no Vendas app → [#108](https://github.com/minhasuite/issues/issues/108)

- **Onde:** Conta e configurações; app.
- **O que muda:** Financeiro e Gestor têm o grupo "CONTA E SEGURANÇA" (no Gestor: Trocar senha, Sessões). O Vendas
  não tem trocar senha no app e põe Sessões solto no menu lateral.
- **Referência:** Gestor. ux-design §4 e §6 (mesmo lugar e mesmo nome).
- **Corrige em:** produto (minhas-vendas-app).
- **Capturas:** [configuracoes-ven-app](paridade-visual/configuracoes-ven-app.png), [menu-ven-app](paridade-visual/menu-ven-app.png) × [configuracoes-ges-app](paridade-visual/configuracoes-ges-app.png).

### D16 · Rótulos/texto · folha de novidades com três títulos → [#109](https://github.com/minhasuite/issues/issues/109)

- **Onde:** Novidades (`SsWhatsNewList` na folha); app; os três.
- **O que muda:** "Novidades" (Financeiro, sem data nos itens), "Novidades no Meu Gestor" (sem o ícone do
  cabeçalho), "O que mudou" (Vendas, com ícone, data e selo NOVO). O item do menu se chama "Novidades" nos três.
- **Referência:** título "Novidades" pela ux-design §6 (mesmo nome do menu); o desenho do Vendas no resto (ícone,
  data, selo), pelo desempate da decisão 1 (os três usam a peça).
- **Corrige em:** produto (os três apps).
- **Capturas:** [novidades-fin-app](paridade-visual/novidades-fin-app.png), [novidades-ges-app](paridade-visual/novidades-ges-app.png), [novidades-ven-app](paridade-visual/novidades-ven-app.png).

### D17 · Botões · "Salvar" pequeno no rodapé do formulário do Vendas app → [#110](https://github.com/minhasuite/issues/issues/110)

- **Onde:** Pré-cadastro (`/carteira/novo`); app.
- **O que muda:** Vendas: texto à esquerda e "Salvar" pequeno à direita no rodapé. Financeiro: "Salvar" de largura
  inteira no rodapé.
- **Referência:** Financeiro. ui-design §2: largura inteira justamente no rodapé de formulário no celular.
- **Corrige em:** produto (minhas-vendas-app).
- **Capturas:** [formulario-ven-app](paridade-visual/formulario-ven-app.png) × [formulario-fin-app](paridade-visual/formulario-fin-app.png).

### D18 · Versão do componentes-ui no app do Vendas → [#111](https://github.com/minhasuite/issues/issues/111)

- **Onde:** minhas-vendas-app (`pubspec.yaml`).
- **O que muda:** v1.16.1 contra v1.16.2 no Financeiro e no Gestor (o rodapé do menu mostra a versão).
- **Referência:** a tag mais nova, igual nos três apps.
- **Corrige em:** produto (minhas-vendas-app).
- **Capturas:** [menu-ven-app](paridade-visual/menu-ven-app.png) × [menu-fin-app](paridade-visual/menu-fin-app.png).

### Já com card aberto (só citadas)

| Diferença vista | Onde | Card |
|---|---|---|
| Login web diferente entre os três | web | [#76](https://github.com/minhasuite/issues/issues/76) |
| Tipografia dos grupos do menu lateral (Financeiro e Vendas em sobretítulo, Gestor sem grupos) | web | [#78](https://github.com/minhasuite/issues/issues/78) |
| Página principal "Dashboard" + "Visão consolidada…" no Financeiro × "Bom dia, Nome" + data no Gestor e no Vendas; item "Dashboard"/"Hoje"/"Painel" no menu | web | [#79](https://github.com/minhasuite/issues/issues/79) |
| Card da empresa no menu (nome e CNPJ cortados) | web | [#80](https://github.com/minhasuite/issues/issues/80) |
| Configurações e Planos no rodapé do menu só no Financeiro | web | [#82](https://github.com/minhasuite/issues/issues/82) |
| Card "Espaço" do Financeiro diferente do card de empresa (no app do Financeiro o menu nem mostra o card) | web e app | [meu-financeiro#86](https://github.com/minhasuite/meu-financeiro/issues/86) |
| Painel: "o que pede atenção" em faixa no Financeiro × cartões no Gestor e no Vendas; linha de 4 indicadores com larguras desiguais no Financeiro; herói e cartões do painel | web e app | [#87](https://github.com/minhasuite/issues/issues/87) |

## Resumo

### Divergências por aspecto × produto e plataforma

Conta onde a correção cai (produto que precisa mudar). D8 junta três aspectos numa correção e conta nos três.
D18 (versão da biblioteca) não é um aspecto da lista e fica fora da tabela.

| Aspecto | Financeiro web | Financeiro app | Gestor web | Gestor app | Vendas web | Vendas app | Total |
|---|---|---|---|---|---|---|---|
| Layout | 1 (D10) | | | | 1 (D10) | | 2 |
| Sidebar/navegação | | | | | | 1 (D15) | 1 |
| Cabeçalho de página | 1 (D2) | | | | | 1 (D11) | 2 |
| Tabelas/listas | 1 (D3) | | | | | | 1 |
| Formulários | 1 (D8) | | | | | | 1 |
| Botões | 1 (D7) | | | 1 (D12) | 1 (D7) | 2 (D12, D17) | 5 |
| Estados vazios | 1 (D5) | | 2 (D4, D9) | | 3 (D4, D5, D9) | 1 (D13) | 7 |
| Modais | | | | | 1 (D6) | | 1 |
| Tipografia | 1 (D8) | | | | | | 1 |
| Espaçamento | 1 (D1) | | | | | | 1 |
| Rótulos/texto | 1 (D8) | 1 (D16) | | 1 (D16) | | 2 (D14, D16) | 5 |
| **Total** | **9** | **1** | **2** | **2** | **6** | **7** | **27** |

Leitura: no web, quem mais se afasta é o Financeiro (moldura sobrescrita, cabeçalho, lista e configurações); no
app, o Vendas (sem `SsScreenHeader`, ações flutuantes, texto). Duas correções nascem no componentes-ui (D4, D9).

### Cards criados (18)

| Divergência | Card | Título |
|---|---|---|
| D1 | [#94](https://github.com/minhasuite/issues/issues/94) | Usar o respiro padrão da moldura no Meu Financeiro web |
| D2 | [#95](https://github.com/minhasuite/issues/issues/95) | Levar o cabeçalho de página do Meu Financeiro web ao padrão do Gestor e do Vendas |
| D3 | [#96](https://github.com/minhasuite/issues/issues/96) | Deixar a lista do Meu Financeiro web com busca compacta e situação em badge |
| D4 | [#97](https://github.com/minhasuite/issues/issues/97) | Dar título e ação ao estado vazio da tabela no componentes-ui e usar no Gestor e no Vendas |
| D5 | [#98](https://github.com/minhasuite/issues/issues/98) | Mostrar o "Não encontrado" com Ss::EmptyStateComponent no Meu Financeiro e no Minhas Vendas |
| D6 | [#99](https://github.com/minhasuite/issues/issues/99) | Tirar o tom de aviso do diálogo de confirmação global do Minhas Vendas web |
| D7 | [#100](https://github.com/minhasuite/issues/issues/100) | Salvar as Configurações pela barra fixa do SettingsLayout no Meu Financeiro e no Minhas Vendas web |
| D8 | [#101](https://github.com/minhasuite/issues/issues/101) | Alinhar Minha conta e Empresa e Pix do Meu Financeiro web ao Gestor e ao Vendas |
| D9 | [#102](https://github.com/minhasuite/issues/issues/102) | Aceitar nome de ícone no Ss::NoteComponent do componentes-ui |
| D10 | [#103](https://github.com/minhasuite/issues/issues/103) | Limitar a largura dos formulários de página no Meu Financeiro e no Minhas Vendas web |
| D11 | [#104](https://github.com/minhasuite/issues/issues/104) | Usar o SsScreenHeader nas telas principais do app do Minhas Vendas |
| D12 | [#105](https://github.com/minhasuite/issues/issues/105) | Deixar uma ação flutuante só por tela nos apps do Gestor e do Vendas |
| D13 | [#106](https://github.com/minhasuite/issues/issues/106) | Dar a ação "Limpar filtros" ao vazio da Carteira no app do Minhas Vendas |
| D14 | [#107](https://github.com/minhasuite/issues/issues/107) | Formatar o CPF/CNPJ no detalhe do cliente no app do Minhas Vendas |
| D15 | [#108](https://github.com/minhasuite/issues/issues/108) | Pôr o grupo Conta e segurança no Conta e configurações do app do Minhas Vendas |
| D16 | [#109](https://github.com/minhasuite/issues/issues/109) | Padronizar a folha de novidades dos apps do Financeiro, do Gestor e do Vendas |
| D17 | [#110](https://github.com/minhasuite/issues/issues/110) | Usar o Salvar de largura inteira no rodapé dos formulários do app do Minhas Vendas |
| D18 | [#111](https://github.com/minhasuite/issues/issues/111) | Subir o componentes_ui do app do Minhas Vendas para a v1.16.2 |

Nenhum card de "Completar o levantamento" foi preciso: os três apps buildaram e rodaram.

### Cards já abertos citados (7)

[#76](https://github.com/minhasuite/issues/issues/76) login web ·
[#78](https://github.com/minhasuite/issues/issues/78) tipografia do menu lateral ·
[#79](https://github.com/minhasuite/issues/issues/79) nome "Painel" ·
[#80](https://github.com/minhasuite/issues/issues/80) card da empresa ·
[#82](https://github.com/minhasuite/issues/issues/82) rodapé do menu ·
[meu-financeiro#86](https://github.com/minhasuite/meu-financeiro/issues/86) card Espaço do Financeiro ·
[#87](https://github.com/minhasuite/issues/issues/87) componentes de painel.

Conferidos antes de criar com `minha-infra/bin/esteira status --abertas issues meu-financeiro meu-financeiro-app
meu-gestor meu-gestor-app minhas-vendas minhas-vendas-app componentes-ui` (05/12/2026).
