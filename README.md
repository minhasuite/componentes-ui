# componentes-ui

Design system **Lista Clara** da MinhaSuite, num lugar só, para os dois runtimes:

| Pasta | O que é | Quem usa |
|---|---|---|
| `flutter/` | pacote `componentes_ui`: tema (`AppTheme`, `SsColors`, `AppType`, `AppRadius`), `SsBrand` (cor do produto) e os `Ss*` | apps Flutter |
| `rails/` | gem `componentes_ui`: tokens CSS + classes `.ss-*` para Tailwind 4 | webs Rails |
| `meulog/` | pacote `meulog`: cliente do meulog (uso, crash, batida, tempo), sem tela e sem depender do `componentes_ui` ([README](meulog/README.md)) | apps Flutter |
| `marca/icones/` | família de ícones dos produtos (um SVG por produto, mais o ícone e o favicon da marca-mãe MinhaSuite) e o gerador em container dos PNG do app, da Play e do web ([README](marca/icones/README.md)) | apps, fichas da Play e webs |

Fica **aqui** só o que é igual em todos os produtos. Componente de um produto só
(`mc_*`, `mv_*`, cartão de crédito, kanban) continua no repo dele.

## Flutter

```yaml
# pubspec.yaml
dependencies:
  componentes_ui:
    git:
      url: https://github.com/minhasuite/componentes-ui.git
      path: flutter
      ref: v1.143.0
```

```dart
import 'package:componentes_ui/componentes_ui.dart';

// Violeta (padrão):
MaterialApp(theme: AppTheme.light, darkTheme: AppTheme.dark);

// Outra cor: guarde num static final (getter recria o tema a cada rebuild).
static final light = AppTheme.build(Brightness.light, brand: minhaMarca);

// v0.11: densidade (compacta, padrão, confortável). Ver "v0.11" abaixo.
static final denso = AppTheme.build(Brightness.light, density: SsDensity.compact);
```

- As fontes (Manrope, DM Mono) vêm **no pacote** (`assets/google_fonts/`); o app só
  liga `GoogleFonts.config.allowRuntimeFetching = false` e pode apagar a cópia dele.
- O pacote depende do `flutter_riverpod` (^2.5.1, o mesmo de todos os apps), por
  causa do `SsAsyncBody`. Plugins (câmera, compartilhar, scanner, cache em disco)
  ficam no app: o componente devolve a escolha ou os bytes (`showSsImageSource`,
  `SsShareController.capture`). Fica no app o que depende da API dele (tradução de
  erro, `CancelToken`), o `share_file` e o `theme_mode_provider`.

O cliente do meulog vem do mesmo repo e da mesma tag, por outro `path`:

```yaml
  meulog:
    git:
      url: https://github.com/minhasuite/componentes-ui.git
      path: meulog
      ref: v1.143.0
```

## Acesso

Repo **público** desde 04/11/2026 (licença Apache 2.0, arquivo `LICENSE`): os
produtos usam o endereço HTTPS acima sem chave. A deploy key "CI dos produtos"
(`COMPONENTES_UI_DEPLOY_KEY` nos CIs, `--secret componentes_ui` nos
`Dockerfile.prod`) deixou de ser necessária; pode sair de cada produto quando ele
for mexido.

## Rails (Tailwind 4, tailwindcss-rails ≥ 4.2)

```ruby
# Gemfile
gem "componentes_ui", git: "https://github.com/minhasuite/componentes-ui.git", tag: "v1.5.2"
```

```css
/* app/assets/tailwind/application.css */
@import "tailwindcss";
@import "../builds/tailwind/componentes_ui";

/* Outra cor de marca: redefina só as variáveis. */
:root { --accent: #1ba06a; --accent-hover: #138152; --accent-soft: #e3f6ee; }
```

```erb
<%# layouts/application: densidade do produto (v0.11) e a escolhida pela pessoa, antes da 1ª pintura %>
<html lang="pt-BR" <%= tag.attributes(ss_density_attrs) %>>
  <head> … <%= ss_density_head %> … </head>
```

O `tailwindcss:build` gera `app/assets/builds/tailwind/componentes_ui.css` sozinho
(suporte a engines do tailwindcss-rails).

Helpers de view (entram sozinhos em todas as views), com a mesma conta do Flutter:

```erb
<%= ss_amount(money(total)) %>                       <%# R$ 1.234<small>,56</small> %>
<%= ss_sparkline(@vendas_por_dia) %>                  <%# base de um .ss-stat %>
<%= ss_rings([0.72, 0.5], center: "72%") %>
<%= ss_avatar(cliente.nome, status: "ok", brand_hue: 250) %>
<%= ss_odometer(money(total)) %>                      <%# dígitos que rolam quando o valor muda %>
<%= ss_gauge(0.72, label: "da meta") %>               <%# meia-lua com agulha; text: troca o 72% %>
<%= ss_countdown(total: 10, left: 7, label: "dias") %> <%# anel em gomos (até 60) %>
<%= ss_heat(@treinos_por_dia, weeks: 12) %>           <%# { Date => n }, nível 0–4 por quartil %>
<%= ss_status(pedido.status, PEDIDO_STATUS) %>        <%# { "pago" => ["Pago", :success], … } %>
```

O markup de cada classe nova (`.ss-aurora`, `.ss-stat`, `.ss-bars`, `.ss-seg`,
`.ss-fchip`, `.ss-search`, `.ss-item`, `.ss-toast`, `.ss-seal`) está em
`rails/catalogo/index.html`. Na v0.5, HTML nativo primeiro (`<dialog>`, `<details>`,
`role=switch`, `input type=range/date`, `:user-invalid`, `:has()`):

- **Estados:** `.ss-loading-bar`, `.ss-load-more` (`aria-busy`), `.ss-offline`, `.ss-toast-timer` (anel de 5 s no `.ss-toast`, com o botão Desfazer).
- **Diálogos:** `.ss-dialog` + `.ss-dialog-body`/`-icon`/`-actions` (botões empilhados, `.is-danger`), `.ss-sheet` + `.ss-sheet-header` (folha de baixo no celular, central no desktop), `.ss-command` (paleta, `<mark>` no resultado).
- **Formulários:** `.ss-field` (`.ss-field-help`, `.ss-field-error`, `.is-invalid` ou `:user-invalid`), `.ss-money`, `.ss-date-chips`, `.ss-choice`, `.ss-switch-row`, `.ss-stepper`.
- **Dados:** `.ss-timeline` (`.is-done`, `.is-current`), `.ss-gauge`, `.ss-countdown`, `.ss-month` (`.is-today`, `.is-selected`, `.is-out`, marcadores `<i>`), `.ss-heat` (`data-level`), `.ss-progress` com `--marker` e `.is-over`, `.ss-proportion`, `.ss-status` (`data-tone`), `.ss-value-row` (`.is-total`), `.ss-dashed`, `.ss-offer` (`.is-best` + `.ss-offer-tag`), `.ss-deal`, `.ss-source`, `.ss-img`, `.ss-highlight`.
- **Telas:** `.ss-screen-header` (encolhe com `animation-timeline: scroll()`; `.is-compact`), `.ss-onboarding` + `.ss-dots`, `.ss-checklist`, `.ss-tip`, `.ss-plan-locked` + `.ss-plan-locked-cta`, `.ss-quota` (`.is-low`, `.is-out`), `.ss-chat` + `.ss-bubble` (`.is-me`) + `.ss-thinking`, `.ss-sync` (`data-state`), `.ss-menu` (`<details>`).
- **Extras:** `.ss-odometer`, `.ss-selection-bar`, `.ss-compare` (o `oninput` do range põe o `--pos`), arrasto do `.ss-kanban` (`.is-dragging`, `.is-over`, `.ss-drop-slot`), `.ss-action-btn` (`.is-loading`, `.is-done`). Teste dos helpers: `ruby -Ilib test/helpers_test.rb`
(em `rails/`, num container com Rails).

## Direção visual (v0.4)

- **Um momento de luz por tela:** o `SsAuroraCard`/`.ss-aurora` para o número que
  importa; o resto são superfícies calmas.
- **Números são os protagonistas:** DM Mono, centavos menores, variação colorida
  pelo sentido (bom/ruim), não pelo sinal.
- **Movimento curto e de mola** (pílula que desliza, anel que preenche, aviso que
  sobe, bolinha da barra que pula); nada contínuo além da deriva da aurora; tudo
  desliga com menos movimento.
- **Evitar:** vidro (blur) em card e lista, texto ou botão em gradiente, aurora
  atrás de dado denso, mais de um `SsSeal` por tela.

## Peças da v0.5: use no lugar de

Na migração, troque a cópia local (coluna da direita) pela peça do pacote/gem.

| Pacote (Flutter) | Web (gem) | No lugar de |
|---|---|---|
| `SsAsyncBody`, `SsInlineAsync` | `.ss-loading-bar` | `AsyncBody`, `InlineAsync`, `_Empty`/`_Retry` |
| `SsPullToRefresh`, `SsPagedList`, `SsLoadMore` | `.ss-load-more` | `PullToRefresh`, `PagedList`, `LoadMore`, `RefreshIndicator` cru |
| `SsAsyncSliver(hasMore:, onLoadMore:)` (v1.58.0: lista paginada debaixo do `SsScreenHeader`) | `.ss-load-more` | `getAllPages` com teto, "Anterior/Próxima" no app, `SsPagedList` sem o cabeçalho |
| `showSsConfirm`, `showSsConfirmIrreversible`, `showSsPrompt`, `ssRunBlocking` | `.ss-dialog` (`.is-danger`) | `confirmDialog`, `confirmIrreversible`, `promptText`, `runBlocking`, `AlertDialog` à mão |
| `showSsSheet`, `SsSheet`, `SsSheetHeader` | `.ss-sheet`, `.ss-sheet-header` | `showSheet`, `_Folha`, `MvFormHeader`, `showModalBottomSheet` cru |
| `showSsUndo`, `SsToast(countdown:)` | `.ss-toast` + `.ss-toast-timer` | `showSnack`, `showUndoSnack`, `toast` |
| `SsOfflineBanner` | `.ss-offline` | `offlineBuilder` |
| `SsUnsavedGuard` | — | `UnsavedGuard`, `UnsavedChangesGuard` |
| `showSsImageSource` (devolve `SsImageSource`; o app chama o image_picker) | — | `pickImageFromSheet` |
| `SsTextField`, `SsValidators` | `.ss-field` | `AppTextField`, `TextFormField` cru, `moneyValidator`/`intValidator` |
| `SsMoneyField`, `showSsAmountKeypad` | `.ss-money` | `MoneyField`, `BrlInputFormatter`, `showAmountKeypad` |
| `SsDateField`, `SsDateTimeField` | `.ss-date-chips` | `DateField`, `DateTimeField`, `pickDate`, `showDatePicker` cru |
| `SsChoiceField` | `.ss-choice` | `ChoiceField`, `NamedDropdown`, `DropdownButtonFormField` |
| `SsSwitchRow` | `.ss-switch-row` | `SwitchRow` |
| `SsStepper` | `.ss-stepper` | `SsStepper` do personal, `NumberStepper` |
| `showSsPicker`, `foldAccents` | `.ss-command` (busca) | `pickCustomer`, `pickPlace`, `_ProductPicker` |
| `SsSwipeAction` | `Ss::RowActionsComponent(swipe: true)` no toque (v1.85.0) | `Dismissible` |
| `SsLineChart` | `ss_sparkline` | `fl_chart`, `PriceChart`, `MvPriceChart`, `SeriesChart` |
| `SsMonthSwitcher`, `SsMonthGrid` | `.ss-month` | `MonthSwitcher`, calendários à mão |
| `SsHeatCalendar` | `ss_heat` / `.ss-heat` | `MvHeatCalendar` |
| `SsTimeline` | `.ss-timeline` | `MvItinerary*`, `_Marco`, `_Event` |
| `SsGauge`, `SsCountdownRing` | `ss_gauge`, `ss_countdown` | `McPriceMeter`, `MvPriceGauge`, `GaugeArc`, `Mc/MvCountdownRing` |
| `SsProgress(marker:, segments:)`, `SsProportionBar` | `.ss-progress` (`--marker`, `.is-over`), `.ss-proportion` | `McFillMeter`, `McSpectrum`, `GoalTile` |
| `SsStatusBadge`, `SsTone` | `ss_status` / `.ss-status` | `StatusBadge`, `FulfillmentBadge`, `ExpiryBadge` |
| `SsValueRow`, `SsDashedDivider`, `SsHighlight` | `.ss-value-row`, `.ss-dashed`, `.ss-highlight` | `SsValueTile`, `FitValue`, `_Linha`, `McDashedRule` |
| `SsOfferCard`, `SsDealBadge`, `SsSourceChip` | `.ss-offer`, `.ss-deal`, `.ss-source` | `Mc/MvOfferCard`, `DealBadge`, `StoreChip`, `SiteIcon` |
| `SsNetImage` | `.ss-img` | `FotoRede`, `NetImage`, `ProductThumb`, `StripedThumb` |
| `SsScreenHeader`, `SsSliverHeader`, `SsHeaderAction` | `.ss-screen-header` | `ScreenScaffold`, `SsHeader` do personal, `SsTitle` |
| `SsOnboarding`, `SsChecklistCard` | `.ss-onboarding`, `.ss-checklist` | telas de onboarding próprias |
| `SsTip` | `.ss-tip` | `SsTip` do personal |
| `showSsPlanLimit`, `SsPlanLocked`, `SsQuota` | `.ss-plan-locked`, `.ss-quota` | `showPlanLimitSheet`, `PlanLockedCard`, `QuotaHint` |
| `SsChatBubble`, `SsThinking`, `SsChatInput` | `.ss-chat`, `.ss-bubble`, `.ss-thinking` | `_Bubble`, `_Answer`, `_Thinking` |
| `SsShareable` + `SsShareController` (PNG; o app chama o share_plus) | — | `Compartilhavel`, `share_workout_card` |
| `SsSyncStatus`, `SsSyncDot` | `.ss-sync` | `OutboxTile`, `SyncAction` |
| `SsOverflowMenu` | `.ss-menu` | `SsMenu` do gestor, `PopupMenuButton` cru |
| `SsReveal`, `SsDrawIn`, `showSsConfetti`, `SsHaptics`, `SsMotion` | — | `FadeSlideIn`, `MvReveal`, `DrawIn`, `showConfetti`, `ConfettiBurst` |
| `SsIconTile` (v0.6) | `.ss-icon-tile` | `SsIconBadge`, quadrado tonal à mão, `StripedThumb(done:)` |
| `SsTimeField` (v0.6) | `<input type="time" class="ss-input">` | `showTimePicker` cru |
| `SsCheckRow` (v0.6) | `.ss-check` | `Checkbox` + texto à mão |
| `SsStatCard(tone:)` (v0.6) | `.ss-stat` | `SsStatTile` do personal |

Extras (não havia nos apps): `SsOdometer` / `ss_odometer` (só os dígitos que mudam
rolam), `SsActionButton` / `.ss-action-btn` (carregando → ✓), `showSsCommandPalette` /
`.ss-command`, `SsContextMenu` (toque longo), `SsSelectionBar` + `SsSelectable` /
`.ss-selection-bar`, `SsOpenCard` (card que vira tela), `SsCompare` / `.ss-compare`
(antes/depois), `SsKanban` (arrastar entre fases; `.ss-kanban` com `.is-dragging`),
`ssFlyTo` (valor que voa até o total).

## v0.9: paletas, componentes Rails e vitrines

Inspirada nas referências de `D:\Componentes`. Nada quebra da v0.8; a gem passa a
depender do `view_component` (>= 3.9; testado na 3.24 e na 4.22).

**Fundação (os dois lados).** Paletas prontas (30, ver "Paletas" abaixo: `SsBrand.tokyoNight`,
`eucalipto`, `safira`…, mapa `SsBrand.paletas` / `data-palette="tokyo-night|…"`),
gradiente de 4 paradas (`SsColors.gradient4` / `--grad-4`), OLED
(`AppTheme.build(b, oled: true)` / `[data-theme=dark][data-oled]`), sombra na cor do card
(`SsColors.tintedShadow` / `.ss-shadow-tint`), vidro só para sobreposição e herói
(`SsGlass` / `.ss-glass-1..3`), brilho e textura (`SsGlow`, `SsTexture` / `.ss-glow`,
`.ss-texture`), raio contínuo (`AppRadius.squircle` / `.ss-squircle`) e `.ss-swatch`.

**Flutter (novos):** navegação `SsTabsUnderline`, `SsCurvedHeader`, `SsSideRail`,
`SsBellDot`, `SsCountTabs`, `SsStepTopBar`, `SsNavBar(center:)`, `SsSegmented(onDark:)`;
cards `SsMosaicGrid`, `SsTicketCard`, `SsBoardingPass`, `SsWalletCard`, `SsCardStack`,
`SsStatusTabCard`, `SsShapeIcon`, `SsPopOutCard`, `SsDuoStat`, `SsGoalCard`, `SsQrCard`
(recebe o QR pronto), `SsRecurringCard`, `SsFeatureTile`; herói `SsHeroSplash`,
`SsIllustratedSplit`, `SsHeroFlight`, `SsHexButton`, `SsShimmerGlass`; campos
`SsSplitSlider`, `SsVerticalSlider`, `SsDial`, `SsHoldToConfirm`, `SsSwipeToConfirm`,
`SsMorphButton`, `SsPeoplePicker`; agenda `SsDateStrip`, `SsDayAgenda`; mídia
`SsAttachBar`, `SsSnapCarousel` (v1.91.0: `depth:`), `SsThumbRail`; dados `SsAreaChart`, `SsExplodedDonut`,
`SsBigRing`, `SsFloatingBars`, `SsLevelCard`, `SsPriceBoard`; social `SsPulseAvatar`,
`SsStoryRing`, `SsProfileHero`, `SsCelebrate`, `SsCallControls`;
`SsAvatar(unread:, ring:)`, `SsAvatarStack(onAdd:)` (v1.90.0: `fan:` abre em leque, ver a seção "v1.90.0"). Linha de transação rica e
Mês/Semana/Dia não viraram peça: `SsListItem(subtitle:, valueCaption:)` e `SsSegmented`.

**Rails (novos): componentes `Ss::*Component`** (em `app/components/ss`), com
comportamento em controllers Stimulus da gem. O app liga uma vez:

```js
// app/javascript/controllers/index.js
eagerLoadControllersFrom("componentes_ui/controllers", application) // data-controller="ss-*"
```

- Layout: `Page`, `Breadcrumbs`, `AppShell` (menu recolhível, Ctrl+K), `SplitView`,
  `Drawer`, `Tabs` (frame lazy), `StickyActionBar` (form sujo), `SettingsLayout`,
  `BentoGrid`, `HeroSection`, `FeatureStrip`, `PrintLayout` (A4), `ThemeSwitcher`.
- Formulários: `ss_form_with` (`f.ss_text_field :nome, help:, prefix:, suffix:, counter:`,
  obrigatório pelo validator, erro inline do model, `f.ss_submit`), `Combobox`,
  `MoneyInput`, `DateRange`, `SplitAllocator`, `FileDrop` (direct upload), `InlineEdit`,
  `Wizard`, `OtpInput`, `SwatchPicker`, `TagInput`, `OptionCard`, `Range` / `.ss-range`.
- Dados: `DataTable` (ordenação por link com aria-sort, colunas e densidade lembradas,
  linha expansível, seleção em massa, paginação, vira cards no celular), `FilterBar`,
  `KpiStrip`, `AreaChart`, `DonutChart`, `Agenda`, `TimelineHorizontal`, `Gantt`,
  `TreeView`, `AuditTrail`, `PriceBoard`, `CompareTable`.
- Retorno: `Toast` + `ToastStack` (`Ss::ToastStackComponent.append(turbo_stream, ...)`),
  `ConfirmDanger`, `Skeleton` (`frame:` para turbo-frame lazy), `JobProgress`,
  `EmptyState`, `Popover`, `Tooltip`, `Tour`, `WhatsNew`, `Shortcuts` (`?`).
- Cards: `TicketCard`, `BoardingPass`, `ProductCard`, `ReviewCard`, `PricingTable`,
  `StatusTabCard`, `QrCard` (Pix: copiar + validade), `AiInsightCard`, `LevelCard`, `PersonCard`.
- Acabamento: View Transitions do Turbo (`Ss::TransitionComponent`, `.ss-vt-*`) e `CountUp`.

Os helpers da gem (`ss_amount`, `ss_sparkline`…) valem dentro dos componentes
(`Ss::BaseComponent`). Correção: `ss_sparkline` voltou a sair `html_safe`.

### Paletas (fonte única: `paletas/paletas.json`)

As paletas existem **uma vez só**, em `paletas/paletas.json` (slug, nome em pt-BR, `dartName`,
família, as 4 paradas do gradiente da funda à clara, os 5 accents e brandFrom/To/Deep).
`python3 paletas/gerar.py` (no host; não precisa de container) confere o contraste WCAG e
escreve os dois lados de uma vez:

- `flutter/lib/src/paletas.g.dart` (part de `app_theme.dart`) e o trecho
  `// <paletas>` do `SsBrand`: as consts (`SsBrand.safira`…), `SsBrand.paletas`
  (nome → marca) e `SsPaleta.todas` (slug, nome, família, brand) / `SsPaleta.familias`;
- `rails/app/assets/tailwind/componentes_ui/paletas.css` (importado pelo
  `v09_fundacao.css`): `:root[data-palette=…]` claro e escuro e `[data-swatch=…]`;
- `rails/lib/componentes_ui/paletas.rb`: `ComponentesUi::PALETAS` (slug → nome),
  `PALETA_FAMILIA` e `PALETA_FAMILIAS`, de onde sai o `ThemeSwitcherComponent::PALETTES`.

**Para criar ou mudar uma paleta:** edite o JSON, rode `python3 paletas/gerar.py`, depois
`bin/rails tailwindcss:build` na vitrine. Os gerados não se editam à mão;
`python3 paletas/gerar.py --check` falha se estiverem atrasados ou se o contraste quebrar
(accent claro e hover ≥ 4,5:1 sobre o branco e as páginas claras, accent escuro ≥ 4,5:1 sobre
as páginas escuras e o OLED, `--grad` ≥ 4,5:1 com texto branco). Testes de paridade:
`flutter/test/paletas_test.dart` e `rails/sample/test/components/paletas_test.rb`.

Seletor: `Ss::ThemeSwitcherComponent` mostra fichas redondas com o gradiente, agrupadas por
família (mais de 8; `group: false` desliga), o nome da marcada no cabeçalho e o anel que
desliza; `compact: true` vira faixa rolável. No Flutter, `SsPalettePicker(value:, onChanged:)`
é a mesma peça (faixa rolável, anel com `SsSlidingIndicator`). A violeta continua padrão
(`palettes: %w[none …]`; `"violeta"` também vale). Mudança visual: Noite de Tóquio, Marple,
Crepúsculo e Neon pop no Rails passaram a usar os accents do Flutter (antes divergiam), e o
`--grad-4` da violeta no Rails segue o do Flutter (`#3b2bb0 → #8f7dff`).

### Vitrines (todos os componentes ao vivo)

- **Flutter** (`flutter/example`): navegador do catálogo inteiro (os mesmos estados
  do SVG) + telas montadas, claro/escuro/OLED e as paletas.
  `flutter/example/tool/vitrine.sh` compila para web e serve em http://localhost:3910.
  O `example/lib/catalogo` é link para `../../test`.
- **Rails** (`rails/sample`): app Rails 8.1 com a gem por `path:`, uma página por grupo,
  com o código de uso. `rails/sample/bin/vitrine` sobe em http://localhost:3900
  (`PORTA=` muda). O CSS da gem não entra no watch: mudou um `v09_*.css`, rode
  `bin/rails tailwindcss:build`. Testes dos componentes: `bin/rails test` dentro de `sample`.
- **Por categoria de uso, iguais nos dois lados** (v1.9): Novidades · Fundação · Navegação e
  moldura · Ações e botões · Formulários e entrada · Listas e tabelas · Dados e gráficos · Cards e
  painéis · Retorno e estados · Movimento e transições · Conversa, IA e avisos · Tempo e agenda ·
  Casa e automação · Comércio e finanças · Mídia e captura · Telas montadas (mesmos nomes, ícones
  `ss_icon`/`SsIcons.named` e ordem). App: `flutter/example/lib/categorias.dart` (mapa slug →
  categoria, reserva por palavra; `flutter/test/categorias_test.dart` falha com peça sem categoria).
  Web: `VitrineController::CATEGORIAS`; a 1ª linha da página leva `grupo:` e, se mistura assuntos,
  `tambem: A; B`; `versao: 1.9` põe em Novidades (`rails/sample/test/vitrine_test.rb` falha com
  grupo fora do menu e abre todas as páginas). Novidades no app: as peças dos `comV19*` do
  catálogo e as marcadas "(v1.9" na descrição.

### Movimento (mola do menu do app em tudo)

Uma mola só nos dois lados: `SsMotion.bounce` (Flutter) e `--ss-bounce` (CSS),
passa ~12% do ponto e assenta. "Reduzir movimento" do sistema desliga tudo.

- **Flutter:** `SsSlidingIndicator` (segmented, chips, abas, trilho, faixa de
  datas), `SsPop`, `SsCheckMark`, `SsSwitch`; `SsPressable` volta com mola.
  Em `motion_view.dart`: `SsInView` (anima quando entra na tela, não ao montar),
  `SsInViewReveal`, `SsTweenInView`, `SsRollSwitcher`/`SsRollingText` (valor que
  rola), `SsOverlayMotion.sheet/dialog` (folha e diálogo com mola);
  `SsAmount(countUp:, roll:)`, `SsOdometer(rollIn:)`. Aviso arrasta para fechar.
- **Rails:** `ss-indicator` (pílula/traço/anel que desliza: abas, segmented,
  filtros, tema, wizard, menu, paginação), `ss-in-view` (entrada ao rolar, com
  cascata; sem JS nada fica escondido), `Ss::CountUpComponent(roll: true)` e
  `ssRoll`, `KpiStripComponent(count:)`; aviso arrastável, gaveta/diálogo/folha
  com entrada e saída. Checkbox e rádio de `.ss-check` passam a ser desenhados
  pelo CSS (para o ✓ se desenhar): o visual muda um pouco.
- Vitrines: seção "Movimento" no Flutter; páginas "Movimento: toque e seleção"
  e "Movimento: entrada, números e camadas" no Rails.

### Idioma (pt/en/es)

Os textos das peças Flutter (botões, dicas, leitor de tela, tempo relativo, meses e
dias da semana) vêm de `SsStrings`, com `SsStrings.pt` (padrão), `.en` e `.es`. O app
multilíngue registra o delegate junto com os do Material:
`localizationsDelegates: [SsStrings.delegate, GlobalMaterialLocalizations.delegate, …]`.
Sem o delegate, vale o idioma do `Localizations` (pt, en ou es); app sem idioma
configurado continua em português. Para trocar textos soltos:
`SsStringsDelegate(apply: (s) => s.copyWith(cancel: 'Dismiss'))` no lugar do delegate,
ou `SsStringsScope.override(apply: …, child: …)` num trecho da árvore. Rótulo passado
ao widget (`confirmLabel:`, `hint:`…) sempre ganha. Funções sem contexto aceitam o
idioma: `timeAgo(d, strings: SsStrings.of(context))`, `ssMonthName(m, s)`,
`SsValidators.required(v, s)`. Moeda e separadores são à parte (`SsFormats`, padrão
real em pt-BR): `SsFormatsScope(formats: SsFormats.usd, child: …)`.

## v0.10: casa e automação, idioma pt/en/es

Peças para migrar o minha-automacao (plano em `../docs/MIGRACAO-minha-automacao.md`),
com o mesmo nome e os mesmos estados nos dois lados. Vitrine Rails: grupo "Casa e
automação"; vitrine Flutter: seção "Casa e automação (v0.10)".

| Peça | Flutter | Rails |
|---|---|---|
| Tile de dispositivo | `SsDeviceTile` | `Ss::DeviceTileComponent` |
| Slider (trilha brilho/kelvin/matiz, variante "fill") | `SsSlider` | `Ss::RangeComponent(track:, submit: :release)` |
| Termostato | `SsThermostat` | `Ss::ThermostatComponent` |
| Switch avulso (checkbox ou `button_to`) | `SsSwitch` | `Ss::SwitchComponent` |
| Teclado de código | `SsCodeKeypad` | `Ss::CodeKeypadComponent` |
| Campo −/+ | `SsStepper` | `Ss::StepperInputComponent` |
| Dias da semana | `SsWeekdayPicker` | `Ss::WeekdayPickerComponent` |
| Gráfico no tempo (cursor, 2 unidades, zoom no web) | `SsTimeChart` | `Ss::TimeSeriesChartComponent` |
| Faixas de estado | `SsStateBands` | `Ss::StateBandsComponent` |
| Logbook por dia | `SsLogbook` | `Ss::LogbookComponent` |
| Tabela de dados | `SsDataTable` | `Ss::DataTableComponent` |
| Câmera, player, aviso com ações, microfone | `SsCameraTile`, `SsMediaPlayer`, `SsNoticeCard`, `SsMicButton` | `Ss::CameraTileComponent`, `MediaPlayerComponent`, `NoticeCardComponent`, `MicButtonComponent` |
| Tela de bloqueio | `SsLockScreen` | — |
| Fluxo de energia, controle remoto, clima, relógio, radar | `SsFlowDiagram`, `SsDPad`, `SsWeatherCard`, `SsClock`, `SsScanRadar` | `Ss::FlowDiagramComponent`, `DPadComponent`, `WeatherCardComponent`, `ClockComponent`, `ScanRadarComponent` |
| Ícone, idioma, blocos, grupo recolhível | `SsIconPicker`, `SsLocalePicker`, `SsBlockList`, `SsCollapsible` | `Ss::IconPickerComponent`, `LocalePickerComponent`, `BlockListComponent`, `CollapsibleComponent` |
| Página com voltar/badge, confirmação global, paginação, paleta Ctrl+K, cor livre | (já havia) | `PageComponent(back:)`, `ConfirmDialogComponent`, `PaginationComponent`, `CommandPaletteComponent`, `SwatchPickerComponent(free:)` |

**Idioma.** Rails: `config/locales/componentes_ui.{pt-BR,en,es}.yml` (o engine
carrega), `ss_t`, `ss_number`, `ss_money`, `ss_date`; JS usa `Intl` com o `lang` da
página (`ss_intl.js`); moeda em `ComponentesUi.config.currency` (padrão BRL).
Flutter: `SsStrings` (veja "Idioma (pt/en/es)" acima) e `SsFormats` para moeda.

**Tokens.** `--accent-solid` / `SsColors.accentSolid` (destaque sólido com 4,5:1 para
texto branco, gerado por paleta); sucesso e perigo do claro mais escuros (AA).

## v0.10.1: o que a migração do minha-automacao pediu

Tudo opcional e aditivo; nada quebra da v0.10.0. Mesmo nome nos dois lados quando a
peça existe nos dois. Os estados novos estão no catálogo (Flutter e `rails/catalogo`)
e nas vitrines.

**Rolagem e listas.** `SsLogbook.sliver(...)` (num `CustomScrollView` / nos `slivers` do
`SsScreenHeader`), `SsLogbook(endAction:, showEnd:)` / `LogbookComponent(end_url:,
end_link_label:, with_end, end_marker: false)`. `SsPullToRefresh(scrollable:)` e a marca
`SsSelfScrolling` (`SsLogbook`, `SsPagedList`, `SsScreenHeader`, `SsMenuView` vão direto,
sem `SingleChildScrollView`). `SsLoadMore(endLabel:)`. `SsTabsUnderline(icons:,
scrollable:)` rola quando não cabe e traz a escolhida para a vista / `TabsComponent`
`icon:` por aba. Novo `SsAgendaList` (`SsAgendaDay`, `SsAgendaItem`, `.sliver`) /
`Ss::AgendaListComponent(days:, week_strip:, selected:, day_url:, empty_label:)`.

**Fuso.** `utcOffset:` em `SsTimeChart`, `SsStateBands`, `SsTimeAxis`, `SsLogbook` e
`SsTimeFormat` (deslocamento fixo: o pacote não tem base de fusos) / `time_zone:` (IANA)
em `TimeSeriesChart`, `StateBands`, `Logbook`. Gráfico: `SsTimeChart(showValues:,
legendAlways:)` / `TimeSeriesChartComponent(show_values:, legend: :always)`.

**Avisos e imagem.** `SsNoticeCard(onTap:, image:, unread:, footer:)` /
`NoticeCardComponent(url:, image_url:, unread:, footer:, with_footer)`.
`SsOfflineBanner(message:, actionLabel:, onAction:)` (no web, `.ss-offline-action`).
`SsNetImage(image:, aspectRatio:)`, `SsNetImage.bytes(load, cacheKey:)` e `SsBytesImage`;
sem altura não estoura (4:3 pela largura). `SsLinearLoader` (o `.ss-loading-bar`).

**Menu, botões, cabeçalho.** `SsMenuView(onDeleteAccount:` opcional`, appearance:,
appearanceOpen:)`, `SsMenuSection(top:)`, `SsMenuCard` público, tema com `SsSegmented`;
`SsMenuSwitch(icon:)`. `SsButton.text(...)` (link). `SsScreenHeader`/`SsSliverHeader
(titleLeading:, titleWidget:)`.

**Campos.** `helperText:` em `SsChoiceField`, `SsDateField`, `SsDateTimeField`,
`SsTimeField`, `SsSlider`; `SsTimeField(validator:)`; `SsFieldLabel`/`SsFieldHelper`
públicos; `SsTextField(autocorrect:, enableSuggestions:)`; `showSsPrompt(autofillHints:,
icon:, textCapitalization:)`; `SsChatInput(maxLength:, sendTooltip:)`;
`SsSlider(decimals:, unit:)` / `RangeComponent` `format:` com a vírgula do idioma.
Novo `SsColorPicker(free:)` + `showSsColorSheet` (o `SwatchPickerComponent(free:)`).
`SsLocalePicker(systemOption:, onSystem:)` / `LocalePickerComponent(system_option:,
form:, button_data:)`. `SsIconPicker(labels:)` / `IconPickerComponent` com rótulo.
`SsBlockList(deleteConfirm:)`, `SsBlock(duplicable:)` / `BlockComponent(html_id:,
move_url:, toggle_method:, toggle_params:, delete_confirm:, duplicable:)`.
`SsStepper` (`onChanged` nulo = apagado, `decreaseLabel`, `increaseLabel`, `debounce`) /
`StepperInputComponent(decrease_label:, increase_label:)`. `SsFilterChip` (`onTap` nulo,
`color:`, `swatch:`).

**Casa.** `SsThermostat(color:, tone:, showModes:, currentText:, currentFormat:,
adjustWhenOff:)` / `ThermostatComponent(color:, tone:, show_modes:, current_label:,
adjust_when_off:)`. `SsCodeKeypad(onChanged:, controller:, actionsNeedCode:)` /
`CodeKeypadComponent(actions_need_code:)` + evento `ss-code-keypad:change`.
`SsDPad(showNavRow:, keys:, extraButtons:, onCommand:)` / `DPadComponent(nav_row:, keys:,
extra_buttons:)`. `SsCallAction(onHoldStart:, onHoldEnd:)`. `SsMediaPlayer(onVolumeEnd:,
onVolumeUp:, onVolumeDown:, muted:, onMute:, power:, onPower:, mediaPicker:)` /
`MediaPlayerComponent(power:, power_url:, volume_param:, volume_up_url:, volume_down_url:,
mute_url:, muted:, with_media_picker)`. `SsWeatherCard(rainChance:, feelsLike:)` /
`WeatherCardComponent(rain_chance:, feels_like:)` (e chuva na previsão diária).
`SsClock(seconds: SsClockSeconds.digits)` e encolhe em caixa estreita /
`ClockComponent(seconds: :digits, fit: true)`. `SsScanRadar(compact:)` /
`ScanRadarComponent(compact:)`. `SsFlowDiagram`/`FlowDiagramComponent` sem sobrepor
rótulos a ~330 px. `SsDeviceTile(onPress:, confirm:, confirmTitle:)` /
`DeviceTileComponent(action_url:, action_params:, confirm_title:, link_data:)`.
`SsCameraTile(status:)` / `CameraTileComponent(status:, with_status)`.

**Só no web.** `AppShellComponent(collapsed:, brand_url:, mobile_brand:, main_class:,
main_max:, with_mark)`, separador e `class:` nos itens, selo 0 some, e o recolhido fica em
`<html data-ss-shell-collapsed>` com o helper `ss_app_shell_head` no `<head>` (sobrevive ao
morph do Turbo, sem piscar). `PageComponent` só com cabeçalho. `CommandPaletteComponent`:
grupos no `src:`, `subtitle:`, `fill:`. `PaginationComponent` com SVG (`prev_icon:`,
`next_icon:`). `EmptyStateComponent(with_art, art: false)`. `WizardComponent(current:,
done:)` com passos por `url:`. `.ss-menu-btn` e `form > button` no `.ss-menu`.
`ToastComponent(role:)` e `position:` por aviso. `SwitchComponent(form_data:,
confirm_title:)`. `OptionCardComponent(url:)`. `JobProgressComponent(stages:, total:)`
(só no web: o Flutter não tem peça de etapas). `AgendaComponent` com `all_day:`.
`Ss::BaseComponent` junta `class:` com `css:` (antes descartava).

## v0.10.2: o minha-automacao 100% na gem e no pacote

Tudo aditivo; nada quebra da v0.10.1. É o que o minha-automacao (web e app) ainda tinha
no produto (`ponte.css`, utilitários soltos nas views, Material cru no app) e que serve a
qualquer produto. Vitrine Rails: grupo "Tela (v0.10.2)"; vitrine Flutter: seção "Novos na
v0.10.2 (tela)"; catálogo nos dois lados.

| Peça | Flutter | Rails / CSS |
|---|---|---|
| Barra de topo compacta (editor, mapa, câmera; `surface`/`dark`/`overlay`) | `SsTopBar(title:, subtitle:, actions:, style:, onBack:, bottom:)` | `Ss::TopBarComponent(title:, subtitle:, back:, variant:, sticky:)` + `with_action` · `.ss-topbar` |
| Botão só de ícone (alvo 48, dica = nome lido) | `SsIconButton(icon:, tooltip:, variant: plain/tonal/outline/danger, badge:, selected:)` | `.ss-icon-btn` (`.is-tonal`, `.is-outline`, `.is-danger`, `.is-sm`, `aria-pressed`) |
| Botão flutuante | `SsFab(icon:, label:, tooltip:)` | `.ss-fab` (`.is-icon`, `.is-static`) |
| Carregando e abertura | `SsSpinner(size:)`, `SsSplash(logo:, title:, message:, delay:)` | `.ss-spinner` (`.is-sm`, `.is-lg`), `Ss::SplashComponent(title:, message:, inline:)` + `with_mark` |
| Linhas num card | `SsRows(children:, indent:, card:)` | `.ss-rows` (`.is-compact`) |
| Arrastar para ordenar | `SsReorderableList(itemCount:, itemBuilder:, onReorder:, spacing:, longPress:)` + `SsDragHandle(index:)` | `Ss::SortableListComponent(url:, param:, name:, label:)` + `with_item(id:, title:)`, `ss-sortable` (ponteiro e ↑/↓) |
| Zona de perigo | `SsDangerZone(title:, message:, child:)` | `.ss-danger-zone` (+ `.ss-danger-zone-title`) |
| Aviso em linha | `SsCallout(tone:, title:, message:, child:, actions:)` | `Ss::CalloutComponent(tone:, title:, icon:)` + `with_action` (bloco com `render(...) { }` ou `do … end`) · `.ss-callout[data-tone]` |
| Código (log, YAML, chave) | `SsCodeBlock(text, terminal:, copy:, maxHeight:, wrap:)` | `Ss::CodeBlockComponent(text:, terminal:, copy:, max_height:, wrap:)` · `.ss-code`, `.ss-code-input`, `.ss-code-inline` |
| Grupo de botões de comando | `SsButtonGroup(buttons: [SsGroupButton(icon:, tooltip:, onPressed:)], label:)` | `.ss-btn-group` (`form > button` também) |
| Passo numerado | `SsStepHeading(n, title, subtitle:, trailing:, done:)` | `.ss-steps` + `.ss-steps-head` (`.is-done`) |
| Divisor com texto | `SsDivider(label:)` | `hr.ss-divider`, `div.ss-divider` |
| Pergunta de um campo | `showSsPrompt` (já havia) | `Ss::PromptDialogComponent(id:, title:, label:, url:, method:, name:, value:)` + `[data-ss-prompt-open]` / `el.ssPrompt()` |
| Atalhos de seção (atual preenchida; menu no celular) | — (no app é o `SsMenuView`) | `Ss::SubnavComponent(items:, label:, menu:)` · `.ss-subnav a[aria-current=page]`, `.ss-subnav-menu` |
| Chips | `SsFilterChip(solid:)`, `SsChipBar(fade:, wrapAbove:)` | `.ss-chip.is-solid` / `.ss-chips.is-solid`, `.ss-chip-count`, `.ss-chips` (`.is-scroll`) |
| Selos e ícone tonal | `SsBadge(dot:)`, `SsBadgeVariant.muted`, `SsIconTile(gradient:)` | `.ss-badge-dot`, `.ss-badge-muted`, `.ss-icon-tile.is-accent/.is-grad/.is-muted/.is-success/.is-warn/.is-danger/.is-sm/.is-lg/.is-circle` |
| Agenda em lista | `SsAgendaItem(end:, allDay:)`, `SsAgendaList(timeWidth:)` (coluna mede o texto; a hora nunca quebra) | `events: [{ end:, all_day: }]`, coluna pelo maior horário (todas alinhadas) |
| Só no web | — | `.ss-inputs` (caixas e rádios soltos desenhados), `.ss-summary`, `.ss-go`, `ss_skip_link` / `.ss-skip`, `turbo-frame.ss-live[busy]` |

**Stimulus novos (web):** `ss-filter` (busca na própria lista, sem acento; `item`, `empty`,
`group`, `count`), `ss-poll` (JSON `{url}`/`{error}`/`{status}`), `ss-reload` (frame ou
página a cada N ms, pausa com a aba escondida), `ss-autosubmit` (`#queue` com atraso,
`#now`), `ss-privacy` (`[data-privacy]` + tecla P), `ss-check-all` (coluna com meio
marcado), `ss-sortable`, `ss-prompt-dialog`; `ss-copy` ganhou o target `source` (copia o
`value` de um input) e `ss-theme#toggle` (claro ↔ escuro).

**Textos novos:** Flutter `SsStrings.allDay`, `copy`, `copied`, `dangerZone`; Rails
`agenda_list.all_day`, `check_all`, `code_block`, `danger_zone`, `prompt_dialog`,
`skip_link`, `sortable`, `spinner`, `subnav`, `top_bar` (pt-BR, en, es).

## v0.10.3: o que a migração do minha-automacao para a v0.10.2 achou

Tudo aditivo; nada quebra da v0.10.2. Correções e lacunas que o minha-automacao (app e web)
achou ao subir para a v0.10.2. Vitrine Rails: grupo "Tela (v0.10.3)"; catálogo nos dois lados
(estados "v0.10.3" nas entradas de cada peça).

**Correções**

- `SsTopBar`: título e subtítulo agora saem do `textTheme` do tema (Manrope; antes caíam na
  fonte do sistema e viravam quadradinhos nos goldens). No `overlay`, o véu escuro embrulha a
  barra inteira (antes, no `flexibleSpace`, tinha altura zero e o texto branco ficava direto no mapa).
- Web: `turbo-frame.ss-live` não força mais `display: block` (a regra foi para a camada; `.contents`
  do app vence); com `display: contents` (`.contents`, `.is-contents` ou `style`), os filhos pulsam
  enquanto recarrega no lugar da faixa.
- Web: `Ss::FilterBarComponent` lê e escreve arrays (`tipo[]`), leva os filtros ativos (arrays e
  hashes) nos campos escondidos da busca e mantém a query do `url:` (`/pontos?site_id=3`) em todo
  link, na busca e no "Limpar filtros".

**Peças e parâmetros novos**

| Peça | Flutter | Rails / CSS | Produto |
|---|---|---|---|
| Toque longo / duplo no tile de aparelho | `SsDeviceTile(onLongPress:, longPressLabel:, onDoubleTap:)` (vibração média, ação "Mais opções" no leitor de tela; vale até indisponível) | `Ss::DeviceTileComponent(more_url:, more_label:, more_data:)`: botão ⋯ e menu de contexto (clique direito / toque longo) que segue o ⋯; no modo aperto, `url:` vira o ⋯. O toque duplo é só do app | app: menu do aparelho; web: o mesmo menu |
| Segurar para falar | `SsMicButton(holdToTalk:, onHoldStart:, onHoldEnd:, onHoldCancel:, cancelDistance:, compact:)` | `Ss::MicButtonComponent(hold:, compact:)` · eventos `ss-mic:hold-start/-end/-cancel` (ponteiro, Espaço/Enter, clique do leitor de tela alterna) | assistente por voz |
| Microfone no campo de mensagem | `SsChatInput(onMicHoldStart:, onMicHoldEnd:, onMicHoldCancel:, micState:, micLevel:)`: campo vazio mostra o microfone compacto no lugar do enviar | o `MicButtonComponent(hold: true, compact: true, size: 44)` ao lado do campo (o web não tem `SsChatInput`) | chat da casa |
| Vibração leve | `SsHaptics.light()` | `navigator.vibrate` nos controllers | — |
| Ícone tonal sobre o gradiente | `SsIconTile(onGradient: true)` | `.ss-icon-tile.is-on-grad` | herói do painel |
| Faixa de chips rola até o atual | `SsChipBar(currentIndex:)` (só a faixa rola) | `ss-scroll-current` (Stimulus; já no `SubnavComponent` e nas visões do `FilterBarComponent`) | filtros por cômodo |
| Card de opção | — (o app usa `SsCheckRow`/`SsChoiceField`) | `Ss::OptionCardComponent(id:, input: {}, dense:, vertical:)` · `.ss-option-card.is-dense`, `.is-vertical`, `.ss-option-grid.is-tiles` | escolher integração e cômodo |
| Chip de caixa de marcar | `SsFilterChip` (já cobre) | `label.ss-chip > input[type=checkbox\|radio]` (marcado = atual, `:has(:checked)`) · `.ss-chip[aria-current=page]` igual a `true` | filtros em form |
| Checklist de linha inteira | `SsChecklistItem(onTap:)` (já cobre) | `.ss-checklist li > label > input[type=checkbox]` (a linha marca; marcado riscado) | primeiros passos |
| Etiqueta com × em link | — | `.ss-tag > a` | tags de automação |
| Atalhos de seção em abas | — (no app é o `SsMenuView`) | `Ss::SubnavComponent(layout: :tabs)`: abas numa linha no desktop, menu no celular | configurações |
| Base opcional | — (o Flutter já lê `MediaQuery.disableAnimations`) | `.ss-base` (no `<html>`/`<body>`): tira o marcador de todo `<summary>` e corta animação/transição com "reduzir movimento"; `.ss-reduce-motion` no `<html>` corta sempre (preferência do app) | layout do produto |

O marcador do `<summary>` não sai globalmente de propósito: a gem é usada por vários produtos
e um `<details>` cru perderia o único sinal de que abre. Quem quer, põe `.ss-base`.

**Textos novos:** Flutter `SsStrings.micHold`, `micRelease`; Rails `mic_button.hold`,
`mic_button.release`, `device_tile.more` (pt-BR, en, es).

## v0.11: densidade

Resposta a "alguns componentes achei grande" (vitrines e minha-automacao). Três densidades,
iguais nos dois lados: **compacta** (mais coisa por tela: tabela, painel, desktop), **padrão** e
**confortável** (alvos e respiros maiores: quiosque, toque, pouca visão). Os componentes leem
altura, respiro, espaço, linha, card, raio, ícone e um leve ajuste de fonte de tokens, nunca de
número solto. Claro/escuro e movimento não mudam; o alvo de toque nunca cai (48 no app; 40 px no
web com ponteiro grosso).

| Token | Compacta | Padrão | Confortável | Flutter (`SsDensity`) | CSS |
|---|---|---|---|---|---|
| Botão / controle | 40 · 34 px | 48 · 40 px | 52 · 46 px | `controlHeight` | `--ss-control-h` |
| Botão pequeno | 32 · 28 | 36 · 32 | 40 · 36 | `controlHeightSmall` | `--ss-control-h-sm` |
| Campo | 44 · 34 | 52 · 40 | 56 · 46 | `fieldHeight` | `--ss-field-h` |
| Chip | 30 · 28 | 34 · 32 | 38 · 36 | `chipHeight` | `--ss-chip-h` |
| Respiro lateral | 12 · 12 | 16 · 16 | 20 · 20 | `padX` | `--ss-pad-x` |
| Espaço entre itens | 8 · 8 | 12 · 12 | 14 · 16 | `gap` | `--ss-gap` |
| Linha (respiro vertical) | 6 · 7 | 10 · 12 | 14 · 16 | `rowPadV` | `--ss-row-py`, `--ss-row-h` |
| Card | 12 · 14 | 16 · 20 | 20 · 24 | `cardPad` | `--ss-card-pad` |
| Raio campo / card | 12/16 · 10/16 | 14/18 · 12/20 | 16/20 · 14/22 | `radiusField`, `radiusCard` | `--ss-radius`, `--ss-radius-card` (= `--r-field`, `--r-card`) |
| Ícone / quadrado tonal | 18/36 · 15/32 | 20/42 · 17/40 | 22/46 · 19/44 | `iconSize`, `iconTile` | `--ss-icon`, `--ss-icon-tile` |
| Fonte dos controles | ×0,94 | ×1 | ×1,05–1,06 | `font(x)` | `--ss-font-scale` |

(Flutter em dp · web em px.)

**Flutter.** `AppTheme.build(b, density: SsDensity.compact)` põe a `SsDensity` no `extensions` e
alinha o `visualDensity` e os botões/campos Material que sobram. `SsDensityScope(density:, child:)`
troca num trecho (uma tabela compacta numa tela padrão). Os `Ss*` leem `SsDensity.of(context)`
(`d.font(AppType.body)`, `d.space(10)` para respiros sem token). `SsTapTarget` aumenta a área de
toque até 48 sem mudar o layout (o compacto desenha 40 e toca 48). `SsDensityPicker(value:,
onChanged:)` é o seletor (textos `SsStrings.densityLabel/Compact/Standard/Comfortable`); guardar a
escolha e reconstruir o tema é do app. `SsDensity.byName('compact')` lê a preferência salva.

**Rails.** Tokens em `v11_densidade.css` (`--ss-control-h`, `--ss-pad-x`, `--ss-gap`, `--ss-row-h`,
`--ss-row-py`, `--ss-card-pad`, `--ss-radius`, `--ss-font-scale`, `--ss-icon`…), trocados por
`data-ss-density="compact|comfortable"` no `<html>` ou em **qualquer contêiner** (vale para o que
está dentro). `ComponentesUi.configure { |c| c.density = "compact" }` é o padrão do produto;
`ss_density_attrs` (atributo para o `<html>` ou um contêiner), `ss_density_head` (aplica a
escolha guardada antes da 1ª pintura e sobrevive ao morph), `Ss::DensityPickerComponent(target:,
persist:, value:)` + controller `ss-density` (guarda em `localStorage["ss-density"]`, evento
`ss-density:change`). O produto decide se mostra o seletor.

**Vitrines:** seletor de densidade na barra de cima do Rails (e a página "Densidade (v0.11)",
as três lado a lado e o escopo numa tabela) e no `AparenciaBar` do Flutter (seção "Densidade
(v0.11)"; o ícone de densidade na tela de cada componente alterna). Catálogo: `ss-density` e
`ss-density-picker` nos dois lados; `flutter/test/densidade_test.dart` captura as peças
representativas nas três densidades, claro e escuro (`DENSIDADE_SAIDA=<pasta>`).

**Padrões que mudaram (densidade padrão)** — o resto da padrão ficou igual ao da v0.10.3:

| Peça | Flutter (antes → depois) | Web (antes → depois) |
|---|---|---|
| Botão | `SsButton` 50 → **48** (e os botões do fim do `SsMenuView`) | `.ss-btn` 40 (igual) |
| Campo | `SsTextField`/escolha/hora 52 (igual) | `.ss-input`, `.ss-affix`, `.ss-tags-box` 41,6 → **40** |
| Busca | `SsSearchField` 48 (igual) | `.ss-search` 48 → **44** |
| Chip | `SsFilterChip` 34 (igual) | `.ss-chip` ~34 → **32** |
| Linha com chave | `SsSwitchRow` (igual) | `.ss-switch-row` 52 → **48**; `.ss-dashed` 52 → **48** |
| Tabela | `SsDataTable` (igual) | `.ss-table` td 12,8 → **12**, th 12 → **11,4** de respiro |
| Diálogo | — | botões do `.ss-dialog-actions` 44 → **40** |
| Termostato | `SsThermostat` anel 240 → **220**, − e + 52 → **48** (ícone 26 → 24), modos 48 → **40** de desenho (toque 48) | anel 15rem → **13,75rem**, número 2,9rem → **2,6rem**, − e + 52 → **48** (vão 4,5 → 4rem), modos 44 → **40** |
| Teclado de código | `SsCodeKeypad` tecla 64 → **56** | `.ss-keypad` tecla 64 → **56**, largura 20 → **18rem**, ações 48 → **44** |
| Slider "fill" | `SsSlider(fill)` 56 → **48** | `.ss-range.is-fill` 56 → **48** |
| Dias da semana | atalhos do `SsWeekdayPicker` 48 → **34** de desenho (toque 48) | — |
| Confirmar | `SsHoldToConfirm` 56 → **48**, `SsMorphButton` 52 → **48**, `SsSwipeToConfirm` 60/52 → **56/48** | — |
| Tile de aparelho | `SsDeviceTile` (igual; numa grade de altura fixa o vão do meio cede em vez de estourar) | `.ss-device` respiro 14,4 → **14** |

Toque: no app nada fica abaixo de 48 (o `SsTapTarget` cobre o que encolheu no desenho); no web,
o compacto com ponteiro grosso volta a 40 px. Contraste não muda (só tamanho).

**Migrar um produto:** roteiro em [`docs/MIGRACAO.md`](docs/MIGRACAO.md) (levantar, lacunas na
gem com tag, web e app, o que fica no domínio, armadilhas, conferência e como medir o %).

## v0.12: tile com o ícone como chave, agenda dentro do card, indicador e ranking

Pedido do minha-automacao (painéis "Casa" e "Energia"). Vitrine Rails: grupo "Cards e casa (v0.12)";
vitrine Flutter: seção "Cards e casa (v0.12)"; catálogo nos dois lados.

| Peça | Flutter | Rails / CSS | O que mudou |
|---|---|---|---|
| Tile de aparelho | `SsDeviceTile` (mesma API) | `Ss::DeviceTileComponent` (mesma API) | **Uma linha:** o ícone é a chave (`onToggle`/`toggle_url:`), nome e estado ficam onde era a chave. Web: `button role="switch"` com `aria-checked`, rótulo = nome, `title` Ligar/Desligar, Enter/Espaço, dentro de um `form[data-controller=ss-switch]` (pendente/erro/volta como antes). Flutter: `Semantics(toggled:)`, foco + Enter/Espaço (`InkWell`), alvo de 48 (`SsTapTarget`). Desligado com chave: quadrado claro com contorno na cor; ligado: cheio na cor. Sem permissão: o ícone não é chave e o cadeado (menor, não tocável) vai no fim. `wide:` continua aceito (o tile já é deitado) |
| Agenda, dia inteiro | `SsDayAgenda(allDay: [SsAgendaItem])` (novo: a faixa de cima que só o web tinha) | `Ss::AgendaComponent` (correção) | O compromisso de dia inteiro fica **dentro do card** em qualquer largura: uma linha com reticências e o título inteiro no `title=` (web; todo evento ganhou) / `Tooltip` e leitor de tela (Flutter). Web: colunas `minmax(0, 1fr)` |
| Cabeçalho de card | `SsCardHeader(title:, subtitle:, icon:, tone:, trailing:, titleMaxLines: 1)` · `SsCardHeader.titleStyle/subtitleStyle` | `Ss::CardHeaderComponent(title:, subtitle:, icon:, tone:, heading:)` + slot `action` · `.ss-card-head`, `.ss-card-title`, `.ss-card-sub` | A tipografia padrão de título de card (14 / 800) e da linha menor (12, apagada), com o ícone tonal pequeno à direita |
| Card de indicador | `SsKpiCard(label:, value:, icon:, tone:, caption:, delta:, hint:, spark:, onTap:, valueSize: 24)` | `Ss::KpiCardComponent(label:, value:, money:, icon:, tone:, caption:, delta:, good:, trend:, hint:, spark:, url:)` · `.ss-kpi-card` | Um número num card com o cabeçalho padrão e o valor no tamanho de card (o `SsStatCard`/`.ss-kpi` continuam para herói e faixa) |
| Lista ranqueada | `SsRankList(items: [SsRankItem(label:, value:, amount:, share:, caption:, onTap:)], tone:, numbered:)` | `Ss::RankListComponent(items: [{ label:, value:, amount:, share:, caption:, url: }], tone:, numbered:, label:)` · `.ss-rank` | Posição, nome, valor · fatia, barra proporcional ao maior e linha menor; 1º lugar na cor |

**Tom âmbar de energia/luz:** web `tone: :heat` (`#e0952a`, nos três componentes e no tile) ↔ Flutter
`tone: AppColors.aquecFg`.

**Textos novos:** Flutter `SsStrings.ranking`; Rails `rank_list.label` (pt-BR, en, es).
**Controller:** `ss-switch` usa `aria-checked` quando o botão é `role="switch"` (o resto igual).

**Padrões que mudaram:** o `SsDeviceTile`/`.ss-device` deixou de ter a chave à direita (o `Ss::SwitchComponent`
saiu de dentro do tile; quem procurava `.ss-device .ss-switch` no JS do app deve olhar o
`form[data-controller~="ss-switch"]` ou o `.ss-device-toggle`). Respiro do tile 14 → **12** px; nome 0,9 → **0,88rem**.

## v0.13: seções, mosaico em colunas, coluna lateral, área, foto, marca de duas cores, textos e formulário

Pedido do minha-automacao (painéis e formulários 100% na gem). Tudo aditivo; nada quebra da v0.12. Vitrine Rails:
grupo "Painéis (v0.13)"; vitrine Flutter: seção "Painéis (v0.13)"; catálogo nos dois lados.

| Peça | Flutter | Rails / CSS |
|---|---|---|
| Título de seção com ícone e ação | `SsSection(title, icon:, action:, onAction:)` (`icon:` novo) | `Ss::SectionComponent(title:, icon:, heading: :h2)` + slot `action` · `.ss-section-row` (o `.ss-section` com ícone) |
| Cabeçalho de bloco (1,15rem / 800) | `SsSectionHeader(title, subtitle:, icon:, action:)` (`icon:` novo) | `Ss::SectionHeaderComponent(title:, subtitle:, icon:, heading:)` + slot `action` · `.ss-section-head` |
| Mosaico em colunas (1/2/3/4 por 640/1024/1440) | `SsMasonry(children:, maxColumns:, spacing:)`, `SsMasonry.columnsFor(width)` | `Ss::MasonryComponent(max:)` · `.ss-masonry` (`.is-max-N`; filho `display: contents` vale pelo de dentro; `.ss-section-row` gruda no card seguinte) |
| Conteúdo + coluna lateral | `SsAsideLayout(main:, aside:, breakpoint: 1024, spacing:, asideLabel:)` | `Ss::AsideLayoutComponent(label:)` + slots `main`/`aside` · `.ss-aside-layout` (a coluna gruda no topo no computador) |
| Bloco do mosaico com pílulas | `SsMosaicTile(facts: [SsMosaicFact(label, icon:, tone:, onTap:, semanticLabel:)])` (novo; uma linha que rola de lado; desde a v0.20.3 `tone:` é um `SsTone` e a pílula com `onTap:` é um botão à parte, que ganha do `onTap` do bloco) | `Ss::MosaicTileComponent(title:, caption:, icon:, image_url:, variant: 0..4, facts: [{ label:, icon:, num:, tone:, title:, url:, link_data: }], url:, link_data:)` · `.ss-mosaic` (matiz da marca deslocado como o `colorsFor`, ou foto com véu). Desde a v0.20.3: `tone:` `ok`/`warn`/`danger`/`info` (`.ss-mosaic-fact.is-warn`…); pílula com `url:` é `a.ss-mosaic-fact` e, com `url:` no bloco, ele vira `div.ss-mosaic.is-linked` com o link esticado `a.ss-mosaic-link` (link dentro de link não vale) |
| Card de foto | `SsPhotoCard(image:, title:, badge:, aspectRatio:, dimmed:, onTap:)` | `Ss::PhotoCardComponent(src:, title:, badge:, ratio: "16 / 9", dimmed:, alt:, url:)` · `.ss-photo` (`.is-dimmed`) |
| Chip que alterna, só ícone/cor, travado | `SsFilterChip` (já cobre) | `.ss-chip[aria-pressed=true]` (igual ao atual), `.ss-chip.is-icon`, `.ss-chip-swatch` (`--c`), `.ss-chip[aria-disabled=true]` |
| Avatar com anel e ponto apagado | `SsAvatar(ring:, status:)` (já havia) | `ss_avatar(name, ring: true, status: "muted")` (`ring:` e `"muted"` novos) |
| Marca a partir de uma ou duas cores | `SsBrand.fromColors(accent, [accent2])`, `ssMix(a, b, t)` (color-mix em sRGB) | `ComponentesUi.brand_css(accent, accent2)` / `ss_brand_style(...)`: `--accent`, `--accent-hover`, `--accent-soft`, `--accent-solid`, `--grad`, `--glow`, `--ring` |
| Texto longo (termos, privacidade, ajuda) | `SsProse(children:, maxWidth:)`, `SsProse.paragraphs(texto)`, `SsProseList`, `SsProse.heading(context)` | `Ss::ProseComponent(tag: :article)` · `.ss-prose` (parágrafos, títulos, listas, links, citação) |
| Parágrafo de abertura de aba/seção | `SsIntro(texto)` | `Ss::IntroComponent(text:)` (ou bloco) · `.ss-intro` |
| Grupo de campos com ajuda do grupo | `SsFieldGroup(label:, helperText:, children:, spacing:)` | `f.ss_fieldset(legend:, help:, class:, wrapper_class:) { … }` / `ss_fieldset(...)` fora do form · `.ss-field-group` |
| Formulário | — | `wrapper_class:` em todo `f.ss_*` (vai no `.ss-field`/fieldset: coluna de grade sem `<div>` a mais); `f.ss_select(..., selected:)` e `ss_collection_select(selected:)` sem model; `f.ss_submit(variant: :primary/:outline/:ghost/:danger, small:)` |
| Árvore com rótulo longo | — (o app não tem árvore) | `Ss::TreeViewComponent(wrap: true)` · `.ss-tree.is-wrap` (quebra em vez de reticências) |

`SsBrand.fromColors` deriva os tons com o preto (`AppColors.scrim`) e o branco (`AppColors.surfaceLight`) da
suíte: hover 14% mais escuro, suave 12% sobre o branco (22% sobre a superfície no escuro), accent do escuro
28% mais claro, fundo do gradiente 35% mais escuro. Use no tema do usuário em vez de `Colors.black/white`.

**Textos novos:** Rails `aside_layout.label` (pt-BR, en, es).

## v0.20.4: linhas repetíveis com cabeçalho único e colunas próprias, tabela que não vira cartão e o número grande separado do card

O que o pedido do minhas-vendas (web) achou no `Ss::RepeaterComponent` da v0.20.0: cada linha repetia os rótulos, o ×
tinha `margin-top` fixo e as colunas só saíam com uma `<div>` de grade do Tailwind dentro da linha. Tudo aditivo (sem os
parâmetros novos, igual à v0.20.0). Catálogo: estado `cabecalho` no `ss-repeater` (`flutter/test/catalogo_v20.dart`) e a
seção `ss-repeater-header` em `rails/catalogo/index.html` (`rails/sample/script/catalogo_v020.rb`); testes em
`flutter/test/v20_test.dart` e `rails/sample/test/components/v20_web_test.rb`. CSS em `v20_web.css`.

| Peça | Flutter | Rails / CSS | No lugar de |
|---|---|---|---|
| Cabeçalho único | `SsRepeater(header: ['Produto', 'Qtd', 'Total'], flex: [4, 1, 2])`: o cabeçalho uma vez em cima (versalete, fio embaixo, a coluna do × reservada) e o × no meio da linha; os campos usam `SsTextField(label:, hideLabel: true)` | `Ss::RepeaterComponent(header: ["Produto", "Qtd", { label: "Total", align: :end }])` → `.ss-repeater.has-header` + `.ss-repeater-head` (só a partir de 48rem; `aria-hidden`, os campos continuam com rótulo) | o rótulo repetido em cada linha |
| Rótulos só para o leitor de tela | (`hideLabel:` em cada campo) | `hide_labels:` (padrão `true` com `header:`): `.ss-field > label`, `legend` e `.ss-label` da linha ficam visíveis só abaixo de 48rem; o × vai ao meio da linha (`.is-labels-hidden`) | `margin-top` fixo do × |
| Colunas da linha | `SsRepeater.cells([...], flex: [4, 1, 2])` (a linha com os mesmos flex do cabeçalho) | `columns: [4, 1, "7rem"]` (número = `minmax(0, Nfr)`) ou texto de `grid-template-columns`, no componente (cabeçalho e linhas) ou por linha em `r.row(columns:)`; vale a partir de 48rem, abaixo a grade automática | `<div class="grid grid-cols-2 md:grid-cols-12 …">` dentro da linha |
| Atributos da linha | — | `r.row(data: {…}, class: "…", id: "…", **attrs)` no `.ss-repeater-row` (`data:` soma ao alvo do `ss-repeater`, `class:` soma) | `data-row` numa `<div>` interna |
| Tabela que continua tabela no celular | `SsDataTable(stack: false)`: nunca vira cartões; quando as colunas não cabem, rola de lado (com `stickyFirstColumn`, a 1ª fica parada; cada coluna sem `width` tem no mínimo `minColumnWidth`) | `Ss::DataTableComponent(stack: false)` → `.ss-dt.is-scroll` (abaixo de 640px segue tabela, rolando de lado; `t.column(sticky: true)` funciona) | escala de 14 dias virando 14 linhas de cartão |
| Número grande | `AppType.statNum` (já existia) | `.ss-figure` (novo nome) = o `.ss-stat` solto da v0.5 | `.ss-stat` dentro do herói saindo branco sobre card branco |

Uso no pedido: `render(Ss::RepeaterComponent.new(add_label: "Adicionar item", header: ["Produto", "Descrição", "Qtd", "Unitário", "Desc.", { label: "Total", align: :end }], columns: [4, 2, 1, 2, 1, 2]))`
e, em cada linha, `r.row(data: { auto_price: 1, promo_discount: 0 }) { campos direto, um por coluna }`.

Catálogo também: estado `sem-cartoes` no `ss-data-table` (Flutter) e as seções `ss-data-table-scroll` e `ss-figure` (web).

**Padrões que mudaram.**

- **`.ss-stat` tinha dois desenhos** no `engine.css`: o número grande da v0.5 (`.ss-hero .ss-stat`, `.ss-card .ss-stat`) e,
  mais abaixo, o card de indicador (`.ss-stat` com `.ss-stat-body`/`.ss-stat-label`/`.ss-stat-foot` e `.ss-spark`), que dava
  fundo de superfície a **todo** `.ss-stat`: no herói o número saía branco sobre card branco. Agora o card só vale com
  `.ss-stat.is-card` ou com o markup dele (`.ss-stat:has(> .ss-stat-body)`, o que mantém o markup antigo); `.ss-stat` solto
  é só o número, e `.ss-figure` é o mesmo número com nome próprio (prefira em código novo). Conferido em 10/11 nos webs
  (`*-workspace/*/app/views`): meu-gestor e minhas-vendas usam `.ss-stat` só como número (`<p class="ss-stat">`, mais de
  60 lugares, que deixam de ganhar o card); ninguém usava o card fora da vitrine/catálogo da gem (que ganharam `.is-card`).
- Sem `header:`/`columns:`/`hide_labels:` o repetidor é o da v0.20.0; sem `stack: false` a tabela vira cartão no celular
  como antes (as regras do celular passaram a `.ss-dt:where(:not(.is-scroll))`, sem mudar a especificidade).

## v1.143.0: fonte grande (SsListItem, ProgressRow, filtros, tabela empilhada e KPIs)

minhasuite/issues#536, achado da revisão de meu-financeiro#216. **Menor, nada muda a 100% nem em 1,0×**: nenhum
parâmetro, classe ou token novo ou removido; só o desenho com fonte grande.

- **`SsListItem` (app):** com a escala de texto a partir de **1,3×** (`MediaQuery.textScalerOf(context).scale(1) >=
  SsListItem.bigTextScale`), `value` e `valueCaption` descem para a coluna do título, depois do título e do subtítulo
  (`SsSpace.fine` de respiro), alinhados à esquerda. O valor nunca ganha reticência nem é cortado (dinheiro); antes ele
  ficava ao lado, numa coluna sem limite, e espremia o título em 360 dp a 1,6×. Abaixo de 1,3× o layout é o de sempre
  (valor à direita, alinhado pelo fim). `maxLines`/`subtitleMaxLines`, `leading`, `trailing`, `valueColor`,
  `valueTone`, `dimmed`, `contextActions`, o deslizar e a altura mínima com `trailing` não mudam.
- **Barra do topo do `Ss::AppShellComponent` (web):** já cabe em 390 px a 160% desde a v1.141.0 (minhasuite/issues#535,
  `v11410_estreito_web.css`: botões até 44 px por container query em rem, numa linha só). Esta versão não mexe nela; o
  teste confere que aquelas regras continuam.
- **`Ss::ProgressRowComponent` (web):** `.ss-progress-row-head` e `.ss-progress-row-foot` quebram linha; o rótulo quebra
  o texto em vez de reticências (e o percentual só desce quando nem 8rem de rótulo cabem ao lado), e "R$ x de R$ y" e a
  legenda ("Restam R$ z") descem inteiros. Tons `warn`/`over`/`done` e o blur da privacidade seguem iguais.
- **`Ss::FilterBarComponent`, `Ss::DataTableComponent` e `Ss::KpiStripComponent` (web):** nas telas de Lançamentos e
  Carteira do meu-financeiro a página ainda rolava de lado a 160%. Os filhos da `.ss-filterbar` e da `.ss-dt` ganham
  `min-width: 0` (o campo da busca crescia pela largura intrínseca do `<input>`), a tabela empilhada do celular tem a
  coluna `minmax(0, 1fr)` e `min-width: 0` no conteúdo da célula (o texto longo fica com a reticência que já tinha) e,
  no celular, a `.ss-kpis` vira container (`container: ss-kpis / inline-size`): abaixo de 21rem de largura (336 px a
  100%, 538 px a 160%) cada indicador ocupa a linha inteira, com o fio em cima, em vez de duas colunas com o valor
  passando da borda. A 100% em 390 px a faixa tem 356 px e segue em duas colunas.

A 100% nada muda: com e sem as regras novas, as telas de Lançamentos, Carteira, Dívidas, Metas e Orçamentos do
meu-financeiro saem com o mesmo desenho em 390 px e 1440 px. CSS em `v11430_fonte_grande_web.css`.

Testes: `flutter/test/v11430_test.dart` (1,6× e 1,0× em 360 dp, o limite de 1,3× e os casos sem leading, sem valor e só
com valor) e `rails/sample/test/components/v1_143_0_web_test.rb`. Catálogo: `ss-list-item` (estados `fonte-1-6` e
`fonte-1-0`) no Flutter e `ss-fonte-grande` (barra do topo, linha de progresso e faixa de KPIs a 160% e a 100% em 390 px) no web.

## v1.142.0: os CSS v14 em diante na escala de espaçamento e a trava do CSS bloqueante para todos

Parte 5c de minhasuite/issues#447 (card minhasuite/issues#482), a última. **Menor, nenhuma classe nem token mudou de
nome**, mas **muda o visual de respiro no web**, como na v1.128.0 e na v1.140.0: todo `padding`, `margin`, `gap` e
`scroll-padding` dos 38 CSS que ainda davam achado (`v14_web`, `v15_web`, `v16_web`, `v17_web`, `v18_web`, `v19_web`,
`v19_2_web`, `v19_paridade_web`, `v19_produto`, `v20_web`, `v22_web`, `v23_web`, `v24_web`, `v26_web`, `v28_web`,
`v120_web`, `v121_web`, `v140_web`, `v152_sino_web`, `v160_ajuda_web`, `v170_cartaz_web`, `v180_conquista_web`,
`v1410_frames_web`, `v1460_periodo_web`, `v1490_data_hora_web`, `v1540_chat_web`, `v1600_crud_web`,
`v1610_agent_web`, `v1670_paginacao_web`, `v1700_feedback_vote_web`, `v1710_periodo_br_web`,
`v1720_ai_inbox_footer_web`, `v1760_signup_web`, `v1810_soil_web`, `v1850_row_swipe_web`, `v1870_horario_web`,
`v11040_row_swipe_table_web` e `v11100_ncenter_swipe_web`) está na escala `SsSpace`, com a mesma regra (passo mais
perto, empate vai para o maior, abaixo de 2 px vai para 0) e as contas com a densidade (`calc(var(--ss-gap) * .5)`,
`calc(var(--ss-card-pad) * .75)`…) trocadas pelo token mais perto nas três densidades. Os outros CSS (`paletas.css`,
`v19_movimento`, `v19_transicoes`, `v1370` em diante sem achado…) já estavam na escala.

- **A trava do CSS reprova todos os CSS da gem**, inclusive arquivo novo: a lista `MIGRADOS` e o teste de modo
  relatório saíram de `trava_espacamento_test.rb`; o teste bloqueante lê a pasta pelo helper
  `TravaEspacamento.arquivos` (`test/support/trava_espacamento.rb`, a regra não mudou), um teste prova que um CSS novo
  com `padding: 10px` numa pasta temporária dá achado pelo mesmo caminho, e outro confere que o helper lê os mesmos
  arquivos que `Dir[CSS.join("*.css")]`. O teto de exceções (`/* ss-space: ok <motivo> */`) conta todos os CSS: 13 do
  teto de 20, nenhuma nova nesta versão (a 13ª é a da barra do AppShell, da v1.141.0; lista na seção "A trava do CSS" da v1.128.0).
- **Nas telas dos produtos a diferença é de poucos px** (a maioria anda 1 a 4 px). Peças que mudaram **mais de 4 px**:
  - `.ss-auth-poster` (entrada "Cartaz + papel", `v170_cartaz_web`): o vão do cartaz de `40px` para `48px`.
  - `.ss-auth-wall .ss-auth-head` (folhinha de parede, `v22_web`): o respiro de cima de `40px` para `48px`; o
    respiro embaixo do dia gigante (`.ss-auth-wall .ss-auth-day`) saiu de `.1em` (17,6 a 30,4 px, pelo `clamp` da
    fonte) para `1.5rem`.
  - `.ss-combobox-box.has-lead > .ss-input` (`v18_web`): o recuo do ícone de `2.6rem` para `3rem` (o passo mais perto
    por baixo, `2rem`, encostava o texto no ícone), como o seletor de ícone na v1.140.0.
  - `.ss-fab.is-wide` (`v17_web`) na densidade confortável: `pad-x * 1.25` (30 px) virou `--ss-pad-x` (24 px); no
    padrão anda 4 px (20 → 16).
- **Também mudou de jeito:** o furo da folhinha (`.ss-auth-sheet::before`) centraliza por `translate: -50% 0` em vez
  da margem de meio tamanho, e sobe junto com a margem da folha (`top: -24px`); a faixa do cartão com listra
  (`.ss-card.has-stripe`) passou de 5 para 4 px de largura, com o respiro que a acompanha; o polegar do slider de
  divisão (`.ss-split-slider-range`, WebKit) foi de 26 para 24 px para seguir centrado na trilha de 8 px com
  `margin-top: -8px`; o botão do calendário no período do celular (`.ss-date-br .ss-date-btn`) foi de `2.25rem` para
  `2rem`, com o recuo do campo; o recuo das imagens e botões do aviso rico (`.ss-ncenter-extra`) e o do rodapé da
  caixa da IA (`.ss-ai-inbox-footer`, pela largura do `.ss-item-icon` na custom property `--ss-item-icon-w`) somam a
  largura real do ícone em vez de números soltos; e os respiros em `em` do selo do solo (`.ss-soil-*`) e do ícone do
  link (`.ss-link > svg`) foram para a escala em rem.

Testes: `trava_espacamento_test.rb` (sem `MIGRADOS`, com o teste do arquivo novo e o da contagem), `v1_141_0_web_test.rb`
e os que cravavam valor antigo (`v28_web_test.rb`: vão dos dias `4px`; `v1_110_0_web_test.rb`: vão da central com o
gesto `0`; `v1_140_0_web_test.rb`: a parte 5b passa na trava). **Nenhum produto precisa subir a tag agora** (muda
poucos px); suba quando quiser, conferindo as telas de entrada (folhinha e cartaz).

## v1.141.0: a barra do AppShell e a escala cabendo em 390 px com a fonte a 1,6×

Card minhasuite/issues#535 (achado do meu-gestor#255). **Menor, só CSS do web, muda o visual no celular em todo produto
com o `Ss::AppShellComponent` quando ele subir a tag**; a API dos slots do `Ss::AppShellComponent` e do
`Ss::RosterGridComponent` não muda, o HTML é o mesmo e o produto não põe classe nem CSS. O Flutter é igual à v1.140.0.

Com a fonte do navegador a 160% num celular de 390 px, cada botão da barra de cima virava 64 px (`--ss-control-h` em rem):
a busca cobria o logo, o contador do sino saía da tela e a página ia a 438 px; a escala levava a página a 603 px (a 1× ela
já ia a 813 px com a quinzena, porque a trilha do `.ss-roster` alargava pelo conteúdo da faixa de dias). Media query em px
não acompanha a fonte (a tela continua com 390 px), então as duas peças apertam pela largura que sobra, por container
query em rem (`v11410_estreito_web.css`):

- **Barra de cima:** a coluna `.ss-shell-main` é o container `ss-shell` (`container-type` não prende o `position: fixed`
  das abas de baixo nem o sticky da barra). Com até 36rem de coluna (576 px a 1×, 922 px a 1,6×) os botões quadrados
  (menu, busca só com a lupa, ajuda, sino, apps da suíte e o `.ss-btn-icon` do `top_mobile`) ficam em
  `max(min(--ss-control-h, 44px), --ss-control-px)`: 44 px a 1,3× e a 1,6×, e nunca menores que hoje a 1× (token novo
  `--ss-control-px`: 34/40/46 px por densidade); o espaço entre eles cai a 8 px e a margem lateral a 16 px; o ícone
  fica em até 24 px; a marca não encolhe mais até sumir (o logo fica inteiro) e o contador do sino fica em até 20 px,
  rente ao botão. Com até 30rem o nome da marca some (fica o logo; antes só abaixo de 420 px de tela). Barra cheia (5 ou
  mais itens no canto direito, ex.: olho, ajuda, sino, apps e usuário) usa 4 px de espaço e 8 px de margem, e 2 px e
  4 px com até 23,5rem. Nenhum item vai para a gaveta: encolher bastou.
- **Escala:** `.ss-roster` vira o container `ss-roster` com `grid-template-columns: minmax(0, 1fr)` e `min-width: 0`
  nos filhos: a grade e a faixa dos dias rolam dentro do bloco e não alargam mais a página. A troca grade ↔ lista do dia
  passa a valer pela largura do bloco (37,5rem = 600 px a 1×; antes `@media (max-width: 599.98px)`), e com até 20rem de
  bloco o horário da lista desce para baixo do nome, que fica inteiro. A 1ª coluna da grade continua parada à esquerda.

Conferido com `html { font-size: 160% }` no Playwright: 390 px a 1,6×, 1,3× e 1×, e 360 px a 1×, nas três densidades,
com e sem apps/usuário: `scrollWidth` igual à tela, nenhum item da barra por cima de outro e o contador dentro da tela.
No computador (1024, 1280 e 1440 px, fonte a 1×) as capturas saem idênticas em pixel às da v1.140.0.

**Padrões que mudaram (celular):** botões da barra a 44 px com a fonte aumentada, espaço entre eles menor, nome da marca
escondido na barra estreita e a lista do dia da escala também quando o bloco (não a tela) é estreito. Consulta de
container sem nome (`@container (…)`, ex. `@md:` do Tailwind sem `@container` no pai) dentro do conteúdo passa a
encontrar a `.ss-shell-main`; na gem todas têm o container mais perto.

Catálogo: `ss-shell-estreito` (barra com todos os slots e a escala, semana e quinzena, num iframe de 390 px com a fonte a
1,6× no claro e no escuro, e 390/360 px a 1×; gerador `rails/sample/script/catalogo_v11410.rb`). Teste:
`rails/sample/test/components/v1_141_0_web_test.rb`.
## v1.140.0: os CSS v10 a v13 e v1100 a v1340 da gem na escala de espaçamento

Parte 5b de minhasuite/issues#447 (card minhasuite/issues#481). **Menor, nenhuma classe nem token mudou de nome**, mas
**muda o visual de respiro no web**, como na v1.128.0: todo `padding`, `margin`, `gap` e `scroll-padding` dos 31 CSS
abaixo está na escala `SsSpace` (4, 8, 12, 16, 24, 32, 48 px; acima de 48, múltiplos de 8), com a mesma regra de
arredondamento (passo mais perto, empate vai para o maior, abaixo de 2 px vai para 0) e as contas com a densidade
(`calc(var(--ss-gap) * .67)`, `calc(var(--ss-card-pad) * .8)`…) trocadas pelo token mais perto nas três densidades
(`--ss-gap`, `--ss-pad-x`, `--ss-pad-y`, `--ss-row-py` ou `--ss-card-pad`), sem multiplicador quebrado. Os 31 arquivos
entram na lista `MIGRADOS` da trava (`trava_espacamento_test.rb`) e passam a reprovar:

`v10_controles.css`, `v10_dados.css`, `v10_casa.css`, `v10_estrutura.css`, `v10_web.css`, `v10_1_web.css`,
`v10_2_web.css`, `v10_3_web.css`, `v11_densidade.css`, `v12_web.css`, `v13_web.css`, `v1100_web.css`, `v1110_web.css`,
`v1120_web.css`, `v1130_web.css`, `v1140_web.css`, `v1141_web.css`, `v1142_web.css`, `v1147_web.css`,
`v1160_novidades_web.css`, `v1170_menu_botao_web.css`, `v1180_campos_web.css`, `v1200_login_web.css`,
`v1210_vazio_web.css`, `v1220_escala_web.css`, `v1240_filtros_web.css`, `v1250_painel_web.css`,
`v1260_escala_pessoa_web.css`, `v1270_sino_acoes_web.css`, `v1330_filtros_web.css` e `v1340_erro_web.css`.

- **Nas telas dos produtos a diferença é de poucos px** (a maioria anda 1 a 4 px). Confira as telas ao subir a tag
  (Financeiro, Vendas e Gestor sobem juntos). Peças que mudaram **mais de 4 px** (na densidade padrão):
  - `.ss-iconpick-search .ss-input` (seletor de ícone): o recuo da lupa de `2.4rem` para `3rem` (o passo mais perto,
    `2rem`, encostava o texto na lupa).
  - `.ss-option-card.is-dense`: a lateral direita (lugar do rádio/caixa) de `2.4rem` para `3rem`, pelo mesmo motivo.
  - `.ss-lb.is-error` (erro do logbook, `v10_dados`) e `.ss-profile-hero` no celular (`v1100`): `2.5rem` → `3rem`
    embaixo; a hora da agenda em lista no celular entra no recuo do vazio pela largura real (`2.6rem`).
  - `.ss-aside-layout` (`v13_web`): o vão entre o principal e a lateral de `gap * 1.67` para `--ss-pad-x` (20 → 16 px
    no padrão).
- **Também mudou de jeito:** o cursor do gráfico no tempo (`.ss-tc-cursor`) centraliza por `translate: -50% 0` em vez
  da margem de meio pixel; o recuo do "Nada neste dia" da agenda soma a largura da hora (`--ss-agl-tw`) e a da barra
  (`--ss-agl-bw`, nova custom property de 3 px) em vez de números soltos; o texto longo (`.ss-prose`) saiu de `em` para
  a escala (`.85em` → `.75rem`, título `1.6em` → `2rem`…); e o item do sino (`.ss-bell-item`, do `v152_sino_web.css`,
  parte 5c) foi junto para `.5rem .75rem` e vão `.75rem`, porque os botões do aviso (`v1270`) se alinham pelo recuo dele.
- **Exceções** (`/* ss-space: ok <motivo> */`): 13 nos CSS migrados, do teto de 20: as 6 da v1.128.0, o relógio
  (`.ss-clock-*`, 4 linhas em `em`, que acompanham o tamanho do relógio), a compensação de 1 px da borda de 2 px do
  aviso não lido (`.ss-notice.is-unread`) e o respiro em `em` do código no meio do texto (`.ss-prose code`).
- O relatório da trava (`SS_SPACE_RELATORIO=1`) só lista agora os CSS da parte 5c (`v14_*` a `v28_*`, `v120_web`,
  `v121_web`, `v140`–`v180`, `v19_*`, `v1370` em diante e `v11010`+).

Testes: `trava_espacamento_test.rb` (lista `MIGRADOS` nova) e `v1_140_0_web_test.rb`. Nenhum produto precisa subir a
tag agora.

## v1.139.0: o cartão da guia/boleto a pagar (SsBoletoCard ↔ Ss::BoletoCardComponent)

Card minhasuite/meu-contador#3 (o DAS do MEI). **Menor, acréscimo**: peça nova nos dois lados, nada muda para quem não
usa. Serve também às contas do Meu Financeiro e aos títulos do Minhas Vendas. Só exibe: emitir a guia e saber que pagou
é do produto.

- **O cartão:** título (padrão "Boleto") e subtítulo, o selo do estado, o valor grande em DM Mono com os centavos menores
  (`SsAmount` ↔ `ss_amount`), o vencimento ("Vencimento 20/02/2026", ou o `due_label:`/`dueLabel:` pronto, como "Pagar
  até 20/02/2026"), a composição (`rows:`, ex. Principal, Multa, Juros) com a linha de total em destaque quando há valor
  (`total_label:`/`totalLabel:`, padrão "Total"), a linha digitável e o "Copiar código", a dica e as ações do produto
  no pé (`with_action` ↔ `actions:`).
- **A linha digitável:** aceita 47 dígitos (boleto bancário), 48 (arrecadação: DAS, tributo, conta de consumo; 4 blocos
  de 12) ou o código de barras de 44 (vira a linha), com ou sem pontuação. Sai formatada pelo `SsBr.formatBoleto` ↔
  `ComponentesUi::Br.format_boleto`, em DM Mono, um bloco por pedaço que não quebra por dentro: a linha quebra entre os
  blocos e cabe em 390 px sem rolagem lateral. O copiar põe **só os dígitos** na área de transferência (o que o app do
  banco aceita colar), vira "Copiado" por 2 s (o leitor de tela anuncia; web pelo `ss-copy`) e, no Flutter, chama
  `onCopy` depois.
- **Estado:** `:open`/`SsBoletoStatus.open` (aviso, "Em aberto"), `:overdue` (perigo, "Vencido"), `:paid` (sucesso,
  "Pago") e `:expired` (neutro, "Expirado"); `status_label:`/`statusLabel:` troca o texto. Sem status, sem selo. Pago e
  expirado tiram a linha e o copiar (o valor fica) e trocam a dica ("Já está pago…", "Passou do prazo…"); gerar outra
  guia é ação do produto. `hint: false`/`""` (Flutter `''`) tira a dica.
- **Tabela com seleção por linha (só web):** `Ss::DataTableComponent(selectable_if: ->(row) { ... })` deixa a caixa só
  nas linhas que podem entrar no lote (a competência já paga do DAS fica sem caixa); o "selecionar todas" marca só essas.
  O `SsDataTable` do Flutter não tem seleção (o app marca na própria lista).
- **Textos** pt/en/es: `componentes_ui.br.boleto_card_*` na gem ↔ `SsBrStrings.boletoCard*` (campos novos com padrão em
  pt, sem quebrar quem monta o `SsBrStrings` à mão).

```dart
SsBoletoCard(
  line: das.linhaDigitavel,
  amountCents: 8090,
  dueDate: DateTime(2026, 2, 20),
  title: 'DAS de janeiro/2026',
  rows: const [SsBoletoRow(label: 'INSS', amountCents: 7590), SsBoletoRow(label: 'ISS', amountCents: 500)],
  status: SsBoletoStatus.open,
  onCopy: () => meulog.track('das_copiado'),
  actions: [SsButton(label: 'Ver detalhes', variant: SsButtonVariant.ghost, expand: false, onPressed: abrir)],
)
```

```erb
<%= render(Ss::BoletoCardComponent.new(line: das.linha_digitavel, amount_cents: das.total_cents, due_on: das.vencimento,
                                       title: "DAS de janeiro/2026", status: :open,
                                       rows: [{ label: "INSS", amount_cents: 7590 }, { label: "ISS", amount_cents: 500 }])) do |c| %>
  <% c.with_action { link_to "Ver detalhes", das_path(das), class: "ss-btn ss-btn-ghost" } %>
<% end %>
```

Testes: `flutter/test/v11390_test.dart` e `rails/sample/test/components/v1_139_0_web_test.rb`. Catálogo: `ss-boleto-card`
(`flutter/test/catalogo_v11390.dart` e `rails/catalogo/index.html`).

## v1.138.0: a linha de avisos com id e data no item, o contraste do herói e dois ajustes de celular

Card minhasuite/meu-financeiro#219 (a seção 4b da `ui-design` no web do Meu Financeiro). **Menor, acréscimo**; só o
herói muda de visual em todo produto. A linha de avisos é a da v1.136.0 (meu-gestor#257); aqui ela ganha o que o painel
do Meu Financeiro precisa.

- **`Ss::AttentionLineComponent`, item:** `id:` e `data:` vão no `<li>` da lista (`id: dom_id(alerta)`,
  `data: { testid: "spending-alert" }`). **Ações:** além de `label:`, `href:`, `method:`, `primary:` e `data:`, passam
  ao `Ss::ButtonComponent` o `aria:` (`aria: { label: "Lançar Padaria" }`), o `submitting:` ("Lançando…") e o
  `confirm:`/`confirm_title:`/`confirm_tone:`/`confirm_button:`. Sem eles, nada muda. **Gaveta:** `drawer: true`
  abre a lista num `Ss::DrawerComponent` (folha de baixo com alturas no celular, `detents:` padrão `[0.5, 1]`; painel
  lateral no computador) no lugar do `Ss::DialogComponent`. Sem `drawer:`, continua o diálogo.
- **Contraste do herói (muda o visual do `.ss-hero` em todo produto):** o texto secundário dentro do herói não passava
  4,5:1 sobre o `--grad` (o `.ss-kicker` a 80% ficava em ~4,4:1, e o vidro claro `.ss-glass` dentro do herói derrubava
  até o branco puro para ~3,6:1 no meio do degradê). O `.ss-hero .ss-kicker` sobe para 92% de branco e o `.ss-hero
  .ss-glass` vira um véu escuro (`rgba(15, 10, 40, .22)`, borda clara), com o branco acima de 5:1 em toda a faixa.
  **No produto:** texto secundário dentro do vidro do herói em branco puro (`text-on-accent`), sem `/80`; a
  hierarquia fica no tamanho e no peso. O `.ss-glass` fora do herói não muda.
- **Celular (até 639 px)**, visto nos Lançamentos do Meu Financeiro: o valor do `Ss::KpiStripComponent` desce para o
  degrau de título (`--ss-text-title`), porque em duas colunas de 390 px "-R$ 10.812,90" passava da borda; e, no
  `Ss::DataTableComponent(selectable: true)` em cartão, a primeira linha do cartão abre espaço à direita para a caixa
  de seleção, que cobria o fim da data.

Testes: `rails/sample/test/components/v1_138_0_web_test.rb`.

## v1.137.0: a marca do herói no web (Ss::HeroSlotComponent) e o respiro do botão encaixado

Pedido de minhasuite/minhas-vendas#199 (ui-design 4b no painel do web: herói primeiro, avisos depois numa linha, uma cor
de alerta, botão flutuante sem cobrir). A linha de avisos é o `Ss::AttentionLineComponent` da v1.136.0; esta versão traz
o que faltava da 4b no web. **Menor, acréscimo**: nada muda para quem não usa a peça nova, fora o respiro do fim do
conteúdo com o botão encaixado de 1280 px em diante (abaixo).

- **`Ss::HeroSlotComponent(tag: :div)`** ↔ `SsHeroSlot`: a marca do herói, sem efeito visual (`display: contents`), com
  `data-ss-hero`. Para marcar um elemento que já existe sem embrulhar: `**ss_hero_attrs` (helper que mescla
  `data: { ss_hero: "" }`). O teste da tela acha o herói por `[data-ss-hero]` e confere que ele é o primeiro bloco depois
  do cabeçalho do `Ss::PageComponent`.
- **Respiro do botão encaixado** (`Ss::FabComponent(dock: true)`, a Eva): o fim do `.ss-shell-main` ganha a altura do
  botão + 16 (`max(1rem, área segura) + --ss-control-h + 2rem`) também de 1280 px em diante. A folga da v0.17
  (`--ss-control-h + 2rem`) terminava rente ao topo do botão estendido; abaixo de 1280 px a conta já era essa (v1.53.0).
  O produto não põe padding à mão para o botão.

```erb
<%= render Ss::PageComponent.new(title: "Painel") %>
<%= render(Ss::HeroSlotComponent.new) do %>
  <%= render Ss::KpiCardComponent.new(label: "Vendido no mês", value: total, money: true) %>
<% end %>
<%= render Ss::AttentionLineComponent.new(items: [
  { title: "3 pedidos para separar", tone: :warn, icon: "truck", href: pedidos_path(status: "aprovado") },
  { title: "O teste acaba em 2 dias", tone: :danger, actions: [{ label: "Assinar", href: assinar_path, primary: true }] }
], footer: [{ label: "Ver todos os alertas", href: alertas_path }]) %>
```

Teste em `rails/sample/test/components/v1_137_0_web_test.rb` (a marca do herói, o helper e o respiro no CSS); catálogo
`ss-hero-slot`; `paridade.yml` com o par (sai do `so_app`).

## v1.136.0: a linha de avisos no web (Ss::AttentionLineComponent, par do SsAttentionLine)

Card minhasuite/meu-gestor#257 (a seção 4b da `ui-design` no web do Meu Gestor). **Menor, acréscimo**: nada muda
para quem não usa; o `SsAttentionLine` da v1.123.0 ganha o par web e sai do `so_app` do `paridade.yml`.

```erb
<%= render Ss::AttentionLineComponent.new(id: "avisos-painel", items: [
      { title: "3 alertas urgentes", subtitle: "ruptura, vencidos, custo que subiu", tone: :danger, icon: "light-bulb", href: alertas_path },
      { title: "2 provas para conferir", subtitle: "fotos da amostra do dia", tone: :accent, icon: "camera", href: provas_path,
        actions: [{ label: "Conferir", href: provas_path, primary: true }] }],
    footer: [{ label: "Ver todos os alertas", href: alertas_path }]) %>
```

- **Sem item, nada** (`render?` falso: a linha não ocupa espaço). **Um item só de link**: a linha é o título dele com o
  link (`<a class="ss-attention">`). **Dois ou mais** (ou um item com `actions:`): a linha é um `<button>` "N coisas
  pedem atenção ›" (`componentes_ui.attention_line.count`) que abre a lista num `Ss::DialogComponent` (folha de baixo
  no celular, caixa no desktop, título "Pedem atenção"; Esc, X e clique no fundo fecham e o foco volta à linha).
- **Item:** `title:` (obrigatório), `subtitle:` (apagado), `tone:` (`:danger`, `:warn`/`:warning`, `:success`, `:info`,
  `:accent`; padrão `:info`), `icon:` (nome do `ss_icon` ou `<svg>`), `href:` (o item vira link, com ›) e `actions:`
  (`[{ label:, href:, method:, primary:, data: }]`, botões pequenos; `method: :post` vira formulário). `footer:`
  (`[{ label:, href: }]`) põe links no fim da lista. `id:` é o do diálogo (dois na mesma página pedem ids diferentes).
- **Uma cor só**, a do tom mais grave presente: `danger` > `warn` > `success`/`info`/`accent` (no empate, o primeiro;
  `Ss::AttentionLineComponent.tone_of(items)`), pelos tokens (`--danger`, `--warn`...), nunca cor literal. Texto no
  degrau `--ss-text-body`, no máximo 2 linhas com reticências, alvo de 44 px. O rótulo do botão é o texto mais
  "Abre a lista de avisos" (`attention_line.open_hint`).
- Textos em pt, en e es (`componentes_ui.attention_line.*`), iguais aos do `SsStrings` (`attentionCount`,
  `attentionTitle`, `attentionOpenHint`). Catálogo: `ss-attention`. Travas de fontes e de espaço verdes (só
  `--ss-text-*` e a escala 4/8/12/16/48).
- **Conserto:** a dica (`hint:`) do `Ss::KpiCardComponent` vem num `<small>`, que o navegador encolhia de novo sob o
  degrau caption do rodapé (~10 px); agora fica nos 12 px do rodapé (`.ss-kpi-card-foot small`).

## v1.135.0: o ícone da MinhaSuite na família (marca/icones)

Pedido de minhasuite/issues#528. **Menor, acréscimo; o pacote e a gem não mudam.** A marca-mãe entra na família com
dois desenhos escolhidos pelo usuário em 31/12/2026, cópias fiéis: `marca/icones/minhasuite.svg` (grade 2×2 de
contornos nas cores dos produtos, violeta `#8F80FF`, laranja `#FF8A5C`, verde `#4FD08A` e azul `#4FC8E0`, sobre a tinta
da marca, com sombra e ponto da suíte; ids `minhasuite-*`) e `marca/icones/minhasuite-favicon.svg` (os blocos cheios
sobre `#1E1A38`, para 16 a 48 px, onde o contorno embola). Ela foge da regra de dois tons de propósito.
O gerador passa a tratar a marca-mãe: o `<produto>-favicon.svg` ao lado vira o `web/favicon.svg` e o `web/favicon.ico`
(e fica fora do `--todos`), a cor sólida do `cores.json` é a fixa `#1E1A38` e saem os avatares de perfil
`perfil/avatar-512.png` e `perfil/avatar-800.png` (quadrado cheio, composição no círculo inscrito). Duas correções que
valem para todos: o `.ico` saía com os 16 e 32 px recortados do 48 (as três capturas corriam ao mesmo tempo na mesma
página; agora vão uma por vez) e o monocromático passa a tratar como forma toda cor do glifo menos o preto (nos 11
produtos a saída é a mesma, byte a byte; só o `.ico` muda). Quem já aplicou o `.ico` (o Meu Financeiro) ganha o certo
ao regerar.

## v1.134.1: ids únicos nos SVGs da família de ícones (marca/icones) e a trava na CI

Correção de minhasuite/issues#431 (card minhasuite/issues#522). **Nada muda no pacote, na gem nem no desenho**: só os
ids internos dos 10 SVGs de `marca/icones/` anteriores ao Meu Contador (o `meu-contador.svg`, da v1.134.0, já veio
com ids `meucontador-*` e passa na trava).

- **O problema:** os SVGs repetiam os ids internos (sombra, degradês, máscara) entre os ícones e, em 7 deles, dentro do
  próprio arquivo. Com dois ícones inline na mesma página (site, painel web), um pegava a cor ou a sombra do outro.
- **A troca:** cada id ganhou o prefixo do produto (o nome do arquivo sem hífen e um `-`: `smeucultivo` →
  `meucultivo-smeucultivo`); onde o id aparecia duas vezes no arquivo, a 2ª definição virou `-2` e as referências
  seguem na 1ª, como o navegador já resolvia; no Meu Personal, `s204`/`b204`/`d204`/`m204` viraram
  `meupersonal-s`/`-b`/`-d`/`-m`. O diff de cada SVG só muda ids e `url(#…)`; a `familia.png` não muda.
- **Saídas iguais:** `marca/icones/gerar --todos` com os SVGs antigos e com os novos dá `cores.json`, todos os PNG e o
  `favicon.ico` iguais byte a byte; só o `web/favicon.svg` muda (é a cópia do SVG novo). Quem já aplicou a família num
  produto só precisa trocar o `public/icon.svg` pelo novo.
- **A trava:** `python3 scripts/conferir-ids-svg.py [pasta]` (padrão `marca/icones`, só biblioteca padrão) reprova id
  repetido no arquivo, o mesmo id em dois arquivos, referência (`url(#x)`, `href="#x"`, `xlink:href="#x"`) sem o id
  no arquivo e id sem o prefixo do produto, com arquivo e id na mensagem; id sem uso passa. Roda no job `gerados` da
  CI com o `scripts/test_conferir_ids_svg.py`, que planta SVGs e prova cada caso. Regra em `marca/icones/README.md`.

  ```text
  minhas-vendas.svg: id repetido no arquivo: minhasvendas-b
  conferir-ids-svg: 1 problema(s) nos ids (seção v1.134.1 do README)
  ```

## v1.134.0: o ícone do Meu Contador na família (marca/icones)

Pedido de minhasuite/issues#527. **Menor, acréscimo; o pacote e a gem não mudam.** `marca/icones/meu-contador.svg`
entra na família (agora com 11 ícones), cópia fiel do desenho escolhido pelo usuário em 31/12/2026: guia com selo
(documento com a dobra no canto e o visto no tom claro), bronze no degradê `#9E6723` → `#6C4618` (cor sólida
`#85571E`) com o tom claro `#F3D3A3`, ids próprios (`meucontador-*`). A `familia.png` mostra os 11. O ícone sai pelo
gerador (`marca/icones/gerar meu-contador`) e é aplicado no esqueleto do meu-contador e do meu-contador-app pelo passo
"Aplicar num produto" do [`marca/icones/README.md`](marca/icones/README.md).

## v1.133.0: a trava de fontes em modo produto (`--produto`) para a CI dos apps, com os nomes antigos do AppType

Parte 5 de minhasuite/issues#457 (card minhasuite/issues#461). **Menor, nada sai**: o pacote Flutter e a gem não
mudam de comportamento; o que muda é o `scripts/conferir-fontes.sh`, que ganha o modo produto para a CI de um app.

```sh
scripts/conferir-fontes.sh --produto <raiz do app>
# conferir-fontes: ok (produto: lib)
```

- **O que confere:** `<raiz>/lib/**/*.dart` com as mesmas regras de Dart da v1.131.0 (número solto em `fontSize:`,
  `d.font(...)` e no `size:` de `AppTheme.number(...)`, com a exceção `// ss-font: ok <motivo>`), sem os gerados
  (`*.g.dart`, `*.freezed.dart`, `*.mocks.dart`). `test/` e o resto do app ficam de fora.
- **Nomes antigos do `AppType` reprovam:** `AppType.micro`, `label`, `meta`, `sub`, `set`, `md`, `lg` e `headerTitle`
  (também com prefixo de import, `ui.AppType.label`), fora dos comentários, com o nome novo na mensagem pela tabela da
  v1.131.0 (`micro`/`label`/`meta` → `AppType.caption`; `sub`/`set` → `AppType.detail`; `md` → `AppType.body`;
  `lg`/`headerTitle` → `AppType.title`). `ss-font: ok` **não** libera nome antigo. Quem reprova é o script: o
  `deprecated_member_use` do `flutter analyze` é só informação e não para a CI.

  ```text
  lib/telas/inicio.dart:42: AppType.label é nome antigo: use AppType.caption
  ```

- **Caminho errado não passa calado:** se `<raiz>/lib` não existe, sai com 2 e diz o caminho. Literal ou nome antigo
  sai com 1. Sem `--produto` (a CI deste repo), a saída e o código de saída são os de antes, e o nome antigo não é
  procurado (o `app_theme.dart` declara os apelidos).

**O passo para a CI de um app** (cole depois do `flutter pub get`, que cria o `.dart_tool/package_config.json`). O
script vem do checkout do `componentes_ui` que o pub baixou, então é sempre o da **mesma tag do pubspec**: o pub guarda
o repo inteiro, com `scripts/` ao lado de `flutter/`. Dependência git dá `rootUri` em `file://` absoluto; dependência
`path:` dá caminho relativo a `.dart_tool/`; o passo trata os dois.

```yaml
      # v1.133.0 do componentes-ui: a trava de fontes em modo produto (literal e nome antigo do AppType).
      - name: Trava de fontes (componentes-ui)
        run: |
          raiz=$(python3 - <<'PY'
          import json, os
          from urllib.parse import unquote, urlparse
          cfg = json.load(open(".dart_tool/package_config.json"))
          uri = next(p["rootUri"] for p in cfg["packages"] if p["name"] == "componentes_ui")
          if uri.startswith("file:"):
              caminho = unquote(urlparse(uri).path)
          else:
              caminho = os.path.normpath(os.path.join(".dart_tool", unquote(uri)))
          print(os.path.dirname(os.path.abspath(caminho)))
          PY
          )
          "$raiz/scripts/conferir-fontes.sh" --produto .
```

(No app em subpasta, ponha o `working-directory:` do job no passo, o mesmo do `flutter pub get`.)

- **Precisa de `python3` no runner** (o `ubuntu-latest` e os runners da suíte já têm). A trava segue em Python, uma
  implementação só para o Flutter, o CSS e as views da gem.
- **A gem não muda**, e o modo produto **só cobre o app Flutter**: o web dos produtos (views e CSS) fica com as partes
  2 a 4 de minhasuite/issues#457.
- Nenhum app tem a trava ainda: cada app troca os nomes antigos e liga o passo no seu card. Os apelidos saem do pacote
  (v2.0.0) só depois que todos ligarem.

Testes: `python3 scripts/test_conferir_fontes.py` (o modo produto numa árvore temporária, inclusive com o cwd fora
deste repo, como na CI do app) e `flutter/test/v11330_test.dart`.

## v1.132.0: a luz ambiente da foto de destaque (SsAmbientLight) e o halo do número no escuro (SsHalo)

Card minhasuite/issues#465 (ui-design 6b, parte 1: a peça e o Meu Cultivo). **Menor, acréscimo**: quem não usa as
peças novas não vê mudança.

- **`SsAmbientLight`**: a cor dominante da foto real, com a saturação até 35% e a luminosidade (HSL) entre 30% e
  70%, misturada ao fundo do tema (`scaffoldBackgroundColor`), num degradê **parado** do alto (a cor) até o fundo.
  Recebe o mesmo `ImageProvider` da capa (no app, o `CachedNetworkImageProvider` dela, para usar o mesmo cache) ou a
  cor já conhecida em `color:` (aí não calcula nada). A cor sai uma vez por imagem, fora do build: a imagem reduzida a
  32 px (`ResizeImage`), quantizada em 4 bits por canal (pixel com cor pesa mais que cinza) e guardada num cache de
  memória de 64 cores pela chave da imagem; sem dependência nova. Enquanto carrega ou se a foto falhar, usa a cor da
  marca (`SsColors.accent`) pela mesma conta. Ao chegar a cor, um fade de `SsMotion.short`, sem fade com "reduzir
  movimento". Sem animação contínua, sem `BackdropFilter`, sem desfoque.
- **Contraste com qualquer foto**: `SsAmbientLight.tone(cor, background:, ink:)` baixa a mistura até o texto da barra
  (`SsColors.ink`) e os ícones da barra de status passarem 4,6:1 em toda a faixa do degradê. Os ícones (claros ou
  escuros) saem da luminância da cor final (`iconBrightnessFor`, `overlayStyleFor`), por um
  `AnnotatedRegion<SystemUiOverlayStyle>` dentro da peça: o produto não monta `SystemUiOverlayStyle`.
- **`SsSliverHeader(ambient:)`**: a peça pinta a faixa da barra de status e da barra (os 56 px acima da capa), aberta e
  recolhida; título, voltar e ações por cima. Sem `ambient:`, o desenho e o comportamento são os de antes (inclusive o
  `collapseTint`).
- **`SsHalo`** e **`SsHeroCard(halo: true)`**: brilho radial parado na cor primária do produto (alfa .30) atrás do
  número de destaque, pintado por trás sem mudar o tamanho nem o layout do filho, **só no tema escuro** (no claro
  devolve o filho). Não vai atrás de texto longo nem em item de lista.

Quando usar: só com foto real do conteúdo (planta, destino, progresso), no topo da tela de detalhe; o halo só no
número de destaque. Nunca em lista, atrás de texto ou na tela inteira, e nunca em tela de número ou lista sem foto.

```dart
SsSliverHeader(
  title: planta.apelido,
  background: capa, // a foto de sempre
  // Só com foto; sem foto, não passe nada e o topo fica como antes.
  ambient: planta.fotoUrl == null ? null : SsAmbientLight(image: CachedNetworkImageProvider(planta.fotoUrl!)),
)

SsHeroCard(label: 'Treinos no mês', value: '18', halo: true)
```

Catálogo: `ss-ambient-light` (carregando, foto clara, foto escura, foto muito saturada, falha da foto e o
`SsSliverHeader` com a luz) e `ss-halo` (o halo solto e no `SsHeroCard`), no claro e no escuro. Testes:
`flutter/test/v11320_test.dart`.

## v1.131.0: a escala de fontes de 6 degraus no app e no web (AppType e --ss-text-*) e a trava na CI

Parte 1 de minhasuite/issues#457. **Menor, nada sai** (os nomes antigos do `AppType` ficam como apelidos
`@Deprecated` por esta versão), mas **o visual muda**: o texto de 13 sobe para 14 e o de 15 para 16, e nada fica abaixo
de 12. São 6 degraus pelo uso, os mesmos no app e no web (regra da skill `ui-design` §4):

| Degrau | Tamanho | Uso | App | Web (variável) | Web (utilitária) |
|---|---|---|---|---|---|
| caption | 12 | legenda, selo, rótulo em caixa alta | `AppType.caption` | `var(--ss-text-caption)` | `text-caption` |
| detail | 14 | texto secundário e meta | `AppType.detail` | `var(--ss-text-detail)` | `text-detail` |
| body | 16 | corpo, campo, botão, item de lista | `AppType.body` | `var(--ss-text-body)` | `text-body` |
| title | 20 | título de seção e de card | `AppType.title` | `var(--ss-text-title)` | `text-title` |
| screenTitle | 28 | título de tela | `AppType.screenTitle` | `var(--ss-text-screen-title)` | `text-screen-title` |
| statNum | 34 | número de destaque | `AppType.statNum` | `var(--ss-text-stat-num)` | `text-stat-num` |

**Migração no app (nome antigo → novo, com o valor):**

| Antigo (v1.130) | Novo (v1.131) |
|---|---|
| `AppType.micro` (10), `AppType.label` (11), `AppType.meta` (12) | `AppType.caption` (12) |
| `AppType.sub` (13), `AppType.set` (14) | `AppType.detail` (14) |
| `AppType.body` (**15**) | `AppType.body` (**16**): o mesmo nome, o valor sobe |
| `AppType.md` (16) | `AppType.body` (16) |
| `AppType.lg` (18), `AppType.headerTitle` (20) | `AppType.title` (20) |
| `AppType.screenTitle` (28), `AppType.statNum` (34) | os mesmos |

- **Os apelidos saem na versão seguinte.** Nesta, `AppType.label` etc. valem o degrau novo (`AppType.label == 12`) e o
  `flutter analyze` do produto acusa `deprecated_member_use` em cada um: o produto troca os nomes pela tabela acima no
  mesmo PR em que sobe a tag (`sed -E 's/AppType\.(micro|label|meta)\b/AppType.caption/g; s/AppType\.(sub|set)\b/AppType.detail/g;
  s/AppType\.md\b/AppType.body/g; s/AppType\.(lg|headerTitle)\b/AppType.title/g'`), e confere as telas com texto de
  15 (agora 16) e de 13 (agora 14) a 1,0× e 1,6×.
- **Sem `fontSize:` com número.** Nenhum widget do pacote escreve tamanho literal (nem `AppTheme.number(size: 22)`):
  todos leem do `AppType`, e a densidade continua multiplicando (`d.font(AppType.x)`). Os literais que havia foram
  para o degrau pelo papel: `SsPlansLayout` (12,5 → 12; 13,5 → 14; 15 → 16; 18 e 22 → 20), `SsMenuView` (11 → 12; 13
  → 14), `SsOnboarding` (24 → 28), `SsHero` (40 → 34; 26 → 28), o login (`SsAuthLayout`: título 28/26/24/22 nos
  degraus 28 e 20; subtítulo 15 → 16), `SsSocialPost`/agenda (22 → 20) e os números em DM Mono (22 e 24 → 20; 30 → 28;
  40 → 34). O `SsBadge(micro: true)` agora tem o mesmo tamanho do normal (12) e só o espaço entre letras maior.
- **Exceções do pacote** (`// ss-font: ok <motivo>`): `SsAppleButton` e o tema Cupertino (17 e 21, a HIG da Apple), as
  aspas decorativas do card de depoimento (72) e o campo invisível do OTP (1). Monograma e número que derivam do tamanho
  do componente (`side * .32`, `size * .56`) não são literal e passam.

**Web (gem):**

- `engine.css` declara `--ss-text-caption` … `--ss-text-stat-num` em `:root, [data-ss-density]`, em rem (0,75 · 0,875 ·
  1 · 1,25 · 1,75 · 2,125) vezes `var(--ss-font-scale)`: seguem o zoom e a fonte do navegador e a densidade
  (`v11_densidade.css`; compacta 0,9375, confortável 1,0625). O `@theme inline` liga `--text-caption` …
  `--text-stat-num` a elas, e o Tailwind gera `text-caption`, `text-detail`, `text-body`, `text-title`,
  `text-screen-title` e `text-stat-num`. `text-xs/sm/base/xl` seguem existindo (batem com 12/14/16/20).
- **Todo `font-size` (e o tamanho do atalho `font:`) do CSS da gem usa `var(--ss-text-*)`**: cerca de 790 trocas pelo
  degrau mais perto (abaixo de 13 → caption; 13–14,9 → detail; 15–17,9 → body; 18–23,9 → title; 24–30,9 →
  screen-title; daí em diante → stat-num). O que era rem solto **passa a seguir a densidade** (antes só uma parte
  seguia). `clamp()` fluido só com limites em degrau (o título do herói da vitrine vai de screen-title a stat-num).
  Números grandes de destaque (`.ss-amount`, `.ss-level-points`, `.ss-wx-temp`, o título e o slogan do login em cartaz)
  param em stat-num (34).
- **Exceções do CSS** (`/* ss-font: ok <motivo> */`): em relativo ao pai (centavos do `.ss-amount small` e do
  `.ss-odo`, código no meio do texto, o relógio da casa), número pelo tamanho do componente (monograma do avatar,
  termostato, teclado, mostrador, anel), as aspas do `.ss-review`, e a tipografia de cartaz do login (`.ss-auth-word`,
  `aria-hidden`, e o dia da folhinha `.ss-auth-day`, de 52 a 304 px).

**A trava (`scripts/conferir-fontes.sh`, job `fontes` da CI):** reprova número solto na expressão de
`fontSize:` e do `size:` de `AppTheme.number(...)` em `flutter/lib`, mesmo em várias linhas (`13`,
`head ? 13 : 13.5`, `d.font(15)`, `AppType.caption - 1`; `size * .4` e `r > 40 ? …` passam); `font-size`/`font:` com número em rem, px, em, pt ou %, mesmo
dentro de `calc()`/`clamp()`, em `rails/app/assets`; e `text-[<número>…]`, `text-lg` e `text-2xl` em diante nas views
da gem (`rails/app`). A vitrine (`rails/sample`) e os catálogos ficam de fora. `python3 scripts/test_conferir_fontes.py`
planta literais numa árvore temporária e prova que ela falha.

```sh
scripts/conferir-fontes.sh
# conferir-fontes: ok (flutter/lib, rails/app)
```

- **Confira ao subir:** tabela, chip, botão, menu e tela de planos (os que mais crescem com 13 → 14 e 15 → 16), com o
  texto do sistema a 1,6× no app e a fonte do navegador a 160% no web. O `test/escala_fontes_test.dart` monta essas
  peças a 1,0× e 1,6× nos dois temas e reprova estouro (`CAPTURAS=<pasta>` grava as capturas).
- Nenhum produto sobe a tag neste card: Financeiro, Vendas (com o desktop), Gestor e os demais apps vêm nas partes 2 a
  5 de minhasuite/issues#457. Cada app liga a trava na CI dele em **modo produto** (`scripts/conferir-fontes.sh
  --produto .`, que também reprova os nomes antigos do `AppType`; passo pronto na seção v1.133.0), cada um no seu card.
  Os apelidos só saem do pacote (v2.0.0) depois disso, e não mais na versão seguinte como dito acima.

## v1.130.0: contraste do botão primário no escuro e do selo `ghost`

Card minhasuite/issues#445 (a 4b nas telas iniciais do Meu Personal, Meu Tempo e Minha Automação). **Menor, a
assinatura não quebra; só a cor muda**, achada pelo `textContrastGuideline` dos testes da tela inicial:

- `SsButton` primário (e quem o usa, como as ações do `SsNotice`): o fundo passa de `accent` para `accentSolid`, o
  acento que o `SsBrand` já documenta para fundo com texto branco. No escuro o `accent` é claro demais (violeta
  `#8F7DFF` com branco dava 3,2:1); o `accentSolid` do escuro (`#6D5CF6`) passa de 4,5:1. No claro, nas paletas
  prontas, é o mesmo tom de antes. O web já pintava o primário com `--grad`, que passa.
- `SsBadge(variant: SsBadgeVariant.ghost)`: o texto passa de `muted` para `ink2` (o `muted` sobre o `ghostSoft` dava
  4,2:1 no claro).

## v1.129.0: as peças das pastas v14 em diante na grade de 8 (SsSpace) e a trava bloqueante na CI

Parte 4 de minhasuite/issues#447 (card minhasuite/issues#450), a última do pacote Flutter. **Menor, a assinatura não
quebra** (nenhum construtor perdeu ou renomeou parâmetro, nenhum símbolo exportado saiu), mas **o visual muda alguns
px**: todo respiro das peças em `flutter/lib/src/v14` em diante (`v14`…`v28`, `v19/paridade_*`, `v19/produto`, `v191`,
`v192`, `v100`, `v125`, `v130` e as `v1xxx`/`v11xxx`) sai do `SsSpace` pelo nome ou de token da densidade (`d.gap`,
`d.padX`, `d.cardPad`, `d.rowPadV`, `d.space(v)`). Fora da escala foi para o degrau mais perto pela regra do
`SsSpace.nearest` (1, 2, 3 e 5 → 4; 6, 7 e 9 → 8; 10 e 11 → 12; 14, 15 e 18 → 16; 20 e 22 → 24; 28 → 32; 40 → 48), e
as contas com número em cima do token (`d.padX - 4`, `d.cardPad * .92`, `d.gap * 1.33`) viraram o token mais perto nas
três densidades ou `d.gap - SsSpace.fine`. Com isso o pacote inteiro está na escala e **a trava passa a reprovar na CI**:

```sh
# na pasta flutter
dart run bin/conferir_espacamento.dart lib
# conferir_espacamento: tudo na escala.
dart run bin/conferir_espacamento.dart --relatorio lib
# Total: 0 fora da escala (4, 8, 12, 16, 24, 32, 48 e 0).
```

- **A trava na CI:** o job `flutter` do `.github/workflows/ci.yml` roda `dart run bin/conferir_espacamento.dart lib`
  (sem `--relatorio`) antes do `flutter test`; literal fora da escala em `flutter/lib` reprova. O
  `conferir_espacamento_test.dart` faz o mesmo no `flutter test` (`ssSpaceConferirPasta('lib')` vazio, com os achados
  na mensagem) e confere que toda exceção tem motivo concreto.
- **Peças que mudaram mais de 4 px:**
  - `SsAuthCartaz` (`SsAuthLayout.cartaz`): da marca ao texto 40 → 48 no largo e 20 → 24 no estreito; antes dos fatos
    40 → 48; topo do formulário no celular 28 → 32; vão dos links do rodapé 20 → 24 e dos fatos 18 → 16.
  - `SsSideMenu`: cada linha ganha 4 de altura (2 → 4 em cima e embaixo), a lista fica a 12 da borda (era 10), o
    rodapé e a linha das versões a 24 (eram 20), o título de seção com 16 em cima (era 18) e o cabeçalho em cartaz com
    16 (era 18); o selo de contagem fica com 8/4 (era 7/2).
  - Pílulas de contagem e de "Novo" que tinham 1 em cima e embaixo passam a 4 (6 px mais altas): `SsTreeView` (contagem
    do nó) e `SsWhatsNew` ("Novo"); o selo do `SsProductCard` vai de 9/3 a 8/4.
  - `SsJobProgress`: a caixa de erro usa `d.gap` dos lados (era `padX - 3`: 21 → 16 no confortável) e `rowPadV - 4`
    na vertical; o card usa o `cardPad` puro (+2).
  - `SsNfeCard`: a caixa da chave usa `d.gap` (era `padX - 4`: 20 → 16 no confortável); `SsPixCard`: a caixa do código
    com `padX` e 12 (eram `padX - 2` e 10).
  - `SsCaptureHub`: o destaque com 16 (era 18), a grade com 12 entre blocos (era 10) e 16 do ícone ao texto (era 14).
  - `SsChatActionCard`: 12 do ícone ao título, antes das linhas e dos botões (eram 10), 8 antes da descrição (era 6)
    e a caixa das linhas com 12/8 (era 10/8).
  - `SsNewsDialog`: o círculo do play do vídeo com 8 em volta (era 6: 4 px maior).
- **Mudaram 1 a 4 px** (o resto): `SsFilterSheet` (laterais 20 → 24, como a `SsSheet` da v1.126.0, e a alça com
  12/8), `SsPopover` (`cardPad * .8`/`* .72` → `d.gap`), `SsInputChip` (`padX - 6` → `d.gap`), `SsBentoGrid` e
  `SsPersonCard` (`gap * 1.33` e `cardPad * .92` → `cardPad`), `SsAuditTrail`, `SsSkeleton` (linhas da tabela em 12/16),
  `SsSplitView`, `SsDateRangeField`, `SsTagField`, `SsOtpField`, `SsGantt`, `SsTour`, `SsWizard`, `SsAttentionLine`,
  `SsBarChart` (legenda 14 → 16, balão 10/7 → 12/8), `SsProgressRow`, `SsCompareTable`, `SsDayStrip`,
  `SsAchievementCard`, `SsRosterGrid`, `SsSortChips`, `SsPeriodCompare`, `SsAssistantView`, `SsNotificationCenter`,
  `SsSideSearchRow`, `SsStickyActionBar`, `SsRepeater`, `SsEditableValue`, `SsAiInbox`, `SsCepField`, `SsPixKeyField`,
  `ssActionSheetView` e a alça do `SsSideMenu` (área de toque 18 → 16 em cima e embaixo).
- **Padrões públicos que mudaram de valor:** `SsDetentSheet(padding:)` e `showSsDetentSheet(padding:)`:
  `fromLTRB(20, 0, 20, 16)` → `fromLTRB(24, 0, 24, 16)` (o cabeçalho acompanha), igual à `SsSheet`. Os padrões
  numéricos que não são `EdgeInsets` ficam como estavam (`AncoraLayout(gap: 10, margin: 12)`, o posicionamento
  interno do menu que nasce do botão, e `SsQrImage(margin: 2)`, que conta módulos do QR).
- **`SsCepField`:** o spinner da busca fica com 12 em volta (o degrau mais perto de 14 seria 16, e 16 + 18 + 16
  passaria dos 48 do campo e o esticaria).
- **Exceções (`// ss-space: ok <motivo>`), 5 nestas pastas**, só onde não é respiro:
  - `v1100/job_progress.dart`: o `SizedBox(width: 22)` que reserva o lugar do ícone da etapa na linha do total;
  - `v1100/tree_view.dart`: a margem de 17 que põe o fio da árvore no centro do chevron do nó pai;
  - `v14/pecas.dart` (`SsNote`): 1 px que alinha o ícone à 1ª linha do texto;
  - `v1130/since_last_visit.dart`: 2 px que assentam o rótulo na linha de base do número do contador;
  - `v19/produto/assistant_view.dart`: os 36 (o ✦ de 28 + 8) que alinham o rodapé com a bolha, como no `ss_chat.dart`.
- **Confira ao subir:** caixa de altura fixa em volta dessas peças (grade com `childAspectRatio`, `SizedBox(height:)`
  com lista dentro) pode estourar uns px, principalmente no confortável e no `SsSideMenu` com muitas linhas. O catálogo
  deste pacote precisou de caixas um pouco maiores em `SsCompareTable` (+4) e no `SsChatActionCard` vencido e
  substituído (+40); nas três densidades, em claro e escuro, nenhuma peça estoura.
- Ficam de fora o CSS da gem fora dos arquivos da v1.128.0 (partes 5b e 5c de minhasuite/issues#447) e a migração dos
  apps (cada um no seu card). Nenhum produto precisa subir a tag agora.

## v1.128.0: o CSS da gem na escala de espaçamento e a trava do CSS

Parte 5a de minhasuite/issues#447 (card minhasuite/issues#451). **Menor, nenhuma classe nem token mudou de nome**, mas
**muda o visual de respiro no web**: todo `padding`, `margin`, `gap` e `scroll-padding` de `engine.css`, dos sete
`v09_*.css` e do `safe_area_web.css` saiu da escala `SsSpace` (4, 8, 12, 16, 24, 32, 48 px; acima de 48, múltiplos de
8). Cada valor foi para o passo mais perto (empate vai para o maior, como o `SsDensity.space`): `.35rem` → `.25rem`,
`.45rem`/`.6rem` → `.5rem`, `.9rem` → `1rem`, `1.25rem` → `1.5rem`; o que ficava abaixo de 2 px (`.05rem`, `.1rem`)
foi para 0. As contas com a densidade (`calc(var(--ss-pad-x) * .85)`, `calc(var(--ss-card-pad) * .8)`…) viraram o
token mais perto nas três densidades (o próprio, `--ss-gap` ou `--ss-pad-y`), sem multiplicador quebrado.

- **Nas telas dos produtos a diferença é de poucos px** (a maioria das peças anda 1 a 4 px). Confira as telas ao
  subir a tag (Financeiro, Vendas e Gestor sobem juntos). Peças que mudaram **mais de 4 px**:
  - `.ss-empty`: `2.75rem 1rem 2.5rem` → `3rem 1rem 3rem` (8 px a mais embaixo).
  - `.ss-choice`: a lateral direita (lugar do chevron) de `2.6rem` para `3rem` e o respiro dos tokens sem o ajuste
    (`pad-y * 1.1/1.2` → `pad-y`, `pad-x * .9` → `pad-x`): até 6 px no confortável.
  - `.ss-dialog-body`: `card-pad * 1.2` em cima e `* .8` embaixo → `card-pad` e `--ss-gap` (até 5 px no confortável).
  - `.ss-file-drop-zone`: `card-pad * 1.2` → `card-pad` (até 5 px no confortável).
- **Também mudou de jeito:** o chevron do `select.ss-input` fica a `.5rem` da borda (era `.75rem`) para não
  encostar no texto com o `padding-right: 2rem`; os marcadores do `.ss-progress`, do `.ss-compare` e o ponto do
  `.ss-wizard-steps` centralizam por `translate: -50%` em vez da margem negativa de meio tamanho; a barra do topo
  (`.ss-shell-top`) usa `--ss-pad-y` em vez de `pad-y * 1.2` e o `--ss-top-room` (v1.20.0) acompanha (`pad-y * 2`).
  A folha de impressão (`.ss-print`) saiu de mm para a escala (16 mm → `4rem`, 4 mm → `16px`…).

### A trava do CSS (`trava_espacamento_test.rb`)

Teste da vitrine (`rails/sample/test/components/trava_espacamento_test.rb`, regra em `test/support/trava_espacamento.rb`)
que lê os CSS de `rails/app/assets/tailwind/componentes_ui/`, tira os comentários e confere `padding`/`padding-*`
(inclui `-inline`/`-block`), `margin`/`margin-*`, `gap`, `row-gap`, `column-gap` e `scroll-padding*`, também dentro de
`@media` e `@keyframes`. Ficam de fora `inset`, `top/right/bottom/left`, custom properties (`--x: ...`), altura,
largura, raio, fonte e ícone.

- **Passam:** `0`, `auto`, `inherit`/`initial`/`unset`; 4/8/12/16/24/32/48 px e o mesmo em rem (`.25`, `.5`, `.75`,
  `1`, `1.5`, `2`, `3`); acima de 48, múltiplos de 8 (`3.5rem`, `4rem`, `5rem`…); o negativo desses; `%`, `vw`, `vh`,
  `dvh`, `svh`; `env(safe-area-*)`; `var(...)`. Em `calc`/`min`/`max`/`clamp` cada literal com unidade segue a mesma
  regra, e multiplicador ou divisor não inteiro num token de respiro (`--ss-gap`, `--ss-pad-x`, `--ss-pad-y`,
  `--ss-row-py`, `--ss-card-pad`) reprova (`calc(var(--ss-pad-x) * .85)`). `1px`, `2px`, `em` e `mm` reprovam.
- **Exceção** com o motivo (sem motivo não vale), no fim da linha ou sozinha na linha de cima, a mesma regra do
  `conferir_espacamento` do Flutter:

  ```css
  .ss-ai-card { position: relative; padding: 1.5px; /* ss-space: ok espessura da borda em degradê */
  ```

  Até 20 em todos os CSS da gem (o teste conta as marcas de todos os arquivos). Hoje são 13 (a v1.140.0
  contou 13, mas o relógio tem 4 linhas e não 5; a 13ª veio na v1.141.0):
  - a malha do mapa de calor (`.ss-heat`, 3 px, `engine.css`);
  - as divisórias de 2 px das barras segmentadas (`.ss-proportion` em `engine.css`, `.ss-allot-bar` em `v09_forms.css`);
  - a borda em degradê do `.ss-ai-card` (1,5 px, `v09_cards.css`);
  - as frestas óticas de 2 px entre eventos da agenda (`.ss-agenda-event`) e barras do gantt (`.ss-gantt-bar`), em
    `v09_dados.css`;
  - a compensação de 1 px da borda de 2 px do aviso não lido (`.ss-notice.is-unread`, `v10_casa.css`);
  - o relógio (`.ss-clock-colon`, `.ss-clock-dot`, `.ss-clock-ampm`, `.ss-clock-sec`, `v10_casa.css`: 4 linhas em `em`
    que acompanham o tamanho do relógio);
  - o respiro em `em` do código no meio do texto (`.ss-prose code`, `v13_web.css`);
  - os 2 px entre os botões da barra cheia do AppShell com até 23,5rem de coluna (`.ss-shell-top`,
    `v11410_estreito_web.css`, v1.141.0).
- **Reprova todos os CSS da gem** (v1.142.0, parte 5c de minhasuite/issues#447): o teste bloqueante confere todos os
  `*.css` da pasta pelo `TravaEspacamento.arquivos` (o mesmo helper que o teste do arquivo novo usa numa pasta
  temporária), sem lista de migrados. Um CSS novo fora da escala quebra a CI na hora, com `arquivo:linha:valor`.

```bash
# em rails/sample
bin/rails test test/components/trava_espacamento_test.rb                       # reprova qualquer CSS fora da escala
SS_SPACE_RELATORIO=1 bin/rails test test/components/trava_espacamento_test.rb  # imprime também o que conferiu
```

Testes: `trava_espacamento_test.rb` e `v1_128_0_web_test.rb`. Nenhum produto precisa subir a tag agora.

## v1.127.0: as peças das pastas v09, v10, v12 e v13 do pacote Flutter na grade de 8 (SsSpace)

Parte 3 de minhasuite/issues#447 (card minhasuite/issues#449). **Menor, a assinatura não quebra** (nenhum nome, tipo
ou parâmetro público mudou), mas **o visual muda alguns px**: todo respiro das peças em `flutter/lib/src/v09`, `v10`,
`v12` e `v13` sai do `SsSpace` pelo nome ou de token da densidade (`d.gap`, `d.padX`, `d.cardPad`, `d.rowPadV`,
`d.space(v)`), e o que estava fora da escala foi para o degrau mais perto pela regra do `SsSpace.nearest` (2, 3 e 5 →
4; 6 e 7 → 8; 9, 10 e 14 → 12 ou 16; 18 → 16; 20 e 22 → 24; 28 → 32; 40 e 52 → 48). As contas com número em cima
do token (`d.cardPad + 2`, `d.padX - 4`, `d.gap * .8`) saíram: ficou o token puro, ou `d.space(...)` onde a conta mudava
de degrau com a densidade. A trava zera nas quatro pastas e o `conferir_espacamento_pastas_test` (lista
`ssSpacePastasMigradas`) não deixa voltarem a errar:

```sh
# na pasta flutter
dart run bin/conferir_espacamento.dart lib/src/v09 lib/src/v10 lib/src/v12 lib/src/v13
# conferir_espacamento: tudo na escala.
```

- **Peças que mudam de tamanho de forma visível** (o resto muda 1 a 2 px):
  - cards com respiro de 20 → 24: `SsBoardingPass`, `SsStatusTabCard`, `SsGoalCard`, `SsWalletCard`;
  - cards que somavam ou tiravam da densidade e passam ao `cardPad` puro: `SsDuoStat` e `SsPopOutCard` (+4),
    `SsQrCard` (−4), `SsRecurringCard` (+6 embaixo; o horário agora corta com reticências em vez de estourar no
    card estreito);
  - `SsHeroSplash` e `SsIllustratedSplit`: lados 28 → 32, topo do texto 52 → 48; `SsProfileHero`: fim 40 → 48;
    `SsLockScreen`: 28 → 32;
  - linhas e chips que usavam `padX - 4`/`padX - 6`: `SsCountTabs`, linha do `SsAgendaList`, legenda do
    `SsExplodedDonut`, `SsCallout`, `SsDivider` com rótulo e `SsRows` ficam 4 a 6 px mais largos
    por dentro; `SsHoldToConfirm` e `SsMorphButton` ganham 4 entre ícone e texto; o `SsFab` estendido perde 4 de
    cada lado (`padX + 4` → `padX`);
  - `SsPriceBoard`: cabeçalho e linhas com o vão da densidade dos lados (12 no padrão; as linhas tinham 10), 8 entre o
    ícone e o nome e 4 entre o código e a variação, para os números caberem inteiros; `SsWeekdayPicker`: os atalhos
    com 12 dos lados (eram 14), para "Todos os dias / Dias úteis / Fim de semana" seguirem numa linha em 360;
    pílulas de fato do `SsMosaicTile` com 8 dos lados (eram 10) e o respiro do bloco no `cardPad` (era `+ 2`);
  - `SsDataTable`: a célula fica com 8/12/16 na horizontal (o vão da densidade; era `padX - 4`, 8/12/20) e com a
    linha da densidade na vertical (era `rowPadV + 2`): a linha fica 4 px mais baixa; a linha de carregando
    acompanha;
  - `SsDeviceTile`: o respiro interno é `d.space(12)` (8/12/16; era `cardPad - 4`, 8/12/20), igual no padrão;
  - `SsKpiCard`: o vão do cabeçalho ao valor é `d.space(8)` (era `gap * .7`); `SsRankList`: 8 entre o número e o
    nome (era `gap * .8`);
  - `SsPhotoCard`: o respiro do texto sobre a foto é o `cardPad` (era `cardPad * .9`) e o topo
    com subtítulo 40 → 48; `SsAsideLayout` sem `spacing:` usa `d.space(24)` (16/24/32; era `gap * 1.67`, 13/20/27).
- **Padrões públicos que mudaram de valor:** nenhum valor padrão de parâmetro mudou de px (`padding:` de
  `SsLogbook`/`SsLogbook.sliver` continua `only(bottom: 24)`, agora `SsSpace.betweenGroups`). O padrão calculado do
  `SsRows(padding:)` passa de `symmetric(horizontal: padX - 4, vertical: space(4))` a `symmetric(horizontal: padX,
  vertical: space(4))`, e o do `SsAsideLayout(spacing:)` está acima.
- **Exceções (`// ss-space: ok <motivo>`), 7 nas quatro pastas**, só onde não é respiro: o anel de seleção de 3 px
  da miniatura do `SsThumbRail`, o ponto de não lido do `SsNoticeCard` centrado na 1ª linha do título (com o
  título e a hora assentados na mesma linha, 1 e 3 px), o texto do `SsProseList` numerado centrado no círculo do número
  e a hora e o título do `SsLogbook` centrados na marca (contas com a altura da marca).
- **Confira ao subir:** caixa de altura fixa em volta dessas peças pode estourar. O catálogo deste pacote precisou de
  caixas um pouco maiores em `SsAgendaList` (+10), `SsSnapCarousel` com contador, `SsExplodedDonut`, `SsCallout` e
  `SsPriceBoard` (+2 a +10). O `espacamento_v09_v13_densidades_test`
  renderiza as peças dessas pastas nas três densidades, em claro e escuro, sem estouro.
- Ficam para as próximas partes as pastas `v1xx` (`v100`, `v1100`, `v1120`…) e o CSS do web; a trava segue em
  `--relatorio` na CI. Nenhum produto precisa subir a tag agora.

## v1.126.0: as peças da raiz do pacote Flutter na grade de 8 (SsSpace)

Parte 2 de minhasuite/issues#447 (card minhasuite/issues#448). **Menor, a assinatura não quebra** (nenhum nome, tipo
ou parâmetro público mudou), mas **o visual muda alguns px**: todo respiro das peças em `flutter/lib/src/*.dart` (só a
raiz; as subpastas `v09`, `v10`, `v1100`… `v19/paridade_*` ficam para as próximas partes) sai do `SsSpace` pelo nome,
e o que estava fora da escala foi para o degrau mais perto pelo uso (6 → 8, 10 → 12, 14 → 16, 20 → 24, 28 → 32;
2, 3 e 5 → 4; ícone e texto em `fine`/`inGroup`). A trava zera nessa pasta:

```sh
# na pasta flutter
dart run componentes_ui:conferir_espacamento $(ls lib/src/*.dart | grep -v '\.g\.dart$')
# conferir_espacamento: tudo na escala.
```

- **Nas telas dos produtos pode haver diferença de poucos px.** A maioria das peças cresce 2 a 4 px (linha do
  `SsSwitchRow`, bolha e campo do chat, cabeçalho da folha, cartões do onboarding e do checklist, prévia da IA).
  **Caixa de altura fixa em volta de uma peça pode estourar**: confira as telas ao subir a tag (o catálogo deste
  pacote precisou de caixas um pouco maiores em `SsSwitchRow`, `SsProgress` com marca, `SsChecklistCard`,
  `SsOfferCard`, `SsPlatform`, `SsAiActionPreview` e `SsAiInboxItem`).
- **Padrões públicos que mudaram de valor:**
  - `showSsSheet(padding:)` e `SsSheet(padding:)`: `fromLTRB(20, 0, 20, 16)` → `fromLTRB(24, 0, 24, 16)`; o
    cabeçalho da folha acompanha (24 dos lados).
  - `AppTheme` (`inputDecorationTheme.contentPadding`): horizontal `padX - 2` → `padX` (16 no padrão).
  - O resto dos padrões numéricos fica igual (`SsPagedList(separator: 10)`, `SsProportionBar(height: 14)`, `SsMotion`).
- **Contas com a densidade** (`d.gap - 2`, `d.padX - 2`, `d.cardPad + 2`) foram para o token sem o ajuste ou para
  `d.gap - SsSpace.fine`; onde a conta passava da escala num dos degraus, `SsSpace.nearest(...)`. `d.space(n)`
  ficou como estava (já arredonda).
- **`SsPlanCard`:** o respiro do cartão foi de 20 para 16 (o do card, `standard`) e o ícone dos recursos fica a 8 do
  texto, para o botão de assinar continuar à vista no carrossel de 360 dp com texto 1,3×.
- **`SsCommandPalette`:** a linha do comando tem no mínimo 48 de altura (`d.minTarget`); no compacto ela era de 38
  e passa a 48. No padrão e no confortável nada muda.
- **`SsAuthLegalLinks`:** a folga de cada lado do link foi de 6 para 8 (`inGroup`).
- **`SsSwipeAction`:** o rótulo do botão de ação fica colado ao ícone (o vão de 2 saiu), para o rótulo de duas linhas caber nos
  56 px da linha.
- **Exceções (`// ss-space: ok <motivo>`), 13 na raiz**, só onde não é respiro: os pontos e o mapa de calor do
  `SsCalendar` (1 e 3 px), o anel do `SsColorPicker` (3), o fio de 2 px do `SsProportionBar`, a centralização do
  texto na altura do campo (`AppTheme` e `ss_fields`), o deslocamento ótico de 2 px do rótulo, da ajuda e do erro do
  campo, o alinhamento do rodapé do chat com a bolha (✦ de 28 + 8) e o encaixe das colunas do `SsKanban`.
- A trava segue em `--relatorio` na CI até o pacote inteiro estar na escala. Nenhum produto precisa subir a tag
  agora.

## v1.125.0: a tela de ponta a ponta (ssEdgeToEdge e SsSystemBars) e as áreas do sistema pelo scaffold

Pedido de minhasuite/issues#462 (ui-design 6b: no Android 15+ a tela de ponta a ponta é obrigatória, e a área do
sistema é do scaffold, nunca do produto). **Menor, a assinatura não quebra.** Só Flutter: barras de status e de
navegação só existem no Android.

- **`ssEdgeToEdge()`**: o helper do boot. Liga o `SystemUiMode.edgeToEdge` e deixa as barras de status e de
  navegação transparentes, sem o véu que o Android põe sob os 3 botões. Chamar de novo não tem efeito colateral: é o
  que a tela cheia (`immersiveSticky`) chama ao sair. Fora do Android, e no teste sem o canal da plataforma, não faz
  nada.
- **`SsSystemBars(child:)`**: vai no `builder:` do `MaterialApp`. Um `AnnotatedRegion<SystemUiOverlayStyle>` pelo
  brilho do tema efetivo: ícones **escuros no claro e claros no escuro**, na barra de status e na de navegação. Com
  **3 botões** (navegação de `SsSystemBars.threeButtonMin`, 40 dp, ou mais, embaixo ou à direita no modo paisagem),
  uma faixa da cor da superfície (`SsColors.surface`, a mesma da `SsNavBar` e das folhas) fica atrás dos botões, sem
  toque e fora do leitor de tela. Com **gestos** (~24 dp), sem faixa: a tela passa por trás. O `systemOverlayStyle`
  que uma tela pede (o `AppBar` em cor, o cabeçalho da `SsTelaBarra`) continua valendo, porque a região de dentro
  ganha. `SsSystemBars.styleFor(brightness)` e `SsSystemBars.isThreeButton(context)` ficam para a tela cheia.
- **Recuo, sem dobrar a folga** (conferido no teste com 3 botões e gestos, claro e escuro): a `SsNavBar` pinta a
  faixa dela sob os botões e o corpo do `SsNavScaffold` recebe só a faixa do círculo (`SsNavBar.rise`) como
  `padding.bottom`, então um `SafeArea` dentro do shell não soma a barra do sistema de novo; o `SsScreenHeader`
  desce o título pela barra de status; o `safeListPadding` deixa o último item acima da barra; o `SsAuthLayout`
  (padrão, `.cartaz`, `.folhinha`) e o `SsPasswordReset` ficam dentro da área segura, com o teclado como na
  v1.120.0; a `SsSheet`, a folha de degraus e a de filtros deixam o botão acima da barra.
- **Padrões que mudaram:** o `SsAdaptiveScaffold` no modo largo recua o corpo da direita uma vez (3 botões
  no modo paisagem) e tira a esquerda e a direita do `MediaQuery` do corpo (o trilho já cobre a esquerda). Antes o
  corpo passava sob os botões da direita, e um `SafeArea` de dentro recuava a esquerda de novo ao lado do trilho.

```dart
// main.dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ssEdgeToEdge();
  runApp(const ProviderScope(child: MeuApp()));
}

// app.dart
MaterialApp.router(
  theme: AppTheme.light,
  darkTheme: AppTheme.dark,
  builder: (context, child) => SsSystemBars(child: child!),
  routerConfig: router,
)

// tela cheia legítima (modo cozinha, câmera): esconde ao entrar e volta pelo helper ao sair
@override
void initState() {
  super.initState();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
}

@override
void dispose() {
  ssEdgeToEdge();
  super.dispose();
}
```

**O que muda para o app ao subir:**

- O `main` chama o `ssEdgeToEdge()` e o `builder:` do `MaterialApp` põe o `SsSystemBars` (se já há um `builder:`, o
  `SsSystemBars` vai por fora do que ele monta).
- Tire o `SystemChrome` e o `SystemUiOverlayStyle` montados à mão; só a tela cheia legítima esconde as barras, e volta
  chamando o `ssEdgeToEdge()`, nunca `SystemUiMode.edgeToEdge` à mão.
- Tire o `SafeArea` (e o `MediaQuery.padding` somado à mão) das telas dentro do shell ou do `SsScreenHeader`: o
  scaffold já recua. Fica o `SafeArea` de tela fora do shell (onboarding, scanner, captura) quando a peça do pacote
  não cobre.
- Nada de `statusBarColor`/`navigationBarColor` no `styles.xml`.

Teste em `flutter/test/v11250_test.dart` (status 24 e navegação de 48 e de 24 pelo `tester.view`, no claro e no
escuro: a `SsNavBar`, o último item de uma lista longa rolada até o fim, o rodapé do `SsAuthLayout` e o botão de uma
`SsSheet` acima da barra; o `SafeArea` dentro do shell sem dobrar; o brilho dos ícones pelo tema; a faixa só com 3
botões; a região de dentro ganhando; o paisagem do `SsAdaptiveScaffold`; o `ssEdgeToEdge` chamado duas vezes).
Catálogo em `flutter/test/catalogo_v11250.dart`.

## v1.124.0: escala de espaçamento (SsSpace), densidade na grade de 8 e a trava

Pedido de minhasuite/issues#447 (ui-design, seção 1: grade de 8, 4 só para ajuste fino). **Muda o visual da
densidade** (alguns px em linhas, gaps e cards, no web e no app; tabela abaixo); fora isso é acréscimo. As peças
ainda escrevem número solto: a troca delas pelo `SsSpace` vem nas próximas partes do card (1b no Flutter, 1c nos CSS
da gem), e a trava fica em modo relatório até lá (no Flutter, até a v1.129.0, quando as peças fecharam e ela passou a
reprovar na CI).

### A escala

`SsSpace` (Flutter, `package:componentes_ui/componentes_ui.dart`), com o nome pelo uso. No web são os mesmos px na
escala do Tailwind (4 px por passo).

| Nome | px | Tailwind | Quando usar |
|---|---|---|---|
| `SsSpace.fine` | 4 | `p-1`, `gap-1` | ajuste fino: ícone colado no texto, selo junto do título. Nunca entre peças |
| `SsSpace.inGroup` | 8 | `p-2`, `gap-2` | dentro do grupo: rótulo e campo, ícone e texto, chips lado a lado |
| `SsSpace.betweenItems` | 12 | `p-3`, `gap-3` | entre itens de uma lista ou de um formulário |
| `SsSpace.standard` | 16 | `p-4`, `gap-4` | o padrão: margem da tela no celular, respiro do card, entre cards |
| `SsSpace.betweenGroups` | 24 | `p-6`, `gap-6` | entre grupos: um bloco de campos e o seguinte |
| `SsSpace.betweenSections` | 32 | `p-8`, `gap-8` | entre seções de uma tela |
| `SsSpace.block` | 48 | `p-12`, `gap-12` | bloco: topo de tela vazia, ilustração e o texto do estado, fim da rolagem |

```dart
Padding(padding: const EdgeInsets.all(SsSpace.standard), child: ...)
const SizedBox(height: SsSpace.betweenGroups)
Wrap(spacing: SsSpace.inGroup, runSpacing: SsSpace.inGroup, children: ...)
```

`SsSpace.values` é a lista em ordem crescente; `SsSpace.nearest(v)` dá o valor da escala mais perto.

### A densidade nos mesmos px (web ↔ app)

Os respiros das três densidades agora só usam a escala e são iguais nos dois lados (alturas de controle, raio, ícone
e fonte não são espaçamento e não mudaram):

| Web (`v11_densidade.css`) | Flutter (`SsDensity`) | Compacta | Padrão | Confortável |
|---|---|---|---|---|
| `--ss-gap` | `gap` | 8 (era 8) | 12 (era 12) | 16 (era 16 no web, 14 no app) |
| `--ss-row-py` | `rowPadV` | 8 (era 7,2 no web, 6 no app) | 12 (era 12 no web, 10 no app) | 16 (era 16 no web, 14 no app) |
| `--ss-pad-x` | `padX` | 12 (era 12) | 16 (era 16) | 24 (era 20) |
| `--ss-card-pad` | `cardPad` | 12 (era 14 no web, 12 no app) | **16 (era 20 no web)**, 16 no app | 24 (era 24 no web, 20 no app) |
| `--ss-pad-y` | (só no web) | 4 (era 4,8) | 8 (era 8) | 12 (era 10,4) |

`SsDensity.space(v)` (o respiro sem token próprio das peças, `v × spaceScale`) passa a **arredondar para o valor da
escala mais perto**: ≤ 0 vira 0, empate vai para o maior (`space(10)` no padrão dá 12) e acima de 48 vai para o
múltiplo de 8 mais perto (`space(64)` continua 64). Exemplos: `space(10)` dá 8 no compacto (7,5), 12 no padrão e 12
no confortável. As cerca de 300 chamadas nas peças mudam alguns px; é esperado.

**Confira ao subir:** caixa de altura fixa em volta de uma peça (grade com `childAspectRatio`, `SizedBox(height:)`
com lista dentro) pode estourar uns px, principalmente no confortável. No catálogo deste pacote foi o que aconteceu:
várias caixas de captura subiram 16 px e a grade de `SsDeviceTile` passou de `childAspectRatio: 1.05` para `1`
(no confortável, o tile empilhado não cabia). No compacto, a linha do `SsListItem` sem subtítulo passa de 44 para 48
de desenho (o toque já era 48).

### A trava (`conferir_espacamento`)

Acusa número literal fora da escala (o 0 passa) em `EdgeInsets.all/symmetric/only/fromLTRB`,
`SizedBox(height:/width:)` sem filho (com `child:` é tamanho, não respiro), `Gap(n)` e `spacing:`/`runSpacing:`.
Comentário, doc e texto não contam; arquivo gerado (`*.g.dart`, `*.freezed.dart`) fica de fora. Valor que vem de
variável ou token (`SsSpace.x`, `d.gap`) não é conferido.

```bash
# num app (com o componentes_ui na v1.124.0 ou mais nova), na pasta do pubspec:
dart run componentes_ui:conferir_espacamento lib               # sai com 1 se achar algo (para a CI)
dart run componentes_ui:conferir_espacamento --relatorio lib   # lista arquivo:linha:valor e a contagem por pasta; sai com 0
```

Exceção por linha, com o motivo (sem motivo não vale), no fim da linha ou sozinha na linha de cima:

```dart
const SizedBox(height: 6), // ss-space: ok o desenho do cartão pede 6 entre bandeira e número
```

Na CI deste pacote a trava rodou com `--relatorio` sobre `flutter/lib` (só relatava) até a v1.128.0; desde a
**v1.129.0** ela é bloqueante (sem `--relatorio`: literal fora da escala reprova o job `flutter`). Nos apps, cada um
liga a trava bloqueante no card de migração dele.

**Catálogo:** `ss-space` em `flutter/test/catalogo_v11240.dart` e em `rails/catalogo/index.html` (a régua e a mesma
linha de lista e card nas três densidades). Testes: `flutter/test/v11240_test.dart`,
`flutter/test/conferir_espacamento_test.dart`, `rails/sample/test/components/v1_124_0_web_test.rb` e
`v11_densidade_test.rb`.

## v1.123.0: hierarquia da tela inicial (SsAttentionLine, SsFabScaffold e SsHeroSlot) e o ssHomeScreenCheck

Pedido de minhasuite/issues#438 (ui-design 4b: herói primeiro, avisos depois numa linha, uma cor de alerta, botão
flutuante sem cobrir). **Acréscimo; nada muda para quem não usa as peças novas** (o `SsScreenHeader` e o
`safeListPadding` só mudam dentro do `SsFabScope`). Só Flutter; o par web do `SsAttentionLine` saiu na v1.136.0 (`Ss::AttentionLineComponent`) e o do `SsHeroSlot` na v1.137.0 (`Ss::HeroSlotComponent`).

- **`SsAttentionLine(items:, footer:, sheetTitle:, padding:)`**: a linha que resume os avisos, logo abaixo do herói.
  Sem aviso, `SizedBox.shrink()` (o `padding:` some junto); com um, o título dele; com dois ou mais,
  "N coisas pedem atenção ›" (`SsStrings.attentionCount`). No máximo 2 linhas, com reticências, numa cor só: o tom
  do aviso mais grave (perigo > atenção > sucesso/informação), pelo `SsTone`, sem cor literal. O toque abre a folha
  (`showSsSheet`, título `SsStrings.attentionTitle`, "Pedem atenção") com todos os avisos; cada
  `SsAttentionItem(title:, subtitle:, tone:, icon:, onTap:, actions:)` mostra o toque (com ›) e/ou os botões
  (`SsAttentionAction(label, onPressed, primary:)`), e o `footer:` vira links no fim ("Ver todos os alertas"). A
  folha fecha antes de chamar o toque ou o botão. Leitor de tela: o texto da linha e "Abre a lista de avisos"
  (`attentionOpenHint`). `SsAttentionLine.open(context, items)` abre a mesma folha de fora, e `SsAttentionLine.list(items)` é só o corpo dela.
- **`SsFabScaffold(body:, floatingActionButton:, bottomNavigationBar:)`** (ou `SsFabScope(child: Scaffold(...))`): o
  `SsFab` de dentro se registra, e o fim da rolagem do `SsScreenHeader` ganha uma fatia do `SsFab.clearance` (altura
  do botão + 16 da margem do Scaffold + 16 de respiro). Sem o botão na tela (quem só lê, um `Consumer` que devolve
  `SizedBox.shrink()`, seleção ativa) o respiro some. O `safeListPadding` dentro do escopo usa o respiro do escopo
  (com ou sem `fab:`), e dentro do `SsScreenHeader` não soma de novo. Tire o padding fixo de baixo (96, 112, 128) da
  tela que passar a usar. `SsFabScope.clearanceOf(context)` dá o valor para quem monta a rolagem à mão.
- **`SsHeroSlot(child:)`**: a marca do herói, sem efeito visual, que o teste acha.
- **`ssHomeScreenCheck`** (em `package:componentes_ui/testing.dart`, com `SsHomeMode`, `ssHeroFirstProblems` e
  `ssFabOverlapProblems`): monta a tela em 4 modos (claro e escuro × texto 1,0 e 1,6×, por
  `platformBrightnessTestValue`/`textScaleFactorTestValue`) e confere (a) que nada vem antes do `SsHeroSlot` na
  rolagem dele, fora o cabeçalho e o que casar com `allowBeforeHero:` (estado vazio, onboarding); (b) que, rolando
  até o fim, nada visível cruza o retângulo do `SsFab` (`requireFab: true` reprova sem ele); (c) com `SHOTS_DIR`
  (`--dart-define` ou ambiente) ou `shotsDir:`, salva `<name>-<modo>.png` e `<name>-<modo>-fim.png`. Usa as fontes
  do `ssPreloadFonts()` do `flutter_test_config.dart`, sem fonte do sistema.

```dart
// a tela
SsFabScaffold(
  floatingActionButton: SsFab(icon: Icons.add_rounded, tooltip: 'Novo lançamento', onPressed: novo),
  body: SsScreenHeader(title: 'Início', slivers: [
    SliverToBoxAdapter(child: Column(children: [
      SsHeroSlot(child: SsAuroraCard(child: resultado)),
      SsAttentionLine(
        padding: const EdgeInsets.only(top: 12),
        items: [
          SsAttentionItem(title: 'Gasto fora do padrão: Fatura Itau', onTap: abrirLancamento),
          SsAttentionItem(title: 'Parece o pagamento de Rebeca', tone: SsTone.success, actions: [
            SsAttentionAction('Marcar como acertado', acertar, primary: true),
            SsAttentionAction('Não é', dispensar),
          ]),
        ],
        footer: [SsAttentionAction('Ver todos os alertas', abrirAlertas)],
      ),
      // ...o resto, sem padding fixo para o botão
    ])),
  ]),
)

// o teste (test/inicio_test.dart)
testWidgets('Início na 4b', (tester) async {
  await ssHomeScreenCheck(
    tester,
    build: (mode) => MeuApp(themeMode: mode.themeMode),
    prepare: (_) async => router.go('/inicio'),
    allowBeforeHero: find.byKey(const Key('onboarding')),
    requireFab: true,
  );
});
```

Teste em `flutter/test/v11230_test.dart` (0, 1 e N avisos, a cor do mais grave, a folha, o leitor, 1,6×; o respiro
com e sem o botão e sem dobrar; o helper com uma tela que passa e as que falham: aviso antes do herói, item sob o
botão, sem herói). Catálogo em `flutter/test/catalogo_v11230.dart`. O piloto é o Início do Meu Financeiro; os
outros apps migram nas próximas partes da issue.

## v1.122.0: a família de ícones da suíte (marca/icones) e os ícones do produto no head (ss_app_icons_tag)

Pedido de minhasuite/issues#431. **Acréscimo; API igual** (`ss_favicon_tag` sem argumentos sai idêntico).

- **Família de ícones** em `marca/icones/`: um SVG de 100×100 por produto (os 10 da versão final de 30/12/2026, só
  traço), a prévia `familia.png` e o gerador `marca/icones/gerar <produto>|--todos [--saida <pasta>]`, que roda
  só em container (Chromium do Playwright) e exporta o adaptativo do Android (frente, fundo em degradê e
  monocromático), o splash, o ícone cheio, o da Play (512), o favicon SVG e `.ico`, o apple-touch, os do PWA (normal e maskable)
  e a cor sólida (`cores.json`). Os PNG não são commitados aqui: cada produto commita o que usa. Regras e lista do
  que sai em [`marca/icones/README.md`](marca/icones/README.md).
- **`ss_app_icons_tag(icon: "/icon.svg", ico: "/favicon.ico", apple_touch: "/apple-touch-icon.png", manifest:
  "/manifest.webmanifest")`** (`ComponentesUi::Helpers`): no `<head>`, o `<link rel="icon">` do SVG (pelo
  `ss_favicon_tag`), o `.ico` com `sizes="any"`, o `apple-touch-icon` de 180 e o `<link rel="manifest">`. Cada caminho
  troca por argumento; `nil` ou `""` tira a linha. Tudo sai escapado. Teste em `rails/test/helpers_test.rb` e
  `rails/sample/test/components/v1_122_0_web_test.rb`.

```erb
<%# no <head>, uma vez, no lugar do ss_favicon_tag %>
<%= ss_app_icons_tag %>
<%# produto sem PWA %>
<%= ss_app_icons_tag(manifest: nil) %>
```

O piloto é o Meu Financeiro (app, web e Play); os outros produtos sobem nas próximas partes da issue.

## v1.121.0: o pacote meulog (cliente do meulog para os apps)

Pedido de minhasuite/issues#417. **Acréscimo, nada muda no `componentes_ui`**: o SDK Flutter do meulog sai do
`sdk/flutter` do meu-log (privado) e vira o pacote `meulog` na pasta `meulog/` deste repo, que é público, para a CI
dos apps baixar sem chave. O `componentes_ui` não depende dele e continua sem rede; o `meulog` não depende de nada além
do Flutter e fica num arquivo só (`meulog/lib/meulog.dart`), que o meu-log lê de um clone raso para conferir o contrato.

- `meulog` 1.1.0: `configure(dsn:)` (a base e o Bearer saem do DSN do crash; `url:`/`token:` seguem valendo),
  `plataforma:` (padrão `flutter`), `versao:` e `dispositivo:` (o `machine`) em todo uso; `MeuLog.sessao` (id por
  execução), `identify(usuario:, cliente:)` e `screen(rota)` (categoria `navigation`, sem repetir a rota seguida).
- O app põe `MeuLog.sessao` em `contexts.visit` no `beforeSend` do `sentry_flutter`, como texto, para o meulog mostrar
  o uso de antes do erro. Detalhe e exemplos em `meulog/README.md`.
- CI: job `meulog` (format, analyze e os testes de `meulog/test`).

## v1.120.0: o login padrão dos apps sem rolar, sem título embaralhado e com a linha de Termos (SsAuthLayout, SsAuthLegalLinks)

Pedido de minhasuite/issues#428 (login dos apps num padrão só, o ícone no centro). **Versão menor, nada quebra na
assinatura**; muda o comportamento pedido: o título não se decifra mais por padrão e o login padrão não rola. Só no
Flutter: o web (`Ss::AuthLayoutComponent`) fica como está.

- **`SsAuthLayout` (o construtor padrão, ícone no centro) é o login dos apps e cabe numa tela só, sem rolar.** Nas
  referências (360×640 e 412×915 dp, fonte 1,0 e 1,6, o teto do `SsTextScaleClamp`, com a barra de navegação de 3 botões
  ou de gestos) o modo Entrar mostra ícone, título, frase, campos, Entrar, Criar conta, Esqueci minha senha, Google e o
  rodapé inteiros. Para caber, o cabeçalho desce de degrau pela altura que sobra depois do formulário e do rodapé:
  ícone 72 → 64 → 56 → 48 → 40, título 28 → 22, espaços 32/20 → 8 (grade de 8), e nos dois últimos degraus as linhas do
  título e da frase ficam mais justas; a margem de 16 em cima e embaixo encolhe até 0 quando aperta. O formulário, os
  campos e os botões **nunca encolhem** (nada de `FittedBox`). Nada fica sob a barra de status nem sob a barra de
  navegação (`MediaQuery.viewPadding`). **Último recurso:** fora das referências (o cadastro com fonte 1,6 em 360×640),
  quando nem o menor degrau cabe, a tela rola até o fim para nada ficar inalcançável.
- **Teclado aberto:** a tela fica como estava (o encaixe usa a altura sem o teclado) e só sobe o necessário para o campo
  em foco e o botão principal (o 1º `SsButton` primário do formulário, o Entrar) ficarem inteiros acima do teclado. Do
  e-mail para a senha não salta (o deslocamento só cresce se faltar espaço); fechar o teclado volta à posição de antes.
  Vale com o `Scaffold` que encolhe o corpo (o padrão) e com o que não encolhe (`resizeToAvoidBottomInset: false`).
- **`footer:`** novo no construtor padrão (mesmo nome e forma do `.cartaz`/`.folhinha`): no pé da tela, depois dos
  `providers:`, dentro da área segura. Sem `footer` a tela fica como sem rodapé (nada a mais).
- **`SsAuthLegalLinks(termsUrl:, privacyUrl:, onOpen:)`** nova: "Termos de uso | Política de privacidade" com os textos do
  `SsStrings` (`termsOfUse`/`privacyPolicy`, pt/en/es), dois `SsTextLink` externos (lidos "abre fora do app"), alvo de
  toque de 48 no mínimo em cada um. Com fonte grande em tela estreita, a fonte do rodapé desce o mínimo (até 1,2) para os
  dois caberem numa linha; se nem assim, a privacidade desce de linha.
- **`scrambleTitle` passa a `false` por padrão** no `SsAuthLayout`, no `.folhinha` e no `.cartaz` (`SsAuthFolhinha`,
  `SsAuthCartaz`): o título aparece pronto no 1º quadro. O parâmetro fica; quem passa `true` continua igual.

```dart
SsAuthLayout(
  title: _signup ? 'Criar conta' : 'Entrar',
  subtitle: 'no Meu Financeiro',
  halo: (c.brandFrom, c.brandTo),
  // No cadastro, o SsTermsNotice de consentimento fica no formulário e o rodapé sai (nunca os links duas vezes).
  footer: [if (!_signup) SsAuthLegalLinks(termsUrl: Env.termsUrl, privacyUrl: Env.privacyUrl, onOpen: _open)],
  children: [/* campos, Entrar (SsButton primário), Criar conta (ghost), Esqueci minha senha */],
)
```

**Padrões que mudaram.** O título do login no Flutter não se decifra mais sem `scrambleTitle: true`. Teste:
`test/v11200_test.dart`; catálogo: `ss-auth-login` (claro, escuro e fonte 1,6 em 360×640).

## v1.119.0: o D-pad da TV nas demais peças (SsOpenCard, SsSnapCarousel, SsContextMenu, SsCameraTile, SsStateBands e outras)

Pedido de minha-automacao-app#36 (parte 4 do controle remoto da TV: Áreas, Cenas, Automações, Câmeras). **Acréscimo,
nada quebra no toque:** o comportamento novo só aparece pelo D-pad/teclado (`FocusHighlightMode.traditional`), e o anel
é o `SsFocusRing` (`SsColors.focusRing`). Só no Flutter (o web já tem o `:focus-visible` do navegador).

- **`SsOpenCard`**: o cartão ganha o anel e o OK abre (o `InkWell` de dentro já recebia foco, sem anel).
  **`autofocus:`** novo dá o foco ao abrir a tela (o primeiro cartão da lista).
- **`SsSnapCarousel`**: com o foco num cartão, as setas para os lados trocam de item (o mesmo `_ir` do toque no
  vizinho, sem animar com Reduzir movimento) e o foco segue no cartão do centro; nas pontas a seta é devolvida e o foco
  sai do carrossel. Só o cartão do centro recebe foco (os vizinhos ficam fora, `ExcludeFocus`), nos dois modos.
- **`SsListItem(contextActions:)`** e **`SsContextMenu`**: segurar o OK (`ssOkHold`) abre o mesmo menu do toque longo
  (`SsContextMenu.openFromFocus()`, novo); o OK curto segue sendo o toque. Aberto pelo controle, o foco vai à 1ª ação
  (com o anel), as setas andam entre elas, o OK escolhe e o Voltar fecha, com o foco de volta na linha. O OK que abriu,
  ainda seguro, não escolhe a 1ª ação (a repetição e o soltar ficam no menu).
- **`SsCard(autofocus:)`** novo: com `onTap`, o foco começa no cartão (o primeiro da lista lado a lado). Com o foco no
  cartão, a seta para o fim da linha entra no 1º controle de dentro dele (a navegação por direção do Flutter não entra
  num nó que contém o outro); da peça de dentro, a seta para o começo volta ao cartão.
- **`SsSegmented`**: cada segmento recebe foco, com o anel, e o OK escolhe.
- **`SsSearchField`**, como o `SsTextField` da v1.114.0: no foco pelo D-pad a busca só para ali (sem abrir o teclado
  da tela), o OK entra na edição e as setas saem do campo (antes a seta para baixo ficava presa nele).
- **`SsTextField`** de várias linhas: parado pelo foco, a seta para cima e para baixo também sai do campo.
- **`SsSplitView`** lado a lado: a seta para a direita vai da lista ao detalhe e a esquerda volta; o Voltar (e o Esc)
  com o foco no detalhe devolve o foco à peça da lista que o tinha (o cartão que abriu), sem fechar o detalhe.
- **`SsCameraTile`**: com `onTap`, o quadro recebe foco, o anel e o OK abre (era um `GestureDetector` sem foco).
- **`SsStateBands`**: cada faixa recebe foco com o anel; ao chegar, o 1º trecho abre o balão como no toque, as setas
  para os lados andam entre os trechos e, na ponta, deixam o foco sair; ao sair, o balão fecha.
- **`SsNotificationTile`** (a linha do `SsNotificationCenter`): o anel é o do cartão, **por dentro da borda** (o recorte
  do deslizar e a borda da lista cortariam um anel por fora). Com botões de resposta ou Silenciar embaixo, o foco fica
  no topo (o OK = o toque), mas o anel envolve o **cartão inteiro** e a lista rola até o cartão aparecer todo, com os
  botões; a seta para baixo vai aos botões, cada um com o anel dele.
- **`SsPressable(focusRing: false)`** e **`SsFocusRing(ring: false)`** novos: a peça recebe foco sem desenhar o anel,
  para quem a contém desenhar um maior (o caso do `SsNotificationTile` com botões).

Teste: `test/v11190_test.dart`.

## v1.118.0: responder aviso pelo controle da TV (SsTvNotice com botões, SsTvConfirm e o confirm da central web)

Pedido de minha-automacao-app#40 (dar ciente e abrir o portão pela TV, sem pegar o celular). **Acréscimo, nada quebra:**
sem os parâmetros novos, as peças desenham o de antes.

- **`SsTvNotice(actions: [SsTvNoticeAction(label:, onPressed:, icon:, loading:, danger:)])`**: vários botões; o foco
  começa no primeiro (anel do D-pad do `SsButton`), as setas andam entre eles e o OK aciona. Enquanto um carrega, o OK
  nos outros é ignorado e, ao terminar, o foco volta ao botão que tinha. `error:` fica em cima dos botões (`errorIcon:`
  troca o ícone, ex. o cadeado no "Sem permissão") e `note:` é uma linha neutra (quem já respondeu). A dica embaixo é
  `SsStrings.tvActionsHint` ("Voltar esconde sem responder"). Com `actions`, o `onAcknowledge` não é usado.
- **`SsTvConfirm(title:, message:, onConfirm:, onCancel:)`**: a confirmação de TV, que quem chama põe no lugar do aviso
  do botão de risco. Cancelar e Confirmar, o **foco começa em Cancelar** (pedido à mão), as setas ficam presas na
  caixa, **Voltar** (ou Esc) cancela e **10 s sem tecla** (`timeout:`) cancela sozinho, com a barra que esvazia e
  recomeça a cada tecla. Uma resposta só. `danger: false` troca o vermelho pelo tom da marca. Textos padrão
  `SsStrings.tvConfirmTitle` ("Confirmar?") e `tvConfirmHint(s)`, mais o `confirm`/`cancel` que já existiam, em pt/en/es.
- **Web**: o botão de resposta do `Ss::NotificationCenterComponent` (`actions: [{ ..., confirm:, confirm_title: }]`) leva
  `data-turbo-confirm` e `data-turbo-confirm-title` no form e abre o `Ss::ConfirmDialogComponent` do layout antes de
  enviar. O `Ss::ButtonComponent` ganha o `confirm_title:` (o título da caixa).

```dart
SsTvNotice(title: 'Alguém no portão', actions: [SsTvNoticeAction(label: 'Abrir', onPressed: perguntar)])
SsTvConfirm(title: 'Crítico', message: 'Acionar Portão?', onConfirm: enviar, onCancel: voltar)
```

```ruby
{ label: "Abrir", href: responder_path(n), params: { action_id: "abrir" }, confirm: "Acionar Portão?", confirm_title: "Crítico" }
```

## v1.117.0: troca de conteúdo com efeito em registro (SsSwap ↔ Ss::SwapComponent / ss-swap)

Pedido de minhasuite/issues#409 (o rodízio de painéis do Minha Automação). **Acréscimo, nada quebra:** peça nova nos
dois lados, com o mesmo nome dos efeitos.

- **Efeitos em registro (aberto/fechado):** `none`, `fade`, `slide` e `zoom` de fábrica. Efeito novo é uma entrada,
  sem `case` por efeito em quem usa: no app `SsSwapEffects.register('nome', SsSwapEffect(duration:, builder:))`; no web
  `registerSwapEffect("nome", { duration: "--ss-dur-long", enter: [...], leave: [...] })` (keyframes de quem entra e de
  quem sai, exportado do `ss_swap_controller`) e `Ss::SwapComponent.register(:nome)` para o nome valer no Ruby
  (`effects`, `effect?`, `label`, `options`: a validação e o select do produto leem daqui). Nome desconhecido = `none`.
- **Tempo dos tokens:** `fade` em `SsMotion.medium` ↔ `--ss-dur-medium`; `slide` e `zoom` em `SsMotion.long` ↔
  `--ss-dur-long`; entra com `SsMotion.enter` ↔ `--ss-ease-enter` e sai com `SsMotion.exit` ↔ `--ss-ease-exit`.
  `slide`: quem entra vem da direita e quem sai vai para a esquerda; `zoom`: entra de .92 e sai crescendo até 1,08, os
  dois com fade.
- **Reduzir movimento** (`MediaQuery.disableAnimations` ↔ `prefers-reduced-motion` ou `.ss-reduce-motion`): `none`, a
  troca é na hora. No web, sem `Element.animate`, também.
- **Quem sai sai da árvore** no fim da troca (o `dispose` do widget, o `disconnect` dos controllers Stimulus): uma
  câmera ao vivo no conteúdo de antes fecha. Durante a troca os dois ficam empilhados (no web na mesma célula da grade,
  sem posição absoluta), quem sai não recebe toque e fica fora do leitor de tela (`inert` + `aria-hidden` no web).

```dart
SsSwap(effect: rotation.effect, child: KeyedSubtree(key: ValueKey(passo), child: painel)) // troca quando a key muda
```

```erb
<%= render Ss::SwapComponent.new(effect: "slide", id: "rodizio") do %>…conteúdo de agora…<% end %>
<%# JS: await document.getElementById("rodizio").ssSwap(fragmento_ou_html)  →  evento "ss-swap:done" %>
<%= f.ss_select :effect, Ss::SwapComponent.options %>
```

Troca nova no meio de outra termina a de antes na hora. Vitrines: "Movimento e transições" no app (`ss-swap`) e
`movimento_v190` no web ("Trocar conteúdo"). Testes: `flutter/test/v11170_test.dart` e
`rails/sample/test/components/v1_117_0_web_test.rb`.

## v1.116.0: o quiosque na TV (SsKeyWake, SsFocusEdge e o anel nas linhas do menu)

Pedido de minha-automacao-app#34 (o modo quiosque do app no Android TV, sem toque). **Acréscimo, nada quebra no
toque:** só no Flutter (o quiosque web tem o próprio `kiosk_controller.js`).

- **`SsKeyWake`** (em volta do conteúdo, abaixo do `MaterialApp(builder:)` com o `SsBackKey`): `onKey` chama a cada
  tecla apertada em qualquer lugar do app (uso, para reiniciar o tempo sem uso), só escutando: a tecla segue para o
  foco. Com `asleep: true` (quiosque escurecido, protetor na tela) guarda o foco de quem tinha e segura as teclas: a
  primeira só chama o `onWake` (não move o foco, não aciona a peça e não chega ao Voltar) e, ao soltar, o foco volta
  com o anel. Acordou por outro caminho (toque, câmera, movimento): o foco volta na hora.
- **`SsMenuSwitch`**: o anel do D-pad/teclado no cartão e uma parada só por linha (a `SsSwitch` de dentro fica fora
  da navegação, `ExcludeFocus`); o OK muda a chave. **`SsMenuCard(focusRing:)`** novo (nulo: só com `onTap`, o que dá
  o anel ao **`SsMenuRow`**; o cartão de widgets livres fica sem). Pelo D-pad/teclado o OK numa linha não solta mais
  o foco (o `unfocus` da v0.24 fica só no toque), para a volta devolver o controle à linha.
- **`SsIconButton(onFocusChange:, focusNode:)`**: avisa quando o botão ganha e perde o foco (o botão apagado do
  quiosque acende inteiro com o foco e o anel aparece) e aceita o nó do foco.
- **`SsFocusEdge`** (em volta de uma área, `targets: {TraversalDirection.down: nó}`): o Flutter para a seta na borda
  da rota (o escopo de cada aba do `go_router` não passa ao de fora), e a peça da casca por cima das abas nunca
  recebia o foco. Com ele, a seta tenta como sempre e, sem nada dentro naquela direção, vai ao nó do alvo. Seta num
  campo de texto fica com o campo.

Catálogo: `ss-key-wake` (`test/catalogo_v11160.dart`). Teste: `test/v11160_test.dart`.

## v1.115.0: o aviso na tela da TV (SsTvNotice)

Pedido de minha-automacao-app#30 (avisos do Minha Automação por cima do que passa na TV). **Acréscimo, nada quebra.**
Só no Flutter (a TV é do app; no web o aviso é o sino e o Web Push).

- **`SsTvNotice`** (`title`, `body`, `level: SsTvNoticeLevel.normal|high|critical`, `icon`, `image`, `time`): o cartão
  legível a 3 m numa tela de 960×540 dp (título 28, texto 20, hora em mono), com o ícone e a borda no tom do nível
  (informação, alerta, perigo; crítico com borda de 3 px). Largura máxima `width:` (560).
- **Normal e importante:** `display:` desenha a barra que esvazia no tempo de exibição (o `display_s` do servidor) e
  chama `onTimeout` no fim; o mesmo aviso de novo (título ou texto novo) recomeça. Não pega foco.
- **Crítico:** `onAcknowledge` põe o botão "Ciente" (`acknowledgeLabel:`; `SsStrings.tvAcknowledge`) com o foco ao abrir
  e o anel do D-pad; `busy:` carrega e desliga; `error:` mostra a falha em cima do botão, que vira "Tentar de novo".
  A dica `SsStrings.tvBackHint` ("Voltar esconde o aviso") fica ao lado.
- **`SsStrings`**: `tvAcknowledge` e `tvBackHint` novos nos três idiomas (e no `copyWith`).

Catálogo: `ss-tv-notice` (`test/catalogo_v11150.dart`). Teste e capturas: `test/v11150_test.dart`
(`--dart-define=SHOTS_DIR=<pasta>` grava `tv-aviso-{normal,critico,erro}-{claro,escuro}.png`).

## v1.114.0: o anel de foco e o controle remoto da TV (SsFocusRing, SsBackKey)

Pedido de minha-automacao-app#28 (o app no Fire TV Stick, sem toque). **Acréscimo, nada quebra no toque:** o anel só
aparece no modo de foco tradicional (`FocusHighlightMode.traditional`, teclado ou D-pad); no celular, pelo dedo, nada
muda. Só no Flutter (a TV é do app; o web usa o `:focus-visible` do navegador).

- **Token `SsColors.focusRing`**: o acento da marca puxado para o `ink` até passar 3:1 (contorno, WCAG 1.4.11) sobre a
  página, a superfície e o campo, no claro, no escuro e no preto total, em qualquer marca (`test/v11140_test.dart`).
- **`SsFocusRing`**: contorno de 3 px a 2 px da peça, no canto dela, quando o foco está nela (ou num filho). Com
  `onLongPress`, segurar o OK por `ssOkHold` (500 ms) chama o toque longo e soltar antes aciona a peça. Já vem em
  `SsButton` (`autofocus:`, `focusNode:` novos), `SsIconButton`, `SsTextField`, `SsListItem` (`autofocus:`),
  `SsDeviceTile` (o tile e a chave da bolha), `SsFilterChip`, `SsCard(onTap:)`, `SsTabsUnderline`, trilho do
  `SsSideRail` (anel branco), linhas do `SsSideMenu` e "Procurar de novo" do `SsScanRadar` (`retryAutofocus:`).
- **`SsPressable` com toque próprio** (`onTap`/`onLongPress`/`onDoubleTap`) ganha foco e o `ActivateIntent`: o OK
  (`select` do D-pad, Enter, Enter numérico, os atalhos padrão do Flutter) faz o mesmo que o toque; segurar o OK, o
  `onLongPress`. Sem toque próprio (filho `InkWell`), só o anel e o `onKeyLongPress:`. `autofocus:`, `focusNode:` e
  `focusRadius:` novos.
- **`SsTextField` na TV**: parado pelo foco do D-pad, fica somente leitura (o teclado da tela não pula a cada campo);
  o OK, um toque ou começar a digitar entram na edição. Seta para cima e para baixo saem do campo de uma linha (o
  padrão do Flutter deixava a seta no texto); parado, as laterais também.
- **Menu lateral** (`SsSideMenuHost`): aberto, o foco vai à primeira linha e a tela de baixo sai da navegação
  (`ExcludeFocus`); fechado, volta ao controle que abriu. **`showSsConfirm`** abre com o foco no Cancelar,
  **`showSsNewsDialog`** no Fechar e o **`SsTour`** no Próximo (no foco tradicional).
- **`SsBackKey`** (em volta do `Navigator`, `MaterialApp(builder:)`): a tecla Voltar do controle (`goBack`) passa pelo
  voltar do sistema (`handlePopRoute`: diálogo e folha fecham, `PopScope` decide e, sem nada para fechar, o app sai),
  tratando o apertar e o soltar para o Android não voltar duas vezes.

Catálogo: `ss-focus-ring` (`test/catalogo_v11140.dart`). Teste e capturas: `test/v11140_test.dart`
(`--dart-define=SHOTS_DIR=<pasta>` grava `anel-foco-{claro,escuro,preto}.png`).

## v1.113.0: o item marcado entra ao carregar a página (ss-animated-list, par do SsAnimatedItem(animateIn:))

Pedido de minhasuite/issues#383 (parte 2 da meu-financeiro-app#63). **Acréscimo, nada quebra:** produto que não usa a
marca não muda; o Flutter não muda (o `SsAnimatedItem(animateIn:)` já existe).

- **Marca `data-ss-animated-list-enter`** no item (filho direto do contêiner `ss-animated-list`): ele entra abrindo
  espaço quando a página carrega, com o mesmo `grow` do stream (altura, margem, padding, opacidade e escala .94 → 1,
  `--ss-dur-medium`, `--ss-ease-enter`). É o par web do `animateIn` para o que chega numa página inteira, como o
  redirect depois de criar. Vale em `<ul>`, `<ol>`, `<div>` e `<tbody>` (no `<tr>`, pelo conteúdo das células), com o
  componente ou só com `data-controller="ss-animated-list"`. Item sem a marca e item marcado fora da lista não animam.
- **Quando:** no `connect` da lista (carga inicial, visita do Turbo, redirect), depois do refresh por morph
  (`turbo:morph`, em que a lista não reconecta) e do render de um `<turbo-frame>` (`turbo:frame-render`).
- **Não repete:** a marca sai do elemento assim que a animação começa, então o snapshot do cache do Turbo não a tem e
  voltar/avançar não anima de novo. Na prévia do cache (`html[data-turbo-preview]`) nada anima e a marca fica para a
  página de verdade. No `turbo:before-cache` a entrada em curso para e limpa. Item que entrou por Turbo Stream com a
  marca anima uma vez só.
- **Reduzir movimento** (sistema ou `.ss-reduce-motion`) ou sem `Element.animate`: a marca sai igual e o item aparece
  na hora. O item que entra não pega o foco, não cria região viva e não deixa estilo inline.
- Marque **só o item novo**, nunca a lista toda.

```erb
<%# no controller: redirect_to itens_path, notice: "Item criado", flash: { novo: item.id } %>
<%= render Ss::AnimatedListComponent.new(id: "itens") do %>
  <% @itens.each do |i| %>
    <%= tag.li id: dom_id(i), data: { Ss::AnimatedListComponent::ENTER => (true if i.id == flash[:novo]) } do %>…<% end %>
  <% end %>
<% end %>
```

`Ss::AnimatedListComponent::ENTER` é a chave `:ss_animated_list_enter` de `data:`. Vale a presença do atributo: passe
`nil` (não `false`, que o Rails escreve como `"false"`) no item que não é novo. Vitrine: `movimento_v190`, botão
"Recarregar com um item novo". Testes: `rails/sample/test/components/v1_113_0_web_test.rb` e
`rails/sample/test/js/ss_animated_list_check.mjs` (navegador, Chromium e Firefox).

## v1.112.2: o título que se decifra não quebra linha a mais quando a fonte chega no meio

Pedido de minhasuite/issues#378 (as capturas da entrada do Meu Gestor e do Minhas Vendas). **Correção, nada quebra:** no
`mono: false` (o título da entrada, `scramble_title:` do `Ss::AuthLayoutComponent`, e o do `.ss-onboarding`) a camada das
letras era medida uma vez, no 1º quadro. Na 1ª visita a fonte de exibição ainda não chegou nesse quadro, e a fonte de
reserva, mais larga, quebrava "Crie a sua senha" em duas linhas: a camada ficava com a quebra velha e desenhava uma linha
a mais por cima do subtítulo até o fim da animação (o texto final, já na fonte certa, cabia em uma). Agora o controller
compara as linhas do texto final (`getClientRects`, relativas à camada) a cada quadro e mede de novo quando mudam: a
fonte que chega ou a janela que muda de largura alinham a camada no quadro seguinte. Markup e CSS não mudam; o modo mono
e o app não mudam (no app as fontes vêm do pacote, sem troca no meio).

Teste: `rails/sample/test/components/v1_112_2_web_test.rb` e `rails/sample/test/js/ss_scramble_reflow_check.mjs`
(navegador: a frase em duas linhas no 1º quadro passa a caber em uma no meio da animação, e as letras da camada seguem
as caixas do texto final).

## v1.112.1: o fundo do menu lateral com rótulo no leitor de tela

Pedido de minha-automacao-app#23 (o `ssA11yAudit` com o menu lateral aberto). **Correção, nada quebra:** o fundo que
escurece atrás do `SsSideMenuHost` aberto virava, no leitor de tela, um nó da tela inteira tocável e arrastável **sem
rótulo**, por cima do "Fechar" que já existia. O gesto (`GestureDetector` do fundo) sai da árvore de acessibilidade
(`excludeFromSemantics: true`); o toque e o arrastar continuam iguais, e o leitor fica só com o botão "Fechar". Só
Flutter; o web não muda.

Teste: `flutter/test/v11121_test.dart` (o `ssA11yAudit` com o menu aberto, claro e escuro).

## v1.112.0: confirmação antes do SsMorphButton (confirm:)

Pedido de minhasuite/issues#391 (o "Atualizar agora" e o "Fazer backup" do Minha Automação). **Acréscimo opcional, nada
quebra:** sem `confirm:` o `SsMorphButton` é o de antes, e o markup do `Ss::MorphButtonComponent` não muda (no web o par
do `confirm:` é o `data-turbo-confirm` do formulário, que já roda antes do `turbo:submit-start`).

- **`SsMorphButton(confirm:)`** (`Future<bool?> Function()?`), nas duas variantes (anel e barra): o toque chama a
  confirmação **antes** de virar carregando. `true` segue (carregando, `onPressed`, ✓ ou ✗); `false` ou `null` (o
  diálogo fechado) deixa o botão parado no rótulo, sem animação, sem vibração e sem chamar o `onPressed`. Com a
  confirmação aberta, outro toque não faz nada. Com `controller:` (v1.108.0), o `true` só chama o `onPressed`.
- Antes, a confirmação dentro do `onPressed` rodava com a barra já andando, e cancelar dava ✓ ou ✗.
- **Web, barra com `block: false`:** o fim alarga até caber o texto curto e a volta ao rótulo (ou o `cancel()`) devolve
  a largura medida no começo. Antes, o "Não deu certo" num botão mais curto ("Fazer backup") saía "Não deu ce…". Rótulo
  mais longo que o fim não muda de largura. No app a barra já ocupa a largura toda.

```dart
SsMorphButton(
  label: 'Atualizar agora',
  variant: SsMorphVariant.bar,
  doneLabel: 'Atualização iniciada',
  confirm: () => showSsConfirm(context, title: 'Atualizar para a v2.4.0?', confirmLabel: 'Atualizar'),
  onPressed: atualizar, // lança no erro: ✗
)
```

Testes: `flutter/test/v11120_test.dart` (sem confirm, recusada com `false` e `null` sem vibrar, aceita até o ✓, aceita
com erro até o ✗, toque repetido com a confirmação aberta, com controller; anel e barra),
`rails/sample/test/components/v1_112_0_web_test.rb` e `rails/sample/test/js/ss_morph_fit_check.mjs` (navegador, com o
CSS da gem). Catálogo: nota `confirm` no `ss-morph-button` e no `ss-morph-button-barra`.

## v1.111.0: a escolha de plano em carrossel com profundidade (SsPlansView ↔ Ss::SnapCarouselComponent(select:))

Pedido de minhasuite/issues#379 (parte 2 da minhasuite/issues#360). **Acréscimo, a API não quebra:** o app que sobe a
tag não muda código; `SsPlansView`, `SsPlanOffer` e `SsPlanCard` aceitam o que aceitavam.

- **`SsPlansView`:** os planos saem da pilha de cartões e vão para um `SsSnapCarousel(depth: true)` de borda a borda
  (`SsPlansView.carouselFraction` = 0,84), com o plano em foco no centro. O resto da tela não muda (Seu plano,
  Mensal/Anual, Comparar os planos, letras miúdas, restaurar/gerenciar e o véu de `busy`).
  - **Abre em** `SsPlansView.initialOffer(offers)`: o plano atual pago; senão o Max; senão o primeiro pago; senão o 0.
    Trocar Mensal/Anual **não** volta o carrossel (chave estável; o `initialPage` só vale na criação).
  - **Altura:** a do cartão mais alto, medida fora da tela na largura do cartão do centro (sem número fixo). Se passar
    da altura visível da tela de planos, a lista de recursos rola dentro do cartão e o botão de assinar (ou o "Plano
    atual") fica embaixo, sempre à vista: `SsPlanCard(fill: true)` (parâmetro novo, opcional; o padrão é o cartão de
    antes).
- **`SsSnapCarousel(depth: true)`:** só o cartão do centro recebe toque nos filhos. **Mudou:** até a v1.110.0 a parte
  visível de um vizinho repassava o toque ao filho dele (o botão do vizinho disparava); agora tocar nela só traz o
  vizinho para o centro (com Reduzir movimento, sem animar). O leitor de tela segue lendo só o central ("Item n de N"),
  com o botão dele acionável. Sem `depth`, nada muda.
- **Com um item só**, o carrossel não mostra indicador (app) nem setas e bolinhas/contador (web), nos dois modos.
- **`Ss::SnapCarouselComponent(select: true)`** (web, opt-in): para escolher num carrossel (um rádio por slide, como o
  `Ss::OptionCardComponent`). O rádio do slide do meio fica marcado ao abrir e a cada troca (rolar, setas, ← →); o
  clique num slide que não é o do meio só o traz para o meio (e ele é marcado ao chegar); o rádio de um vizinho marcado
  pelas setas do grupo traz o slide dele para o meio. O formulário manda sempre o que está à vista. Com o foco na faixa,
  ← e → andam; o Tab chega ao rádio do meio. Sem `select:`, o HTML e o comportamento são os de antes.
- `height: "auto"` serve de altura do carrossel no web: a faixa fica da altura do slide mais alto.

```erb
<div role="radiogroup" aria-label="Plano e ciclo">
  <%= render(Ss::SnapCarouselComponent.new(label: "Planos", height: "auto", depth: true, select: true)) do |c| %>
    <% opcoes.each_with_index do |o, i| %>
      <% c.with_slide { render Ss::OptionCardComponent.new(name: "opcao", value: o.valor, title: o.nome, checked: i.zero?) } %>
    <% end %>
  <% end %>
</div>
```

Testes: `flutter/test/v11110_test.dart` (abertura nos casos 1 e 2, troca de ciclo, 7+ recursos com texto 1,3× em 360 dp,
lista mais alta que a tela, toque no botão do vizinho, leitor de tela, Reduzir movimento, um item, catálogo),
`rails/sample/test/components/v1_111_0_web_test.rb` e `rails/sample/test/js/ss_carousel_select_check.mjs` (navegador).

## v1.110.0: o arrastar com ações na central de notificações (SsNotificationCenter(swipeActions: true) ↔ Ss::NotificationCenterComponent(swipe: true))

Pedido de minhasuite/issues#373 (parte 3 da minhasuite/issues#359, os avisos do Minha Automação). **Acréscimo opcional nos
dois lados, nada quebra:** sem o parâmetro novo, a central é a de antes (no app, o arrastar até o fim que arquiva; no web, o
HTML é o mesmo, byte a byte).

- **App:** `SsNotificationCenter(swipeActions: true)`. Na caixa de entrada, arrastar o aviso para a esquerda abre os botões no
  modo de botões do `SsSwipeAction` (`endActions:`, v1.85.0): **Lida** (só aviso não lido, com `markRead:`), **Silenciar** (só
  aviso com `onMute:`; o toque chama o `onMute`, e o rótulo é o `muteLabel`) e **Arquivar** (com `archive:`, sempre o último,
  na borda, com o desfazer do `unarchive:`). Os `swipeActions:` do aviso (v1.106.0) entram antes do Arquivar. A linha para
  aberta; passar da largura aberta não dispara nada; o toque no botão roda a ação e fecha; tocar fora, rolar ou arrastar
  outra fecha (uma por tela). O arrastar para a direita (marcar como lida) continua. Nas **arquivadas**, o Desarquivar vira
  botão do mesmo modo (sai da lista; se falhar, volta com o aviso). Os botões embaixo do aviso (respostas, Silenciar) não
  mudam. Texto novo: `SsStrings.notifSwipeRead` ("Lida" / "Read" / "Leída").
- **Web:** `Ss::NotificationCenterComponent(swipe: true)`. A faixa das ações do aviso (`.ss-ncenter-actions`) vira também a do
  gesto (`.ss-row-actions.is-swipe` + Stimulus `ss-row-swipe`, as regras da v1.85.0 e da v1.104.0): no toque, Lida (só não
  lido, com `read_href:`), Silenciar (só com `mute:`, `.ss-row-swipe-only`) e Arquivar na borda (com o `archive_undo:`, o
  desfazer do `ss-undoable`), com ícone e rótulo; nas arquivadas, o Desarquivar. Com `mute: { options: [...] }`, o Silenciar do
  gesto é um `Ss::PopoverComponent` com as horas (o balão abre por cima e a linha não fecha); com `mute: { href: }`, silencia
  direto. **Com o mouse nada muda** (o Silenciar do gesto e os rótulos ficam escondidos, o vão entre os botões é o de antes).
  `read_swipe_only: true` no item deixa o Lida só no gesto (o produto em que abrir o aviso já marca como lido e a faixa do
  mouse não tinha o ✓); sem `swipe:`, esse Lida não aparece.
  Os forms da faixa usam `.ss-row-actions-form` com o `swipe:` (o `contents` do Tailwind venceria a regra do gesto).
  Tab num botão da linha fechada abre (`:focus-visible`). CSS em `v11100_ncenter_swipe_web.css`. Texto novo:
  `notification_center.swipe_read`.
- **Leitor de tela e Reduzir movimento:** no app cada botão é ação personalizada do item; no web cada botão tem o
  `aria-label` de sempre (o rótulo do gesto é `aria-hidden`). Reduzir movimento abre e fecha sem a mola nas duas pontas.

```dart
SsNotificationCenter(load: repo.pagina, markRead: repo.ler, archive: repo.arquivar, unarchive: repo.desarquivar,
  loadArchived: repo.arquivadas, swipeActions: true)
```

```erb
<%= render Ss::NotificationCenterComponent.new(id: "notificacoes", items: itens, archive_undo: true, swipe: true,
      archived: @arquivadas, archived_url: avisos_path(arquivadas: 1), inbox_url: avisos_path) %>
```

Testes: `flutter/test/v11100_test.dart`, `rails/sample/test/components/v1_110_0_web_test.rb` e
`rails/sample/test/js/ss_ncenter_swipe_check.mjs` (Chromium com toque e o Stimulus, sobre o HTML do componente em
`fixtures/ncenter_swipe.html`; comando no arquivo). Catálogo: `ss-notification-center-swipe` (Flutter: fechada, aberta e
arquivadas) e `ss-ncenter-swipe` (web: `v11100-central-fechada`/`v11100-central-aberta`).

## v1.109.0: a linha sem nenhuma ação não arrasta (ss-row-swipe)

Pedido de minhasuite/minhas-vendas#189 (parte 2 da minhasuite/issues#359, o arrastar nos pedidos e títulos do Minhas
Vendas). **Correção, nada quebra:** HTML e Flutter iguais; mudam os Stimulus `ss-row-swipe` e `ss-popover` e o CSS do gesto na
tabela (o `swipe: true` do `Ss::RowActionsComponent` e do `Ss::DataTableComponent#actions`).

- Antes, a linha cujas ações não tinham nenhum botão do gesto (vazias, ou só com `.ss-row-swipe-hide`) ligava o gesto
  mesmo assim: arrastava no elástico, abria vazia e engolia o próximo toque (o título pago que o vendedor vê, sem
  Cobrar nem baixa). Agora, com zero botões, o controller não liga: a linha não ganha `data-ss-swipe-row` nem
  `--ss-swipe-n` e o toque a abre como sem o gesto. Vale para o `tr` da tabela em cartão e para a lista.
- O produto não precisa fazer nada: pode pôr `actions(swipe: true)` em toda linha e deixar o bloco vazio onde não há ação.
- **O balão na linha do arrastar** (achado nas capturas do Minhas Vendas, o "Receber" das contas a receber): o
  `Ss::PopoverComponent` solto nas ações, ao lado de um link, ficava com a sobra da faixa (base 0: 120 px para o link e
  40 para ele, rótulo cortado). Agora ele tem a base de 80 px dos outros botões (`v11040_row_swipe_table_web.css`). E o
  balão aberto com a linha arrastada saía da tela à direita: o CSS anchor posiciona pela caixa do botão **sem** o
  `translate` da linha. Dentro de `[data-ss-swipe-row]` o `ss-popover` posiciona pela conta do `fixed`
  (`getBoundingClientRect`, que já tem o translate), também nos navegadores com anchor; fora da linha, o anchor de sempre.

Teste: `rails/sample/test/js/ss_row_swipe_table_check.mjs`, caso 6 (tr vazio, tr só com `.ss-row-swipe-hide` e item de
lista vazio: sem marca, não sai do lugar, o toque abre a linha) e caso 7 (link + balão com 80 px cada; o balão aberto na
linha arrastada dentro da tela; a página do teste passa a carregar o `v09_feedback.css` e o `ss-popover` de verdade), e `rails/sample/test/components/v1_109_0_web_test.rb`.

## v1.108.0: o SsMorphButton comandado de fora (SsMorphController ↔ el.ssMorph, com cancel())

Pedido de meu-financeiro#212 (parte 1; a parte 2 usa a barra na Conciliar do Meu Financeiro). **Acréscimo opcional,
nada quebra:** sem `controller:` o `SsMorphButton` é o de antes, e o `Ss::MorphButtonComponent` não muda de markup.

- **`SsMorphController`** (novo, `ChangeNotifier`, exportado pelo pacote): `start()`, `progress(v)` (0 a 1; fora do
  carregando não faz nada, como o web), `succeed()`, `fail()` e `cancel()`. Lê-se `state` (`SsMorphState.idle`,
  `running`, `ok`, `error`), `value` (o progresso; nulo = indeterminado) e `isRunning`. Quem cria chama `dispose()`
  (cancela a volta).
- **`SsMorphButton(controller:)`**, nas duas variantes (anel e barra): o toque **só chama o `onPressed`**. O botão não
  vira carregando sozinho, e o fim do `onPressed` não dá ✓ nem ✗, nem quando ele lança: a exceção segue para quem
  chamou (a zona). Carregando, progresso, ✓ e ✗ vêm só do controller; enquanto ele está em `running`, `ok` ou
  `error`, o toque não faz nada. O `progress:` do widget fica ignorado (sem `progress()`, indeterminado). Leitor de
  tela ("carregando", "concluído", "falhou") e vibração seguem o estado, uma vibração por `succeed()`/`fail()`.
- **`cancel()`** volta ao rótulo na hora, sem ✓, sem ✗ e sem vibrar: o seletor de arquivo fechado sem escolher. Em
  `ok`/`error` antecipa a volta; em `idle` não faz nada.
- **O estado mora no controller:** o botão montado de novo com o mesmo controller (a vista trocou para a leitura) nasce
  na barra ou no anel, com o progresso atual. `succeed()`/`fail()` sem botão montado não quebra: a volta de 1,6 s do
  controller leva a `idle` mesmo assim. Com o anel montado, a volta espera o ✓ se desenhar (regra da v1.92.0). Trocar
  ou tirar o controller larga a escuta antiga.
- **Web:** `el.ssMorph.cancel()` no `ss_morph_controller.js` limpa o timer da volta, desfaz o anel fechado, põe
  `data-state="idle"` e tira `aria-busy`, `aria-disabled`, `--v` e `.is-determinate`, sem som, vibração nem anúncio. Em
  idle não faz nada; vale em ring e bar. O `turbo:submit-end` que chega depois não dá ✓ (só age em `running`).

```dart
final envio = SsMorphController(); // no State da tela; envio.dispose() no dispose

SsMorphButton(
  label: 'Enviar extrato',
  variant: SsMorphVariant.bar,
  controller: envio,
  onPressed: () async {
    final arquivo = await escolherArquivo();
    if (arquivo == null) return;          // nada começou: o rótulo fica
    envio.start();
    try {
      await enviar(arquivo, onProgress: envio.progress);
      envio.succeed();
    } catch (_) {
      envio.fail();                       // a tela decide o ✗ (e mostra o erro)
    }
  },
)
// Desistiu no meio (fechou o seletor depois do start, voltou da leitura): envio.cancel().
```

```js
const btn = document.querySelector("#enviar")   // Ss::MorphButtonComponent(type: :button, variant: :bar)
btn.ssMorph.start()
const arquivo = await escolher()
if (!arquivo) btn.ssMorph.cancel()             // volta à pílula, sem ✓/✗
```

Testes: `flutter/test/v11080_test.dart`; web `rails/sample/test/components/v1_108_0_web_test.rb` e o
`rails/sample/test/js/ss_morph_cancel_check.mjs` (Chromium). Catálogo: `ss-morph-button-comandado` (anel e barra
rodando com progresso e depois do `cancel()`).

## v1.107.0: a busca pela lupa vai ao servidor (Ss::FilterInputComponent(collapsible:, name:)) e o "/" abre a lupa

Pedido de minhasuite/minhas-vendas#188 (parte 3 da meu-gestor#247, a busca pela lupa no Minhas Vendas). **Acréscimo
opcional, nada quebra:** sem `name:` o HTML do `Ss::FilterInputComponent` é o de antes, byte a byte. No Flutter, só a
correção do alvo da lupa (último item).

- **`name:` (com `collapsible: true`):** para a busca secundária que filtra no servidor (lista paginada), dentro de um
  `<form>` GET do produto, sem `ss-filter` em volta. O `<input>` ganha o `name` e perde o `data-ss-filter-target` e as
  actions do `ss-filter`; **Enter envia o formulário** nativo. A raiz leva `data-ss-search-toggle-submit-value="true"`
  e o **Esc em dois tempos** fica com o `ss-search-toggle`: com texto, limpa o campo e fica aberta (se o campo nasceu
  com `value:`, limpar também envia o formulário, para a lista voltar inteira); vazio, fecha e devolve o foco à lupa.
  `aria-expanded`, o fechar ao perder o foco vazia e o nascer aberta com `value:` são os da v1.101.0.
- **O "/" da moldura abre a lupa:** o `ss-shell#slash` (v1.73.0) ia ao primeiro `[data-ss-search]`, mas com a caixa
  fechada o campo tem `visibility: hidden` e o foco não pegava. Agora, se o campo está numa caixa recolhível fechada, o
  "/" aciona a lupa (o mesmo `open` do `ss-search-toggle`: alarga a caixa) e põe o cursor no campo. Ponha
  `data: { ss_search: true }` no componente (vai na raiz).

```erb
<%= ss_form_with url: conversations_path, method: :get do %>
  <%= hidden_field_tag :aba, @tab %>
  <%= render Ss::FilterInputComponent.new(collapsible: true, align: :end, name: :q, label: "Buscar conversa",
                                          placeholder: "Nome ou telefone", value: @q, data: { ss_search: true }) %>
<% end %>
```

Numa página com refresh por morph (`turbo_refreshes_with :morph`), o servidor desenha a caixa fechada quando não há
texto; para o refresh não fechar a caixa que a pessoa abriu, ponha o componente num wrapper com `id` e
`data-turbo-permanent` (o Minhas Vendas usa um `id` que muda com o `q`, para a busca enviada desenhar a caixa nova).

- **Flutter, a lupa fechada com o alvo de 48:** o botão "Buscar" do `SsSearchField(collapsible: true)` fechado era um nó
  dentro da caixa, e o recorte dela (48 menos a borda) o deixava com 44 × 44 no leitor de tela (a `ssA11yAudit` do app
  acusava). O nó passa para a caixa de fora, com os 48 × 48 do alvo; abrir e fechar mantêm os mesmos widgets (o campo não
  perde o foco nem o texto). Teste: `flutter/test/v11070_test.dart` (as três densidades, `androidTapTargetGuideline`).

Testes: `rails/sample/test/components/v1_107_0_web_test.rb` (marcação com e sem `name:`, controllers) e
`rails/sample/test/js/ss_search_toggle_check.mjs` (no navegador: Enter envia, Esc limpa e envia só se nasceu com
valor, Esc vazio fecha, "/" abre a lupa fechada).

## v1.106.0: botões de arrastar por aviso na central (swipeActions do SsNotificationItem)

Pedido de minha-eva-app#18 (parte 4 da minhasuite/issues#359, os avisos da Minha Eva). **Acréscimo opcional, nada
quebra:** sem `swipeActions:` a central é a de antes (o arrastar para ler e para arquivar não muda).

- `SsNotificationItem(swipeActions: [SsSwipeSide(...)])`: arrastar o aviso para a esquerda mostra os botões dele no
  modo de botões do `SsSwipeAction` (`endActions:`, v1.85.0): a linha para aberta, a ação sai só no toque no botão, e
  tocar fora, rolar ou arrastar outra linha fecha a aberta. O leitor de tela aciona cada botão pelas ações
  personalizadas, com o rótulo visível. Entra no `copyWith`.
- **Com o `archive:` da central**, o Arquivar vira o **último** botão da lista (o `SsSwipeAction` não aceita `end:` e
  `endActions:` juntos), e continua saindo encolhendo, com o desfazer do `unarchive:`. O arrastar para a direita
  (marcar como lida) não muda.
- Lista nula ou vazia: o aviso fica como antes.
- **Botão do arrasto com rótulo em até duas linhas** (`SsSwipeAction(endActions:)`, vale para todo modo de botões):
  o rótulo quebra no espaço ("Calar / assunto" cabe nos 80 px); antes era uma linha com reticências. Rótulo de uma
  palavra fica igual.
- `SsNotificationCenterController.replace(item)`: troca o aviso já carregado de mesmo `id`, sem reler a lista (o
  voto mudou e os botões do arrasto e o `footer:` acompanham). Sem o aviso carregado, nada muda.
- **Par web:** os `actions:`/`mute:` do item do `Ss::NotificationCenterComponent`, que lá já ficam à vista; arrastar
  é do toque (sem mudança no Rails).

```dart
SsNotificationItem(id: a.id, title: a.titulo, swipeActions: [
  SsSwipeSide(icon: Icons.open_in_new_rounded, label: 'Abrir', color: c.accentSolid, onTrigger: abrir),
  SsSwipeSide(icon: Icons.notifications_off_outlined, label: 'Calar assunto', color: AppColors.aquecFg, onTrigger: calar),
])
```

Testes: `flutter/test/v11060_test.dart`. Catálogo: seção `ss-notification-swipe` (repouso, aberta e com o Arquivar).

## v1.105.0: o ✓ de sucesso no cartão de ação do chat (successCheck do SsChatActionCard)

Pedido de minha-eva-app#16 (parte 4 da minhasuite/issues#358). **Acréscimo opcional, nada quebra:** sem
`successCheck:` o cartão é o de antes, pixel a pixel (o `SsAssistantView` e os produtos não mudam ao subir a tag).

- `SsChatActionCard(successCheck: true)`: quando o Confirmar ocupado (`busy: true`) dá certo **neste** cartão (pendente
  e ocupado → `SsChatActionState.confirmed`, com o `busy` ainda ligado ou já solto, ou o cartão que monta já
  confirmado e ainda ocupado, quando a resposta chega antes do quadro do ocupado), a área dos botões dá lugar a uma
  linha com o `SsSuccessCheck` (20 px, cor de sucesso) e a frase (`result` ou "Feito", em
  `successText`). O ✓ monta carregando (o arco da v1.92.0, na cor da marca) e no quadro seguinte o arco fecha e o ✓ se
  desenha: não há quadro sem indicador entre o carregando do botão e o do ✓. Vibração de sucesso uma vez, na conclusão;
  sem som. A troca dos botões (até três linhas) pela linha do resultado anima a altura (`AnimatedSize`,
  `SsMotion.medium`/`standard`): o cartão não pula.
- O cartão que **já abre** confirmado (lido da API, resolvido em outro canal, lista recarregada) mostra o ✓ parado,
  sem animar e sem vibrar. É o mesmo desenho do fim da animação.
- Cancelado, Não deu certo, Venceu e Substituído ficam só com a frase. O pendente que volta do erro (sem rede) segue
  sem ✓; o "Tentar de novo" que dá certo desenha o ✓ normalmente.
- Reduzir movimento: o ✓ aparece pronto e a troca é imediata (ainda vibra). Leitor de tela: "Carregando" no botão
  ocupado e depois a frase, uma vez (região viva); o ✓ fica fora da semântica.
- `SsSuccessCheck(done: true)`, parâmetro novo: o ✓ já desenhado, parado, sem animar, sem vibrar, sem som e sem
  `onDone` (vale mais que `play:` e `loading:`); não é região viva.
- **Lacuna no web:** o `Ss::ChatActionComponent` ainda não tem o ✓ (lá o Confirmar é um `button_to` que recarrega a
  página, outra passagem); fica para a parte da #358 que levar o check ao web.

```dart
SsChatActionCard(title: 'Criar pedido', state: estado, busy: ocupado, successCheck: true, onConfirm: confirmar)
const SsSuccessCheck(size: 20, done: true)
```

Testes: `flutter/test/v11050_test.dart`. Catálogo: seção `ss-chat-action-success` (confirmando, confirmado e o que já
abre confirmado).

## v1.104.0: arrastar com ações na tabela em cartão (Ss::DataTableComponent#actions(swipe: true))

Pedido de minhasuite/issues#359 (adoção do arrastar da v1.85.0 nos lançamentos do Financeiro): o `ss-row-swipe` saía
sem fazer nada dentro de `tr`, e as listas grandes do web são `Ss::DataTableComponent`. **Só acréscimo**: sem `swipe:`
o HTML da tabela é o mesmo, byte a byte; o `Ss::RowActionsComponent(swipe: true)` da v1.85.0 não muda.

- **Uso:** `t.actions(swipe: true) { |row| … }`. A célula das ações ganha `.is-swipe` e o Stimulus `ss-row-swipe`, que
  liga no `tr` só quando a tabela está em cartão (celular, abaixo de 640 px, sem `stack: false`) **e** no toque
  (`(hover: none), (pointer: coarse)`). Na tabela larga (tablet com toque, computador) e com o mouse nada muda: as ações
  ficam como hoje (à vista no toque, no hover do mouse).
- **No gesto** valem as regras da v1.85.0: arrastar para a esquerda desloca o cartão e mostra as ações como botões de
  ícone + rótulo (80 px cada); da metade em diante fica aberta, antes volta; passar do limite é elástico e não aciona;
  uma aberta por página; tocar fora, rolar ou abrir outra fecha; o arraste vertical rola (`pan-y`); Tab num botão
  abre; Reduzir movimento abre direto. **Tocar no cartão aberto só fecha**: o click não chega ao `tr` (nem ao
  `row_href:` nem a um `click->…` do produto). Fechado, o toque no cartão clica como antes. A célula sai do fluxo
  (`display: contents`) e as ações ficam presas ao `tr`.
- **Botões de largura igual** também quando um link direto (o lápis) divide a faixa com um form (o Remover): na
  v1.85.0 o link pegava a faixa toda e o form ficava com zero.
- **O toque num botão da linha aberta aciona e fecha a linha** (depois do submit ou da visita), como no app; vale
  também para as listas da v1.85.0. O botão do menu (`popovertarget`) e o que está dentro do balão não fecham.
- **O que aparece no gesto** (classes nos filhos do bloco; servem também no `Ss::RowActionsComponent(swipe: true)`):
  `.ss-row-swipe-only` só aparece com o gesto (ex. o Remover que, no mouse, mora no menu ⋮) e
  `.ss-row-swipe-hide` some com ele (o ⋮ que o gesto já cobre). O controller conta só os botões que aparecem
  (`--ss-swipe-n`). Rótulo e ícone só do gesto: `.ss-row-swipe-label` (com `aria-hidden`, o nome acessível segue o
  `aria-label` do botão de ícone) e `.ss-row-swipe-icon`.
- **Menu ⋮ como botão do gesto:** um `Ss::PopoverComponent` dentro das ações vira botão (na cor da marca, com o
  `.ss-row-swipe-label` que vier no `trigger:`) e o balão abre por cima de tudo (Popover API), sem o corte da faixa.

  ```erb
  <% tb.actions(swipe: true) do |t| %>
    <%= render Ss::IconButtonComponent.new(icon: "pencil", label: "Editar", href: edit_path(t), size: :sm) do %>
      <span class="ss-row-swipe-label" aria-hidden="true">Editar</span><% end %>
    <%= form_with url: item_path(t), method: :delete, class: "ss-row-swipe-only" do %>
      <button type="submit" class="ss-btn ss-btn-danger ss-btn-sm"><%= ss_icon("trash", size: nil, css: "ss-row-swipe-icon") %>Remover</button>
    <% end %>
    <%= tag.span(class: ("ss-row-swipe-hide" unless t.recorrente?)) do %><%= render Ss::PopoverComponent.new(…) %><% end %>
  <% end %>
  ```
- `Ss::IconButtonComponent` aceita bloco, que entra depois do ícone (o `.ss-row-swipe-label` acima); sem bloco, o
  HTML de antes.
- CSS em `v11040_row_swipe_table_web.css`; o resto é o `v1850_row_swipe_web.css`. App sem mudança (o par segue o
  `SsListItem(swipeEndActions:)` da v1.85.0). Testes: `rails/sample/test/components/v1_104_0_web_test.rb` e
  `rails/sample/test/js/ss_row_swipe_table_check.mjs` (Chromium com toque e o Stimulus; comando no arquivo).
  Catálogo: estados `v11040-tabela-fechada` e `v11040-tabela-aberta` em `ss-row-actions-swipe`.
## v1.103.0: o título que se decifra na entrada e no onboarding (scramble_title ↔ scrambleTitle/scrambleTitles)

Pedido de minhasuite/issues#354 (parte 2 da #336). **Acréscimo que muda o comportamento onde já usa** (como a v1.86.0):
ao subir a tag, o título da tela de entrada e do onboarding do app passam a se decifrar sozinhos. A API não quebra; os
parâmetros novos são opcionais.

- **Modo que herda a fonte** do texto que se decifra: `SsScrambleText(texto, mono: false, textAlign:)` ↔
  `Ss::ScrambleTextComponent(text:, mono: false)` (classe `.ss-scramble--inherit`). Sem DM Mono e sem largura em `ch`:
  o texto fica na fonte, no tamanho e na cor de quem está em volta (o título na fonte de exibição). A reserva é o
  próprio texto final: no app, a frase medida na mesma fonte e largura dá o tamanho, e a camada animada quebra nas
  mesmas linhas da frase final; no web, o texto final fica intacto no fluxo, só transparente, e uma camada fora do
  fluxo (`.ss-scramble-layer`, só durante a animação) desenha cada letra, resolvida ou sorteada, na caixa dela. Nada pula, não aparece linha a mais e a altura não muda do 1º quadro
  ao fim. `textAlign:` (app) alinha o título centralizado. `mono: true` continua o padrão: quem usa a v1.89.0 não muda.
- **Tela de entrada**, ligada por padrão no web: `Ss::AuthLayoutComponent(scramble_title: true)` nas 4 variantes (`:sheet`,
  `:wall`, `:pad`, `:cartaz`) ↔ `SsAuthLayout(scrambleTitle: true)`, `SsAuthLayout.folhinha(scrambleTitle:)` e
  `SsAuthLayout.cartaz(scrambleTitle:)`. O `h1.ss-auth-title` continua `h1` com a classe e leva dentro o
  `Ss::ScrambleTextComponent(mono: false, once: true)`; no app o título continua `Semantics(header: true)` com um rótulo
  só, o texto final. Toca **uma vez** ao abrir: no app não repete ao reconstruir com o mesmo título (senha errada); no
  web, `once: true` marca o envio do formulário e o 422 do login com erro mostra o título pronto. Não mexe no foco do
  e-mail nem no envio; a queda da folhinha da `:wall` (`motion: true`) segue igual. `scramble_title: false` /
  `scrambleTitle: false` devolvem o título de antes (o HTML e o widget de antes). **v1.120.0:** no Flutter o padrão passou a
  `scrambleTitle: false` nos três construtores (o título pronto no 1º quadro, minhasuite/issues#428); quem quer a
  animação passa `true`. O web (`Ss::AuthLayoutComponent`) fica como está.
- **Onboarding do app:** `SsOnboarding(scrambleTitles: true)`: a página inicial se decifra ao abrir e cada outra quando
  fica atual (`onPageChanged`) pela **primeira** vez; voltar a uma página já vista mostra o título pronto. Não atrasa o
  Continuar/Começar, o Pular nem o deslize; fonte 24/w800, cor e `header: true` de antes.
- **Onboarding do web:** o `.ss-onboarding` é só CSS e o HTML é do produto; para o mesmo efeito, ponha o título com o
  modo que herda a fonte e `tag: :h2` (pega o `.ss-onboarding h2`):

```erb
<div class="ss-onboarding">
  …
  <%= render Ss::ScrambleTextComponent.new(text: "Venda na rua, mesmo sem sinal", mono: false, tag: :h2) %>
  <p>O pedido fica na fila e sobe quando a conexão voltar.</p>
  …
</div>
```

- **Reduzir movimento** (`MediaQuery.disableAnimations`, pelo `reduceMotion(context)`, ↔ `prefers-reduced-motion`): o
  título aparece pronto. Sem JS ou antes dele, o HTML já traz o título (`.ss-sr` para o leitor de tela e a camada
  `aria-hidden` com o texto final); no cache do Turbo fica o texto final.

```dart
SsAuthLayout.folhinha(product: 'Meu Gestor', title: 'Entrar', scrambleTitle: true, children: [...]) // se decifra
SsAuthLayout.cartaz(product: 'Minhas Vendas', title: 'Entrar', ...)  // v1.120.0: pronto (o padrão é false)
SsOnboarding(pages: pages, onDone: feito, scrambleTitles: true)
SsScrambleText('Entrar', mono: false, textAlign: TextAlign.center, style: AppTheme.display(context))
```

```erb
<%= render Ss::AuthLayoutComponent.new(product: "Meu Gestor", title: "Entrar") { … } %>      <%# se decifra %>
<%= render Ss::AuthLayoutComponent.new(product: "Meu Gestor", title: "Entrar", scramble_title: false) { … } %>
```

Testes: `flutter/test/v11030_test.dart` e `rails/sample/test/components/v1_103_0_web_test.rb`. Catálogo: seção
`ss-scramble-title` (web: as 4 variantes e o onboarding, no meio e pronto) e `ss-scramble-title` (Flutter: entrada nos
três construtores e o onboarding). O site (minhasuite-site) tem uma cópia em JS puro do mesmo comportamento
(`site/decifra.js`), sem a gem.

## v1.102.0: botão de curtir com coração de líquido (SsLikeButton ↔ Ss::LikeButtonComponent)

Pedido de minhasuite/issues#353. **Minor, sem quebra:** peça nova nos dois lados, nada muda nas que já existem. O botão
de curtir/favoritar: ao marcar, o coração enche de baixo para cima como líquido, com a borda ondulada andando de lado
(~700 ms, `easeInOutCubic` ↔ `cubic-bezier(.65, 0, .35, 1)`), e termina com um pulo leve (1,0 → 1,15 → 1,0, ~200 ms);
ao desmarcar esvazia de cima para baixo, sem pulo. Trocar no meio volta do ponto em que está, sem salto. Só o pulo: o
estouro de risquinhos continua sendo o `SsBurst`/`Ss::BurstComponent`, que o produto põe em volta se quiser. Reduzir
movimento (`MediaQuery.disableAnimations` / `prefers-reduced-motion`): cheio ou vazio na hora, sem onda e sem pulo, no
mesmo estado final. Desabilitado também não anima. Quem guarda o estado (e um contador, se houver) é o produto.

```dart
SsLikeButton(
  value: produto.favorito,
  onChanged: (v) => ref.read(favoritos.notifier).marcar(produto.id, v), // null = desabilitado
  label: 'Favoritar produto', // padrão SsStrings.likeLabel: Curtir / Like / Me gusta
  // size: 24 (o alvo de toque é no mínimo 48), color: (padrão SsColors.heart)
)
```

```erb
<%= render Ss::LikeButtonComponent.new(checked: produto.favorito?, label: "Favoritar produto") %>
<%# Num form: o hidden "1"/"0" com o name, que o controller mantém %>
<%= render Ss::LikeButtonComponent.new(checked: false, name: "produto[favorito]") %>
<%# Também: size: 24, disabled: true, color: "var(--accent)" %>
```

- **Web:** `<button type="button" aria-pressed="true|false">` com o coração em SVG inline (o mesmo path e o mesmo
  viewBox 24 do Flutter) e a onda `aria-hidden`. A cada troca o controller `ss-like-button` dispara o evento
  **`ss:like-change`** no botão, com `detail: { checked }` (borbulha; use em JS/Turbo:
  `data-action="ss:like-change->favorito#salvar"`), e, com `name:`, mantém o `<input type="hidden">` em `"1"`/`"0"`.
  O nível do líquido é a variável `--ss-like-level` (0..1, `@property` com transição), então
  `style="--ss-like-level: .5"` fixa o meio (o catálogo usa). CSS em `v11020_like_web.css`.
- **Acessível nos dois:** rótulo fixo (`label:`; padrão `componentes_ui.like_button.label` ↔ `SsStrings.likeLabel`,
  "Curtir"/"Like"/"Me gusta"), sem trocar para "Descurtir": o estado vai no `aria-pressed` ↔ `Semantics(toggled:)`
  (trocar o rótulo faria o leitor anunciar em dobro). Teclado (Enter/Espaço) e foco visível; alvo de 48.
- **Cor: token novo do coração.** `AppColors.heartLight`/`heartDark` ↔ `SsColors.heart` no app e `--ss-heart` no CSS
  (claro `#e11d48`, escuro e OLED `#f43f5e`): um vermelho próprio, porque o `danger` é só erro e exclusão e as
  `series` não têm vermelho. ≥ 3:1 sobre a superfície e a página no claro, no escuro e no OLED. `color:` sobrescreve;
  o contorno vazio é o `muted`; desabilitado com opacidade reduzida.
- **App:** desenho por `CustomPainter` com recorte no path do coração, num `RepaintBoundary`; o ticker só roda
  durante a troca (nada em loop parado), então pode ir em lista longa.

**Catálogo:** `ss-like-button` em `flutter/test/catalogo_v11020.dart` (vazio, cheio, meio do enchimento, desabilitado,
tamanhos, OLED e OLED no meio) e no web (`rails/catalogo/index.html`, gerado por `rails/sample/script/catalogo_v11020.rb`,
com o meio pelo `--ss-like-level`); vitrine do sample em Acabamento › Movimento. Testes: `flutter/test/v11020_test.dart`
e `rails/sample/test/components/v1_102_0_web_test.rb`. Usar o botão nos produtos (favoritar produto no Minhas Vendas,
aparelhos e cenas favoritos no Minha Automação) é a parte 2, no produto.

## v1.101.0: busca que abre a partir da lupa (SsSearchField(collapsible:) ↔ Ss::FilterInputComponent(collapsible:))

Pedido de minhasuite/issues#351. **Minor, sem quebra:** `collapsible:` é opcional e desligado por padrão; sem ele o
`SsSearchField` e o `Ss::FilterInputComponent` ficam iguais aos de antes (no web, o HTML byte a byte). É para a busca
**secundária** (ao lado das ações, onde o campo sempre aberto ocupa espaço); a busca principal de uma lista e a barra de
filtros (`Ss::FilterBarComponent`) continuam sempre abertas. Adotar nas telas é a parte 2, em cada produto.

Fechada, aparece só a lupa, num quadrado da altura do campo (nas três densidades). Ao tocar (ou Enter/Espaço com o foco
nela), a caixa se alarga até a largura que o pai dá, já com o cursor (e o teclado, no app). Volta a ser só a lupa quando
perde o foco com o campo vazio; com texto, fica aberta. Cresce para o lado oposto ao do encaixe: padrão lupa no fim,
crescendo para o início (o RTL segue a direção). A altura não muda, então a linha não pula. Cores e anel de foco são os
do campo de sempre, sem cor nova.

- **Flutter:** `SsSearchField(collapsible: true, collapsedAlignment: AlignmentDirectional.centerEnd)`. A largura anima
  com `SsMotion.medium` e `SsMotion.standard` até a largura do `LayoutBuilder`; numa `Row` sem `Expanded` (largura sem
  limite), até `SsSearchField.collapsibleMaxWidth` (320). Toque na lupa leva o foco ao `TextField`; o ✕ limpa e mantém
  o foco (não fecha); o `suffix` só aparece aberta; começa aberta com texto no `controller` ou `autofocus: true`. Fechada,
  a lupa é botão para o leitor de tela (`SsStrings.search`, "Buscar") e o campo sai do Tab.
- **Web:** `Ss::FilterInputComponent(collapsible: true, align: :end)` (`:start` encaixa no início). A lupa vira
  `<button type="button">` com `aria-label` (o `label:`), `aria-controls` (o campo) e `aria-expanded`; o Stimulus novo
  `ss-search-toggle` abre e fecha (o `ss-filter` não muda e filtra como antes). **Esc em dois tempos:** com texto, limpa
  (o `ss-filter#clear` de sempre) e fica aberta; vazia, fecha e devolve o foco à lupa. Sair do foco com o campo vazio
  fecha; com `value:` nasce aberta. CSS em `v11010_busca_lupa_web.css` (transição de `inline-size`, propriedades
  lógicas). A caixa tem `inline-size: 100%` aberta: ponha-a numa célula que cresce (ex.: `flex: 1`) ao lado do título
  ou das ações.
- **Reduzir movimento** (`MediaQuery.disableAnimations` / `prefers-reduced-motion` ou `.ss-reduce-motion`): abre e
  fecha direto, sem animação; o foco e o fechar vazia funcionam igual.

**Paridade:** sem par novo; o `SsSearchField` ganhou o `js:ss-search-toggle` no `paridade.yml`.

**Catálogo:** `ss-search-field-lupa` (`flutter/test/catalogo_v11010.dart`) e `ss-filter-input-lupa`
(`rails/sample/script/catalogo_v11010.rb` em `rails/catalogo/index.html`): fechada, aberta vazia com o cursor, com
texto, lupa no início e as densidades compacta e confortável. Testes: `flutter/test/v11010_test.dart` e
`rails/sample/test/components/v1_101_0_web_test.rb`.

## v1.100.0: o balão de valor do slider (SsSlider(showBubble:) ↔ Ss::RangeComponent(bubble:))

Pedido de minhasuite/issues#352. **Minor, sem quebra:** nenhuma assinatura muda. O balão com o valor fica igual nas duas
pontas: tem a setinha apontando para o seletor, segue o polegar arrastando, aparece também com o foco do teclado e some
ao soltar ou ao perder o foco. No mínimo e no máximo ele não sai da borda: o corpo é empurrado para dentro da largura do
slider e a setinha continua no centro do seletor, com o texto inteiro (sem reticências, mesmo "6500 K"). Reduzir
movimento (`MediaQuery.disableAnimations` / `prefers-reduced-motion`): aparece e some direto, sem a mola.

- **App, `SsSlider`:** a setinha (5 px, na cor do corpo: a cor do tom na trilha lisa e `ink` no gradiente, como antes)
  fica fora da semântica e não recebe toque. O balão abre com `_drag || foco` (Tab, ou um `FocusNode` pedido) e a
  escala nasce da ponta da setinha. Saiu o limite fixo de 64 de largura: o balão mede o texto e cabe na largura do
  slider. Com `showValue`, a linha de cima inteira (rótulo e valor) apaga enquanto o balão está aberto, só na
  opacidade e sem mudar a altura: perto das pontas o balão ficaria por cima dela. `showBubble` continua **ligado por padrão**; só na linha (na variante `fill` o valor já vem escrito na barra).
- **Web, `Ss::RangeComponent(bubble: true)`:** o `.ss-range-bubble` passa a morar numa faixa
  `span.ss-range-bubble-lane` (a largura do slider, `container-type: inline-size`, `aria-hidden`), e o CSS calcula o
  empurrão das pontas (`--ss-bub-x`, `--ss-bub-tx` com `100cqw`), sem JS. Já abria com `:focus-visible`. Com o balão aberto, o
  `.ss-range-head` inteiro (rótulo e valor) apaga, como no app. **`bubble:`
  continua desligado por padrão** (opt-in), ao contrário do `showBubble: true` do app: ligar aqui mudaria os ranges que os
  produtos já têm ao subir a tag. Sem `bubble:` a marcação é a de antes (a da v0.9 com `plain?`, inclusive). Quem
  procurava `.ss-range-track > .ss-range-bubble` passa a achar `.ss-range-track .ss-range-bubble`.

**Catálogo:** `ss-slider` (`flutter/test/catalogo_v10_controles.dart`) ganha os estados `bolha` (no meio), `bolha-max`
(6500 K no máximo) e `bolha-min` (0%), abertos pelo foco; no web (`rails/catalogo/index.html`, seção `ss-range-v10`), o
estado `bolha` passa à faixa nova e ganha `bolha-max` e `bolha-min`. Testes: `flutter/test/v10_controles_test.dart`
(foco abre e fecha, `showBubble: false`, setinha no seletor, nas duas pontas com foco e com arrasto dentro do slider,
Reduzir movimento num quadro) e `rails/sample/test/components/v1_100_0_web_test.rb` (marcação, CSS das pontas e o bloco
`prefers-reduced-motion` que zera a transição). Adotar o `SsSlider` e o balão no Minha Automação é a parte 2, no produto.

## v1.99.0: menu e balão que nascem do botão (SsOverflowMenu/SsPopover ↔ .ss-menu/.ss-popover)

Pedido de minhasuite/issues#350. **Minor, sem quebra:** nenhuma assinatura muda (`SsOverflowMenu`, `SsMenuAction`,
`SsMenuActionRow`, `SsPopover`, `showSsPopover`, `SsPopoverPlacement`, `SsContextMenu`, `Ss::PopoverComponent`,
`Ss::MenuButtonComponent`) e o markup do `.ss-menu` e do `.ss-popover` é o mesmo: o produto ganha a animação só subindo
a tag. Adotar o menu nas telas que ainda têm menu próprio é a parte 2, em cada produto.

O menu ⋮/+ e o balão **saem do botão**: abrem crescendo a partir do centro dele (escala 0,2 → 1 com a mola e o fade
junto, para o texto nunca aparecer pequeno e opaco) e, ao fechar, encolhem de volta para ele e somem. Reduzir movimento
(`MediaQuery.disableAnimations` / `prefers-reduced-motion`): aparecem e somem direto.

- **App, `SsOverflowMenu`:** a rota própria no lugar do `PopupMenuButton` (que não deixa escolher a origem da animação).
  Abre embaixo do botão (alinhado pelo começo ou, na metade direita da tela, pelo fim) e, sem espaço embaixo, em cima;
  a origem segue o centro do ⋮, do + (`icon:`) ou do `child:`. Fecha na escolha, no toque fora, no voltar do Android e
  no Esc, sempre animando. Iguais: cascata das linhas (`SsRouteStagger`), `SsHaptics.tick` ao abrir, uma ação só vira o
  ícone dela, folha de ação no iOS, tooltip do botão, linhas como botões no leitor de tela (Tab/setas, Enter), altura
  `SsDensity.target(controlHeight)`, largura de 112 a 280. Teste de produto que procurava `PopupMenuButton`/
  `PopupMenuItem` dentro do menu passa a achar o texto da ação (`find.text`), que já era o caminho comum.
- **App, `SsPopover`/`showSsPopover`:** nasce da ponta da seta (o centro do botão, na borda de cima ou de baixo) e volta
  para ela em todo fechamento (toque fora, voltar, Esc, `SsPopover.close`).
- **Web, `.ss-menu`:** `v1990_menu_nasce_web.css`. A origem é o centro do `summary` (à direita no padrão e no `.is-end`,
  à esquerda no `.ss-fb-add` e no `.ss-menu-btn` sem `.is-end`, pelo `--ss-menu-start`), com o `--ss-menu-dx` do
  `Ss::MenuButtonComponent`; o `ss-menu` mede e põe a origem exata (`--ss-menu-ox/-oy`). A saída anima também no
  `<details class="ss-menu">` sem controller que o produto fecha com `removeAttribute("open")`: o `::details-content`
  segura o conteúdo com `content-visibility` em `allow-discrete`. Navegador sem `::details-content` fecha direto.
  Nada espera `animationend`: o menu não fica aberto nem fecha duas vezes; a cópia do cache do Turbo sai fechada.
- **Web, `.ss-popover`:** origem no centro do botão (`--ss-pop-ox/-oy`), que o `ss-popover` estima no `beforetoggle` e
  mede ao abrir, com CSS anchor (desfazendo a escala da entrada) e no fallback `fixed`, também virado para cima. Sino,
  novidades e ajuda (`NotificationBell`, `WhatsNew`, `HelpMenu`) abrem no mesmo lugar e com a cascata das novidades.

**Catálogo:** `ss-overflow-menu-nasce` (`flutter/test/catalogo_v1990.dart`: o menu do vídeo, Renomear, Duplicar,
Mover para…, Apagar em vermelho, no ⋮ e no +, para baixo e para cima, e no meio da entrada) e, no web
(`rails/catalogo/index.html`), os estados `v199-*` do `.ss-menu` (⋮, + e no meio da entrada; o `.ss-menu` só abre para
baixo) e do `.ss-popover` (`bottom-start` e `top-start`). Testes: `flutter/test/v1990_test.dart` (origem no botão e na
seta, abrindo para baixo e para cima; fechar animado por toque fora e Esc; sem movimento pronto no 1º quadro; teclado)
e `rails/sample/test/components/v1_99_0_web_test.rb`.

## v1.98.0: o número do KPI gira do zero com desfoque ao entrar (KpiCardComponent(roll_in:) e KpiStripComponent(roll_in:) ↔ SsKpiCard e SsOdometer(rollIn:))

Pedido de minhasuite/issues#355 (parte 3, Meu Gestor: minhasuite/meu-gestor#243). **Minor, sem quebra:** `roll_in:` é
opcional e desligado por padrão; sem ele o HTML fica igual ao de antes.

No app o `SsKpiCard` já parte do zero ao entrar e o `SsOdometer(rollIn: true)` gira com o desfoque da v1.86.0. No web o
`Ss::KpiCardComponent` só girava quando o valor mudava (morph do Turbo), o que sem recarregar não acontece, e a
`Ss::KpiStripComponent` contava pelo `Ss::CountUpComponent` (sem desfoque) ou deixava parado o texto que não é número puro.

- **`Ss::KpiCardComponent.new(..., roll_in: true)`**: com `animate: true` (o padrão), o valor é o
  `Ss::OdometerComponent(roll_in: true)`, que gira do zero até o número quando o card aparece na tela, com o desfoque do
  giro. `animate: false` vence (texto parado). Valor sem dígito ("—") continua texto parado.
- **`Ss::KpiStripComponent.new(items:, roll_in: true)`** e **`item[:roll_in]`** (o do item vale mais que o do
  componente): todo valor com dígito vira `Ss::OdometerComponent(text: value, size: "1em", cents: money, roll_in: true)`
  dentro do `.ss-kpi-value`, no lugar do CountUp, inclusive o texto que o CountUp deixava parado ("5 dias", "14h",
  "3/5"): só os dígitos giram, o resto fica parado. `roll_in` vale mais que `count:` (`count: false` com `roll_in: true`
  gira). Sem `roll_in`, nada muda: CountUp, ou texto parado com `count: false`.
- **Parado, igual ao de antes:** o número fica no mesmo tamanho (`1em` do `.ss-kpi-value`/`.ss-kpi-card-value`), peso
  500 (`.num`) e cor (`--ink`, ou o `value_tone:`) no claro e no escuro, nítido (o desfoque é só durante o giro).
- **Leitor de tela:** lê o valor final (`.ss-sr` do odômetro), nunca os dígitos do rolo.
- **Reduzir movimento** (`prefers-reduced-motion` ou `.ss-reduce-motion`): o valor aparece direto, sem giro e sem
  desfoque (o `ss-odometer` já fazia).
- A cascata do `ss-in-view` continua: o card entra subindo e o número gira quando ele aparece.

**Paridade:** sem par novo. O par no Flutter é o `SsKpiCard` (já parte do zero ao entrar) e o `SsOdometer(rollIn:)`; o
Flutter não muda nesta versão (só a versão do pacote sobe).

**Catálogo:** a seção `ss-kpi-odometer` e a `ss-kpis` ganharam o comportamento do `roll_in:`.

## v1.97.0: botão que vira barra (SsMorphButton(variant:) ↔ Ss::MorphButtonComponent(variant:))

Pedido de minhasuite/issues#349. **Minor, sem quebra:** `variant:` é opcional e o padrão continua o anel; sem ele, o
desenho, o tamanho, os textos e o markup de antes não mudam. Nenhum produto usa o morph hoje: adotar a barra nas telas
(importação e Integrador no Vendas, extrato e fatura no Financeiro, atualizar e backup na Automação, exportações no
Gestor) é a parte 2, em cada produto.

A variante barra: ao tocar, a pílula encolhe **na altura** até uma barra fina (5 px) na largura toda (no web com
`block: false`, na largura medida do botão), o texto e o ícone somem e a barra enche da esquerda na cor da marca
(`c.accent` / `var(--accent)`) sobre o trilho `accentSoft` / `var(--accent-soft)`. Com progresso real ela segue o valor
(Flutter `progress:`; web `ss-morph:progress { value }`, `direct-upload:progress` ou `el.ssMorph.progress(v)`); sem
ele, uma faixa de 35% corre (uma animação só, que existe só enquanto roda). No fim a barra volta a ser botão:
**verde com "Pronto" e o ✓ que se desenha** (o `SsSuccessCheck` / `Ss::SuccessCheckComponent.mark`), com a vibração de
sucesso e o gancho `sound:` de sempre, ou **vermelho com ✗ e "Não deu certo"**, com a vibração de erro; volta ao rótulo
em 1,6 s. O bloco guarda a altura do botão o tempo todo (o layout em volta não pula) e o alvo de toque continua 48
(`SsTapTarget`) / 44px.

```dart
SsMorphButton(
  label: 'Importar planilha',
  icon: Icons.upload_file_rounded,
  variant: SsMorphVariant.bar,       // padrão SsMorphVariant.ring
  progress: envio.progresso,         // ValueListenable<double> 0..1; nulo: a faixa corre
  doneLabel: 'Importado',            // padrão SsStrings.done ("Pronto")
  failedLabel: 'Arquivo inválido',   // padrão SsStrings.failedShort ("Não deu certo")
  onPressed: importar,               // lançou erro = vermelho com ✗
)
```

```erb
<%= form_with model: @importacao do |f| %>
  <%= f.file_field :arquivo, direct_upload: true %>
  <%= render Ss::MorphButtonComponent.new(label: "Importar planilha", icon: "arrow-up-tray", variant: :bar) %>
<% end %>

<%# Sem formulário: o app ouve "ss-morph:run" e segura com detail.waitUntil(promise); %>
<%# el.ssMorph.progress(v) / .succeed() / .fail() também valem. %>
<%= render Ss::MorphButtonComponent.new(label: "Gerar backup", type: :button, variant: :bar, block: false,
                                        done_label: "Backup pronto", failed_label: "Sem espaço") %>
```

**Barra ou anel?** Barra para **operação longa com progresso**, em que vale ver quanto falta: importação,
sincronização, backup, exportação. Anel (o padrão) para **envio curto**: salvar, enviar, confirmar.

- **Textos:** `SsStrings.done` ("Pronto"/"Done"/"Listo", já existia) e o novo `SsStrings.failedShort` ("Não deu
  certo"/"Didn't work"/"No funcionó", opcional no construtor, com o padrão em pt). No web, as chaves novas
  `componentes_ui.morph_button.done_short` e `failed_short` em pt-BR, en e es; o botão leva
  `data-ss-morph-done-short-value` e `data-ss-morph-failed-short-value` (o JS pode trocar antes do fim).
- **Contraste AA no claro, escuro e OLED.** O branco sobre o verde de sucesso não passava 4,5:1 (`#22C483` no app,
  `#4fd39b` no escuro do web). No app, o fundo do fim da barra é o verde e o vermelho da suíte escurecidos até o branco
  passar 4,5:1 (`ssUntilContrast(AppColors.success, AppColors.scrim, [AppColors.onDark], 4.5)`: `#167F55` 5,0:1 e `#BE4C5B`
  4,8:1, o mesmo no claro, escuro e OLED). No web, o texto vai em `var(--surface)`: branco no claro (5,4:1 e 5,8:1) e escuro no escuro e no
  OLED (9,5:1 no verde e 7,8:1 no vermelho). O anel não muda.
- **Leitor de tela:** os mesmos textos e região viva do anel ("Importar planilha: carregando", "concluído",
  "falhou"); enquanto roda, `aria-busy` e `aria-disabled` no web e sem toque no app. Clique ou toque em
  carregando, pronto ou erro é ignorado.
- **Reduzir movimento** (`MediaQuery.disableAnimations` / `prefers-reduced-motion` / `.ss-reduce-motion`): troca de
  estado sem animar a altura; o indeterminado vira meia barra parada e o ✓ aparece pronto.
- **Markup novo (só com `variant: :bar`):** `.ss-morph-wrap.is-bar > button.ss-morph.is-bar[data-variant=bar]` com
  `.ss-morph-idle`, `.ss-morph-track > .ss-morph-fill`, `.ss-morph-done` (✓ `.ss-morph-bar-ok` + texto) e
  `.ss-morph-fail` (✗ + texto); CSS em `v1970_morph_barra_web.css` (só seletores `.is-bar`).
- **Catálogo:** `ss-morph-button-barra` no Flutter (`test/catalogo_v09_b.dart`, categoria Movimento na vitrine) e
  `ss-morph-barra` no web (`rails/catalogo/index.html`, gerado por `rails/sample/script/catalogo_v1970.rb`): ocioso,
  rodando (60%), rodando sem progresso, pronto e erro. Demo viva na vitrine `pecas_v190_paridade` ("Botão que vira
  barra").

## v1.96.0: o destaque do seletor de abas desliza em todos os casos (Ss::SegmentedComponent e a barra de baixo ↔ SsSegmented e SsNavBar)

Pedido de minhasuite/issues#347. **Minor, sem quebra:** `key:` é opcional e a chamada do produto não muda. A animação
chega quando o produto subir a tag, sem mexer na tela. (A issue falava da 1.83.0, já tomada; a 1.94.0 ficou com a
issues#343 e a 1.95.0 com a issues#348, então esta é a 1.96.0.)

No app o `SsSegmented` e o `SsNavBar` já animavam. No web a pílula do `.ss-seg` só deslizava pelo CSS (`::before` com
`:has`) quando o JS trocava o aria na própria página; com link (Dia/Semana/Mês recarrega pelo Turbo), com 5 ou mais
itens e no `.is-scroll` ela pulava, e a barra de baixo (`.ss-shell-tabbar`) nem tinha destaque que se move.

- **`Ss::SegmentedComponent` liga o `ss-indicator` sozinho** (kind `pill`, selector `:scope > a, :scope > button`, só os
  filhos diretos: link ou botão aninhado num `html:` não conta). Se o produto passar `data: { controller: "x" }`, os
  controllers somam (`ss-indicator x`), sem perder nem repetir; um valor `ss_indicator_*_value` que o produto passe
  vence o padrão. O `Ss::ThemeSwitcherComponent` e o `Ss::DensityPickerComponent`, que montam o `.ss-seg` à mão,
  continuam como estão. Item `disabled` não move a pílula.
- **Com links (`href:`), a pílula continua o deslize na página nova:** o componente põe a `key-value` do
  `ss-indicator`, montada do `label:` do grupo e dos labels dos itens (números fora, para a contagem do filtro do
  `Ss::AiInboxComponent` não trocar a chave). O clique move na hora e a página nova continua de onde parou, pelo
  `sessionStorage`, como o menu lateral e a paginação. `key: "periodo"` troca a chave; `key: false` desliga a
  lembrança. Sem `href:` (botões do JS) não há chave: a pílula segue o `aria-pressed`/`aria-selected`.
- **Qualquer quantidade e largura:** com o `ss-indicator` o `::before` sai (`.ss-seg[data-ss-ind]`) e o `.ss-ind`
  acompanha 5 ou mais itens e o `scroll: true`. No `.is-scroll` a pílula anda dentro da faixa que rola e, ao abrir, o
  item atual vem para a vista (`ss-scroll-current`, que agora também acha o `aria-pressed="true"`).
- **Barra de baixo da moldura** (`Ss::AppShellComponent(tabs:)`): a pílula `--accent-soft` de 3.25rem × 1.75rem atrás
  do ícone da aba atual virou o `.ss-ind` (selector `.ss-tab-ico`, ativo `[aria-current=page] .ss-tab-ico`, key
  `shell-tabs`, separada da `shell` do menu lateral) e desliza entre as abas. O `data-controller` soma com o
  `ss-tab-transition` (`"ss-tab-transition ss-indicator"`); na View Transition a barra fica parada e a pílula desliza
  uma vez só. A troca do ícone vazado para o cheio (`ss-tab-ico-in`) continua. O pulo com recorte do `SsNavBar` é do
  app e não veio para o web.
- **Reduzir movimento** (`prefers-reduced-motion` ou `.ss-reduce-motion` no `<html>`): sem transição, sem esticar e
  sem continuar o deslize de outra página; o destaque aparece direto na opção nova. No app o `SsSlidingIndicator` e o
  `SsNavBar` já respeitavam (`MediaQuery.disableAnimations`).
- **Turbo:** no preview do cache (`data-turbo-preview`) o `ss-indicator` não lê nem grava a lembrança, e voltar ou
  avançar reaproveita o `.ss-ind` do snapshot (nunca duas pílulas).

**Visual parado igual.** Segmentado: pílula `var(--surface)` no claro, `color-mix(var(--field) 88%, #fff)` no escuro,
sombra `0 1px 3px`, texto ativo na marca em 800. Barra de baixo: `var(--accent-soft)` atrás do ícone.

**Padrões que mudaram.**

- **`.ss-seg.is-scroll` mudou de pintura:** o fundo e a sombra saem do item atual e vão para a pílula (`.ss-ind`), que
  mantém o desenho de antes (`var(--surface)` + `var(--shadow-card)`, também no escuro, e texto ativo `var(--ink)`).
  Quem estilizava o item atual do `.is-scroll` no produto (fundo, sombra) passa a estilizar `.ss-seg.is-scroll >
  .ss-ind`. Confira os andares do Minha Automação ao subir a tag.
- O `ss-indicator` acha o item clicado pelos itens (o mais de dentro que contém o alvo; se o item é parte do link,
  o clique em qualquer ponto do link vale), não mais pelo `closest(selector)`.
- O `.ss-seg` sem JS continua com o `::before` (até 4 itens), como antes.

App: sem mudança em `lib/` (a conferência não achou defeito: troca no meio da animação continua de onde está, nos
temas claro, escuro e `onDark`, e com `disableAnimations` a pílula já nasce no lugar). Ganhou o teste
(`flutter/test/v1960_test.dart`) e o catálogo.

**Catálogo:** `ss-segmented-desliza` e `ss-nav-bar-desliza` (`flutter/test/catalogo_v1960.dart`, com `SsSegmented` Dia/Semana/Mês/Ano e o
`SsNavBar`) e, no web (`rails/sample/script/catalogo_v1960.rb` em `rails/catalogo/index.html`), `ss-seg` atualizado e
`ss-seg-desliza` com Dia/Semana/Mês/Ano por link, 5 itens, `scroll: true` e a barra de baixo. `paridade.yml` sem par
novo (`SsSegmented` ↔ `Ss::SegmentedComponent` e `SsNavBar` ↔ `Ss::AppShellComponent` já estavam).

## v1.95.0: esqueleto que se revela com varredura (SsSkeletonSwitch(reveal:) ↔ ss-skeleton + .ss-skel-reveal)

Pedido de minhasuite/issues#348. **Muda a troca padrão do esqueleto, sem quebrar a API.** Quando o dado chega, o
conteúdo aparece por uma varredura em gradiente que entra pelo começo da linha (pela esquerda; em RTL, pela direita),
em vez do esmaecimento com a subida curta. `SsMotion.medium`/`--ss-dur-medium` na curva `SsMotion.enter`/
`--ss-ease-enter`; a máscara mexe só na transparência (sem cor fixa: claro, escuro e OLED iguais), com borda suave.

- **Chega sozinha ao subir a tag** onde já há `SsAsyncBody`, `SsSkeletonSwitch` ou `Ss::SkeletonComponent(frame:)`.
  Confira a captura da tela em claro e escuro.
- **App:** `SsSkeletonSwitch(skeletonKey:, reveal:)` e `SsAsyncBody(reveal:)` (que repassa). A varredura só vale quando
  quem sai é o `skeletonKey` (padrão `'carregando'`, a chave do `SsAsyncBody`), para o dado ou o vazio; o esqueleto
  esmaece no mesmo ritmo e sai da semântica (o leitor não o anuncia de novo). Erro → dado, dado → vazio e o mesmo
  estado com dado novo seguem como antes. A máscara é o `SsSweepReveal(progress:)` (o `ShaderMaskLayer` do
  `ShaderMask`, só enquanto o progresso é < 1): no fim o filho pinta direto, sem camada nem máscara, sem trocar de lugar
  na árvore, e continua clicável e com o estado dele.
- **Web:** o frame do `Ss::SkeletonComponent` (Stimulus `ss-skeleton`) põe `.ss-skel-reveal` no conteúdo que chega e a
  cópia do esqueleto (`.ss-skel-ghost.is-sweep`) sai no mesmo ritmo. No fim saem a classe, a cópia e o
  `is-ss-revealing` (no `animationend` do próprio filho e num `setTimeout` de segurança), e a máscara só existe dentro da
  animação. A falha com "Tentar de novo" (v1.41) e a navegação dentro do frame depois da 1ª carga não animam.
- **Turbo Stream solto:** `.ss-skel-reveal` no conteúdo novo faz a mesma varredura e não deixa máscara no fim (mesmo se a
  classe ficar). Quem já usa `.ss-skel-in` continua com o crossfade, sem mudança.
- **Voltar ao crossfade:** `SsAsyncBody(reveal: SsSkeletonReveal.fade)` / `SsSkeletonSwitch(reveal: SsSkeletonReveal.fade)` no app e
  `frame: { id:, src:, data: { ss_skeleton_reveal_value: "fade" } }` no web. O enum se chama `SsSkeletonReveal`
  (`sweep`, `fade`) porque `SsReveal` já é a entrada escalonada da v1.14.
- **Reduzir movimento:** o conteúdo aparece direto nas duas pontas (app: `reduceMotion(context)`; web: `reduced()` ou
  `.ss-reduce-motion` no `<html>`, e o `@media (prefers-reduced-motion: reduce)` tira a animação e a máscara da
  `.ss-skel-reveal`).
- **Fica de fora:** o `SsAsyncSliver` mantém o esmaecimento (o Flutter não tem máscara de sliver; o `SsSliverEntrance`
  segue com o `SliverFadeTransition`), o `SsInlineAsync` continua trocando seco e o `.ss-skel-in` continua crossfade.
  Detalhes em `docs/v19/movimento.md` (seção 5.1).
- **Catálogo e vitrine:** `ss-skeleton-reveal` nos dois catálogos (esqueleto, meio da varredura, dado e Reduzir
  movimento; o do Flutter com "Recarregar") e, na vitrine `movimento_v190`, o cartão com varredura e o com crossfade
  lado a lado, com "Recarregar" dentro do frame.

```dart
SsAsyncBody(value: ref.watch(horta), data: (h) => HortaCard(h)); // varre ao sair do esqueleto
SsAsyncBody(value: ref.watch(horta), data: (h) => HortaCard(h), reveal: SsSkeletonReveal.fade); // o crossfade de antes
SsSkeletonSwitch(stateKey: carregando ? 'carregando' : 'dado', child: carregando ? const SkeletonList() : Lista(l));
```

```erb
<%= render Ss::SkeletonComponent.new(shape: :card, frame: { id: "horta", src: horta_path }) %>
<%= render Ss::SkeletonComponent.new(shape: :card, frame: { id: "horta", src: horta_path, data: { ss_skeleton_reveal_value: "fade" } }) %>
<%# Turbo Stream: %>
<%= turbo_stream.replace "horta" do %><div id="horta" class="ss-skel-reveal">…</div><% end %>
```

## v1.94.0: lista que abre e fecha o espaço (SsAnimatedItem ↔ Ss::AnimatedListComponent + ss-animated-list)

Pedido de minhasuite/issues#343. **Acréscimo; o `SsUndoableRemoval`/`ss-undoable` seguem com a mesma API.** O item
que entra (duplicar, adicionar) abre o espaço e o que sai fecha, com as linhas vizinhas descendo ou subindo junto, sem
precisar do desfazer.

- **App, `SsAnimatedItem`:** fica em volta de cada item do `ListView`/`Column` que o app já usa (não troca a lista).
  `animateIn: true` só no item que acabou de nascer: altura de 0 ao tamanho, opacidade 0 → 1 e escala .94 → 1
  (`SsMotion.medium`, `SsMotion.enter`). Sem a marca o item monta parado (a lista que carrega não anima); a entrada roda
  uma vez por `State` e, com `key`, fica no `PageStorage`: o `ListView.builder` que recicla o item ao rolar não repete.
  `remove()` (pelo `builder: (context, remove)` ou por `GlobalKey<SsAnimatedItemState>`) encolhe sem aviso nem desfazer
  (`SsMotion.exit`) e só no fim chama `onRemoved`, para o app tirar da lista.
- **Web, `Ss::AnimatedListComponent(tag: :ul | :ol | :div | :tbody)`** (ou `data-controller="ss-animated-list"` no
  contêiner): `turbo_stream.append/prepend/before/after` com o alvo na lista fazem o item novo entrar abrindo espaço
  (altura, margem, padding, opacidade e escala .94 → 1, `--ss-dur-medium` e `--ss-ease-enter`); `turbo_stream.remove`
  de um item dela faz ele sair encolhendo (`--ss-ease-exit`) e só então tira do DOM. `replace` e `update` não animam,
  nem o que já estava na página. O ouvinte é um só, no `document` (o `turbo:before-stream-render` nasce no
  `<turbo-stream>`), e só segura o stream cujo alvo é uma lista marcada ou está dentro dela: os outros passam sem atraso.
- **Linha de tabela (`tag: :tbody`):** a altura do `<tr>` não encolhe sozinha; o conteúdo de cada célula vai, só durante
  a animação, para uma `<div>` que encolhe, e a célula anima o padding e a borda. No fim a `<div>` sai e o conteúdo volta
  à célula. A mesma correção vale para o `ss-undoable` com `tag: :tr`, que antes animava só o `height` do `<tr>`.
- **Sem pulo no fim:** pai com `gap` (grid, flex em coluna): o vizinho de baixo anima `margin-top` até −gap (no último
  item, o de cima anima `margin-bottom`), e essa margem sai no mesmo quadro em que o item sai do DOM. Nenhum estilo inline
  sobra no item que fica. Conferido no Chromium e no Firefox (`rails/sample/test/js/ss_animated_list_check.mjs`).
- **Com o `ss-undoable`:** o encolher dele virou o `shrink` do `ss_collapse.js` (comum aos dois). O `remove` que volta
  do servidor depois do commit acha o item já encolhido (`.is-removing`) e tira na hora, sem animar de novo.
- **Reduzir movimento:** app pelo `reduceMotion(context)` (o do sistema e o `MediaQuery` que o app sobrescrever); web pelo
  `prefers-reduced-motion` **ou** `.ss-reduce-motion` no `<html>` (o ajuste da página), no controller novo e no
  `ss-undoable`. O item novo aparece no lugar e o removido some na hora.
- **Foco e leitor de tela:** o item que sai fica fora do Tab e do leitor (`inert` + `aria-hidden`; `IgnorePointer` +
  `ExcludeSemantics` no app) e, se o foco estava nele, vai para o vizinho (o próximo item; no fim, o anterior), nunca
  para o `<body>`. O que entra não pega o foco nem cria região viva: o anúncio fica com o aviso do produto.

```dart
ListView.builder(
  itemCount: itens.length,
  itemBuilder: (context, i) => SsAnimatedItem(
    key: ValueKey(itens[i].id),
    animateIn: novos.contains(itens[i].id),
    onRemoved: () => setState(() => itens.removeAt(i)),
    builder: (context, remove) => SsListItem(title: itens[i].nome, trailing: SsIconButton(icon: Icons.delete_outline, tooltip: 'Excluir', onPressed: remove)),
  ),
)
```

```erb
<%= render Ss::AnimatedListComponent.new(id: "itens", tag: :ul, css: "grid gap-2") do %>
  <% @itens.each do |i| %><%= render "itens/item", item: i %><% end %>
<% end %>
<%# no controller: turbo_stream.after(dom_id(original), partial: "itens/item", locals: { item: copia }) %>
<%#                turbo_stream.remove(dom_id(item)) %>

<table class="ss-table"><thead>…</thead>
  <%= render Ss::AnimatedListComponent.new(id: "linhas", tag: :tbody) do %>…<% end %>
</table>
```

## v1.93.0: botão ímã (SsMagnetic, SsButton(magnetic:) ↔ ss-magnet, Ss::ButtonComponent(magnet:))

Pedido de minhasuite/issues#346. **Acréscimo; nada quebra:** sem `magnetic:`/`magnet:` o botão é o de sempre (HTML
idêntico). (A issue pedia a 1.83.0, que já tinha sido tomada pela pilha de avisos; esta é a próxima minor livre.)

Com o mouse sobre o botão, ele é puxado de leve na direção do cursor, proporcional à distância do centro e no máximo
6 px em cada eixo; o cursor saiu, ele volta ao centro. A área de atração é o próprio botão (nada de área invisível em
volta nem listener no documento). O deslocamento é só desenho: layout, tamanho e área de clique ficam onde estavam.

- **Só com mouse:** no toque e na caneta o botão não anda, e o clique/toque funciona igual, sem atraso nem
  `preventDefault`. Foco pelo teclado não move (o anel de foco segue visível).
- **Reduzir movimento** (sistema, `MediaQuery.disableAnimations` no app; `prefers-reduced-motion` ou
  `.ss-reduce-motion` no `<html>` no web, conferidos a cada movimento): fica parado e funciona normal.
- **Desabilitado ou ocupado** (`onPressed: null`/`loading: true`; `[disabled]`, `aria-disabled="true"`,
  `aria-busy="true"`): parado.
- **Volta:** no app, com a mola (`SsMotion.bounce`); no web, em `--ss-dur-medium` com `--ss-ease-enter`. Enquanto o
  mouse anda, a transição é curta (0,1 s) para seguir sem tremer. No web, `pointerleave`, `pointercancel`, a rolagem da
  página, a janela perder o foco e a aba escondida zeram o ímã.

**Onde usar:** o site e o botão principal da tela de entrada ("Começar →", "Criar conta"), um por tela.
**Onde não usar:** telas de trabalho, listas, formulários e botão de largura toda (`expand: true` ↔ `block: true`):
lá o movimento distrai e, no botão largo, passa da borda do contêiner.

App (`SsMagnetic` envolve qualquer filho; `maxOffset:` padrão 6, `enabled:` padrão true). O `magnetic:` existe no
`SsButton`, `SsButton.ghost` e `SsButton.onGradient` (não no `SsButton.text`) e liga o `SsMagnetic` com
`enabled: onPressed != null && !loading`:

```dart
SsButton(label: 'Começar', trailingIcon: Icons.arrow_forward, expand: false, magnetic: true, onPressed: entrar)
SsMagnetic(child: MeuCartaoDeChamada())
```

No app o deslocamento é `Transform.translate` sem `transformHitTests` (o toque fica no lugar) e o filho mantém o
estado ao ligar e desligar o ímã (o cruzamento do carregando não se perde).

Web: `magnet: true` no `Ss::ButtonComponent` (variantes de `.ss-btn`: primary, outline, ghost, danger, on_grad; em
`:chip`, `:item` e `:bare` é ignorado) junta `ss-magnet` ao `data-controller`, sem perder o de quem chama nem o
`ss-busy` do `busy:`. Em HTML puro (o site), `data-controller="ss-magnet"` no próprio `.ss-btn`:

```erb
<%= render Ss::ButtonComponent.new(label: "Começar", trailing_icon: "arrow-right", href: entrar_path, magnet: true) %>
<%= render Ss::ButtonComponent.new(label: "Ver os planos", variant: :outline, href: planos_path, magnet: true) %>
```

```html
<a class="ss-btn ss-btn-primary" data-controller="ss-magnet" href="/entrar">Começar →</a>
```

O controller põe `--ss-magnet-x`/`--ss-magnet-y` no elemento e o CSS (`v1930_ima_web.css`) aplica no `translate`, a
propriedade de transform independente, que soma com o `scale(.96)` do `:active` sem brigar. Em elemento que não é
`.ss-btn` e já tem `transition` própria, inclua `translate` na lista dele. O `disconnect()` tira todos os listeners e
limpa as variáveis.

**Catálogo:** `ss-magnetic` (`flutter/test/catalogo_v1930.dart`) e `ss-magnet` (`rails/sample/script/catalogo_v1930.rb`
em `rails/catalogo/index.html`), com "Começar →" primário e um secundário, parado e puxado (o deslocamento fixo que o
cursor no canto daria), em claro e escuro. Vitrine: "Botões" (`pecas_v019`), com o ímã ao vivo. `paridade.yml`:
`SsMagnetic: "js:ss-magnet"`.

## v1.92.0: carregando que vira check (SsSuccessCheck(loading:) ↔ Ss::SuccessCheckComponent(loading:))

Pedido de minhasuite/issues#341. **Minor, API compatível:** sem os parâmetros novos o check é o mesmo; o fim do
`SsMorphButton` ↔ `Ss::MorphButtonComponent` muda para quem subir a tag (o anel não some mais num fade).

- **Carregando:** um arco gira no lugar do círculo, com a mesma cor, o mesmo traço e o mesmo raio do círculo final.
  `progress:` (0 a 1) deixa o arco determinado, sobre um trilho apagado. Enquanto carrega não vibra, não toca som e
  não chama `onDone`; o leitor de tela ouve "Carregando" (`SsStrings.loading` ↔ `componentes_ui.interface.loading`).
- **Conclusão:** o próprio arco fecha o círculo de onde parou (`SsMotion.medium` ↔ `--ss-dur-medium`) e só depois o ✓
  se desenha, com o pulinho de mola. Com `filled: true` o disco se enche depois que o arco fecha. Vibração e som
  disparam uma vez, na conclusão; `onDone` ↔ evento `ss-success-check:drawn` uma vez, no fim do desenho. O rótulo
  passa a ser o `label` (padrão "Concluído").
- **Reduzir movimento:** nada gira nem se desenha: o carregando fica parado (30% do círculo, ou o `progress`) e o check
  aparece pronto. A vibração continua e o `onDone` é chamado uma vez.

App (o `loading` vem do estado da tela; `loadingColor` é a cor do arco enquanto carrega, e no fechamento ela passa
para a `color`):

```dart
SsSuccessCheck(loading: _salvando, onDone: () => context.pop())
SsSuccessCheck(loading: _enviando, progress: _envio, filled: true, sound: true)
```

Web (`loading: true` põe `aria-busy="true"` e o rótulo de carregando; o check não toca sozinho ao aparecer). O produto
conclui pela ação `ss-success-check#done` ou pelo evento `ss-success-check:done` no elemento; `ss-success-check#start`
ou `ss-success-check:start` volta ao carregando. No determinado, o `--v` (0..1) no elemento é o progresso:

```erb
<%= render Ss::SuccessCheckComponent.new(loading: true, id: "pagamento-ok") %>
<%= render Ss::SuccessCheckComponent.new(loading: true, progress: 0.4, size: "2.5rem") %>
```

```js
const el = document.getElementById("pagamento-ok")
el.dispatchEvent(new CustomEvent("ss-success-check:done"))       // fecha o arco e desenha o ✓
el.addEventListener("ss-success-check:drawn", () => fecharModal()) // o par do onDone
```

No web, a conclusão lê a fase do giro pela Web Animations API (`getAnimations()`/`currentTime`), congela a rotação
nesse ângulo e anima o traço até 360°.

**MorphButton:** o anel e o ✓ são a mesma peça. No app, um único `SsSuccessCheck(loading:)` vai do carregando ao ✓
(sem `AnimatedSwitcher` entre os dois); no web, a `.ss-morph-ring .bar` congela no ângulo em que está (ou no `--v`) e
fecha. O arco vai da cor da marca para o branco enquanto o fundo vai de `accentSoft` para o verde. A volta à pílula
espera o ✓ desenhado e nunca acontece antes de 1,6 s. Erro (✗), API, eventos e `el.ssMorph` iguais. O
`SsSwipeToConfirm` e o `SsPixCard` não mudam.

**Catálogo:** o `ss-success-check` ganhou os quadros carregando, fechando e concluído (contorno, cheio e determinado),
em claro e escuro, nos dois lados; a vitrine `pecas_v1140` tem o check carregando com o botão "Concluir". O `Estado`
do catálogo Flutter ganhou `quadros:` (a espera anda em vários quadros para pegar o meio de uma animação que começa
depois de montar).

## v1.91.0: carrossel com profundidade (SsSnapCarousel(depth:) ↔ Ss::SnapCarouselComponent(depth:))

Pedido de minhasuite/issues#342. **Acréscimo; nada muda para quem não usa.** Sem `depth`, o carrossel é o de sempre
(vizinhos com escala `1 − 0,1d` e opacidade `1 − 0,35d`), e o HTML do web sai idêntico.

- **O que faz:** o cartão do centro fica à frente, em tamanho cheio e nítido; os vizinhos (até **2 de cada lado**) ficam
  menores (0,82 o primeiro, 0,68 o segundo), desfocados (até 6 px, proporcional à distância) e por trás, puxados para o
  meio (o centro do vizinho na borda do central, parcialmente por baixo dele). Ao arrastar ou rolar, o próximo cresce,
  perde o desfoque e passa à frente; assenta com a mesma mola. Sem filtro no cartão parado no meio. Com o 0,78 padrão
  sobra pouco do vizinho à vista: para o efeito aparecer, use `viewportFraction`/`peek` perto de 0,62 (o catálogo usa).
- **Toque e leitor de tela vão ao central:** na área em que o central cobre o vizinho, o toque ou clique é do central; o
  vizinho continua tocável na parte que aparece. No app o leitor de tela lê só o central ("Item 2 de 4") e passa de
  cartão pelas ações de rolar do carrossel; no web cada item segue `role="group"` com "Item N de M".
- **Reduzir movimento** (`MediaQuery.disableAnimations` / `prefers-reduced-motion`): a profundidade **não some**; o
  estado final aparece direto pelo item atual (`_atual` no app, `[data-current]` no web), sem acompanhar o arrasto,
  sem transição e sem mola.
- **Claro e escuro:** o modo não pinta cor nenhuma (só escala, desfoque, opacidade e ordem); a cor é a do cartão.
- **Por baixo, no app:** o `PageView` pinta em ordem de índice (o seguinte por cima do central), então no modo
  profundidade ele fica invisível e sem toque, só dono da posição (mola, snap, `onPageChanged`, `initialPage`,
  `viewportFraction`); os cartões são um `Stack` ordenado pela distância ao centro, e o arrasto sobre eles move a
  posição do `PageView` (hold/drag, como o `Scrollable`). Desfoque por `ImageFiltered`.
- **Por baixo, no web:** `.ss-carousel--depth` na section; o `ss-carousel` passa a publicar também `--dx` (distância
  com sinal ao meio, em larguras de item, de −3 a 3) e `--z` (o mais perto do meio por cima), `data-far` (some quem
  passa de 2,5 itens) e `data-sharp` (sem filtro no meio), só no modo profundidade; o `--d` segue igual. O slide fica
  parado no layout (o scroll-snap mede por ele) e só leva o `z-index`; quem anda, encolhe e desfoca é o **filho direto**
  do slide (o conteúdo do `with_slide`; deixe um elemento só ali). No modo profundidade a faixa troca o `padding-inline`
  por espaçadores em % da própria faixa, então o primeiro e o último também chegam ao meio. Setas, ← →,
  bolinhas/contador, `ss-carousel:change` e `aria-roledescription`/`aria-label` não mudam.
- **Correção nos dois modos (web):** a `.ss-carousel-track` passa a ter `position: relative`. O controller mede os itens
  por `offsetLeft` contando que a faixa é o `offsetParent` deles; sem isso a distância saía deslocada pela posição da
  faixa na página (na vitrine o item do meio abria encolhido, com `--d` 0,35). O HTML não muda.

```dart
SsSnapCarousel(depth: true, viewportFraction: .62, itemCount: cartoes.length, height: 180, initialPage: 1, itemBuilder: (_, i) => Cartao(cartoes[i]))
```

```erb
<%= render(Ss::SnapCarouselComponent.new(label: "Cenas", height: 180, peek: 0.62, depth: true)) do |c| %>
  <% cenas.each do |cena| %><% c.with_slide { render Ss::CardComponent.new { cena.nome } } %><% end %>
<% end %>
```

## v1.90.0: pilha de avatares que abre em leque (SsAvatarStack(fan:) ↔ .ss-avatars--fan + ss-avatar-fan)

Pedido de minhasuite/issues#338. **Acréscimo; nada muda para quem não usa.** Sem o leque ligado, a pilha é a de
sempre (passo `size - 8`, margem −8), e o `PersonCard`/`StatusTabCard` dos dois lados não ganham o leque.

- **Abre e fecha:** com o mouse em cima ou num toque, os avatares se afastam (passo `size + 4`; no web cada um anda
  `--i × 12px`), e o "+N" e o "+" andam junto; ao sair, voltam. Com o leque aberto, outro toque na pilha ou um toque
  fora fecha. O mouse não alterna no clique: quem abre com ele é o hover (no app só o `MouseRegion`; no web a regra de
  `:hover` fica dentro de `@media (hover: hover)` e o toque passa só pelo controller), então o celular não abre e fecha
  na mesma batida.
- **Avatar sob o cursor:** com o mouse e o leque aberto, sobe 4 (`SsMotion.distSmall` / `--ss-dist-small`) e passa à
  frente dos vizinhos. No toque, só o leque abre. Sem sombra nem cor nova: o anel segue `c.page` / `var(--page)`.
- **Não empurra ninguém:** o lugar no layout é o da pilha fechada; o leque cresce para o fim (à esquerda em RTL) por
  cima do vizinho. Deixe esse espaço livre (`12 × (n − 1)` px) e fora de um pai com corte. No app o mouse em cima do
  último avatar, já na posição aberta, mantém o leque aberto.
- **Reduzir movimento** (`MediaQuery.disableAnimations` / `prefers-reduced-motion` ou `.ss-reduce-motion` no `<html>`,
  mesmo sem `.ss-base`): abre e fecha na hora, na mesma posição aberta.
- **Leitor de tela:** os nomes não dependem do leque. No app cada `SsAvatar` já tem o nome e o "+N" passa a ser lido
  "mais 2 pessoas" (`SsStrings.morePeople`, pt/en/es; também na pilha sem leque); abrir não muda a árvore de semântica.
  No web o contêiner leva `aria-label` com os nomes e o controller mantém `aria-expanded`. O "+" do `onAdd` segue com
  alvo de 48, aberto ou fechado, e o toque nele chama `onAdd` sem mexer no leque.
- **Teclado (web):** o contêiner é a parada de Tab (`tabindex="0"`, `role="group"`), abre no foco com anel visível e
  fecha com Esc ou com o foco saindo; os avatares não viram paradas de Tab um a um.
- `open:` (app) / `data-open="true"` (web) força o leque aberto; `open: false` / `data-open="false"`, fechado.
- **Por baixo, no app:** no modo automático o leque aberto é pintado no `Overlay` (`OverlayPortal` preso à pilha por um
  `LayerLink`), por cima do vizinho e sem corte, e recebe o mouse e o toque na área aberta toda; a pilha do lugar segue
  na árvore de semântica. Com `open:` (controlado) o leque é desenhado no lugar, sem overlay: quem controla deixa livre o
  espaço do lado do fim.

```dart
SsAvatarStack(['Ana Souza', 'Bruno Lima', 'Carla Dias', 'Davi Melo'], fan: true)
SsAvatarStack(nomes, fan: true, open: true) // aberto à força (catálogo, ou controlado por fora)
SsAvatarStack(nomes, fan: true, onAdd: convidar) // o "+" anda com o leque
```

```erb
<div class="ss-avatars ss-avatars--fan" data-controller="ss-avatar-fan" tabindex="0" role="group"
     aria-label="<%= nomes.first(3).to_sentence %><%= " e mais #{nomes.size - 3}" if nomes.size > 3 %>">
  <% nomes.first(3).each do |n| %><%= ss_avatar(n, size: 34) %><% end %>
  <% if nomes.size > 3 %><span class="ss-avatar more" style="--s:34px">+<%= nomes.size - 3 %></span><% end %>
</div>
```

## v1.89.1: levantar e assentar da lista de arrastar (SsReorderableList ↔ Ss::SortableListComponent)

Pedido de minhasuite/issues#337. **API igual; o movimento muda onde já usa** (Meu Gestor e Minha Automação no web veem
ao subir a tag). O item levantado agora é o mesmo nos dois lados:

- **Levantar:** escala 1,02 e sombra grande na cor da marca (duas camadas, `--accent` a 45% e 25% ↔ `SsColors.accent`
  com a mesma intensidade), na curva padrão (`--ss-ease-standard` ↔ `SsMotion.standard`) em `--ss-dur-short`. No web
  saiu a opacidade de 0,92 (o item levantado fica opaco, como no app).
- **Acompanhar (web):** com `.is-dragging` o item não tem transição de `translate`; ele fica sob o ponteiro sem atraso.
  A transição só vale para escala e sombra.
- **Assentar (web):** ao soltar, cancelar (`pointercancel`) ou desligar o controller, `.is-dragging` sai e o
  `translate` volta a 0 pela transição do item (`--ss-dur-medium` com `--ss-bounce`); escala e sombra voltam ao normal.
  A classe `.is-settling` deixa o item por cima dos vizinhos até chegar. O PATCH e o `ss-sortable:change` saem uma vez,
  depois de soltar, e só se a ordem mudou (como antes). Vizinhos (`flipOther`) e ↑/↓ (`flip`) não mudaram.
- **Assentar (app):** o proxy volta à escala 1 e perde a sombra pela animação do `ReorderableListView` enquanto assenta
  no lugar.
- **Reduzir movimento:** no web, `.is-dragging` fica com `scale: none` e sem transição; nada desliza e o assentar é
  direto (a sombra aparece sem animar). No app o proxy não escala e a sombra aparece inteira, sem animar.
- **Limite no app:** o `ReorderableListView` do Flutter não lê o Reduzir movimento: o deslizar dos vizinhos e a volta do
  proxy ao lugar (250 ms cada) continuam mesmo com ele ligado. Fica assim de propósito (decisão da issue: não
  reimplementar a lista); o que é nosso (escala e sombra) respeita a preferência.

## v1.89.0: texto que se decifra (SsScrambleText ↔ Ss::ScrambleTextComponent)

Pedido de minhasuite/issues#336. Mesmo nome nos dois lados: `SsScrambleText` ↔ `Ss::ScrambleTextComponent`
(`.ss-scramble`, Stimulus `ss-scramble-text`). **Acréscimo; nada muda para quem não usa.** Efeito decorativo para
site, onboarding e tela de entrada; não use em tela de trabalho.

- A frase, em DM Mono, começa em caracteres aleatórios (letras, dígitos e `#%&*@$!?<>/=+`) coloridos com a marca e as
  cores semânticas (app: `accentText`, `successText`, `aquecText`, `dangerText`; web: `var(--accent)`, `--success`,
  `--warn`, `--danger`) e se resolve letra a letra da esquerda para a direita: o 1º quarto do tempo é só embaralhado,
  depois uma letra por vez até a última no fim. Letra resolvida não muda mais; espaço fica espaço.
- Uma frase: resolve uma vez e para. Várias: depois da pausa embaralha de novo e resolve a próxima, em ciclo (`loop`
  falso para na última). Tempos iguais nos dois lados: resolver em 1,2 s, pausa de 2,4 s, glifos trocam a cada 60 ms.
- Largura da frase mais longa reservada desde o começo (app: reserva invisível na mesma fonte; web: `min-width` em
  `ch`): trocar de frase não empurra o que está em volta.
- **Reduzir movimento** (`MediaQuery.disableAnimations` / `prefers-reduced-motion`): a frase final aparece direto e,
  com várias, a troca é direta depois da mesma pausa.
- **Leitor de tela:** só a frase atual (app: `Semantics(label:)` com os glifos em `ExcludeSemantics`; web: `.ss-sr` e
  a camada animada `aria-hidden`), **sem** `aria-live`/`liveRegion`: o ciclo é automático e anunciaria a cada pausa.
- Web: o HTML do servidor já traz a 1ª frase (funciona sem JS e para a busca); a animação começa quando a peça entra
  na tela (`inView`, como o odômetro) e timer, quadro e observador são limpos no `disconnect` (Turbo). CSS em
  `v1890_scramble_web.css`.

```dart
SsScrambleText('Detalhe faz o produto', style: const TextStyle(fontSize: 28))
const SsScrambleText.cycle(['Detalhe faz o produto', 'Cuidado vira hábito']) // duration:, pause:, loop:, style:
```

```erb
<%= render Ss::ScrambleTextComponent.new(text: "Detalhe faz o produto") %>
<%= render Ss::ScrambleTextComponent.new(phrases: ["Detalhe faz o produto", "Cuidado vira hábito"], tag: :h1, class: "...") %>
<%# outros: loop: false, duration: 1200, pause: 2400 (ms) %>
```

## v1.88.0: segurar para confirmar no diálogo de confirmação (showSsConfirm(hold:) ↔ data-turbo-confirm-hold)

Pedido de minhasuite/issues#364 (Minha Automação: acionar ponto crítico, portão, sirene, fechadura, saía com um toque
sem querer no Confirmar). **Acréscimo; nada muda para quem não usa.** Sem peça nova: o diálogo de confirmação ganha o
modo segurar, que troca o botão de confirmar pelo `SsHoldToConfirm` ↔ `Ss::HoldToConfirmComponent` (mesmo visual e
comportamento: enche enquanto segura, soltar antes volta ao começo, o leitor de tela confirma com um toque).

- **App:** `showSsConfirm(context, title:, message:, confirmLabel: 'Segure para acionar', danger: true, hold: true)`
  (também `SsConfirmDialog(hold: true)`). Rótulo padrão `SsStrings.holdConfirmLabel` ("Segure para confirmar" / "Hold
  to confirm" / "Mantén presionado para confirmar"). Com `hold` o diálogo é sempre o da suíte (o alerta do iOS não
  tem o gesto). Cancelar, voltar do sistema e tocar fora devolvem `false`.
- **Web:** no elemento que confirma, `data-turbo-confirm-hold="true"` ao lado do `data-turbo-confirm` (o
  `data-turbo-confirm-button` vira o rótulo do segurar; padrão `componentes_ui.confirm_dialog.hold`). Pelos
  componentes: `confirm_hold: true` no `Ss::ButtonComponent` (também fora do Turbo, pelo `ss-submit-confirm`), no
  `Ss::SwitchComponent` (Modo A e B) e no `Ss::DeviceTileComponent` (aperto e chave); nesses dois, um texto no lugar do
  `true` vira o rótulo do segurar e `confirm_tone: :danger` pinta a caixa (Modo B e tile). Por JS:
  `dialogo.ssConfirm(msg, { hold: true, ok: "Segure para acionar", tone: "warn" })`. Com tom `warn` ou `danger` o
  segurar fica vermelho (o ícone do topo segue o tom: triângulo ou lixeira). Voltar, Esc e clicar fora =
  não; Enter/Espaço seguram como o dedo. O `Ss::ConfirmDialogComponent` passa a trazer o segurar escondido no HTML
  (alvo `hold`); CSS em `v1880_confirm_hold_web.css`.
- Sem o `Ss::ConfirmDialogComponent` na página, o Turbo cai no `confirm()` do navegador (um clique): o produto que usa
  o segurar precisa da caixa no layout, como já precisava para o tom e o título.

```erb
<%= render Ss::DeviceTileComponent.new(name: "Portão", action_url: cmd_path(p), confirm: "Acionar Portão?", confirm_title: "Ponto crítico", confirm_hold: true) %>
<%= button_to "Abrir", cmd_path(p), form: { data: { turbo_confirm: "Abrir o portão?", turbo_confirm_hold: "true", turbo_confirm_button: "Segure para acionar" } } %>
```

```dart
final ok = await showSsConfirm(context, title: 'Acionar Portão?', confirmLabel: 'Segure para acionar', danger: true, hold: true);
```

## v1.87.0: horário por dia da semana (SsWeeklyHours ↔ Ss::WeeklyHoursComponent)

Pedido de minhasuite/issues#324: o horário de funcionamento da loja do meu-gestor, mas genérico (atendimento, entrega,
expediente). Mesmo nome nos dois lados: `SsWeeklyHours` ↔ `Ss::WeeklyHoursComponent` (`.ss-weekly-hours`, Stimulus
`ss-weekly-hours`). **Acréscimo; nada muda para quem não usa.** (A 1.83.0, a 1.84.0, a 1.85.0 e a 1.86.0 saíram antes; esta é a 1.87.0.)

**O dado** (igual nos dois lados, JSON): Hash com as chaves `"0"`..`"6"` (0 = domingo, o `Date#wday` do Ruby e o
`DateTime.weekday % 7` do Dart), cada uma uma lista de faixas `{"start": "HH:MM", "end": "HH:MM"}`. Lista vazia =
fechado no dia; valor `nil`/`null` = horário não cadastrado (a peça mostra tudo fechado). Faixa que passa da
meia-noite (`18:00`–`02:00`) vale: a peça não valida regra; quem valida é o produto, que devolve os erros por dia.

- Uma linha por dia na ordem da tela (`first_day:`/`firstDay:` 1 = começa na segunda, o padrão; 0 ou 7 = domingo):
  o nome do dia (`date.weekdays` ↔ `SsStrings.weekdaysLong`), a chave Aberto/Fechado (`Ss::SwitchComponent` ↔
  `SsSwitch`, nome no leitor de tela "Segunda-feira: aberto") e as faixas: Abre – Fecha (web: dois
  `<input type="time" class="ss-input">` com `aria-label` "Abre, Segunda-feira"/"Fecha, Segunda-feira"; app: o campo
  de hora compacto que abre o `showSsTimePicker`, "--:--" quando vazio), o × "Tirar faixa" por faixa e o "Adicionar
  faixa". Sem rótulo visível em cada campo: o "–" entre os dois e o nome do dia dizem o que é.
- Dia fechado: as faixas somem (no web os campos saem do POST) e aparece "Fechado". **Abrir** um dia fechado copia as
  faixas do dia aberto anterior na ordem da tela (atalho para não redigitar; sem dia aberto antes, uma faixa vazia).
  **Tirar a última faixa** fecha o dia.
- `errors:` (dia → mensagem, chave inteira ou texto no web): o aviso embaixo do dia no tom de erro, o nome do dia e
  os campos na borda de perigo; no web `.is-invalid` na linha e `aria-invalid`/`aria-describedby` nos campos dele.
- Web em tela larga: nome e chave à esquerda e as faixas alinhadas à direita; abaixo de 32rem de largura da própria
  peça (container query: celular ou card estreito) o dia empilha (nome e chave em cima, faixas embaixo), sem rolagem
  de lado. Alvo de toque pelo `--ss-target`; CSS em `v1870_horario_web.css`, só tokens. App: alvo 48, texto até
  1,6× sem estouro a 360 px.

```erb
<%# form: name[<wday>][closed] = "1"/"0" (hidden "1" + a chave "0"), name[<wday>][ranges][][start] e [end] %>
<%= render Ss::WeeklyHoursComponent.new(name: "loja[horario]", value: @loja.horario, errors: @erros_horario) %>
<%# outros: first_day: 0, legend: "Atendimento", hide_legend: true, disabled: true, id:, labels: { closed: "…" } %>

<%# no controller: %>
@loja.horario = Ss::WeeklyHoursComponent.parse(params[:loja][:horario]) # => { "0" => [], "1" => [{ "start" => "07:00", "end" => "12:00" }], … }

<%# na lista ou na ficha: %>
<%= ss_weekly_hours_summary(@loja.horario) || "Horário não cadastrado" %> <%# "Seg–Sex 07:00–12:00, 14:00–18:00 · Sáb 08:00–12:00" %>
```

```dart
SsWeeklyHours(
  value: horario, // Map<int, List<SsTimeRange>>?, de SsWeeklyHours.fromJson(loja['horario'])
  onChanged: (v) => setState(() => horario = v), // sempre com as 7 chaves
  errors: {6: 'Fecha antes de abrir'},
  // firstDay: 0, enabled: false, legend: 'Horário', strings: SsWeeklyHoursStrings.pt.copyWith(closed: '…'),
)
SsWeeklyHours.toJson(horario) // {"0": [], "1": [{"start": "07:00", "end": "12:00"}], …}
SsWeeklyHours.summary(horario, SsStrings.of(context)) ?? 'Horário não cadastrado'
```

- **Rails:** `Ss::WeeklyHoursComponent.new(name:, value: nil, errors: {}, first_day: 1, legend: nil, hide_legend: false,
  labels: {}, id: nil, disabled: false, **rest)`. `value:` aceita o formato final ou o do POST (passa pelo `parse`).
  Sem JS: mostra o valor e posta (a chave abre e fecha pelo hidden); só não adiciona nem tira faixa (o "Adicionar
  faixa" e os × aparecem com o controller). Evento `ss-weekly-hours:change` (`detail: { wday }`) a cada mudança.
- **`Ss::WeeklyHoursComponent.parse(params)`** (classe): `ActionController::Parameters` ou Hash do POST (com `closed` e
  `ranges`, em lista ou indexado do `fields_for`) → `{ "0" => [...], …, "6" => [...] }` com as 7 chaves; `closed` "1"
  = `[]`; faixa com início e fim vazios sai; com um lado só, fica (o produto acusa); "7:00"/"07:00:00" viram "07:00".
  Aceita também o formato final (Hash com chave texto ou inteira, ou o JSON em texto) e devolve normalizado.
  `nil`, vazio ou formato errado → `nil`.
- **`Ss::WeeklyHoursComponent.summary(value, first_day: 1, labels: {})`** (classe) e o helper
  **`ss_weekly_hours_summary(value, first_day: 1, labels: {})`**: dias seguidos (na ordem da tela) com as mesmas faixas
  viram um grupo ("Seg–Sex", abreviação de `date.weekdays_short` com a 1ª maiúscula), faixas "07:00–12:00, 14:00–18:00",
  grupos separados por " · ", dia fechado não entra; todos fechados = "Fechado todos os dias"; `nil` = `nil`.
  Ex.: `{"1".."6" => [07:00–20:00], "0" => []}` → "Seg–Sáb 07:00–20:00".
- **Flutter:** `SsTimeRange({required String start, required String end})` (imutável, `==`/`hashCode`, `toJson()`,
  `SsTimeRange.fromJson(map)`, `SsTimeRange.empty`, `isEmpty`, `copyWith`) e `SsWeeklyHours({required
  Map<int, List<SsTimeRange>>? value, required ValueChanged<Map<int, List<SsTimeRange>>> onChanged, Map<int, String>
  errors = const {}, int firstDay = 1, bool enabled = true, String? legend, SsWeeklyHoursStrings? strings})`,
  controlado. Estáticos: `SsWeeklyHours.fromJson(Object? json)` (Map ou texto JSON; tolerante: `null`/formato errado →
  `null`, dia ausente → `[]`, faixa vazia sai, aceita também o dia do POST do web), `SsWeeklyHours.toJson(map)` (as 7
  chaves, sem faixa vazia: o mesmo que o `parse` do web devolve), `SsWeeklyHours.summary(map, SsStrings s, {int
  firstDay = 1, SsWeeklyHoursStrings? strings})` (a mesma regra do web) e `SsWeeklyHours.order(firstDay)`.
- **Textos:** `componentes_ui.weekly_hours.*` (`legend`, `closed`, `open_day` "%{day}: aberto", `opens`, `closes`,
  `add`, `remove`, `added`, `removed`, `all_closed`) em pt-BR, en e es, que o `labels:` troca ↔ `SsWeeklyHoursStrings`
  (`legend`, `closed`, `openDay` "{day}: aberto", `opens`, `closes`, `add`, `remove`, `allClosed`; `.pt/.en/.es`),
  pelo `SsStrings.of(context).weeklyHours` (extensão `SsWeeklyHoursText`, derivada do idioma: o construtor do
  `SsStrings` não mudou). `added`/`removed` são só do web (a região viva do leitor de tela).
- Catálogo: `ss-weekly-hours` nos dois lados (comercial, fechado no domingo, com erro, não cadastrado). Vitrine web:
  Formulários › Campos (posta e mostra o que o `parse` leu e o resumo). Paridade: `SsWeeklyHours:
  "Ss::WeeklyHoursComponent"`.
- Testes: `flutter/test/v1870_test.dart` e `rails/sample/test/components/v1_87_0_web_test.rb`.

## v1.86.0: desfoque de movimento no número que gira (SsOdometer ↔ Ss::OdometerComponent)

Pedido de minhasuite/issues#335: o número que gira dígito a dígito (cascata de 35 ms, mola, casa nova com fade) ganha o
desfoque de movimento só na vertical enquanto o dígito gira, como no vídeo de referência (1.248 → 3.891 → 12.640).
A 1.85.0 saiu antes com o swipe das ações; esta é a 1.86.0. **API igual nos dois lados**, sem parâmetro novo e sem opção de desligar: `SsOdometer`, `SsKpiCard`/`SsStatCard`
(`animate`), `SsAmount(animate)`, `Ss::OdometerComponent`, `Ss::KpiCardComponent` e `ss_amount(animate:)` ganham o
desfoque quando o produto subir a tag, sem mudar a tela parada.

- **App.** Cada coluna de dígito que gira passa por um `ImageFiltered(ImageFilter.blur(sigmaX: 0, sigmaY: σ))`, com σ
  proporcional à velocidade da coluna (a derivada da curva com o atraso da cascata): 0 no atraso, máximo no meio do
  giro e 0 ao assentar. Teto de 5% do tamanho (~2 px no `statNum`/40). Com σ = 0 o filtro nem entra na árvore: parado
  não sobra camada. Vírgula, ponto, "R$" e casas sem giro nunca desfocam; cor e estilo do texto não mudam.
- **Web.** `filter: blur()` desfoca os dois eixos; o desfoque só vertical é um rastro de `text-shadow` vertical em
  `color-mix(currentColor)` (sem cor fixa) na `.ss-odo.is-rolling .ss-odo-col.is-moving .ss-odo-reel`, com pico no meio
  e 0 no fim, na mesma duração (.56s) e atraso (`calc(var(--k) * 35ms)`) do giro. Teto igual ao app:
  σ de 0,05em no pico, desenhado como gaussiana em camadas (o rastro vai até 2σ = 0,1em). A
  `.is-moving` marca só as colunas que trocam de dígito (o controller põe e tira); sem `.is-rolling`, nenhuma sombra.
- **Reduzir movimento.** App: com `reduceMotion(context)` o valor aparece direto, sem giro e sem filtro. Web: o bloco
  `prefers-reduced-motion` zera também `filter`/`text-shadow` da `.ss-odo-reel`.
- O helper antigo `ss_odometer` (`.ss-odometer` com `--d`) não muda e não ganha desfoque; código novo usa o
  `Ss::OdometerComponent`.
- Testes: `flutter/test/mov_b_test.dart` (grupo "SsOdometer: desfoque") e
  `rails/sample/test/components/v1_86_0_web_test.rb`. Catálogo: estado `girando-desfoque` em `mov-odometro` (Flutter) e
  `odo-girando-desfoque` em `ss-odo` (web).

## v1.85.0: arrastar a linha e mostrar as ações (SsSwipeAction(endActions:) e Ss::RowActionsComponent(swipe: true))

Pedido de minhasuite/issues#340: o `SsSwipeAction` só disparava uma ação a 35% da largura, sem um modo em que a linha
fica aberta mostrando dois botões (Arquivar e Apagar), e no web o `Ss::RowActionsComponent` só aparecia com o mouse
em cima. **Acréscimo nos dois lados**: sem o parâmetro novo, nada muda (o `end:`/`start:` de hoje, o
`SsNotificationCenter`, o Vendas e o Gestor seguem iguais; sem `swipe:`, o HTML é o mesmo). A 1.84.0 saiu antes com a troca de tema; esta é a 1.85.0.

- **App:** `SsSwipeAction(endActions: [SsSwipeSide(...), ...])` e `SsListItem(swipeEndActions:)`. Arrastar para a
  esquerda revela os botões (ícone + rótulo, `SsSwipeAction.actionWidth` = 80 cada; a largura aberta é a soma).
  Soltar antes da metade volta com a mola; da metade em diante, a linha para aberta. Passar da largura aberta é
  elástico (`rubber(limit:)`) e **nunca dispara ação**: a ação é no toque no botão, que fecha a linha (o
  `destructive: true` encolhe como antes e volta se o app não tirar o item). Tocar fora, tocar na linha, rolar a
  lista ou começar a arrastar outra linha fecha a aberta: uma por tela (grupo por rota, sem o app passar nada).
  `end:` e `endActions:` juntos é assert; o `start:` continua com a ação única.
- **Web:** `Ss::RowActionsComponent(swipe: true)` + Stimulus `ss-row-swipe` + `v1850_row_swipe_web.css`. Só no toque
  (`(hover: none), (pointer: coarse)`): as ações ficam atrás da linha (li, `.ss-item`, `.ss-row`, `.ss-card`,
  `[data-ss-row]`) e o mesmo gesto do app as mostra, como botões de ícone + rótulo (o Editar/Remover da peça ganham
  ícone e rótulo; no bloco, ponha `ss_icon(..., css: "ss-row-swipe-icon")` no botão). Metade abre, antes volta,
  tocar fora/na linha, rolar ou abrir outra fecha, uma aberta por página; o arraste vertical rola
  (`touch-action: pan-y`); o Remover segue pelo `data-turbo-confirm`; Tab num botão com a linha fechada abre.
  Com o mouse (`(hover: hover) and (pointer: fine)`) **nada muda** (hover do `v18_web.css`). Dentro de `tr` o swipe
  é ignorado e as ações ficam à vista no toque, como antes.
- **Cores do tema:** o neutro na marca (`c.accentSolid` ↔ `--accent-solid` com branco), o destrutivo no perigo
  (`AppColors.danger` ↔ `--danger`). No app o fundo é escurecido por `ssUntilContrast` até o branco ter 4,5:1; no web
  o perigo leva a tinta do `--surface` (branco no claro, escura no escuro). AA nos dois temas.
- **Leitor de tela e teclado:** cada botão é ação personalizada (`CustomSemanticsAction`) do item; aberta, os botões
  são focáveis, com rótulo, e Enter/Espaço aciona. No web, cada botão tem o texto ou o `aria-label` de sempre.
- **Reduzir movimento** (`reduceMotion(context)` ↔ `prefers-reduced-motion`): abre e fecha direto, sem a mola.
- Testes: `flutter/test/v1850_test.dart`, `rails/sample/test/components/v1_85_0_web_test.rb` e
  `rails/sample/test/js/ss_row_swipe_check.mjs` (Chromium com toque e o Stimulus; comando no arquivo). Catálogo:
  `ss-swipe-action-botoes` (Flutter) e `ss-row-actions-swipe` com os estados `v1850-repouso`/`v1850-aberta` (web).
- Adoção nos produtos (lançamentos do Financeiro, pedidos e títulos do Vendas, avisos da Automação e da Eva) é
  trabalho de tela em cada um (parte 2 do card).

## v1.84.0: troca de tema em círculo (SsThemeReveal e o ss-theme da gem)

Pedido de minhasuite/issues#334: trocar claro ↔ escuro espalha o novo tema em círculo a partir do botão tocado até
cobrir a tela, nos dois lados. Paleta, OLED e densidade não mudam. **Só acréscimo; API igual.** (A aprovação pediu
1.83.0, que saiu antes com a pilha de avisos; esta é a 1.84.0.)

- **Uso no Flutter:** envolva o app com `SsThemeReveal` no `builder` do `MaterialApp`. O `SsAppearancePanel` (e o
  `SsMenuView(appearanceController:)`, que o usa) e o seletor de tema do `SsMenuView(onThemeMode:)` passam a revelar
  sozinhos quando ele está acima; sem ele, trocam como antes.

  ```dart
  MaterialApp(
    theme: c.theme(Brightness.light), darkTheme: c.theme(Brightness.dark), themeMode: c.value.themeMode,
    builder: (context, child) => SsThemeReveal(child: child!),
  )
  ```

  Botão próprio: `SsThemeReveal.maybeOf(context)?.revealFrom(context, change: () => ...)` (origem no centro do botão)
  ou `.reveal(origin: <ponto global>, change: ...)`; sem o `SsThemeReveal`, chame a troca direto. O `reveal` captura a
  tela (`toImageSync` com o `devicePixelRatio`) **antes** de chamar `change`, pinta a captura do tema antigo por cima
  (atrás de `IgnorePointer`) e abre o novo num círculo que cresce da origem até o canto mais distante
  (`SsMotion.long`, `SsMotion.standard`); solta a imagem no fim. Captura que falha troca direto.
- **Uso no web: nada a mudar** (vem com o `ss-theme` ao subir a tag). `ss-theme#set` e `ss-theme#toggle` usam o botão
  clicado (`event.currentTarget`, também pelo teclado) como origem; chamada por script sem evento sai do centro da
  janela. A troca marca o `<html>` com `data-ss-theme-reveal` (só durante ela, a regra nova do `v09_acabamento.css`
  para os quadros de root) e anima o `clip-path: circle()` do `::view-transition-new(root)` em `--ss-dur-long` com
  `--ss-ease-standard`. A navegação, as abas e os cartões seguem com as transições de antes.
- **Só quando o brilho na tela muda.** "Auto"/Sistema com o sistema no mesmo brilho, paleta e OLED ficam com o
  cruzamento de sempre no web e trocam direto no app. Escuro → claro faz o mesmo círculo.
- **Clique repetido:** no web a marca guarda o número da vez e só a última a tira; no app um toque no meio recomeça da
  tela atual e solta a captura anterior.
- **Menos movimento** (`reduceMotion(context)` ↔ `prefers-reduced-motion`): troca direto, sem captura, círculo nem
  cruzamento. Navegador sem View Transitions: troca direto, sem erro. `aria-pressed` e `ss-theme:change` como antes.
- Par: `SsThemeReveal: "js:ss-theme"` (paridade.yml). Testes: `flutter/test/v1840_test.dart`,
  `rails/sample/test/components/v1_84_0_web_test.rb` e `rails/sample/test/js/ss_theme_reveal_check.mjs` (Chromium com o
  Stimulus; comando no arquivo). Catálogo: `ss-theme-reveal` (Flutter) e os estados `v1840-interruptor`/`v1840-meio`
  em `ss-theme-switcher` (web).

## v1.83.0: avisos empilhados (showSsToast/showSsUndo e a .ss-toasts da gem)

Pedido de minhasuite/issues#339: no app, um aviso novo trocava o anterior; no web a `.ss-toasts` já era uma coluna,
mas os antigos não subiam, não encolhiam nem desbotavam. **API igual nos dois lados**; o que muda é o comportamento
de quem já usa (a pilha chega ao produto quando ele subir a tag).

- **Empilha em vez de trocar.** `showSsToast`, `showSsToastGlobal`, `showSsUndo` e `showSsUndoGlobal` caem numa pilha
  por overlay (com contexto e global na mesma, quando o overlay é o mesmo), posicionada pelo `bottom` do aviso mais
  novo. O novo entra por baixo com a mola de sempre e cada aviso sai no seu `duration`. No web, a `.ss-toasts` fora do
  `.is-inline` vira pilha empilhada (`turbo_stream.append`, `ssToast()`, `ss-undoable` e o aviso de rede).
- **Os antigos sobem, encolhem e desbotam.** Do mais novo ao mais antigo: escala 1 / 0,94 / 0,88, opacidade
  1 / 0,7 / 0,4, o topo de cada um 12 px acima do da frente (na pilha do topo, o mais novo fica em cima e os antigos
  descem). Números nomeados iguais: `SsToastStackSpec` (max, scales, opacities, step, gap, openIdle) ↔
  `--ss-toast-stack-*` no `v09_feedback.css`. Quando um sai, os outros deslizam para o lugar com `SsMotion.bounce` ↔
  `--ss-bounce`.
- **No máximo 3.** O 4º fecha o mais antigo. No web, o corte pula os sticky (erro `is-bad`, Sem conexão): fecha o não
  sticky mais antigo e só com todos sticky o mais antigo. `ss-toast:closed` continua uma vez por aviso, inclusive no
  corte (o `ss-undoable` confirma a remoção nele).
- **Repetido renova.** Aviso sem ação (sem `actionLabel`; no web, `ssToast()` e turbo_stream sem desfazer) com o mesmo
  texto e tom de um que está na tela não cria outro: reinicia o tempo dele e o traz para a frente, sem reinserir o nó
  (no web o turbo_stream repetido não entra no DOM). Desfazer (`showSsUndo`, `ss-undoable`) sempre empilha.
- **Desfazer certo com vários.** `showSsUndo` só volta `false` quando o próprio aviso sai (tempo, arrasto ou corte
  pelo limite), não quando chega outro. Quem excluía só no `false` continua igual; a exclusão pode chegar alguns
  segundos depois de antes, quando outro aviso chegava logo em seguida.
- **Abrir em lista.** App: tocar num aviso de trás abre a pilha em lista (escala e opacidade 1) e pausa todos; aberta,
  cada aviso aceita toque e arrasto; fecha ao tocar fora ou após 3 s sem toque. Fechada, só o da frente aceita toque e
  arrasto, e os de trás não recebem foco. Web: passar o mouse, focar ou tocar na pilha abre em lista e pausa; sair,
  desfocar ou tocar fora fecha e retoma.
- **Leitor de tela.** App: `Semantics(liveRegion: true)` só no mais novo, os de trás fora da semântica com a pilha
  fechada, e o renovado não é anunciado de novo. Web: `aria-live="polite"` + `aria-relevant="additions"` como antes.
- **Menos movimento** (`reduceMotion(context)` ↔ `prefers-reduced-motion`): a pilha continua, sem entrar, sair nem
  deslizar; a borda/anel da contagem fica parada.
- `SsToastStack(children:, expanded:)` é público para o catálogo e testes (a pilha desenhada); no app chame o
  `showSsToast`/`showSsUndo`. Par: `Ss::ToastStackComponent` (paridade.yml).
- Testes: `flutter/test/v1830_test.dart`, `rails/sample/test/components/v1_83_0_web_test.rb` e
  `rails/sample/test/js/ss_toast_stack_check.mjs` (Chromium com o Turbo e o Stimulus; comando no arquivo). Catálogo:
  `ss-toast-stack` (Flutter) e os estados `v1830-empilhada`/`v1830-aberta` em `ss-toasts` (web).

## v1.82.0: **negrito** na bolha do chat do web (Ss::ChatComponent::Message, par do ssBoldSpans)

Pedido de minhasuite/minha-eva#26: a resposta da Eva vem com `**negrito**`, que o app já formata (`ssBoldSpans` do
`SsChatBubble`) e o web mostrava com os asteriscos. **Só web; API igual.**

- O `text:` da `Ss::ChatComponent::Message` (e das `messages:` do `Ss::AssistantComponent`) troca `**trecho**` por
  `<strong>`. O texto é escapado antes da marcação (nada de HTML do texto passa); parágrafos e quebras como antes, e o
  negrito pode atravessar uma quebra. `**` sem par em algum lugar do texto: nada é formatado, igual ao Flutter.
- Texto sem `**` sai idêntico ao de antes. Só o negrito: título, lista, tabela e link em markdown seguem como texto.
- `Ss::ChatActionComponent` pendente sem `confirm_url:`, `cancel_url:`, `edit_url:` nem `review_dialog:` é só leitura:
  sai sem a faixa de botões vazia (o web da Minha Eva mostra a situação do pedido e onde confirmar).
- Testes: `rails/sample/test/components/v1_82_0_web_test.rb`.

## v1.81.0: umidade do solo com planta (SsSoilMoisture ↔ helper ss_soil_moisture)

Pedido de minhasuite/issues#310: o card de umidade do solo do Minha Automação (sensores AY-303Z no painel Jardim)
deixa o medidor em arco por um desenho de cultivo. **Peça nova; nada muda nas outras.**

- **Desenho igual nos dois lados** (mesmas coordenadas no 120×120, mesmos ângulos e cores): vaso com terra, a água
  sobe até o valor e a planta fica viçosa (`ok`), meio caída (`warn`) ou murcha e amarelada (`dry`); `unknown` (sem
  leitura) = planta neutra, sem água e "—", sem faixa. O número vai numa pílula da superfície no vaso (tinta sobre
  superfície: AA nos dois temas). Embaixo, a faixa com o pontinho na cor da folha (cor nunca sozinha) e o rótulo.
- **Cores só de token:** terra e vaso do âmbar de aquecimento (`AppColors.aquecFg` ↔ `--ss-aquec`, novo no CSS) com a
  tinta; água `AppColors.series[1]` ↔ `--ss-info`; folha `successText`/`aquecText`/mistura/`muted` ↔
  `--success`/`--warn`/`color-mix`/`--muted`.
- **Movimento:** mudou o valor ou a faixa, a água sobe/desce e a planta passa de uma pose à outra em `SsMotion.long` ↔
  `--ss-dur-long` (0,4 s, curva padrão). Sem loop. Entra na tela com a água subindo do zero (`SsInView` ↔ `ss-in-view`,
  `.ss-soil` no `AUTO`). Menos movimento: estado final direto.
- **`stale: true`**: o desenho esmaece (o número e os textos ficam inteiros) e o leitor de tela ouve "dado antigo".
- Leitor de tela: "rótulo: valor, faixa" (`role="img"` + `aria-label` ↔ `Semantics(label:)`).
- Textos `SsSoilStrings` (`dry`, `warn`, `ok`, `unknown`, `stale`) ↔ `componentes_ui.soil.*` (pt, en, es).

```erb
<%= ss_soil_moisture(0.42, label: "Vaso da varanda", band: :ok) %>
<%= ss_soil_moisture(0.12, label: "Horta", text: "12%", band: :dry, stale: true) %>
<%= ss_soil_moisture(nil, label: "Samambaia", band: :unknown) %>
```

```dart
SsSoilMoisture(value: .42, band: SsSoilBand.ok, label: 'Vaso da varanda')
SsSoilMoisture(value: d['ratio'], band: SsSoilBand.parse(d['band']), text: '12%', label: nome, stale: true)
```

- Catálogo: `ss-soil-moisture` nos dois lados (ok, atenção, seco, sem leitura e dado velho). Vitrine: "Medidor,
  anéis, barras…" em Acabamento › Movimento de entrada. Paridade: `SsSoilMoisture: "helper:ss_soil_moisture"`.
- Testes: `flutter/test/v1810_test.dart`, `rails/test/helpers_test.rb` e `rails/sample/test/components/v1_81_0_web_test.rb`.

## v1.80.0: o assistente do web rola a conversa numa caixa de altura limitada (Ss::AssistantComponent)

Pedido do meu-gestor#217 (o cartão da Minha Eva no painel da Eva): no painel lateral, com o `Ss::AssistantComponent`
num pai flex de altura limitada (`css: "flex-1 min-h-0"`), a conversa e as sugestões do vazio cresciam e empurravam o
campo de pergunta para fora da caixa, porque `.ss-assistant` e `.ss-assistant-main` eram grids sem trilha de altura e o
`.ss-chat` (que já tem `overflow-y: auto` dentro do `.ss-chat-panel`) nunca ficava limitado. **Correção de CSS; API e
HTML iguais.**

- `.ss-assistant:not(.has-side)` ganha `grid-template-rows: minmax(0, 1fr)`; `.ss-assistant-main` vira coluna flex com
  `min-height: 0` (o mesmo espaço entre as partes) e o `.ss-chat-panel` dentro dele cresce (`flex: 1 1 auto`). Numa
  caixa limitada, o log (`.ss-chat`, com o vazio e as sugestões) rola e o campo fica à vista; sem limite (página
  inteira), as medidas vêm do conteúdo como antes (`v1800_assistant_altura_web.css`).
- Com conversas ao lado (`has-side`) nada muda. No app o `SsAssistantView` já rola a conversa com o campo embaixo.
- Testes: `rails/sample/test/components/v1_80_0_web_test.rb`.

## v1.79.0: rodapé no aviso da central de notificações (SsNotificationItem(footer:) ↔ footer: do Ss::NotificationCenterComponent)

Pedido de minhasuite/minha-eva#9: o app da Minha Eva põe "Útil / Não útil" (v1.70.0) em cada aviso da central, mas o
`SsNotificationItem` não tinha onde pô-lo (`image` é 16:9 e `actions` são só botões). Mesmo molde da v1.72.0 na caixa da
IA. **Acréscimo, API igual.**

- **App:** `SsNotificationItem(footer: Widget?)` sai embaixo do aviso, alinhado ao texto, depois dos botões de resposta,
  **fora** do toque e da semântica da linha (o voto tem o toque e o nome próprios; tocar nele não abre o aviso). Com
  footer o aviso usa o layout "com botões" (`hasButtons` passa a contar o footer); entra no `copyWith`.
- **Web:** `footer:` (HTML) no hash do item sai num `<div class="ss-ncenter-footer">` dentro do `.ss-ncenter-extra`
  (já alinhado ao texto), depois da foto e dos botões, fora do link/form de abrir (`v1790_ncenter_footer_web.css`).
- Sem `footer`, o aviso fica igual ao de antes (HTML e widget).

```erb
<%= render Ss::NotificationCenterComponent.new(items: @avisos.map { |a| { id: a.id, title: a.title, at: a.created_at,
      href: aviso_path(a), footer: render(Ss::FeedbackVoteComponent.new(url: feedback_aviso_path(a), value: a.voto, question: false)) } }) %>
```

```dart
SsNotificationItem(id: a.id, title: a.titulo, createdAt: a.criadoEm,
  footer: SsFeedbackVote(value: a.voto, question: '', onVote: (v) => repo.votar(a.id, v)))
```

- Catálogo: `ss-notification-footer` nos dois lados (sem voto e marcado). Paridade: sem par novo, só o `footer` dos dois lados.
- Testes: `flutter/test/v1790_test.dart` e `rails/sample/test/components/v1_79_0_web_test.rb`.

## v1.78.0: cartão de aprovação no chat (Editar, produto, validade, Venceu)

Pedido de minhasuite/minha-eva#1 (a escrita pela conversa da Minha Eva: o produto cria o item de aprovação e a Eva
mostra o cartão Confirmar / Editar / Cancelar). **Acréscimo; nada quebra** (quem não passa os parâmetros novos vê o
mesmo cartão). Os estados novos entram no `enum SsChatActionState`: quem faz `switch` exaustivo nele ganha dois casos.

- **`SsChatActionCard`**: `onEdit:`/`editLabel:` põem Editar ao lado do Cancelar e o Confirmar inteiro na linha de
  baixo (três lado a lado cortavam o rótulo na largura de uma bolha de chat; os três travam juntos no `busy`); `source:` junta o nome do produto ao rótulo de cima ("Ação proposta · Meu Gestor");
  `expiresLabel:` mostra a validade no pendente, com o relógio ("Vale até 19/12, 14:30", o produto formata). Estados
  `SsChatActionState.expired` ("Venceu", em âmbar) e `SsChatActionState.replaced` ("Substituído", apagado), sem
  botões como os resolvidos. O "Ver alterações" (`onReview:` com o `SsAiActionPreview`) continua como na v1.13.0.
- **`Ss::ChatActionComponent`** (par): `edit_url:`/`edit_label:` (link Editar ao lado do Cancelar, Confirmar na linha inteira), `source:`,
  `expires_label:` e `state: :expired`/`:replaced`; CSS `.ss-chat-action-expires`, `.ss-chat-action-edit` e o tom
  `warn` do resultado.
- Textos `SsChatApprovalStrings` (`edit`, `expired`, `replaced`) ↔ `componentes_ui.chat_approval.*` (pt, en, es).

```dart
SsChatActionCard(title: 'Criar pedido de compra: Laticínios Serra Azul, 3 itens, R\$ 1.837,20',
    source: 'Meu Gestor', expiresLabel: 'Vale até 19/12, 14:30', rows: [('Itens', '3')],
    onReview: verAlteracoes, onConfirm: confirmar, onEdit: editar, onCancel: recusar)
```

```erb
<%= render Ss::ChatActionComponent.new(id: dom_id(item), title: item.titulo, source: "Meu Gestor",
      expires_label: "Vale até 19/12, 14:30", confirm_url: confirmar_path(item), edit_url: editar_path(item),
      cancel_url: recusar_path(item)) %>
```

- Testes `flutter/test/v1780_test.dart` e `rails/sample/test/components/v1_78_0_web_test.rb`; catálogo
  `ss-chat-approval` (`flutter/test/catalogo_v1780.dart`, `rails/sample/script/catalogo_v1780.rb`).

## v1.77.0: Aprenda opcional no HelpMenuComponent

Pedido de minhasuite/issues#210 (ajuda no WhatsApp no "?" do Financeiro, do Vendas e do Gestor). **Só web; compatível**
(quem passa `learn_href:` vê o mesmo de antes).

- **`Ss::HelpMenuComponent`**: `learn_href:` passa a ser opcional (`nil` esconde a linha "Aprenda", como o `news_href:`
  já fazia com "Novidades"). Serve ao produto que ainda não tem a página de videoaulas no ar e quer o "?" só com as
  linhas de `items:` (ex. a ajuda no WhatsApp). Sem nenhuma linha (sem `learn_href`, `news_href` e `items`), o
  componente não renderiza nada e o "?" some da barra.

```erb
<%= render Ss::HelpMenuComponent.new(learn_href: nil,
      items: [{ label: "Ajuda no WhatsApp", text: "Fale com o suporte", href: "https://wa.me/55...", icon: "chat", external: true }]) %>
```

- Teste `rails/sample/test/components/v1_77_0_web_test.rb`; catálogo `ss-help` (estado `so-itens`, por
  `sample/script/catalogo_v160.rb`); vitrine "v1.6 · Ajuda". O `SsHelpMenu` do Flutter fica para o card dos apps
  (`paridade.yml`). (Era a v1.53.0; renumerada sobre a v1.76.0.)

## v1.76.0: criar conta igual nos produtos (Ss::SignupFormComponent)

Pedido de minhasuite/issues#186 (as telas de criar conta do meu-financeiro, do minhas-vendas e do meu-gestor tinham
campos, rótulos e aviso de termos diferentes). O par do `Ss::LoginFormComponent` (v1.20.0), dentro do
`Ss::AuthLayoutComponent`. **Só web; peça nova; API igual** (nada muda para quem não usa).

- **Ordem:** slot `google` (com o divisor "ou com e-mail" só quando vem), Seu nome, E-mail, Senha, o bloco da empresa,
  "Criar conta" em largura inteira ("Criando…" pelo `data-turbo-submits-with`), "Já tem conta? Entrar" (`ss-link`) e,
  por último, o `Ss::TermsNoticeComponent` com "Ao criar a conta, você concorda com os Termos de uso e a Política de
  privacidade.".
- **Senha:** rótulo "Senha", ajuda "Mínimo 8 caracteres" (texto de ajuda, não placeholder), `minlength`,
  `autocomplete="new-password"` e o olho de mostrar senha; sem "Confirmar senha" (o mostrar senha faz o papel).
  `password_min:` (padrão 8) muda os dois.
- **`f.ss_password_field(reveal: true)`** (novo, opt-in, vale em qualquer form): o botão "Mostrar senha" (olho, alvo
  de 44 px) no fim do campo troca o `type` entre `password` e `text` (Stimulus `ss-password`), com `aria-pressed`, o
  rótulo "Mostrar senha"/"Ocultar senha" (`componentes_ui.form.password_show/password_hide`) e a senha oculta de novo
  ao enviar. Sem `reveal:`, o campo é o de antes. No app é o `SsTextField(obscureText:)` de cada tela.
- **Empresa:** `company: true` põe "Nome da empresa" (`company_name`, opcional, `autocomplete="organization"`).
  `invite: true` põe "Tem um código de convite?" (`with_invite` nao/sim) com o `ss-reveal`: "nao" mostra o Nome da
  empresa e "sim" mostra "Código do convite" (`invite_code`, `maxlength` 24, com ajuda, que some quando o campo tem
  erro); `invite_checked: true` abre no "Sim".
- **Parâmetros do produto:** `model:`, `scope:` e `id:` vão para o `ss_form_with` (`model: @user` → `user[name]`;
  `model: @signup, scope: ""` → `name`; sem model → `name`). Com model, o erro sai embaixo do campo e o foco vai ao
  1º campo errado (na ordem da tela); sem erro, ao nome. `values: { name:, email:, company_name:, invite_code:,
  password: }` força o valor (sem model, é o que volta no erro); a senha só volta se vier em `values`.
- Textos em `componentes_ui.signup.*` (pt-BR/en/es), trocáveis por `labels:`.

```erb
<%= render(Ss::SignupFormComponent.new(url: signup_path, login_url: login_path, terms_url: terms_path,
                                       privacy_url: privacy_path, company: true,
                                       values: params.permit(:name, :email, :company_name))) do |c| %>
  <% c.with_google { render "google", text: "signup_with", divider: false } if ENV["GOOGLE_CLIENT_ID"].present? %>
<% end %>
```

- Teste `rails/sample/test/components/v1_76_0_web_test.rb`; CSS `v1760_signup_web.css`; catálogo `ss-signup-form`
  (estados `simples`, `google`, `empresa`, `convite-nao`, `convite-sim`, `erro`). Sem par no Flutter: no app o
  cadastro é tela do produto (`paridade.yml`). JS novo: `ss_password_controller.js`.

## v1.75.1: Ctrl+K da moldura ignora keydown sem tecla (datalist do Chrome)

Pedido de minhasuite/issues#285. No Novo lançamento do meu-financeiro, escolher uma sugestão do `<datalist>` da
Descrição (clique ou Seta+Enter) abria a busca rápida, duas vezes. Ao escolher a sugestão o Chrome dispara um `keydown`
sem `key` (não é `KeyboardEvent`), e o filtro `ctrl+k`/`meta+k` do Stimulus só vale para `KeyboardEvent`: o evento
passava pelas duas ações do `Ss::AppShellComponent` e o `:prevent` delas ainda cancelava a escolha. **Só web; correção;
API igual.**

- **`ss-shell#search` sai calado** com `keydown` que não é `KeyboardEvent` ou que não tem `key`: sem `ss-shell:search`,
  sem `ss-command:open` e sem `preventDefault` (o valor escolhido vai para o campo).
- **O `:prevent` saiu das ações** `keydown.ctrl+k@window->ss-shell#search` e `keydown.meta+k@window->ss-shell#search`.
  O `preventDefault` passou para dentro do `search`, só no Ctrl/Cmd+K de verdade, **inclusive** quando a página tem
  paleta `ss-command` de atalho próprio (`data-ss-command-shortcut-value`), senão o navegador abre a busca dele.
- Nada mais muda: clique no botão de busca abre como antes, Ctrl+K com a paleta da moldura aberta fecha (v1.73.0), o
  desvio para a paleta de atalho próprio continua, Esc fecha a gaveta e o "/" (`ss-shell#slash`) é o mesmo.
- Quem escuta `keydown.ctrl+k` por conta própria fora da moldura não é afetado.

## v1.75.0: bloqueio por biometria/PIN no app (SsLockGate)

Pedido de minhasuite/issues#253 (parte 2 do #220): o bloqueio do meu-financeiro-app (`lib/core/platform/lock_gate.dart`)
vira peça do pacote para o Minhas Vendas e o Meu Gestor usarem. **Só app; peça nova; nada quebra.** No web quem protege é
o login e a sessão (paridade.yml em `so_app`).

- **Sem plugin nativo no pacote.** O pubspec continua sem `local_auth`: o app que usa o bloqueio põe o `local_auth` no
  pubspec dele (com `FlutterFragmentActivity`, tema AppCompat e `USE_BIOMETRIC` no Android) e traduz o resultado para
  `SsLockResult`: `authenticate` true → `ok`; false → `cancelled`; `LocalAuthException` (`noCredentialsSet` ou outra)
  ou qualquer erro → `unavailable`.
- **`SsLockGate(enabled:, authenticate:, title:, onSecure:, grace:, unlockLabel:, child:)`**, no `builder:` do
  `MaterialApp.router` (área logada), por dentro do `SsTextScaleClamp`:
  - tranca **só na abertura a frio** (flag estática: quem acabou de entrar com a senha não autentica de novo);
  - tranca de novo ao voltar depois de mais que `grace` (padrão 1 min) em segundo plano; `inactive` não marca a
    saída e o diálogo de biometria, enquanto autentica, não conta como saída;
  - fora do primeiro plano, com o bloqueio ligado, uma **capa** (fundo da página e cadeado) esconde a tela nos recentes;
  - o app fica montado por baixo (`Stack` + `Offstage`): trancar não recria telas nem a navegação;
  - `unavailable` destranca (aparelho sem biometria/PIN ou sem o plugin nunca prende a pessoa fora); `authenticate`
    que lança conta como `unavailable`; `cancelled` continua trancado, com o botão "Desbloquear";
  - `enabled` é reativo: desligar destranca na hora; `onSecure(bool)` é chamado na montagem e a cada mudança (o app liga
    ou limpa o `FLAG_SECURE` pelo canal `<produto>/window`).
- **`ssConfirmLockToggle(context, on:, authenticate:)` → `Future<bool>`**: o `onChanged` da chave "Bloquear com
  biometria". Desligar devolve `true` sem autenticar; ligar só devolve `true` com `ok`; `unavailable` mostra o aviso
  "Configure uma biometria ou PIN no aparelho primeiro." e devolve `false`; `cancelled` devolve `false` sem aviso.
- **Textos** `SsLockStrings` (pt/en/es): `unlock` ("Desbloquear"), `unavailable`, `covered` (nome da capa no leitor de
  tela). O `unlockLabel` passado ganha.
- `SsLockGate.debugResetColdStart()` (só teste) volta a flag da abertura a frio.

```dart
builder: (context, child) => SsTextScaleClamp(
  child: SsLockGate(
    enabled: ref.watch(biometricLockProvider),
    authenticate: () => deviceAuth('Desbloqueie para ver suas vendas'),
    onSecure: (on) => _window.invokeMethod<void>('setSecure', on).catchError((_) {}),
    title: 'Minhas Vendas bloqueado',
    child: child!,
  ),
),

SsMenuSwitch(
  label: 'Bloquear com biometria',
  value: ref.watch(biometricLockProvider),
  onChanged: (on) async {
    if (await ssConfirmLockToggle(context, on: on, authenticate: () => deviceAuth('Confirme para ativar o bloqueio'))) {
      await ref.read(biometricLockProvider.notifier).set(on);
    }
  },
),
```

- Catálogo: `ss-lock-gate` (trancado, autenticando, capa dos recentes, destrancado).
- **Paridade:** `so_app` `SsLockGate` (biometria/PIN é particularidade do app).
- Teste `flutter/test/v1750_test.dart`.

## v1.74.0: layout das páginas legais (Ss::LegalLayoutComponent)

Pedido de minhasuite/issues#184 (as páginas legais do Meu Financeiro, do Meu Gestor e do Minhas Vendas, cada uma com a
sua cópia do layout). O miolo do layout legal do minhas-vendas virou peça da gem. **Só web; nada quebra; peça nova.**

- **`Ss::LegalLayoutComponent(product:, title:, contact_email:, updated_on: nil, links: LINKS)`**: monta só o miolo do
  `<body>` (o `<head>` com tema, paleta, importmap, densidade e favicon continua em cada produto). Coluna de até 48rem
  (`.ss-legal`), a marca do produto na cor da paleta (`.ss-legal-brand`), o card `main.ss-card.ss-card-pad` com o
  `Ss::ProseComponent(tag: :article)`: `h1` = `title:`, "Última atualização: dd/mm/aaaa" (`.ss-legal-updated`, só com
  `updated_on:`) e o conteúdo do bloco. Embaixo, o rodapé apagado (`.ss-legal-footer`): "Privacidade · Termos ·
  Exclusão de dados · contato: <mailto>". `links:` troca os links (padrão `/privacidade`, `/termos`, `/exclusao`);
  `contact_email: nil` tira o contato. O respiro soma a área segura do celular (`viewport-fit=cover`).
- A view da página **não** põe `h1`, data nem `Ss::ProseComponent`: vêm do layout (senão saem duas vezes).

```erb
<%# app/views/layouts/legal.html.erb: o <head> do produto (ss_theme_head antes do CSS, importmap, ss_density_head) %>
<body class="ss-base ss-inputs min-h-screen" data-controller="ss-theme">
  <%= render(Ss::LegalLayoutComponent.new(product: "Meu Produto", title: content_for(:title),
                                          updated_on: @updated_on, contact_email: "contato@exemplo.com")) do %>
    <%= yield %>
  <% end %>
</body>
```

- Teste `rails/sample/test/components/v1_74_0_web_test.rb`; catálogo `ss-legal-layout` (com e sem data). Sem par no
  Flutter (`paridade.yml`, `so_web`): a página legal é servida no navegador e o app só abre a URL.

## v1.73.0: "/", teclas soltas e o rodapé da paleta iguais nos produtos

Pedido de minhasuite/issues#182 (atalhos e busca rápida iguais no Financeiro, no Vendas e no Gestor). **Só web; API
igual; o "/" muda de dono** (do `ss-filter-bar` para a moldura).

- **"/" na moldura** (`Ss::AppShellComponent`, `keydown@window->ss-shell#slash`): fora de campo, vai para a busca da
  tela, o 1º elemento com **`data-ss-search`** (no `<input>`, ou num elemento em volta dele; fora de `<dialog>`):
  abre o `<details>` recolhido em volta, dá o foco e seleciona o texto. Sem busca na tela, abre a mesma paleta do
  Ctrl+K (`search_action:` ou o 1º `dialog.ss-command`), também com `search: false`. Não responde com o foco num
  campo de texto ou `contenteditable`, com qualquer `dialog[open]`, com Ctrl/Alt/⌘ nem com `event.defaultPrevented`.
- **`Ss::FilterBarComponent`**: a busca com `shortcut: "/"` ganha `data-ss-search` sozinha, e o `ss-filter-bar` deixa
  de escutar o teclado (o `key` saiu): uma escuta só. **Aviso aos produtos:** o "/" agora precisa da moldura na
  página; campo de busca de tela fora da FilterBar ganha `data: { ss_search: true }` (ou `data-ss-search`).
- **Teclas soltas desligáveis:** `data-ss-single-keys="off"` em qualquer elemento da página cala o "/" e as teclas
  soltas do `Ss::ShortcutsComponent` (N, C, "g p"). O "?" segue abrindo a lista; Ctrl+K e P não mudam. O
  `ss-shortcuts` também ignora tecla solta com **qualquer** `dialog[open]` na página (antes, só com o dele).
- **Rodapé da paleta:** "Ctrl K de qualquer tela" sai sempre que a paleta abre por Ctrl+K: com atalho próprio
  (`shortcut:`) ou quando é a que a moldura abre (o `search_action:` da moldura desenhada antes na página ou, sem ele,
  a 1ª paleta desenhada depois dela), mesmo com `shortcut: nil`. A paleta de seletor (sem atalho, sem ligação com a
  moldura) fica sem a dica; `anywhere: true`/`false` força. Ctrl+K com a paleta da moldura aberta fecha.
- **`Ss::ShortcutsComponent`**: tecla modificadora (Ctrl, Alt, Shift, Cmd/⌘, Meta) junta com a seguinte numa tecla
  só: `keys: "Ctrl K"` sai como uma tecla "Ctrl K" (antes, "Ctrl depois K", como se fosse sequência); "g p" segue
  sequência. A tecla do atalho com `url:` não diferencia caixa: `keys: "N"` mostra "N" e responde ao "n" (a lista sai
  em maiúscula nos produtos, como P e ?).
- **`hint:` do item da paleta** = a área do menu onde a tela mora ("Vender", "Estoque"); fora das áreas, "Geral"; ação,
  a tecla ou "Ação". O grupo "Em qualquer tela" da lista do "?" é o mesmo nos produtos:

```erb
<%= render Ss::ShortcutsComponent.new(groups: [
      { title: "Ir para", items: [ { keys: "N", label: "Novo pedido", url: new_order_path } ] },
      { title: "Em qualquer tela", items: [ { keys: "Ctrl K", label: "Buscar" }, { keys: "/", label: "Buscar" },
                                            { keys: "P", label: "Esconder ou mostrar valores" }, { keys: "?", label: "Esta ajuda" } ] } ]) %>
<%= f.ss_search_field :search, label: "Buscar", data: { ss_search: true } %>   <%# a busca da tela, para o "/" %>
<div data-controller="pdv" data-ss-single-keys="off">…</div>                     <%# o caixa: N, C e "/" quietos %>
```

- Teste `rails/sample/test/components/v1_73_0_web_test.rb`; catálogo `ss-shell`, `ss-shortcuts`, `ss-filterbar` e
  `ss-command-palette` (estado `v1730-rodape-ctrl-k`). Sem par no Flutter: atalho de teclado e paleta são do web
  (`paridade.yml`). Subiram nesta entrega o meu-financeiro, o minhas-vendas e o meu-gestor.

## v1.72.1: dica do olho de valores igual nos produtos

Pedido de minhasuite/issues#174 (o Financeiro, o Vendas e o Gestor tinham três dicas diferentes no olho de valores).
**Só web; API igual; só texto.**

- `privacy.hide` em pt-BR passa de "Ocultar valores" a **"Esconder valores"**, igual ao `SsStrings` pt do Flutter (en
  "Hide values" e es "Ocultar valores" não mudam).
- `Ss::PrivacyToggleComponent`: a dica padrão (`hint:` sem valor) passa a ser **sempre** o `privacy.hide` com a tecla
  ("Esconder valores (P)"), mesmo com `label:` próprio; antes era o `label:` com a tecla, e o `label: "Valores"` do
  rodapé lateral dos produtos daria "Valores (P)". `hint: false` continua dando só o `label:`; `hint: "..."` vence.
  **Aviso aos produtos:** quem passa `hint:` explícito só para ter a dica pode tirá-lo ao subir a tag.

```erb
<%= render Ss::PrivacyToggleComponent.new(label: "Valores", text: true, css: "is-on-grad px-1 text-xs") %>
<%# aria-label "Valores", dica "Esconder valores (P)" %>
```

- Teste em `rails/sample/test/components/v18_web_test.rb` e `v1_72_1_web_test.rb`; catálogo `ss-icon-button`.

## v1.72.0: rodapé no item da caixa da IA (SsAiInboxItem(footer:) ↔ footer: do Ss::AiInboxComponent)

Pedido de minhasuite/meu-financeiro#172: a olhada da Eva põe "Útil / Não útil" em cada aviso, **na lista** da Caixa e
no detalhe. O voto já existia (v1.70.0), mas a linha da caixa não tinha onde pô-lo: no web a linha inteira é um `<a>` e
um form dentro dele é HTML inválido; no app a linha é um botão só no leitor de tela. **Acréscimo, API igual.**

- **App:** `SsAiInboxItem(footer: Widget?)` sai embaixo da linha (e do selo), alinhado ao título, **fora** do toque e da
  semântica da linha (o voto tem o toque e o nome próprios; tocar nele não abre o item).
- **Web:** `footer:` (HTML) no hash do item sai num `<div class="ss-ai-inbox-footer">` dentro do `<li>`, depois do link,
  alinhado ao título (`v1720_ai_inbox_footer_web.css`).
- Sem `footer`, a linha fica igual à da v1.61.0.

```erb
<%= render Ss::AiInboxComponent.new(items: itens.map { |i| { id: i.id, kind: :suggestion, title: i.titulo, href: caixa_path(i),
      footer: render(Ss::FeedbackVoteComponent.new(url: feedback_caixa_path(i), value: i.voto, question: false)) } }) %>
```

```dart
SsAiInboxItem(id: i.id, kind: SsAiInboxKind.suggestion, title: i.titulo,
  footer: SsFeedbackVote(value: i.voto, question: '', onVote: (v) => repo.votar(i.id, v)))
```

- Catálogo: `ss-ai-inbox-footer` nos dois lados (sem voto e marcado). Paridade: sem par novo, só o `footer` dos dois lados.
- Testes: `flutter/test/v1720_test.dart` e `rails/sample/test/components/v1_72_0_web_test.rb`.

## v1.71.0: PeriodPicker com De/Até em pt-BR

Pedido de minhasuite/issues#235 (volta 2): os De/Até do `Ss::PeriodPickerComponent` eram `<input type="date">` e saíam
no idioma do navegador (mm/dd/yyyy num Chrome en-US), no filtro de período dos relatórios. Agora são o mesmo campo de
data pt-BR do `f.ss_date_br_field` e do `Ss::DateRangeComponent` (v1.49.0). **Só web; API igual.**

- **Os names e os params continuam iguais:** `from_name:`/`to_name:` (padrão `from`/`to`) ficam no hidden, em
  `aaaa-mm-dd`; o visível é `type=text` (dd/mm/aaaa, `inputmode=numeric`, sem name) e guarda o `id` do `<label>`
  (`<id>-de`/`<id>-ate`). `days_param:`, `show_range: false`, os atalhos (links GET), as setas do mês e o modo sem JS
  não mudam. Calendário da gem em pt-BR no botão ao lado (Esc fecha e devolve o foco ao botão).
- **Atalho com JS:** escreve o ISO no hidden e o dd/mm/aaaa no visível dos dois campos e dispara **um** `change` (no
  Até): o auto-envio do `form.ss-filters` envia uma vez só. O atalho marcado e o título do mês comparam os ISO.
- **Até antes do De:** o `min` do Até acompanha o De também no navegador (o calendário do Até desliga os dias antes
  do De, aqui e no `Ss::DateRangeComponent`); a data digitada antes do De fica inválida, com `.is-invalid` no campo,
  `aria-invalid`/`aria-describedby` no visível e o aviso `period_picker.invalid` embaixo. Os dois campos alinham pelo
  topo (o De não desce quando o aviso aparece).
  O Até é conferido no mesmo `change` do De: num filtro que se envia sozinho no `change` (`requestSubmit`), o De
  posto depois do Até não envia (o Até inválido segura o envio), e o aviso fica na tela.
- **Celular (até 40rem):** nos dois componentes de período o botão do calendário fica um pouco mais estreito (alvo de
  toque de 44 × 44 mantido) e o espaço entre De e Até cai para .5rem, para "dd/mm/aaaa" caber inteiro dentro da barra
  de filtros.
- O markup do campo de data dos dois componentes de período saiu de um helper só (`ss_date_br_input`, no
  `Ss::BaseComponent`).
- **Quem usa o PeriodPicker passa ao campo pt-BR ao subir a tag:** meu-financeiro (na v1.46.0) e minhas-vendas
  (relatórios). Spec que procurava `input[name=from][type=date]` passa a achar o hidden (`input[type=hidden][name=from]`)
  e o `aria-invalid` no visível; os params conferidos não mudam.
- Nota do `f.ss_date_br_field` (v1.49.0): quando o valor do model não é uma data válida (por exemplo, um texto que
  voltou de um erro de validação), o campo volta **vazio**; o que a pessoa digitou não volta. Valide no model para que
  o valor guardado seja `Date` (ou `nil`).
- CSS em `v1710_periodo_br_web.css`. Teste `rails/sample/test/components/v1_71_0_web_test.rb` e, no navegador (Chromium em
  en-US contra a vitrine rodando), `rails/sample/test/js/ss_period_picker_check.mjs` (comando no arquivo); catálogo
  `ss-period-picker` e vitrine "Formulários › Campos" (PeriodPicker), no claro e no escuro.

## v1.70.0: voto "Útil / Não útil" (SsFeedbackVote ↔ Ss::FeedbackVoteComponent)

Pedido de minhasuite/meu-gestor#205: os avisos da IA (insight, sugestão, relatório) precisam de um "isto ajudou?" e não
havia peça de voto (o `SsAiInbox` e o `SsApprovalCard` não têm). **Peça nova nos dois lados; acréscimo, API igual.**

- **Dois botões lado a lado** com o polegar (para cima/para baixo) **e o rótulo em texto** ("Útil", "Não útil"; nunca
  só ícone), com a pergunta opcional antes ("Este aviso ajudou?"). Valores: `util` e `nao_util`.
- **Marcado:** o botão do voto atual fica na cor da marca, com o polegar preenchido (`Semantics(selected: true)` no app,
  `aria-pressed="true"` no web). Tocar de novo no mesmo voto não faz nada; tocar no outro troca o voto.
- **Enviando:** os dois travados (sem duplo envio) e o carregando no lugar do polegar do botão tocado.
- **Erro:** "Não deu para enviar seu voto." e **"Tentar de novo"**, que repete o último voto; o marcado continua o de antes.
- **Desligado:** `enabled: false` ↔ `disabled: true` (o voto marcado continua visível).
- **Textos** `SsFeedbackStrings` ↔ `componentes_ui.feedback_vote.*` (`question`, `useful`, `not_useful`, `sending`,
  `error`, `retry`) em pt/en/es; o rótulo passado ganha.

**App:** `SsFeedbackVote(value:, onVote:, question:, usefulLabel:, notUsefulLabel:, enabled:)`. O `onVote(valor)` é um
`Future<void>` que o produto completa ao gravar (lançou = estado de erro). Depois de um envio que deu certo o voto fica
marcado mesmo que o pai ainda não tenha trocado o `value`; quando o `value` muda, ele manda. `question: ''` tira a
pergunta visível (ela continua como nome do grupo no leitor de tela). `SsFeedbackVote.useful`/`.notUseful` são as
constantes dos valores.

```dart
SsFeedbackVote(
  value: insight.feedback, // null, 'util' ou 'nao_util'
  onVote: (v) => api.post('/api/v1/insights/${insight.id}/feedback', data: {'value': v}),
)
```

**Web:** `Ss::FeedbackVoteComponent(url:, value:, name: "value", question:, useful_label:, not_useful_label:, error:,
retry_value:, disabled:, sending:, params:, http_method: :post)`. Um `<form>` só com os dois `<button name="value">`
(o marcado é `type="button"`, não envia). Ao enviar, cada botão liga o **`ss-busy`** (o mesmo do
`Ss::ButtonComponent(busy:)`, v1.28.0/v1.40.0): o form ganha `aria-busy` e os outros travam, também fora do Turbo; o
tocado gira no lugar do polegar com "Enviando…"; o erro de rede do Turbo devolve tudo ao normal. (Não usa o
`data-turbo-submits-with`: ele troca o miolo do botão e briga com o `ss-busy` na volta.) `sending: "util"` renderiza o
enviando pelo servidor. `error:` (texto ou `true` para o do idioma) mostra a linha de erro com `role="alert"` e o
"Tentar de novo", que reenvia `retry_value:` (sem ele, só a mensagem). `question: false` tira a pergunta visível (fica
no `aria-label` do grupo). CSS `.ss-feedback-vote` (`v1700_feedback_vote_web.css`): tokens, foco visível, alvo de 44 px
no celular.

```erb
<%= render Ss::FeedbackVoteComponent.new(url: insight_feedback_path(insight), value: insight.feedback) %>
<%# a ação responde com o componente de novo (turbo_stream.replace) ou, se falhou, com error: e retry_value: %>
<%= render Ss::FeedbackVoteComponent.new(url: insight_feedback_path(insight), value: insight.feedback,
      error: true, retry_value: params[:value]) %>
```

- Catálogo: `ss-feedback-vote` nos dois lados (normal, marcado, enviando, erro, desligado; no web também sem pergunta).
- **Paridade:** par novo `SsFeedbackVote: "Ss::FeedbackVoteComponent"`.
- Testes: `flutter/test/v1700_test.dart` e `rails/sample/test/components/v1_70_0_web_test.rb`.

## v1.69.0: hora com minutos dentro dos componentes (ss_trust_clock)

Achado no meu-financeiro#167 (Caixa da Eva): o `ss_trust_clock` chamava `format(...)` e, dentro de um ViewComponent,
esse nome é o `ViewComponent::Base#format` (sem argumentos), não o `Kernel#format`. Toda hora com minutos ("14h35")
quebrava a página com `ArgumentError`: no `Ss::ApprovalCardComponent`, o "Vale até … às …" do pendente e o "Aprovado
por … em … às …" do decidido. **Só web; correção; API igual** (o helper agora chama `Kernel.format`; hora cheia já
funcionava e sai igual).

- Teste `rails/sample/test/components/v1_69_0_web_test.rb` (o cartão com validade e decisão às 14h35, em pt, en e es).
  Sem par novo no app (o `SsApprovalCard` formata a hora no Dart).

## v1.68.0: texto digitado do ConfirmDanger no envio (param:)

Pedido de minhasuite/issues#173 (confirmações de perigo iguais no Financeiro, no Vendas e no Gestor): o campo do
`Ss::ConfirmDangerComponent` ficava fora do `<form>` do rodapé, então o servidor não recebia o que a pessoa digitou e
não tinha como conferir de novo. **Só web; acréscimo; API igual** (sem `param:` o HTML é o mesmo de antes).

- **`param:`** (Symbol/String, padrão `nil`): o campo ganha `name="<param>"` e `form="<uid>-f"`, e o form do rodapé
  ganha o `id` correspondente. O campo continua no mesmo lugar do diálogo (nada muda no layout) e vai no envio:
  `params[:confirm]`. Sem campos escondidos extras.
- **Conferir no servidor** do mesmo jeito que o JS libera o botão: sem diferença de maiúsculas e sem os espaços das
  pontas (`a.to_s.strip.downcase == b.to_s.strip.downcase`). O botão travado já impede o envio no navegador; a
  conferência do servidor é a segunda barreira.
- Enter com o nome certo envia (o campo faz parte do form); com o nome errado, continua balançando o campo.

```erb
<%= render Ss::ConfirmDangerComponent.new(name: company_label(current_tenant), param: :confirm,
      url: settings_account_path, title: "Excluir sua conta?", text: deletion_summary(current_user),
      trigger_label: "Excluir conta", confirm_label: "Excluir conta") %>
```

```ruby
def nome_confirmado? = params[:confirm].to_s.strip.downcase == company_label(current_tenant).to_s.strip.downcase
```

- Teste `rails/sample/test/components/v1_68_0_web_test.rb`; catálogo `ss-confirm` (estado `com-param`); vitrine
  "Retorno e avisos". Par no app: o `showSsConfirmIrreversible`/`showSsDeleteAccount` já confere no próprio diálogo
  (`paridade.yml`). Subiram nesta entrega o meu-financeiro, o minhas-vendas e o meu-gestor (excluir conta e zerar dados).

## v1.67.0: contador no rodapé da paginação (pagy:)

Pedido de minhasuite/issues#180: o Meu Financeiro, o Minhas Vendas e o Meu Gestor mostravam a paginação de três jeitos
(texto, tamanho de letra e o que fazer com uma página), com o contador num partial de cada produto. Agora o rodapé
inteiro é do `Ss::PaginationComponent`. **Só web; acréscimo; API igual** (quem não passa `pagy:` vê o mesmo de antes,
inclusive o `total:` "N itens" e o sumiço com uma página).

- **`pagy:`**: qualquer objeto com `page`, `pages`, `from`, `to` e `count` (duck typing; não depende da gem pagy).
  O `page`/`pages` saem dele e o contador aparece à esquerda dos botões, no `.ss-dt-total num` (.78rem, muted,
  tabular): "21–40 de 230 registros"; com **uma página**, só "7 registros" (ou "1 registro"), sem anterior, números
  nem próxima; com **zero registros**, não renderiza nada. Os números saem com o separador de milhar do idioma
  ("1.230", "1,230"). Textos em `componentes_ui.pagination.range` e `componentes_ui.pagination.count.one/other`
  (pt-BR, en, es).
- **Layout** (`v1670_paginacao_web.css`): contador à esquerda e botões à direita; abaixo de 640px os dois empilham
  centrados. Por padrão o rodapé tem a margem em cima do `.ss-pagination`; **`inset: true`** é o rodapé dentro de card
  (sem margem, borda em cima `var(--line)` e respiro interno), para o produto não precisar de wrapper.

```erb
<%# abaixo da lista %>
<%= render Ss::PaginationComponent.new(pagy: @pagy, params: request.query_parameters) %>
<%# dentro do card, com a url do pagy %>
<%= render Ss::PaginationComponent.new(pagy: @pagy, url: ->(n) { pagy_url_for(@pagy, n) }, inset: true) %>
```

- Teste `rails/sample/test/components/v1_67_0_web_test.rb`; catálogo `ss-pagination` (estados `v1670-contador`,
  `v1670-uma-pagina` e `v1670-inset`) e a vitrine "Página, confirmação, paginação e paleta de comandos". Sem par no
  Flutter: o app lista com rolagem infinita (`paridade.yml`).

## v1.66.0: ícone da aba do navegador (ss_favicon_tag)

Pedido de minhasuite/issues#167: só o Meu Financeiro tinha ícone na aba, com o `<link rel="icon">` escrito à mão em
cada layout. **Só web; helper novo; API igual.**

- **`ss_favicon_tag(href = nil, type: nil)`** (`ComponentesUi::Helpers`): um único `<link rel="icon">`. Sem `href`
  (ou em branco), o `/icon.svg` do `public/` do produto. `type:` informado vale; sem ele, a extensão do caminho, sem a
  query, diz o tipo (`.svg` → `image/svg+xml`, `.png` → `image/png`, `.ico` → `image/x-icon`); extensão desconhecida
  sai sem `type` (o navegador fareja o arquivo), caso da representação do Active Storage, que nem sempre termina na
  extensão final: passe `type:` nela. `href` e `type` saem escapados.
- O ícone é do produto (`public/icon.svg`: quadrado de 100×100 com cantos de 26 e o gradiente da marca, glifo branco
  grosso, sem texto, que se lê em 16 px nas abas clara e escura). Teste em `rails/test/helpers_test.rb`.

```erb
<%# no <head>, uma vez %>
<%= ss_favicon_tag %>
<%# logo de um cliente (variante PNG do Active Storage) %>
<%= ss_favicon_tag(url_for(empresa.logo.variant(:mark)), type: "image/png") %>
```

Subiram nesta entrega o minhas-vendas (todas as telas; na loja online, o logo da empresa), o meu-gestor e o
meu-financeiro.

## v1.65.0: asterisco do obrigatório no combobox (Ss::ComboboxComponent(required:))

Pedido de minhasuite/meu-financeiro#163 (tirar o "(opcional)" e o `*` escrito à mão nos formulários do Meu Financeiro).
O combobox não tinha o `*` da v1.52.0, e o produto escrevia "Pessoa *" no `label:`. **Só web; acréscimo, API igual.**

- **`required: true`** no `Ss::ComboboxComponent` põe no rótulo o mesmo `<abbr class="ss-req" title="obrigatório">*</abbr>`
  do FormBuilder (`ss_req`, texto `componentes_ui.form.required`) e `aria-required="true"` no input visível. Vale também
  no modo múltiplo.
- Sem `required:` (ou `required: false`) o HTML é o de antes.
- Catálogo: estado "obrigatório" no `ss-combobox`.
- **Paridade:** sem par novo; o app valida no próprio formulário (como na v1.52.0).

```erb
<%= render Ss::ComboboxComponent.new(name: "transaction[person_id]", label: "Pessoa", url: people_path(format: :json),
      required: true, error: @transaction.errors[:person]) %>
```

## v1.64.0: erro do servidor embaixo do combobox (Ss::ComboboxComponent(error:))

Pedido de minhasuite/minhas-vendas#138 (erro no campo sem perder o digitado em visitas, promoções, produção e conversas).
O campo de busca (cliente, produto, insumo) não tinha onde mostrar o erro do model, que ficava só no resumo do topo.
**Só web; acréscimo, API igual.**

- **`error:`** (texto ou lista de mensagens, como `@visit.errors[:person]`) no `Ss::ComboboxComponent`. Com erro, o `.ss-field`
  ganha `.is-invalid`, sai `<small class="ss-field-error" id="<id>_error">` depois do help (o help some, como no FormBuilder),
  e o input visível ganha `aria-invalid="true"` e o `<id>_error` no `aria-describedby` (junto do `<id>-help`). Lista vazia ou
  `nil` = sem erro. Mensagens com a primeira letra maiúscula e repetidas juntadas, como o `ss_error` do FormBuilder.
- Vale no modo múltiplo (`multiple: true`): a caixa dos chips (`.ss-tags-box`) ganha a borda de perigo
  (`v1640_combobox_erro_web.css`).
- Sem `error:` o HTML é o de antes.
- Catálogo: estado "com erro" no `ss-combobox` e no `ss-combobox-multiple`.
- **Paridade:** sem par novo; no app o erro do campo de busca é o `errorText` que o produto passa ao `SsField`.

```erb
<%= render Ss::ComboboxComponent.new(name: "visit[person_id]", label: "Cliente", url: people_path(format: :json),
      value: @visit.person_id, text: @visit.person&.name, error: @visit.errors[:person]) %>
```

## v1.63.0: corpo da página em grade (Ss::PageComponent(grid: true))

Pedido de minhasuite/meu-financeiro#105: o meu-financeiro repetia em 18 telas a classe de contorno
`css: "[&>.ss-page-body]:grid [&>.ss-page-body]:grid-cols-[minmax(0,1fr)] [&>.ss-page-body]:gap-4"` para pôr o corpo do
`Ss::PageComponent` em grade. **Só web; acréscimo, API igual.**

- **`grid: true`** no `Ss::PageComponent`: o `.ss-page-body` ganha `.is-grid` (`display: grid`,
  `grid-template-columns: minmax(0, 1fr)`, `gap: 1rem`), o mesmo resultado da classe de contorno.
  `render Ss::PageComponent.new(title: "Contas", grid: true) { ... }`.
- Sem a opção, o HTML é o de antes. Com `grid: true` e sem bloco (só cabeçalho), continua sem `.ss-page-body`.
- CSS em `v1630_page_grid_web.css`; demo na vitrine (Layout e página) e estado "grade" no catálogo (`ss-page`).
- **Paridade:** sem par novo; no app o corpo da tela já é coluna (`SsScreenHeader` + lista).

## v1.62.0: cartão de aprovação com falha e aviso de mudança (SsApprovalCard ↔ Ss::ApprovalCardComponent)

Pedido de meu-gestor#198 (Caixa da Eva no Meu Gestor). **Acréscimo retrocompatível**: quem não passa nada vê o mesmo da
v1.61.0. Sem par novo.

- **Estado falhou** (`SsApprovalState.failed` ↔ `state: :failed`): a execução deu erro. Selo "Falhou" (cor de perigo,
  com o nome em texto), bloco "Não deu para executar" com a mensagem do produto (`failureMessage:` ↔ `failure_message:`),
  sem Aprovar, Recusar nem validade. Editar continua (com `onEdit` ↔ `edit_href:`) para abrir a origem.
- **Aviso de mudança** (`notice:` ↔ `notice:`, título em `noticeTitle:` ↔ `notice_title:`, padrão "O dado mudou"): bloco de
  alerta acima dos botões, só no pendente/enviando, para "o dado mudou desde que preparei" (a pessoa aprova a versão nova
  de propósito).
- **Recusar com motivo no web** (`reject_prompt: "id"`): o Recusar vira um botão que abre o `Ss::PromptDialogComponent`
  desse id (motivo obrigatório). No app é o próprio `onReject` que pergunta (`askText` do produto).
- Textos novos `stateFailed`, `failedResult`, `noticeTitle` ↔ `componentes_ui.agent.state_failed`, `failed_result`,
  `notice_title` (pt, en, es). Catálogo: estados "falhou" e "aviso de mudança" nos dois lados.

```dart
SsApprovalCard(ai: true, assistantName: 'Eva', summary: item.summary, state: SsApprovalState.failed,
  failureMessage: item.errorMessage, onEdit: abrirOrigem)
SsApprovalCard(ai: true, assistantName: 'Eva', summary: item.summary, notice: item.changeNote,
  noticeTitle: 'Mudou desde que preparei', onApprove: aprovar, onReject: recusar)
```

```erb
<%= render Ss::ApprovalCardComponent.new(ai: true, assistant: "Eva", summary: item.summary, state: :failed,
      failure_message: item.error_message, edit_href: origem_path) %>
```

## v1.61.0: caixa da IA e cartão de aprovação (SsAiInbox ↔ Ss::AiInboxComponent, SsApprovalCard ↔ Ss::ApprovalCardComponent)

Pedido de minhasuite/issues#265 (peças P1 e P2 da Eva agente do Meu Gestor, `meu-gestor-workspace/docs/PROPOSTA-EVA-AGENTE.md`).
As duas peças são **genéricas**: nada de "Eva" no código; o nome do assistente e os textos entram por parâmetro, com
padrão nos textos do pacote e da gem (pt, en, es: `SsAgentStrings` ↔ `componentes_ui.agent.*`). **Acréscimo; nada muda
de assinatura** (o `SsChatActionCard`/`Ss::ChatActionComponent` e o `SsAiActionPreview` ficam como estavam).

- **Caixa da IA** (`SsAiInbox` ↔ `Ss::AiInboxComponent`): a lista do que o assistente produziu, com os tipos sugestão,
  ação preparada e relatório. Recebe a lista inteira e **filtra sozinha** por tipo (Todos, Sugestões, Ações, Relatórios),
  com a contagem de cada um no filtro ("Ações 2", em DM Mono).
  - Item: `SsAiInboxItem(id:, kind: SsAiInboxKind.action, title:, summary:, at:, atText:, unread:, status:, statusVariant:)` ↔
    hash `{ id:, kind: :action, title:, summary:, at:, at_text:, unread:, href:, status:, status_tone: }`. Cada linha é o
    `SsListItem`/`Ss::ListItemComponent`: ícone e **nome do tipo em texto**, título, resumo numa linha (…), data relativa
    (`at:` com fuso, no fuso do aparelho / `Time.zone`; `atText:`/`at_text:` põe o texto pronto) e o selo opcional de
    situação (`SsBadge`/`Ss::BadgeComponent`: "Expira em 3 h", "Aprovado"). O novo tem o ponto na cor da marca e "Novo"
    em texto, e o leitor de tela começa por "Novo".
  - App: filtro interno ou controlado (`filter:` + `onFilterChanged:`, `SsAiInboxFilter`) no `SsChipBar` de
    `SsFilterChip(count:)`; `onOpen:` recebe o item; `loading:` (o `SsSkeleton` da lista) e `error:` (o `SsErrorView` com
    "Tentar de novo" pelo `onRetry:`). Não rola sozinha: vai no `ListView`/sliver da tela.
  - Web: `filter:` (símbolo ou o slug da URL: `todos`, `sugestoes`, `acoes`, `relatorios`) e `filter_href:` (recebe o slug,
    padrão `"?tipo=<slug>"`); o filtro é o `Ss::SegmentedComponent(scroll: true)` com links, **sem JS**. A página chega
    pronta: sem carregando nem erro.
  - Vazio geral ("Nada por aqui ainda", com o nome do assistente: `assistantName:`/`assistant:`) e vazio do filtro
    ("Nenhuma ação preparada", com "Ver todos"), com textos diferentes.
  - **Badge do menu:** é o que o menu já tem, `SsNavItem(badge:)` ↔ o `badge:` do item no `Ss::AppShellComponent` (0 some).
    A contagem de novos no web: `Ss::AiInboxComponent.unread(itens)`.
- **Cartão de aprovação** (`SsApprovalCard` ↔ `Ss::ApprovalCardComponent`): pede a autorização antes de mudar dado do
  negócio, para a ação preparada pela IA **ou a aprovação humana** (alçada, fluxo). `ai: true` põe o ✦ (`SsAiMark` /
  `.ss-ai-badge`) com o nome do assistente; sem ele, o rótulo é `kicker:` ("Aprovação", "Alçada").
  - O que muda (`summary:`, texto de negócio pronto do produto), os `details:` opcionais (rótulo, valor; valor em DM Mono),
    o porquê (`reason:`, em bloco rotulado) e a validade (`expiresAt:`/`expires_at:` com fuso): "Vale até 15/12 às 14h" ou,
    faltando menos de 24 h, "Expira em 3 h", no fuso local (`now:` fixa o agora no teste).
  - Aprovar é o principal; Editar é opcional (some sem `onEdit:`/`edit_href:`); Recusar é secundário e não é vermelho.
    Web: Aprovar e Recusar são forms (`button_to`, `http_method:` padrão post para `approve_url:`/`reject_url:`), Editar é
    link. **O cartão não executa nada**: só mostra e devolve a escolha.
  - "Ver alterações" (`onReview:` ↔ `review_dialog:`) abre a prévia que já existe (`showSsAiActionPreview` ↔
    `Ss::AiActionPreviewComponent` no `Ss::DialogComponent`), no padrão do `SsChatActionCard`; o cartão não redesenha o
    antes/depois.
  - Estados (`SsApprovalState` ↔ `state:`), cada um com o nome em texto no selo do topo: **pendente** (com a validade
    vencida vira expirado sozinho), **enviando** (o carregando no Aprovar, Editar/Recusar travados; no web o servidor
    renderiza assim e, ao enviar, o `ss-chat-action#busy` que já existe trava os botões e o `data-turbo-submits-with` troca
    o texto: nada de Stimulus novo), **expirado** ("Expirou em …", sem botões; "Preparar de novo" só com
    `onPrepareAgain:`/`prepare_again_url:`), **executado** ("Aprovado por <`decidedBy`> em <`decidedAt`>") e
    **recusado** ("Recusado por …"), sem botões.

```dart
SsAiInbox(items: itens, assistantName: 'Eva', onOpen: (i) => context.push('/caixa/${i.id}'))

SsApprovalCard(
  ai: true, assistantName: 'Eva',
  summary: 'Criar pedido de compra: Laticínios Serra Azul, 3 itens, R\$ 1.837,20',
  details: const [('Fornecedor', 'Laticínios Serra Azul'), ('Total', 'R\$ 1.837,20')],
  reason: 'O queijo acaba em 2 dias.', expiresAt: acao.expiraEm,
  state: enviando ? SsApprovalState.sending : SsApprovalState.pending,
  onApprove: aprovar, onEdit: editar, onReject: recusar,
  onReview: () => showSsAiActionPreview(context, changes: acao.mudancas),
)
```

```erb
<%= render Ss::AiInboxComponent.new(items: @itens, filter: params[:tipo], assistant: "Eva",
      filter_href: ->(slug) { caixa_path(tipo: slug) }) %>

<%= render Ss::ApprovalCardComponent.new(id: dom_id(acao), ai: true, assistant: "Eva", summary: acao.resumo,
      details: acao.detalhes, reason: acao.porque, expires_at: acao.expira_em, state: acao.estado,
      decided_by: acao.aprovador&.nome, decided_at: acao.decidida_em,
      approve_url: aprovar_acao_path(acao), reject_url: recusar_acao_path(acao), edit_href: edit_acao_path(acao),
      review_dialog: "previa-#{acao.id}") %>
```

Cores só de `SsColors`/variáveis da suíte, espaço pela densidade, alvo de 48 no app e números e datas em DM Mono
(CSS em `v1610_agent_web.css`). Testes `flutter/test/v1610_test.dart` (com o `ssA11yAudit` no texto grande, claro,
escuro, OLED e as três densidades) e `rails/sample/test/components/v1_61_0_web_test.rb`; catálogo `ss-ai-inbox`,
`ss-ai-inbox-badge` e `ss-approval-card` (`catalogo_v1610.dart`, `rails/sample/script/catalogo_v1610.rb`).
`paridade.yml` com os dois pares.

## v1.60.0: formulário de cadastro em dois modos (Ss::CrudFormComponent)

Pedido de minhasuite/issues#203 (onde abrir criar/editar no web). O meu-financeiro abria todo cadastro num modal feito no
produto (`web/shared/_crud_form_modal` + `CrudFormHelper`); o minhas-vendas e o meu-gestor, em página. A regra agora está
na skill `ux-design` (na linha, modal ou página) e a peça do modo modal/página veio para a gem. **Só web; só acréscimo.**

- **`Ss::CrudFormComponent.new(title:, back:, subtitle: nil, modal: nil, size: :md)`**: o mesmo `new`/`edit` em dois
  modos. `modal:` padrão = `turbo_frame_request?` (o link com `data-turbo-frame="modal"` abre no modal global do layout;
  o link direto para `/new` ou `/edit`, ou o 422 de um envio da página, abre em página).
  - **Modal:** `<turbo-frame id="modal">` (o frame que pediu; `frame_id:` troca) com o cabeçalho do diálogo
    (`.ss-dialog-panel-head`: título, subtítulo e o X com `data-ss-dialog-dismiss`), preso no alto enquanto o corpo rola,
    o aviso de salvo (`notice:`, padrão `flash[:notice]`) e o conteúdo.
  - **Página:** `Ss::PageComponent` com "Voltar" (`back:`) e o conteúdo num card da largura do modal (`size: :md` 32rem,
    `:lg` 44rem); `card: false` tira o card. Põe o título da aba (`content_for :title`) se a tela não pôs.
  - **`c.actions(f, save_and_new: record.new_record?)`**: o `Ss::FormActionsComponent` do modo (no modal, preso no fim e
    o Cancelar fecha; na página, solto e o Cancelar volta para `back:`). O "Salvar e criar outro" (`name="save_and_new"`,
    `data-ss-dialog-keep-open`) só aparece no modal e só ao criar; o bloco entra antes do Salvar.
- **`Ss::DialogComponent(mobile: :full)`**: no celular (< 640 px) o diálogo ocupa a tela em vez da folha de baixo, com o
  rodapé dos botões à vista (todo diálogo com um `Ss::CrudFormComponent` dentro também). O frame vazio carregando mostra o
  esqueleto do formulário (antes, um painel em branco).
- **`ss-dialog`:** ao fechar, o foco volta ao link ou botão que abriu (o `<dialog>` só devolvia ao que estava focado no
  `showModal`, e o Safari não foca link clicado); ao carregar, o foco vai ao 1º campo com erro (`aria-invalid`), senão ao
  1º campo; sem cabeçalho, o nome do diálogo acompanha o h1/h2 de cada resposta (antes ficava o `title:` do layout).
- `Ss::EmptyStateComponent` (e o `empty:` do `Ss::DataTableComponent`): `primary:`/`secondary:` aceitam `data:` (o
  "Nova tabela" do vazio abre no modal com `data: { turbo_frame: "modal" }`).
- Controller do produto: `422` com o `new`/`edit` no erro (o frame volta com o erro dentro do modal); no sucesso pelo
  modal, `turbo_stream.refresh` com o flash (fecha e atualiza a lista); com `save_and_new`, redirect para o `new` com o
  aviso (o modal fica aberto, limpo); pelo link direto, o redirect de sempre.

```erb
<%# layout: o modal global %>
<%= render Ss::DialogComponent.new(id: "modal-dialog", title: "Formulário", global: true, header: false, mobile: :full) %>

<%# new.html.erb e edit.html.erb %>
<%= render(Ss::CrudFormComponent.new(title: "Nova tabela de preço", back: price_lists_path)) do |c| %>
  <%= ss_form_with model: @list do |f| %>
    <%= f.ss_text_field :name, label: "Nome", required: true %>
    <%= c.actions(f, save_and_new: @list.new_record?) %>
  <% end %>
<% end %>

<%# na lista %>
<%= link_to "Nova tabela", new_price_list_path, class: "ss-btn ss-btn-primary", data: { turbo_frame: "modal" } %>
```

- Teste `rails/sample/test/components/v1_60_0_web_test.rb` (os dois modos, o padrão pelo frame, o rodapé, o aviso, o
  `mobile: :full`, o CSS e o controller); catálogo `ss-crud-form` (modal e página); `paridade.yml` em `so_web` (o padrão
  do app, folha de baixo × tela, fica para card próprio). Produto que subir: nada muda sem usar a peça; o foco ao
  fechar e o nome do diálogo valem para todo `Ss::DialogComponent`.

## v1.59.0: SsPagedList.fetch (a lista paginada que busca as páginas e monta a tela)

Pedido de minhasuite/issues#249 (parte 4 da #217): o app do Meu Financeiro tinha um `PagedList` próprio (paginação da
API, estados, grupos por dia com total, remoção do "Desfazer" e recarga por chave) e o `SsPagedList` era só um
`ListView` com rodapé. O que faltava entrou aqui. **Só Flutter; acréscimo; o construtor antigo não muda.**

Quem já tem os itens (o provider) e só quer paginar debaixo do `SsScreenHeader` usa o `SsAsyncSliver(hasMore:,
onLoadMore:)` da v1.58.0. O `.fetch` é para quando a própria lista busca as páginas na API e cuida dos estados.

- **`SsPagedList.fetch(fetch:, itemBuilder:, emptyTitle:, …)`**: busca as páginas sozinha (`fetch(1)`, `fetch(2)`…),
  pede a seguinte a 400 px do fim e para quando a página diz que não há mais. A página é a **`SsPage<T>(items,
  hasMore:, meta:)`**; o app converte a paginação da API dele (`SsPage(p.items, hasMore: p.meta.hasNext, meta: p.meta)`).
- **Cabeçalho:** com `title:` a lista vai dentro do `SsScreenHeader` (encolhe ao rolar), com `subtitle:`, `actions:`,
  `headerBottom:` (chips, busca) e `headerBottomHeight:`; sem `title:`, só a lista com o puxar para atualizar.
  `header:` fica acima dos itens e rola com eles (chips de filtro, totais, dica).
- **Estados:** a 1ª página carregando mostra o `SkeletonList`; o erro, o `SsErrorView` com "Tentar de novo" (texto por
  `errorMessage:`); sem conexão (`isOffline:`), a ilustração de sem rede com "Tentar de novo"; `errorBuilder:` põe uma
  tela do app no lugar do erro quando devolve um widget (o plano exigido). Lista vazia: `SsEmptyState` com
  `emptyTitle:`, `emptySubtitle:`, `emptyIllustration:`/`emptyIcon:` e a ação (`emptyActionLabel:`/`onEmptyAction:`).
  Erro ao carregar mais deixa o que já veio e o rodapé mostra o erro com "Tentar de novo", que refaz **a página que
  falhou**: se foi a 1ª (puxar para atualizar ou `refresh()` sem rede com a lista na tela), recarrega do zero, mesmo
  no fim da lista; nunca emenda a página seguinte nos itens velhos.
- **Recarga:** mudou `reloadKey:` (filtro, busca)? Recarrega do zero **sem recriar** o `header`/`headerBottom` (o campo
  de busca não perde o foco a cada letra). A resposta de um filtro antigo que chega depois da do novo é descartada.
  Se a carga do filtro novo falhar, os itens do filtro antigo saem e o erro ocupa a lista inteira.
  `onFirstPage:` recebe a 1ª página de cada carga (totais do filtro em `meta`).
- **Grupos:** `sectionOf:` (o dia) põe um `SsGroupHeader` quando o grupo muda; `sectionTotal:` recebe os itens do grupo
  já carregados e o total se completa quando a página seguinte traz mais do mesmo dia.
- **`SsPagedListState<T>`** (antes privado), pela `GlobalKey`: `refresh()` (recarrega sem perder a rolagem, depois de
  salvar), `removeLocal`, `removeWhereLocal`, `insertLocal`, `indexOf` (o "Desfazer" sem ir ao servidor) e `items`.
- **`hiddenWhere:`** esconde da tela, sem ir ao servidor, o que o app marcou (a exclusão com "Desfazer" que espera o
  aviso sumir, guardada num provider do app); o vazio, os grupos e os totais contam só o que aparece.
- **`SsLoadMore(error:)`**: texto do erro e "Tentar de novo" no lugar do "Carregar mais".

```dart
final _lista = GlobalKey<SsPagedListState<Transaction>>();

SsPagedList<Transaction>.fetch(
  key: _lista,
  title: 'Lançamentos',
  actions: [...],
  headerBottom: SsSearchField(...),
  reloadKey: '$filtros',
  fetch: (p) async { final r = await api.page(p); return SsPage(r.items, hasMore: r.meta.hasNext, meta: r.meta); },
  errorMessage: errorMessage, isOffline: isOffline,
  errorBuilder: (context, e) => isPlanRequired(e) ? PlanRequiredView(error: e) : null,
  emptyTitle: 'Nenhum lançamento neste mês',
  emptySubtitle: 'As despesas e receitas que você registrar aparecem aqui.',
  emptyActionLabel: 'Novo lançamento', onEmptyAction: _novo,
  sectionOf: (t) => dayHeader(t.date), sectionTotal: (l) => money(dayTotal(l)),
  itemBuilder: (context, t) => TransactionRow(t: t),
);
```

Teste `v1590_test` (2ª página ao rolar e fim sem novo pedido, grupos com total entre páginas, `reloadKey` com descarte
da resposta antiga e o foco do cabeçalho, remoção local e `refresh`, vazio com ação, erro/sem conexão/`errorBuilder`,
erro no rodapé, `refresh` que falha com a lista na tela, filtro novo que falha, construtor antigo, escuro em
1,6×); catálogo `ss-paged-list-fetch` (`catalogo_v1590.dart`).

## v1.58.0: paginação em sliver (SsAsyncSliver com hasMore e onLoadMore)

Pedido de minhasuite/meu-gestor-app#67 (parte 2 da minhasuite/issues#217): o `SsPagedList` é uma `ListView` que rola
sozinha e não tem cabeçalho, e as telas dos apps montam a lista em sliver (`SsScreenHeader` + `SsAsyncSliver`). Para não
baixar tudo de uma vez (`getAllPages` com teto) nem trocar de página com "Anterior/Próxima", o `SsAsyncSliver` ganha a
paginação. **Só Flutter; parâmetros novos e opcionais; API igual.** No web o par continua o `.ss-load-more`.

- **`SsAsyncSliver(hasMore:, onLoadMore:, endLabel:)`**: com `onLoadMore`, a lista é paginada com o comportamento do
  `SsPagedList`: pede a próxima página sozinha quando a rolagem chega a 400 px do fim (enquanto `hasMore`), mostra o
  `SsLoadMore` no rodapé (dentro do `padding:` da lista), e, se a página falhar (`onLoadMore` lança), o que já veio fica,
  para de pedir sozinha e deixa o "Carregar mais" para tentar de novo. O aviso do erro é do app (toast), como no
  `SsPagedList`. Lista vazia e sem mais páginas não tem rodapé. Quando o `value:` volta a carregar (puxar para
  atualizar, filtro novo), ele volta a pedir sozinho. Sem `onLoadMore`, nada muda.
- **`SsStickyActionBar` com fonte grande:** com a fonte do sistema em 1,3× ou mais, o resumo vai em cima, na largura
  toda, e os botões embaixo, à direita (ao lado deles o resumo ficava estreito e quebrava a palavra no meio: "3 marc/ados").
  Até 1,3× nada muda.
- O sliver ouve a rolagem do `Scrollable` em volta (o do `SsScreenHeader` ou de um `CustomScrollView` com herói em cima);
  a 1ª página e os estados de carregando, erro e vazio são os de sempre do `SsAsyncSliver`.

```dart
SsScreenHeader(
  title: 'Meus pedidos',
  onRefresh: () => ref.read(pedidos.notifier).refresh(),
  slivers: [
    SsAsyncSliver<Paginada<Pedido>>(
      value: ref.watch(pedidos),
      data: (p) => [for (final x in p.items) PedidoTile(x)],
      hasMore: ref.watch(pedidos).valueOrNull?.hasMore ?? false,
      onLoadMore: () => ref.read(pedidos.notifier).loadMore(), // lança se falhar
    ),
  ],
)
```

Teste `v1580_test` (rolar pede a 2ª e a 3ª página e mostra "Fim da lista"; falha na página seguinte mantém a lista, não
insiste sozinha e o "Carregar mais" tenta de novo; vazio sem rodapé; sem `onLoadMore` não pagina; a barra fixa em 1,0× e
1,6×); catálogo
`ss-async-sliver-paginada` (`catalogo_v1580.dart`, categoria Estado e retorno).

## v1.57.0: teto da fonte do sistema nos apps (SsTextScaleClamp)

Pedido de minhasuite/issues#220 (rodada 2 de paridade dos apps): só o Meu Financeiro limitava a fonte do sistema a
1,6× (um `_scaled` dele no `app.dart`); no Vendas e no Gestor o texto crescia sem limite e as telas densas quebravam.
**Só Flutter; só acréscimo; API igual.**

- **`ssMaxTextScale`** (`1.6`, no export principal): o maior tamanho de fonte que os apps aceitam do sistema, o
  "fonte grande" do Android.
- **`SsTextScaleClamp(child:)`**: `MediaQuery.withClampedTextScaling(maxScaleFactor: ssMaxTextScale)`. Entre 1,0 e 1,6
  nada muda; acima, o texto fica em 1,6×. Vai no `builder:` de **todo** `MaterialApp` do app (o `.router` e os
  simples de splash e login), por fora do resto que o app põe ali (privacidade, bloqueio, fila de envio):

```dart
MaterialApp.router(
  builder: (context, child) => SsTextScaleClamp(child: child ?? const SizedBox.shrink()),
);
```

- **Auditoria com o mesmo valor:** o `ssA11yLargeText` e o padrão `textScale:` da `ssA11yAudit` (só pelo
  `testing.dart`) passam a vir do `ssMaxTextScale`; o teto e o teste não se afastam.

Teste `v1570_test` (sistema em 3,0 → 1,6; em 1,3 → 1,3; em 1,0 → 1,0; a auditoria com o teto); catálogo
`ss-text-scale-clamp` (`catalogo_v1570.dart`, categoria Fundação); `so_app:` no paridade.yml (no web vale o zoom do
navegador).

## v1.56.0: SsAmount.signed e SsMoneyText (o dinheiro com sinal e no texto corrido)

Pedido de minhasuite/issues#252 (parte 2 da #219): o Financeiro e o Gestor tinham cada um a sua `MoneyText`, com o
mesmo nome e papéis diferentes. As duas viraram peças do pacote. **Só Flutter; acréscimo; API igual** (o `SsAmount(text)`
e os estáticos dele não mudam; a gem não muda).

- **`SsAmount.signed(int cents, {neutral, formats, color, size, weight, countUp, roll, animate})`**: valor em
  **centavos** (como o `SsFormats.money`) com o sinal escrito além da cor do sentido, para não depender só dela.
  Positivo "+R$ 1.234,56" em `successText`, negativo "-R$ 89,90" em `dangerText`, zero sem sinal em `muted`.
  `neutral` (saldo, limite): sem "+" e em `ink`, só o negativo em `dangerText`. `color` fixa manda (sobre o
  `SsAuroraCard`). Sem `formats`, o `SsFormats.of(context)`; outra moeda com `SsFormats.forCurrency('USD')` (e
  `symbol:` quando o app usa outro símbolo). Os padrões de `size`/`weight` são os do `SsAmount`.
- **Modo privacidade:** dentro do `SsPrivacyScope(hidden: true)` o `SsAmount.signed` mostra "R$ •••" **sem sinal e em
  `ink`** (a cor entregaria entrada ou saída, pelo mesmo motivo que o `ssPrivacyMask` tira o sinal); o leitor diz
  "valor oculto". Com `color` fixa, ela continua valendo.
- **`SsAmount.signedText(cents, {neutral, formats})`** e **`SsAmount.signedColor(context, value, {neutral})`**: só a
  string ou só a cor, para o `value:`/`valueColor:` do `SsListRow`. O `signedText` não esconde nada: o `SsListRow`
  mostra texto puro, então no modo privacidade quem chama troca a string.
- **`SsMoneyText(text, {style, maxLines, overflow})`**: texto corrido com dinheiro ("Aprovar R$ 1.234,56 do
  fornecedor"). Cada valor sai em DM Mono (`AppTheme.number`) no tamanho, cor e altura do estilo do texto (peso padrão
  w500), e o espaço depois do símbolo vira não separável. O valor é reconhecido pelo `SsFormats.of(context)` (símbolo
  antes ou depois, separadores, "-" antes): com o real casa tudo o que o `-?R\$\s?[\d.]+,\d{2}` casava, com ou sem
  espaço. No modo privacidade, cada valor vira o `ssPrivacyMask` e o texto em volta fica igual. `SsMoneyText.pattern(f)`
  dá o padrão de um formato.

```dart
SsAmount.signed(-8990, size: 15, weight: FontWeight.w600);            // "-R$ 89,90" vermelho
SsAmount.signed(250000, neutral: true, formats: SsFormats.forCurrency('USD')); // "US$ 2.500,00" em ink
SsListRow(title: 'Mercado', value: SsAmount.signedText(-8990), valueColor: SsAmount.signedColor(context, -8990));
SsMoneyText(r'Aprovar R$ 1.234,56 do fornecedor', style: Theme.of(context).textTheme.bodyMedium);
```

- Teste `flutter/test/v1560_test.dart` (positivo, negativo, zero, neutral, USD/EUR, `color` fixa e oculto; texto sem
  valor, no meio, vários, negativo, espaço comum e NBSP, outra moeda e privacidade). Catálogo `ss-amount-signed`
  (estados `sentidos`, `neutral`, `oculto`) e `ss-money-text` (`padrao`, `oculto`) em `catalogo_v1560.dart`.
  `paridade.yml`: `SsMoneyText` ↔ `helper:ss_money`.
- Quem usa: meu-financeiro-app (a `MoneyText` local saiu; o widget é o `SsAmount.signed` e a string do `SsListRow` sai
  do `signedText` dentro de uma função do app que respeita o modo privacidade) e meu-gestor-app (a `MoneyText` local
  virou `SsMoneyText`).

## v1.55.0: página de plano no Ss::PricingTableComponent

Pedido da suíte (minhasuite/issues#169): a página de plano do web do Meu Financeiro, do Minhas Vendas e do Meu Gestor com a
mesma cara, no modelo do Financeiro. **Só acréscimo** (só web; o Flutter não muda): quem usa o componente sem as opções novas
vê o mesmo de antes (alternância mensal/anual com rádio + `:has`, `featured` com `.ss-card-grad`, `cta:` com `yearly_url:`).

- **`price_mode: :both`** (padrão `:toggle`): sem alternância; "R$ 6,90/mês" grande (DM Mono, `.ss-pricing-amount`) e
  embaixo "ou R$ 69,00/ano" (`.ss-pricing-sub`). Preço zero mostra a nota do grátis (`free_note:` do plano ou
  "para começar, sem cartão"). Cards com o selo dentro, ao lado do nome, e anel em vez de `.ss-card-grad`. Grade de
  **3 colunas a partir de 768 px** e 1 no celular: com 1 plano o card fica na largura de uma coluna.
- **Selo (um por card, nos dois modos):** `current: true` ("Seu plano", anel de 2 px em `var(--accent)`, `.is-current`) >
  `badge: { label:, tone: :accent|:warn }` (selo livre: "Libera o que você pediu", "Cortesia") > `featured` ("Mais
  escolhido"). No modo `:both` o selo livre e o Mais escolhido dão anel leve (`.is-marked`). `data-seal` diz qual venceu.
- **`features:`** aceita string (como antes) ou `{ label:, included: false, strong: true }`: não incluído sai riscado e
  apagado, com "–" no lugar do check (e "Não incluído:" para o leitor de tela); `strong` = negrito. O `label` pode vir
  `html_safe` (limite com o valor em `<strong>`).
- **`note:`** texto livre abaixo dos recursos. **`key:`** e **`id:`** do plano vão no `<article>` (`data-plan`, `id`).
- **Ação livre:** `t.with_action(key: "<key do plano ou índice>") { … }` põe botões, link, formulário ou texto de ajuda
  no pé do card (`.ss-pricing-action`, grade com respiro, sem estilo imposto).
- Textos novos nos 3 idiomas (`pricing.current`, `free_note`, `or_yearly`, `not_included`). Vitrine `cards_vitrine`,
  catálogo (estados `v1550-pagina` e `v1550-um`). Teste: `rails/sample/test/components/v1_55_0_web_test.rb`.

```erb
<%= render(Ss::PricingTableComponent.new(price_mode: :both, plans: [
      { key: "free", name: "Grátis", monthly: "R$ 0", features: ["Lançamentos", { label: "IA", included: false }] },
      { key: "pro", name: "Pro", monthly: "R$ 6,90", yearly: "R$ 69,00", featured: true, current: true,
        features: [{ label: "Conciliação", strong: true }], note: "Cancele quando quiser." }])) do |t| %>
  <% t.with_action(key: "pro") do %><%= link_to "Assinar", url, class: "ss-btn ss-btn-primary" %><% end %>
<% end %>
```

## v1.54.0: anexo e envio feito pelo produto no chat (Ss::ChatComponent(attach:, transport: :event))

Pedido de minhasuite/issues#236 (a Eva igual no web do Financeiro, do Vendas e do Gestor, parte 2). O chat da Eva do
Financeiro responde aos poucos por SSE e manda foto ou PDF de cupom; o `Ss::ChatComponent` só desenhava o formulário
com `url:` e enviava pelo Turbo, e os atalhos do `Ss::AssistantComponent` (`ss-assistant#pick`) precisam do
`.ss-chat-form`. **Só web; opt-in; API igual.** Sem `attach:` e com `transport: :turbo` (o padrão) o chat é o de antes
(Vendas e Gestor com `url:` não mudam).

- **`attach: { accept:, label:, multiple: }`**: o clipe (o `.ss-file-btn` da v1.53.0) entra no `.ss-chat-form`, com o
  input `name="files[]"`. O arquivo escolhido aparece na linha `.ss-chat-file` acima do campo (clipe, nome com
  reticências e o × "Tirar o anexo"). Dá para enviar só o anexo; o eco da bolha mostra o nome (`.ss-bubble-file`).
  Campo travado (`disabled:`) trava o clipe junto.
- **`transport: :event`**: o formulário existe sem `url:` (`data-turbo="false"`) e todo envio (Enter, botão, atalho)
  dispara o evento **`ss-chat:submit`** com `detail: { text, files, form }`; o produto faz o envio (fetch, SSE). O eco
  da bolha e o "pensando" entram como no Turbo, e o "pensando" sai quando chega bolha da IA no log (`.ss-bubble` que
  não é da pessoa, inclusive `.is-failed`). Com `:turbo` o evento também sai, cancelável: `preventDefault()` segura o
  Turbo.
- **`.ss-thinking[data-label]`**: o texto ao lado dos três pontos (o produto troca o `data-label`, ex.: "Lendo a
  fatura…").
- Com só o vazio no log (`.ss-chat-empty`, sem bolha), o `ss-chat` deixa o log no topo em vez de rolar para o fim: num
  celular baixo a saudação do `Ss::AssistantComponent` sumia acima dos atalhos.
- `Ss::AssistantComponent` repassa `attach:` e `transport:`; `quota: { exhausted: }` troca o "Mensagens do mês
  esgotadas" do campo travado pela cota. O campo travado só por `disabled:` (IA desligada) fica com o `placeholder:`
  do produto, e não mais com o texto de cota esgotada.

```erb
<%= render Ss::AssistantComponent.new(id: "assistente", transport: :event,
      attach: { accept: "image/jpeg,image/png,image/webp,application/pdf", label: "Anexar foto ou PDF do cupom" },
      shortcuts: [{ label: "Quanto gastei este mês?" }],
      quota: { used: 12, limit: 100, label: "Usos de IA este mês", exhausted: "Usos de IA do mês esgotados" }) %>
```

```js
// no controller do produto
element.addEventListener("ss-chat:submit", (e) => enviar(e.detail.text, e.detail.files))
```

CSS em `v1540_chat_web.css`; textos `componentes_ui.chat.attach` e `chat.remove_file` (pt/en/es). Teste
`rails/sample/test/components/v1_54_0_web_test.rb` (com `rails/sample/test/js/ss_chat_event_check.mjs` num navegador de
verdade); catálogo `ss-chat-panel`, estados "anexo e envio pelo produto" e "pensando com rótulo".

## v1.53.0: botão flutuante encaixado (Ss::FabComponent(dock: true))

Pedido de minhasuite/issues#202 (a Eva igual no web do Financeiro, do Vendas e do Gestor, parte 1). Os três web
copiavam no `AssistantHelper#assistant_bar_classes` as mesmas classes de Tailwind no `<body>` para subir as barras
fixas acima do botão da Eva, e passavam `lift: "0px"` só para anular a subida da v0.17 acima da `.ss-sticky-bar`.
**Só web; opt-in; API igual.** Sem `dock:`, o `.ss-fab` e o `.ss-speed-dial` são os de antes (Minha Automação, com
`lift:` para a barra própria, e meulog não mudam).

- **`Ss::FabComponent(dock: true)`** põe `.is-docked` no botão. Abaixo de 1280 px, só enquanto ele está na tela
  (`html/body:has(.ss-fab.is-docked:not(.is-static))`, sem classe no `<body>`; `v1530_fab_dock_web.css`):
  - o botão fica no canto, em `max(1rem, env(safe-area-inset-bottom))`, sem o lift da `.ss-sticky-bar` (v0.17) e
    sem depender do `lift:` do produto;
  - `.ss-actions`, `.ss-sticky-bar` e `.ss-selection-bar` sobem para
    `calc(max(1rem, env(safe-area-inset-bottom)) + var(--ss-control-h) + 1.5rem)`: Salvar, Atribuir e a seleção em
    massa ficam acima do botão;
  - o `<html>` recebe `--ss-bar-room: calc(var(--ss-control-h) * 2 + 4rem)`: o campo em foco (Tab, foco ao enviar)
    para acima da barra que subiu (o `scroll-padding`/`scroll-margin` da v0.24 usam o `--ss-bar-room`);
  - o `.ss-shell-main` ganha `padding-bottom: calc(max(1rem, área segura) + --ss-control-h + 2rem)`: rolado até o fim,
    a última linha da lista termina 1rem acima do topo do botão. A folga da v0.17 (`--ss-control-h + 2rem`) não
    bastava: não contava a área segura, terminava rente ao topo do botão e o ar vinha só do `padding-bottom` do
    `.ss-shell-content`, que os produtos trocam (`py-6` = 1,5rem no Vendas e no Gestor).
- De 1280 px em diante nada muda: a `.ss-sticky-bar` e a seleção são centradas e a `.ss-actions` só tem o canto
  direito vazio embaixo do botão.
- As regras ficam fora das camadas (a `.ss-actions` do `engine.css` também está), e o `bottom` do botão é escrito
  direto: um `lift:` inline não o alcança.

```erb
<%# No layout, fora do <main>: a Eva em todas as telas %>
<%= render Ss::FabComponent.new(icon: ss_icon("sparkles", size: nil), label: "Eva", extended: true, dock: true, id: "eva-fab",
                                data: { ss_drawer_open: "eva" }) %>
```

- **`f.ss_file_field(icon: "paper-clip")`**: botão de ícone no lugar da área de arrastar da v1.38.0, para a linha de
  um chat (o clipe ao lado do campo de mensagem, como no chat da Eva do Financeiro). O rótulo fica só para o leitor
  de tela e de título, o input `.ss-sr` vai dentro do `.ss-field.ss-icon-btn.ss-file-btn` e o foco dele acende o
  contorno do botão (`v1530_file_btn_web.css`). Sem prévia: o produto mostra o arquivo escolhido pelo `change`.

```erb
<%= f.ss_file_field :files, label: "Anexar foto ou PDF do cupom", icon: "paper-clip", accept: "image/*,application/pdf",
                            data: { assistant_target: "file", action: "assistant#picked" } %>
```

Ao subir: troque o `lift: "0px"` por `dock: true` e apague as classes das barras no `<body>`
(`assistant_bar_classes` nos três web). Teste `rails/sample/test/components/v1_53_0_web_test.rb`; vitrine "Botão
flutuante e cabeçalho compacto" (`pecas_v017`, demo `dock: true` e `?dock=1` no botão da página); catálogo
`ss-fab-component`, estado "encaixado"; `ss-file-color`, estado "botão de ícone".

## v1.52.0: foco no erro do servidor e asterisco pelo required:

Pedido de minhasuite/issues#196 (formulários do minhas-vendas e do meu-gestor que perdiam o digitado num redirect com
toast). A regra da suíte foi para a skill `ux-design` ("1. Formulário"): obrigatório leva o `*` da gem, opcional não
leva "(opcional)", e erro de validação do servidor re-renderiza a tela com 422, o erro embaixo do campo e o digitado.
**Só web; API igual; opt-in** (quem não passa `required:` vê o mesmo de antes; o foco só age em form com erro).

- **FormBuilder:** o `*` (e o `required`, a mensagem "Preencha este campo." e o `aria-describedby` do erro) segue o
  obrigatório **efetivo**: `required:` nas opções vence (`required: true` mostra o `*` também sem model, no
  `ss_form_with url:`; `required: false` tira o `*` do campo que o model valida); sem a chave, vale o `validates
  presence` do model como antes. Vale no `ss_text_field` e irmãos, `ss_select`, `ss_check_box` e `ss_radio_buttons`.
  **Aviso aos produtos:** campo com `required: true` que hoje aparece sem `*` (form sem model) passa a mostrar o `*` ao
  subir a tag; é o esperado.
- **ss-validate:** ao conectar, se o form já vem com `.ss-field.is-invalid` ou `[aria-invalid=true]` (o 422 do
  servidor), o 1º campo errado recebe o foco e rola para o meio da tela (`scrollIntoView({ block: "center" })`,
  abrindo o `<details>` em volta). Só quando nada tem o foco (`document.activeElement` é o body) e só no 1º form com
  erro da página (vale também o campo de fora do `<form>` ligado por `form=`, como na linha de uma lista): um frame
  Turbo que chega depois, ou um 2º form, não rouba o foco. Sem erro, o foco não muda
  (`autofocus` continua valendo; por isso a tela que volta com erro não deve ter `autofocus` em outro elemento). Os
  campos marcados pelo servidor contam como tocados: a mensagem some quando a pessoa corrige, por evento dela (o
  `input` sintético da máscara, que formata o valor ao conectar, não apaga o erro). O rolar se repete depois do Turbo,
  que leva a página ao topo depois de renderizar a resposta do form.

```erb
<%# controller: render :index, status: :unprocessable_content (nunca redirect com toast) %>
<%= ss_form_with model: @loja, url: lojas_path do |f| %>
  <%= f.ss_text_field :nome, label: "Nome" %>                       <%# * pelo validates presence %>
<% end %>
<%= ss_form_with url: conectar_path, scope: :conexao do |f| %>
  <%= f.ss_url_field :url, label: "Endereço", required: true %>     <%# * sem model %>
<% end %>
```

- Teste `rails/sample/test/components/v1_52_0_web_test.rb` (com `rails/sample/test/js/ss_validate_check.mjs` no
  Chromium do Playwright) e `a_form_builder_test.rb`; catálogo `ss-form-builder` (estados `required-sem-model` e
  `erro-servidor`). Sem par no Flutter: o app valida no próprio formulário (`paridade.yml`).

## v1.51.0: tela de Sessões (SsSession, SsSessionsView)

Pedido de minhasuite/issues#243 (parte 2 da #213): o Vendas e o Gestor tinham cada um a sua `SessionsScreen`, quase
iguais (o card do aparelho atual já divergia), e o Financeiro não tinha a tela. **Só Flutter; peças novas; API igual.**
O pacote não conhece a API: a lista e as ações vêm do app, por callback, como nas peças de conta da v1.48.0.

- **`SsSession`**: `id` (String), `deviceName`, `createdAt`, `lastUsedAt` (anuláveis) e `current`. É uma linha do
  `GET /api/v1/me/sessions` (`{id, device_name, created_at, last_used_at, current}`, o mesmo contrato no Vendas, no
  Gestor e no Financeiro); o app converte o modelo dele.
- **`SsSessionsView(value:, onRevoke:, onRevokeOthers:, onRetry:, onRefresh:, isOffline:, errorMessage:)`**: corpo
  comum, para ficar sob o `SsTopBar` (puxar para atualizar pelo `onRefresh`). **`SsSessionsView.sliver(...)`**: o mesmo
  nos `slivers` do `SsScreenHeader` (o puxar é o `onRefresh` do cabeçalho). Cada app mantém o cabeçalho que já usa.
- Conteúdo: o texto de ajuda; um card por aparelho com ícone, nome (ou "Aparelho sem nome"), "último uso …" e
  "desde …" (`dateTime`/`date` do `format.dart` no idioma); o atual com `SsCard(active:)`, selo "este aparelho" e sem
  botão; nos outros, o `SsIconButton` de perigo "Encerrar" abre `showSsConfirm(danger:)` e só então chama
  `onRevoke(sessão)`. "Encerrar as outras sessões" (ghost) só aparece com 2 ou mais outras e também confirma.
- Estados: carregando, erro com "Tentar de novo", sem conexão e vazio pelo `SsAsyncBody`/`SsAsyncSliver` ("Tentar de novo" depois
  de um erro mostra o carregando, não o erro antigo). Enquanto o
  callback roda, aparece o fio de progresso no topo e os botões ficam desligados; se ele lançar, sai o aviso com o
  `errorMessage` (ou o `genericError`; o `offlineError` quando `isOffline` diz que é rede). Depois do callback o app
  recarrega a lista (`ref.invalidate(sessionsProvider)`).
- Textos `sessions*` no `SsStrings` (pt/en/es). Teste `flutter/test/v1510_test.dart`; catálogo `ss-sessions`
  (`catalogo_v1510.dart`). `paridade.yml`: `SsSessionsView` em `so_app` (o `SsSession` é só o modelo), porque o web ainda não lista as
  sessões do app (card à parte).

```dart
Scaffold(
  appBar: const SsTopBar(title: 'Sessões'),
  body: SsSessionsView(
    value: ref.watch(sessionsProvider).whenData((l) => [for (final s in l) s.toSs()]),
    onRetry: () => ref.invalidate(sessionsProvider),
    onRefresh: () => ref.refresh(sessionsProvider.future),
    onRevoke: (s) async { await repo.revokeSession(s.id); ref.invalidate(sessionsProvider); },
    onRevokeOthers: () async { await repo.revokeOtherSessions(); ref.invalidate(sessionsProvider); },
  ),
)
```

Subiram nesta entrega o meu-financeiro-app (tela nova em Mais), o minhas-vendas-app e o meu-gestor-app (a
`SessionsScreen` de cada um virou só a casca com o cabeçalho e a peça).
## v1.50.0: esqueci a senha e escolher empresa

Pedido de minhasuite/issues#244 (parte 3 da #213): o Vendas e o Gestor tinham cópias quase iguais de "Esqueci a
senha"/"Senha nova" (com "o link vale 30 minutos" fixo no texto) e telas diferentes para escolher e entrar em empresa
(no Vendas os convites abriam num seletor; no Gestor, Aceitar e Recusar na linha); o Financeiro abria o site para
recuperar a senha. **Só Flutter; peças e textos novos; API igual** (o Rails não muda: no web cada produto tem as
páginas próprias de senha e de empresa).

O pacote não conhece a API nem os modelos dos apps. As ações são callbacks no contrato de erro da folha de senha da
v1.48: `null` = deu certo; mapa campo → mensagem (o erro fica no campo); outra chave (ex. `base`) vira aviso; exceção
vira `SsStrings.genericError`.

- **`showSsForgotPassword(context, onRequest:, onReset:, email:, linkValidity:, minLength: 8)`** → `Future<bool>`.
  Abre `SsForgotPasswordScreen`: passo 1, o e-mail (pré-preenchido por `email:`) e "Enviar link" → "Confira seu e-mail"
  com "Colar o link aqui no app" e "Reenviar"; passo 2, `SsResetPasswordScreen` com o link (ou só o token), a senha nova
  e a confirmação (mínimo `ssPasswordMinLength` e confirmação igual, no aparelho). E-mail vazio ou sem @ é erro embaixo
  do campo, sem chamar o app. `onRequest(email)` aceita a chave `email`; `onReset(token, password)` aceita `token`,
  `password` e `password_confirmation` (`SsPasswordResetFields`). A frase da validade **só aparece com
  `linkValidity:`** ("Ele vale por 30 minutos." / "6 horas"). Depois do reset as duas telas fecham, sai "Senha
  alterada. Entre com a senha nova." e a função devolve `true`: o app está de volta ao login.
- **`showSsResetPassword(context, onReset:, token:)`**: abre direto a senha nova (o app abriu pelo link do e-mail).
- **`ssResetToken(input)`**: o token de um link colado (`…/redefinir-senha?token=abc`) ou o próprio token.
- **`SsCompanyChooseScreen(companies:, invites:, onEnter:, onAccept:, onDecline:, onJoin:, onCreate:, onLogout:,
  notice:, footnote:, loading:, searchFrom: 8)`**: convites acima de tudo com Aceitar e Recusar visíveis na linha; a
  última usada (`lastUsedAt`) no topo e destacada; busca por nome ou CNPJ a partir de 8 empresas; embaixo "Entrar com
  código" e "Criar outra empresa" (só com `onCreate`; sem empresa, "Criar empresa" vira a ação principal, e sem
  `onCreate` é o "Entrar com código"). `notice:` é o aviso de acesso perdido (a frase do app; a peça completa com o que
  fazer); `loading:` sem dados mostra o esqueleto. Aceitar chama `onAccept` e, se deu certo, entra pelo `onEnter`.
  Modelo próprio: `SsCompanyOption(id:, name:, tradeName:, document:, detail:, lastUsedAt:)` (o rótulo `label` é a fantasia, senão o nome) e
  `SsCompanyInvite(id:, company:, title:, detail:)`; o app converte os dele.
- **`showSsJoinCompanyCode(context, onJoin:, code:)`** e **`showSsCreateCompany(context, onCreate:)`** → `Future<bool>`:
  o diálogo de um campo (`SsCompanyPromptDialog`) que envia com o carregando no botão e mostra o erro do servidor
  embaixo do campo, aberto. Com `code:` (link de convite) o campo vem preenchido e o texto avisa que a empresa entra na
  conta conectada.
- Textos novos no `SsStrings` (pt/en/es, opcionais no construtor): `forgot*`, `reset*`, `emailRequired`,
  `emailInvalid` e `company*`.

```dart
await showSsForgotPassword(
  context,
  email: _email.text,
  linkValidity: const Duration(minutes: 30),
  onRequest: (email) => _erros(() => repo.forgotPassword(email)),
  onReset: (token, password) => _erros(() => repo.resetPassword(token: token, password: password)),
);
SsCompanyChooseScreen(
  companies: [for (final c in list.companies) SsCompanyOption(id: c.id, name: c.name, tradeName: c.tradeName, …)],
  invites: …,
  onEnter: (c) => _erros(() => controller.switchTo(c.id)),
  onJoin: (code) => _erros(() => controller.join(code)),
  onCreate: (name) => _erros(() => controller.create(name)), // sem ele, nada de "Criar"
);
```

- **Migração:** troque `ForgotPasswordScreen`/`ResetPasswordScreen`/`resetToken` locais pelas peças, a tela de escolher
  empresa (`CompanyChooseScreen`, `NoCompanyScreen`) pelo `SsCompanyChooseScreen` e o `askJoinCode` pelo
  `showSsJoinCompanyCode`. Subiram nesta entrega o meu-financeiro-app, o minhas-vendas-app e o meu-gestor-app.
- Teste `flutter/test/v1500_test.dart`; catálogo `ss-forgot-password`, `ss-reset-password`, `ss-company-choose` e
  `ss-company-prompt`.

## v1.49.0: data e hora em pt-BR (f.ss_date_br_field, f.ss_time_br_field)

Pedido de minhasuite/issues#235: o `f.ss_date_field` e o `f.ss_time_field` usam o `type=date`/`type=time` nativo, que
segue o idioma do navegador (num Chrome em inglês aparece mm/dd/yyyy e AM/PM), e o `Ss::DateRangeComponent` também.
**Só web; acréscimo, API igual:** o `f.ss_date_field` e o `f.ss_time_field` nativos **continuam como estão** (estão em
dezenas de telas; trocar todos seria quebra silenciosa). Os campos novos são o caminho para adotar aos poucos; virar o
padrão fica para uma major.

- **`f.ss_date_br_field :campo`**: sempre dd/mm/aaaa, em qualquer idioma do navegador. No modelo do `f.ss_money_field`:
  o input visível é `type=text` sem `name` (`inputmode=numeric`, `autocomplete=off`, `maxlength=10`, placeholder
  dd/mm/aaaa) e um hidden com o `field_name` leva o ISO (`aaaa-mm-dd`); vazio manda vazio e só data válida chega ao
  hidden. O label aponta para o visível. Assinatura dos `f.ss_*`: `label:`, `help:`, `hide_label:`, `wrapper_class:`,
  `required:` (\* pelo `validates presence`), `id:`, `value:` (sobrepõe o model; `Date`, `Time` ou `"aaaa-mm-dd"`),
  `disabled:` (desliga o botão e o hidden), `data:` (no visível), `min:`/`max:` (`Date` ou ISO, nos
  `data-ss-date-field-min-value`/`max-value`). Erro do model embaixo com `.is-invalid`, `aria-invalid` e
  `aria-describedby`.
- **Máscara (`ss-date-field`, conta em `ss_datetime_br.js`):** digitar 25122026 vira 25/12/2026; apagar a barra apaga o
  número de antes e o cursor fica no lugar; "/" depois de um dígito completa o zero (5/ → 05/); colar 25/12/2026 ou
  2026-12-25 funciona. Data que não existe (31/02/2026), incompleta ou fora de min/max: `setCustomValidity` com o texto
  da gem ("Data inválida", "A data mínima é 01/12/2026"), que o `ss-validate` do `ss_form_with` mostra embaixo.
- **Calendário da gem em pt-BR**, não o seletor do navegador (`showPicker` sai no idioma dele): o botão ao lado
  ("Abrir calendário", alvo de 44 px; Alt+↓ no campo também abre) abre um popover com o mês por extenso, domingo a
  sábado, hoje marcado e os dias fora de min/max desligados. Setas movem o dia, Home/End a semana, PageUp/PageDown o
  mês (com Shift, o ano), Enter escolhe, Esc fecha e devolve o foco ao botão; clicar fora fecha.
- **`change`:** o `change` do texto não passa; o campo dispara `change` no input visível quando o ISO muda (data completa e
  válida enquanto digita; vazio ou inválido só ao sair), com o hidden já preenchido. Quem ouve o `change` (auto-envio do
  `form.ss-filters`, `data: { action: "change->x#y" }`) lê o valor no hidden (`.ss-field input[type=hidden]`) ou no
  `FormData`.
- **`f.ss_time_br_field :campo`**: hora 24h (hh:mm), sem AM/PM. Mesmo modelo (`maxlength=5`, placeholder hh:mm, hidden
  `HH:MM`), sem calendário nem seletor. 0830 vira 08:30; vale de 00:00 a 23:59; 24:00, 12:60 ou incompleto ao sair
  ficam inválidos e o hidden fica vazio. `value:` aceita `"08:00"`, `"08:00:00"` ou `Time` (mostra `%H:%M`).
- **Fuso:** a conta é por partes (ano, mês, dia), sem `new Date("aaaa-mm-dd")` (meia-noite UTC, que no Brasil vira o
  dia anterior). O `rails/sample/test/js/ss_datetime_check.mjs` roda em America/Sao_Paulo e em UTC: 05/03/2026 vira
  2026-03-05, 29/02/2027 é inválido e 29/02/2028 vale.
- **`Ss::DateRangeComponent`** usa o mesmo campo: De e Até em dd/mm/aaaa, o `from_name`/`to_name` nos hidden (ISO). Os
  atalhos (Hoje, 7 dias, Este mês, Mês passado) preenchem dd/mm/aaaa e marcam `aria-pressed` comparando pelos ISO; De
  depois de Até deixa o Até inválido ("A data final precisa ser igual ou depois da inicial."). O
  `Ss::FilterBarComponent(period:)` fica igual por fora (mesmos params e o resumo do chip).
- Largura pelo valor (ui-design §2): a data com o botão em 11,75rem e a hora em 6,5rem; ajuda e erro na largura da
  coluna.

```erb
<%= ss_form_with model: @turno do |f| %>
  <%= f.ss_date_br_field :dia, min: Date.current, max: Date.current + 60 %>  <%# turno[dia]=2026-12-25 %>
  <%= f.ss_time_br_field :entrada %>                                       <%# turno[entrada]=08:30 %>
<% end %>
<%= render Ss::DateRangeComponent.new(from_name: "from", to_name: "to", from: params[:from], to: params[:to]) %>
```

- **Par no app:** `SsDateField`, `SsTimeField` e `SsDateRangeField` (`ss_fields.dart`, `v19/paridade_app/date_range.dart`)
  já usam os seletores com localização pt-BR; o pacote Flutter não muda. `paridade.yml`: `SsDateField` e `SsTimeField`
  apontam também para o `form:ss_date_br_field`/`form:ss_time_br_field`.
- Textos `componentes_ui.date_field.*` (e `date_range.order`) em pt/en/es; o formato fica dd/mm/aaaa e 24h em todos.
  CSS em `v1490_data_hora_web.css`. Teste `rails/sample/test/components/v1_49_0_web_test.rb` e o
  `rails/sample/test/js/ss_datetime_check.mjs`; catálogo `ss-date-br-field`, `ss-time-br-field` e `ss-date-range`
  (`sample/script/catalogo_v1490.rb`); vitrine "Campos (ss_form_with)". Subiram nesta entrega o minhas-vendas (filtros
  de data) e o meu-gestor (escala, checklist e tarefas).

## v1.48.0: peças de conta (trocar senha, sair com itens sem enviar, excluir conta)

Pedido de minhasuite/issues#213 (rodada 2 de paridade UI/UX dos apps): a folha de trocar senha, o "Sair" e o "Excluir
conta" eram cópias no Vendas, no Gestor e no Financeiro e já divergiam (senha mínima 6 no Financeiro e 8 no servidor,
sair que confirmava de três jeitos, excluir sem a palavra). **Só Flutter; peças novas; API igual** (o Rails não muda:
no web a troca de senha é a página do Devise de cada produto).

- **`showSsChangePasswordSheet(context, onSubmit:, hasPassword: true, minLength: 8, title:)`** → `Future<bool>`. Folha
  "Trocar senha" com senha atual, nova e confirmar; com `hasPassword: false` (conta só Google) a senha atual some, o
  título vira "Criar senha" e entra a dica. Valida no aparelho (nova com 8 ou mais, confirmação igual). O envio é do
  app: `onSubmit(SsPasswordChange)` devolve `null` (salvou: fecha, aviso "Senha salva.", volta `true`) ou o mapa
  campo → mensagem com as chaves da API (`SsPasswordFields.current` = `current_password`, `.password`,
  `.confirmation`) para o erro aparecer embaixo do campo certo; outra chave (ex. `base`) vira aviso acima do botão.
  Exceção no callback mostra o **`SsStrings.genericError`** ("Algo deu errado. Tente de novo."): o app traduz só o erro
  da API dele. O miolo é o widget público `SsChangePasswordForm` (catálogo `ss-change-password`).
- **`ssConfirmLogout(context, pending:, onLogout:, message:)`** → `Future<bool>`. Com `pending` 0 chama `onLogout`
  direto, sem diálogo; com 1 ou mais, `showSsConfirm(danger: true)` com "Sair com 1 item/N itens sem enviar?", o
  `message` do produto (padrão `logoutPendingMessage`) e "Sair mesmo assim". É a regra que o Vendas já usava.
- **`showSsDeleteAccount(context, title:, message:, confirmLabel:)`** → `Future<bool>`. O `showSsConfirmIrreversible`
  com a palavra de conta **`SsStrings.deleteAccountWord`** (pt EXCLUIR, en DELETE, es ELIMINAR) e o botão "Excluir
  conta". O `irreversibleWord` (APAGAR) não muda: continua o padrão das outras ações irreversíveis.
- Textos novos no `SsStrings` (pt/en/es, opcionais no construtor): `passwordChangeTitle`, `passwordCreateTitle`,
  `passwordCreateHint`, `passwordCurrent`, `passwordNew`, `passwordConfirm`, `passwordCurrentRequired`,
  `passwordMismatch`, `passwordSave`, `passwordSaved`, `passwordMinLength(n)`, `logoutPendingTitle(n)`,
  `logoutPendingMessage`, `logoutAnyway`, `deleteAccountWord`, `deleteAccountConfirm`.

```dart
await showSsChangePasswordSheet(context, hasPassword: me.hasPassword, onSubmit: (c) async {
  try {
    await repo.updateMe(currentPassword: c.currentPassword, password: c.password);
    return null;
  } on ApiException catch (e) {
    return e.code == 'invalid_password' ? {SsPasswordFields.current: e.message} : {'base': e.message};
  }
});
await ssConfirmLogout(context, pending: outbox.length, onLogout: session.logout);
if (await showSsDeleteAccount(context, title: 'Excluir sua conta?', message: 'O que se perde…')) await apagar();
```

- **Migração:** troque a `_PasswordSheet` local pela folha do pacote, o `showSsConfirm` do sair pelo
  `ssConfirmLogout` e o `showSsConfirmIrreversible(word: 'EXCLUIR')` pelo `showSsDeleteAccount`. Subiram nesta entrega
  o meu-financeiro-app (que passa a exigir 8 caracteres, como o servidor), o minhas-vendas-app e o meu-gestor-app.
- Teste `flutter/test/v1480_test.dart`; catálogo `ss-change-password`, `ss-confirm-logout` e `ss-delete-account`.

## v1.47.0: primeira abertura única nos apps (SsFirstRun)

Pedido de minhasuite/issues#216 (rodada 2 de paridade dos apps): cada app abria a primeira vez numa ordem própria (o
Financeiro e o Vendas com as novidades e depois o passeio, o Gestor ao contrário, e o modal do portal em lugares
diferentes). **Só Flutter; só acréscimo; API igual** (`showSsNewsDialog`, `SsWhatsNew` e `SsTour` não mudam).

- **`SsFirstRun.run(context, store:, …)`**: uma etapa de cada vez, nesta ordem, cada uma pulada em silêncio quando
  não tem o que mostrar: **1)** o modal de novidades do portal (`showSsNewsDialog`), só com `news:` (um
  `Future<SsFirstRunFeed>` que o app passa só logo depois de entrar; nulo = abriu com a sessão salva), com
  tempo-limite de 4 s (`newsTimeout:`); erro, sem rede ou lista vazia pulam; **2)** a folha "O que mudou"
  (`showSsSheet` + `SsWhatsNewList`) com os `whatsNew:` fora de `ss-whats-new:<whatsNewId>`, gravando todos os ids
  antes de abrir; **3)** o passeio, se `ss-tour:<tourId>` não é `"1"`: espera o quadro assentar (`settle:`, 600 ms)
  e abre pela `tour:` (`GlobalKey<SsTourState>`) ou pelos `tourSteps:`, e grava `"1"` ao concluir ou pular.
- **Marcar como visto:** `markNewsSeen:` (o `POST /news/seen` do app) roda **uma vez só**, no primeiro "Ver vídeo" ou
  "Ver todas as novidades" ou ao fechar; depois vem `onNewsSeen:` (a Ajuda do menu atualiza o selo). Falha é
  silenciosa.
- **`canShow:`** é conferido antes de cada etapa: falso pula a etapa sem marcar nada como visto. É onde o app põe as
  guardas dele (só na tela inicial, sem rota por cima, sem a tela larga…).
- **`SsFirstRunFeed(items:, more:, onSeeAll:)`**: o feed do modal já convertido (`SsFirstRunFeed.empty` = nada).

```dart
SsFirstRun.run(
  context,
  store: seenStore,
  news: acabouDeEntrar ? repo.unseen().then(toFeed) : null,
  markNewsSeen: repo.markSeen,
  onNewsSeen: () => ref.invalidate(portalProvider),
  whatsNew: whatsNewItems,
  whatsNewId: 'meu-financeiro',
  tourId: 'meu-financeiro-casca-v19',
  tourSteps: () => passos,
  canShow: () => mounted,
);
```

Teste `v1470_test` (ordem, cada etapa pulada, marca-visto uma vez, segunda execução sem nada); catálogo
`ss-first-run` (`catalogo_v1470.dart`); `apis:` no paridade.yml (par dos três componentes web que a página monta).

## v1.46.0: seletor de período único nos relatórios

Pedido de minhasuite/issues#209 (rodada 2 de paridade UI/UX): o Financeiro escolhia o período com o
`Ss::DateRangeComponent`, o Vendas com dois campos de data soltos e o botão "Ver", e o Gestor com botões "N dias"
montados à mão. **Só web; só acréscimo; API igual** (o `DateRangeComponent` e o `MonthSwitcherComponent` não mudam).

- **`Ss::PeriodPickerComponent`**: o mês com setas (‹ Outubro 2026 ›), os atalhos e os campos De/Até numa peça só,
  dentro do form GET do relatório. Parâmetros: `from:`/`to:` (Date ou "AAAA-MM-DD"), `from_name:`/`to_name:` (padrão
  `from`/`to`), `shortcuts:` (chaves `today`, `7d`, `30d`, `90d`, `180d` ou qualquer `Nd`, `month`, `last_month`;
  padrão `today 7d 30d month last_month`), `show_month:` e `show_range:` (padrão `true`), `days_param:` + `days:` (modo
  só atalhos), `legend:`, `today:` (teste) e `id:`.
- **Sem JS funciona:** as setas e os atalhos são links GET para a URL atual com `from`/`to` trocados (o mês vai do 1º
  ao último dia; "N dias" = hoje−(N−1) até hoje, igual ao "7 dias" do DateRange), mantendo os outros parâmetros da
  query (`group`, `by`, `seller_id`…) e tirando o `page`.
- **Marcado no servidor:** o atalho que bate com o período sai com `aria-current="true"` (o "Este mês" vale também
  para o 1º do mês até hoje). O título mostra o mês quando o intervalo é um mês inteiro (ou o mês corrente até hoje);
  senão fica "Período personalizado" em tom apagado e as setas partem do mês do `from`.
- **De depois de Até:** o campo Até sai com `min=` = De, `aria-invalid` e o aviso "A data final precisa ser igual ou
  depois da inicial." embaixo; trocar ou recusar as datas continua com o controller do produto.
- **Com JS (`ss-period-picker`):** dentro de um `<form>`, o atalho preenche De/Até (datas do servidor, em `data-from`/
  `data-to`) e dispara **um** `change` (no Até, que sobe até o form): o auto-envio do `form.ss-filters` envia uma vez
  só (o `ss-date-range` dispara dois). Form com botão espera o envio. Ao mudar as datas o atalho marcado, o título do
  mês e o aviso se refazem. As setas e o ← → com o foco no mês são do `ss-month-switcher` (composição).
- **Modo só atalhos:** `days_param: :days, days: @days, shortcuts: %w[30d 90d 180d], show_month: false, show_range:
  false` gera links `?days=N`; marcado é o que bate com `days:` (um `?days=45` não marca nenhum).
- No celular (até 40rem) o mês ocupa a linha, os atalhos quebram embaixo e De/Até ficam lado a lado.

```erb
<%= ss_form_with url: relatorio_path, method: :get do |f| %>
  <%= render Ss::PeriodPickerComponent.new(from: @from, to: @to, shortcuts: %w[today 7d 30d 90d month last_month]) %>
  <%= f.ss_submit "Gerar" %>
<% end %>
<%= render Ss::PeriodPickerComponent.new(days_param: :days, days: @days, shortcuts: %w[30d 90d 180d], show_month: false, show_range: false) %>
```

- Textos `componentes_ui.period_picker.*` em pt/en/es. CSS em `v1460_periodo_web.css`. Teste
  `rails/sample/test/components/v1_46_0_web_test.rb`; catálogo `ss-period-picker`. `paridade.yml`: `so_web` por ora (nenhum
  app tem relatório de período; o `SsPeriodPicker` do Flutter vira card próprio quando tiver). Subiram nesta entrega o
  meu-financeiro, o minhas-vendas e o meu-gestor.

## v1.45.0: ações do cabeçalho no canto direito e `single_label` no botão com menu

Pedido de paridade da suíte (minhasuite/issues#177): o botão de criar no mesmo lugar e com o mesmo nome em todas as
listas web. **Só web.**

- **`.ss-page-head`:** as ações (`.ss-page-actions`) ficam no canto direito mesmo com subtítulo longo. O bloco do título
  encolhe a partir de `min(100%, 24rem)` (`flex: 1 1`), e o subtítulo quebra dentro dele em vez de empurrar as ações
  para baixo; as ações têm `margin-inline-start: auto` e `justify-content: flex-end`, então, quando descem para a linha
  de baixo (abaixo de ~640px), descem alinhadas à direita. O alinhamento vertical (`align-items`), o `.is-compact` e o
  `.is-shrink` não mudam.
- **`Ss::MenuButtonComponent`:** chave opcional `single_label:` no item. Com um item só, o botão comum usa o
  `single_label` ("Novo cliente") no lugar do rótulo do item ("Cliente"); sem ela, o rótulo do item como antes (menus
  que não são de criar, como "Mais"). Com 2 ou mais itens a chave é ignorada e o gatilho mostra o `label:`.

```erb
<%= render(Ss::MenuButtonComponent.new(label: "Novo", icon: "plus", align: :end, items: [
  { label: "Cliente", single_label: "Novo cliente", href: new_person_path, icon: "user" },
  ({ label: "Fornecedor", single_label: "Novo fornecedor", href: new_person_path(role: "supplier"), icon: "truck" } if pode)
])) %>
```

- **Padrão do cabeçalho de lista:** secundárias (ghost/outline: "Ver quadro", "Exportar CSV", menu "Mais") primeiro e o
  primário de criar por último; menu "Novo" só quando há tipos diferentes a criar (senão o botão "Novo X"); menu de
  criar no cabeçalho com `align: :end`.
- Catálogo: estado `subtitulo-longo` do `ss-page` e `um-item` do `ss-menu-button` com o rótulo de criar. Teste
  `rails/sample/test/components/v1_45_0_web_test.rb`. O Flutter não muda (no app, criar é o botão flutuante).

**Padrões que mudaram.** Cabeçalho com subtítulo longo: antes as ações desciam para uma linha própria à esquerda; agora
ficam à direita. Quem tinha só o título e as ações não vê diferença.

## v1.44.0: combobox com vários escolhidos (chips)

Pedido de minhasuite/issues#205 (selects longos no Meu Gestor e no Meu Financeiro). O "Pessoas específicas" do checklist
pedia Ctrl+clique num select múltiplo nativo, sem busca. **Só web; parâmetro novo, opt-in; API igual.**

- **`Ss::ComboboxComponent(multiple: true)`** (padrão `false`; sem ele o HTML e o comportamento são os de antes:
  limpar o texto zera o hidden e dispara `change`, e `create:`, `url:`, `with_action` e o ícone no campo seguem
  iguais). Com ele:
  - `name:` termina em `[]` (o componente põe se faltar: `target[user_ids]` vira `target[user_ids][]`);
  - `value:` é a lista de ids; cada um que existe nas `options:` vira um chip (`.ss-tag`, o mesmo das etiquetas)
    com × (`aria-label` "Remover <nome>", `componentes_ui.combobox.remove`) e um `<input type="hidden" name="x[]">`;
  - sempre sai também um hidden com o mesmo `name` e valor vazio (como o `include_hidden` do Rails): tirar todos os
    chips manda a lista vazia (`[""]`), e o controller trata como "nenhum";
  - a opção já escolhida some da lista e não duplica; depois de escolher, o campo volta vazio com o foco nele e a
    lista mostra o que falta;
  - teclado: ↑ ↓, Enter escolhe, Esc fecha, **Backspace com o campo vazio tira o último chip**; clicar no espaço
    livre da caixa leva ao campo;
  - leitor de tela: `role="combobox"`/`listbox` como antes e os chips numa lista com nome
    ("<rótulo>: escolhidos", `componentes_ui.combobox.chosen`);
  - evento `ss-combobox:change` com `detail.values` (a lista de ids) e `change` no hidden, a cada chip que entra ou sai.
- **Só `options:` locais.** `url:`, `create:` e o ícone/imagem no campo ficam fora do modo múltiplo (o ícone ainda
  aparece na lista).
- **Combobox dentro do `Ss::CollapsibleComponent`** (um item ou vários; ex. filtros recolhíveis): a lista aberta
  passava cortada pelo `::details-content` (`overflow: clip` da mola de abrir). Com a lista aberta o corte sai e ela
  fica por cima do que vem embaixo. Só CSS; vale para todo produto que subir a tag.
- CSS novo `v1440_combobox_multiplo_web.css` (já no `engine.css`) e o mesmo `ss_combobox_controller.js`: nada a
  mudar no produto além de subir a tag. Só tokens (`--accent`, `--accent-soft`, `--line`, `--ring`), claro e escuro.

```erb
<%= render Ss::ComboboxComponent.new(name: "target[user_ids]", label: "Ou pessoas específicas", multiple: true,
      options: @members.map { |m| { id: m.id, label: m.name } }, value: @target.user_ids,
      placeholder: "Buscar pessoa…") %>
```

```ruby
# no controller: o hidden vazio vem junto; tire os brancos
ids = Array(params.dig(:target, :user_ids)).compact_blank
```

- Teste `rails/sample/test/components/v1_44_0_web_test.rb` (o HTML do modo de um item travado contra
  `test/fixtures/files/combobox_um_item_*.html`, chips, hidden `[]` e o hidden vazio); catálogo `ss-combobox-multiple`
  (0, 1 e vários escolhidos, lista aberta). Sem par novo no Flutter: o app escolhe vários com `SsFilterChip`/`showSsPicker`.
  Subiu nesta entrega o meu-gestor (checklist e teste de preço).

## v1.43.0: trilho do tablet igual em todo app (menu no topo, ação principal logo abaixo)

Pedido de minhasuite/issues#212 (rodada 2 de paridade UI/UX dos apps): no tablet (≥ 840) cada app montava o trilho do
`SsAdaptiveScaffold` à mão, com coisas diferentes no topo e no pé, e o Meu Financeiro nem tinha o menu lateral. **Só
Flutter; parâmetros novos, opt-in; API igual** (o Rails não muda).

- **`SsAdaptiveScaffold(sideMenu:)` vale também no modo largo.** Com `sideMenu`, o pacote envolve a casca num
  `SsSideMenuHost` (o mesmo menu do celular, com a busca e o Ctrl+K) e desenha no topo do `SsSideRail` o botão
  **"Abrir o menu"** (`Icons.menu_rounded`, tooltip `SsStrings.sideMenuOpen`, alvo de 48). O pé fica vazio: a conta
  está no fim do menu.
- Parâmetros novos, só com `sideMenu`:
  - `menuBadge` (`String?`): selo no botão do menu (ex. `'3'` pedidos recusados; `''` só o ponto);
  - `menuButtonKey` (`GlobalKey?`): chave no botão, o alvo do passo "o menu fica aqui" do `SsTour` no tablet (no celular
    o alvo continua a alça, `SsNavScaffold(handleKey:)`);
  - `railAction` (`Widget?`): a ação principal do app logo abaixo do botão do menu (8 de respiro), ex.
    `SsIconButton(icon: Icons.add_rounded, tooltip: 'Novo pedido', color: AppColors.onDark, onPressed: novo)`.
- **Sem `sideMenu`** o trilho é o de antes. `railHeader`/`railFooter` ficam **`@Deprecated`** e continuam funcionando
  (cultivo, personal, compras, viagens e automação ainda usam). **Com `sideMenu` e `railHeader`/`railFooter` juntos,
  vale o `sideMenu`**: o topo é o botão do menu (+ `railAction`) e os dois antigos são ignorados.

```dart
SsAdaptiveScaffold(
  items: abas, currentIndex: i, onTap: ir, body: corpo,
  sideMenu: menu,                                   // o mesmo SsSideMenu do celular
  menuBadge: recusados > 0 ? '$recusados' : null,
  menuButtonKey: passeioMenu,                       // alvo do SsTour no tablet
  railAction: SsIconButton(icon: Icons.add_rounded, tooltip: 'Novo pedido', color: AppColors.onDark, onPressed: novo),
)
```

- **Migração:** tire o `SsSideMenuHost` montado em volta da casca larga e o botão do menu do `railHeader`/`railFooter`;
  passe `sideMenu`, `menuBadge`, `menuButtonKey` e `railAction`. Subiram nesta entrega o meu-financeiro-app (que ganhou o
  menu no tablet), o minhas-vendas-app ("Novo pedido" logo abaixo do menu) e o meu-gestor-app.
- Teste `flutter/test/v1430_test.dart`; catálogo `ss-split` (estado "casca-larga-menu"); `docs/v19/paridade_app.md`.

## v1.42.0: card apagado por token, sem opacidade (.ss-card.is-dimmed ↔ SsCard(dimmed:))

Pedido de minhasuite/issues#211 (rodada 2 de paridade UI/UX no Meu Financeiro e no Meu Gestor): os cards inativos
ficavam apagados com `opacity-60` e o contraste caía no escuro; o `.is-dimmed` da gem só cobria as linhas. **Acréscimo;
API igual.**

- **Web: `.ss-card.is-dimmed`** (`v1420_card_apagado_web.css`). Apaga só pelas cores de token, sem `opacity` nem
  `filter` no card: o card perde a superfície e afunda na página (fundo `--page`, borda `--line`, sem sombra; no escuro o
  `--field` é mais claro que o card normal e pareceria destaque), texto principal em `--ink-2` (o card troca o `--ink` e
  o `--color-ink` do Tailwind por dentro, então `.text-ink`, títulos e valores acompanham) e o secundário segue em
  `--muted`. Contraste contra o `--page`: claro 9,8:1 / 5,7:1, escuro 11,5:1 / 6,8:1, OLED 12,5:1 / 7,4:1 (`--ink-2` /
  `--muted`). Tons de estado (sucesso, erro, aviso) ficam como estão. O `.ss-badge-muted` dentro dele ganha contorno,
  para o selo não sumir no fundo.
- **Não muda:** o card de foto (`.ss-photo.is-dimmed`, imagem cinza e escura, v1.13) e as linhas apagadas
  (`.ss-item`, `[data-ss-row]`, `tr.is-dimmed` etc., v0.20), que seguem com opacidade .5.
- **App: `SsCard(dimmed: true)`**, o mesmo tratamento: fundo `page`, borda `line`, sem sombra, texto padrão em `ink2`
  e ícone em `muted`, sem `Opacity`. Nenhum app adota nesta versão.
- **Quando usar:** item inativo, concluído, quitado ou arquivado que continua na lista. **Ponha um selo de estado junto**
  ("Inativo", "Quitada", "Concluída"): a cor sozinha não diz o motivo.

```erb
<div class="ss-card ss-card-pad <%= "is-dimmed" unless centro.active %>">
  <p class="font-semibold text-ink"><%= centro.name %>
    <% unless centro.active %><span class="ss-badge ss-badge-muted">Inativo</span><% end %></p>
</div>
```

```dart
SsCard(dimmed: !centro.ativo, child: Row(children: [Expanded(child: Text(centro.nome)), if (!centro.ativo) const SsBadge('Inativo', variant: SsBadgeVariant.ghost)]))
```

- Teste `rails/sample/test/components/v1_42_0_web_test.rb` e `flutter/test/v1420_test.dart`; catálogo `ss-card`
  (estado "apagado") nos dois lados. Subiram nesta entrega o meu-financeiro e o meu-gestor.

## v1.41.0: blocos de painel por frame com esqueleto e "Tentar de novo"

Pedido de minhasuite/issues#204 (Painéis do Minhas Vendas e do Meu Gestor por blocos). Só o Financeiro carregava o
painel por blocos, e nem a gem nem ele tratavam a falha de um frame. **Só web; só acréscimo; API igual.**

- **`Ss::SkeletonComponent(frame:)`** aceita `target:` (`"_top"`: links e formulários de dentro do bloco navegam a
  página inteira, não o frame), `class:` (a grade do bloco final, para a página não pular), `data:` (somado ao
  `ss-skeleton`, que continua ligado) e `loading: nil` (frame que carrega na hora, sem o `loading="lazy"`). Outras
  chaves viram atributos do `<turbo-frame>`.
- **Frame com bloco:** `render(Ss::SkeletonComponent.new(css: "grid gap-4 lg:grid-cols-3", frame: {…})) { esqueletos }`
  põe o bloco (vários esqueletos na grade do conteúdo final) num `.ss-skel-group` como recheio do frame; o crossfade, a
  falha e o "Tentar de novo" valem igual.
- **Falha do bloco** (`ss_skeleton_controller.js`): resposta de erro (403, 404, 500: `turbo:before-fetch-response`, antes
  de o Turbo trocar a página inteira pela de erro, que traz `turbo-visit-control` "reload"), resposta sem o frame
  (`turbo:frame-missing`) ou erro de rede (`turbo:fetch-request-error`) não troca a página nem mostra "Content missing".
  O recheio vira uma nota curta no estilo do `Ss::NoteComponent` (`.ss-note.ss-frame-failed`, tom de aviso,
  `role="status"`) com "Não deu para carregar este bloco." (`common.load_failed`) e o botão "Tentar de novo"
  (`common.retry`), em pt/en/es. O botão põe o esqueleto do começo de volta e chama `frame.reload()`; o resto da página
  continua usável.
- **Formatos novos do esqueleto:** `shape: :chart` (título, subtítulo e barras; `height:` em px, padrão 220, `cols:`
  barras, padrão 12) e `shape: :kpis` (a linha de cartões de número; `cols:` cartões, padrão 3, uma coluna abaixo de
  40rem). Com `css: "min-h-[…]"` o esqueleto segura a altura do bloco final.
- **Carregando de frame com conteúdo:** `turbo-frame.ss-frame-busy` (classe no frame). Enquanto o Turbo marca `[busy]`
  (e `aria-busy`), o conteúdo esmaece, não recebe clique e uma barra fina passa no topo; com menos movimento a barra
  fica parada. Para o painel lateral que troca de conteúdo a cada escolha.

```erb
<%= render Ss::SkeletonComponent.new(shape: :chart, height: 220, css: "min-h-[330px]",
      frame: { id: "painel-vendas", src: painel_parte_path("vendas"), target: "_top", class: "block mt-8" }) %>
<%= render Ss::SkeletonComponent.new(shape: :kpis, cols: 3,
      frame: { id: "painel", src: panel_url, loading: nil, class: "block ss-frame-busy", data: { canvas_target: "panel" } }) %>
```

- Teste `rails/sample/test/components/v1_41_0_web_test.rb`; catálogo `ss-skel` (gráfico, KPIs, falha e frame
  ocupado). Sem par novo no Flutter: o app já tem o `SsAsyncBody`/`SsSkeletonSwitch` com o erro e o tentar de novo.
  Subiram nesta entrega o minhas-vendas e o meu-gestor.

## v1.40.0: espera pelo verbo do botão e aviso de erro de rede no Turbo

Pedido de minhasuite/issues#201 (rodada 2 de paridade UI/UX no Minhas Vendas, Meu Financeiro e Meu Gestor): o envio
mostrava "Salvando…" até em "Ler a nota", "Gerar código" e "Enviar link", o `busy: true` não trocava o texto, e com a
rede caída o clique pelo Turbo não dava retorno nenhum. **Só web.** Par no app: o `SsButton(loading:)` e o erro de
rede do Dio, que cada app já trata.

- **Texto de espera pelo verbo** (`ss_submitting_text(label)`, helper novo): o 1º verbo do rótulo vira o gerúndio pela
  tabela `componentes_ui.submitting_verbs` do idioma ("Ler arquivo e conferir" → "Lendo…", "Gerar" → "Gerando…",
  "Enviar link" → "Enviando…"; en "Generate" → "Generating…", es "Generar" → "Generando…"). Verbo fora da tabela cai
  no `form.submitting` ("Salvando…" / "Saving…" / "Guardando…"). A tabela é uma lista `"verbo|sinônimo=Gerúndio…"`, na
  mesma ordem nos três YAML; verbo novo entra nos três.
  - `f.ss_submit "Gerar"` → `data-turbo-submits-with="Gerando…"` (o `data: { turbo_submits_with: }` explícito ganha);
  - `Ss::FormActionsComponent(submit: "Enviar")` → "Enviando…" (`submitting: "…"` explícito ganha; `false` tira);
  - `Ss::ButtonComponent(label: "Gerar", type: :submit, submitting: true)` → "Gerando…" no `data-turbo-submits-with`;
    `busy: true` (antes não trocava o texto) → `data-ss-busy-label-value="Gerando…"`. Texto explícito continua valendo.
- **Aviso de erro de rede** (`ss_net_controller.js`): ouvinte de `turbo:fetch-request-error` no documento, ligado pela
  própria gem ao carregar os controllers (o `eagerLoadControllersFrom` de sempre), **sem passo no produto**. Envio de
  form ou frame que falha pela rede mostra na pilha `#ss-toasts` o aviso de erro "Sem conexão. Confira a internet."
  com **"Tentar de novo"** e o ×, um só por vez (não empilha); some na próxima resposta que der certo ou no ×.
  - "Tentar de novo" reenvia **só no clique** o mesmo form pelo mesmo botão (o `requestSubmit(submitter)`, com os
    mesmos campos), recarrega o frame ou refaz a visita; nunca sozinho (não duplica um POST que chegou ao servidor).
  - O botão que enviou volta ao normal: o Turbo devolve o texto do `data-turbo-submits-with` e o `disabled`; o
    `ss-busy` agora também se desfaz no erro de rede (sai `aria-busy`, `aria-disabled`, `disabled` e o texto de
    espera), e o `form[aria-busy]` sai.
  - Evento já tratado no lugar não mostra nada: o `ss-logbook` e o `ss-roster` marcam `event.ssNetHandled = true`
    (o produto faz o mesmo no seu tratamento local, ou cancela o evento). A busca antecipada (prefetch) é ignorada.
  - Visita de página (link fora de frame) que falha: o próprio Turbo recarrega a URL fora dele e o navegador mostra a
    página de sem conexão dele; o aviso é para envio de form e frame.
  - Textos `componentes_ui.net.offline`/`net.retry` em pt/en/es, num `<template data-ss-net-toast>` que o
    `Ss::ToastStackComponent` põe (`net: false` tira); sem a pilha na página, o JS monta a pilha e o aviso com os
    textos de reserva pelo `lang` da página.
- Botão ocupado (`aria-busy`, v1.28.0) no primário: o giro ficava em cima do texto (o `::after` do brilho é absoluto);
  agora fica no fluxo, depois do texto.
- `Ss::ToastComponent(action_label:, action_data:)`: botão de ação sem URL no aviso (o "Tentar de novo" acima).
- **`ssToast(mensagem, { tone })`** (exportado do `ss_toast_controller.js`): aviso da pilha por JS, com a marcação do
  `Ss::ToastComponent`; `tone: "bad"` fica até fechar (`role="alert"`). É o lugar do `alert()` do navegador no erro de
  uma ação feita por `fetch`: `import { ssToast } from "componentes_ui/controllers/ss_toast_controller"`.
- **Confirmação num form fora do Turbo** (`ss-submit-confirm`): `Ss::ButtonComponent(href:, method:, confirm:,
  form: { data: { turbo: false } })` (download, página que responde 200 ao POST) não rodava o `data-turbo-confirm`; agora
  o `confirm:` (com `confirm_tone:`/`confirm_button:`) liga o `ss-submit-confirm` no `<form>`, que abre a mesma caixa da
  suíte (`Ss::ConfirmDialogComponent` do layout) e, no OK, envia pelo mesmo botão; `window.confirm` só de reserva, sem a
  caixa na página. À mão: `data-controller="ss-submit-confirm"` + `data-ss-submit-confirm-message-value` (`tone`, `ok`,
  `title`). Some o `onsubmit: "return confirm(…)"` dos produtos.

**Padrões que mudaram.**

- **O "Salvando…" padrão passou a seguir o verbo** do `f.ss_submit`, do `Ss::FormActionsComponent` e do
  `Ss::ButtonComponent(submitting: true / busy: true)`. Muda o texto de espera nos produtos ao subir a tag: spec que
  procurava `data-turbo-submits-with="Salvando…"` num botão "Enviar", "Gerar", "Criar"… passa a ver o gerúndio do verbo
  ("Salvar" continua "Salvando…").
- Erro de rede no Turbo deixa de ser mudo em todo produto que sobe a tag (o aviso aparece sozinho). Quem trata
  `turbo:fetch-request-error` no próprio elemento marca `event.ssNetHandled = true` para o aviso global não repetir.

Teste `rails/sample/test/components/v1_40_0_web_test.rb` (verbo nos três idiomas, verbo desconhecido, os três
componentes, explícito e `false`, modelo do aviso) e `rails/sample/test/js/ss_net_check.mjs` (Chromium com o Turbo e
o Stimulus de verdade e o fetch rejeitado: um aviso só, botão de volta ao normal, × só fecha, evento tratado, resposta
boa tira, "Tentar de novo" reenvia pelo mesmo botão; o `ssToast` e o `ss-submit-confirm`); catálogo `ss-submit-wait` (botões enviando e o aviso de rede).

## v1.39.0: aviso de alteração não salva nos cadastros e no modal

Pedido de minhasuite/issues#197 (rodada 2 de paridade UI/UX). O aviso de "alterações não salvas" só existia onde havia o
`Ss::StickyActionBarComponent`; os cadastros comuns saíam sem perguntar e o `Ss::DialogComponent` fechava por Esc, X ou
clique no fundo sem olhar o formulário. **Só web; opt-in; API igual.**

- `ss_form_with(dirty: true)` (padrão `false`): põe o Stimulus `ss-dirty` no próprio `<form>`, junto do
  `data-controller` que o produto passa e do `ss-validate` (vale com `validate: :native` também), sem a barra fixa e sem
  efeito visual. Mensagem do aviso em `componentes_ui.form.dirty_confirm`. Busca, filtro e login ficam sem.
- **Sujo calculado na hora**: ao sair (`beforeunload`, `turbo:before-visit`) e ao fechar o modal o `ss-dirty` compara o
  `FormData` com o inicial, então valor posto por JS sem evento (leitura de comprovante) conta. O inicial é tirado
  depois que os controllers do form conectaram (`requestAnimationFrame`): máscara e valor padrão por JS não sujam.
  Mexer e voltar ao valor original não pergunta. `form.ssDirty.dirty()` e `form[data-dirty]` expõem o estado.
- **Form que voltou com erro (422)** nasce sujo: com `model:` (ou `[:web, @x]`) com `errors.any?`, o form ganha
  `data-ss-dirty-start-value="true"` e o que foi digitado não se perde ao sair, na página e no modal.
- **Cancelar e Salvar não perguntam**: o Cancelar do `Ss::FormActionsComponent` (botão no modal, link `cancel_href:` na
  página) leva `data-ss-dirty-discard` e sai sem perguntar; enviar libera a saída (envio barrado pelo `ss-validate` ou
  que volta com erro não libera). Envio que deu certo com o form ficando na página (edição inline respondida por
  `turbo_stream`) faz do estado de agora o novo inicial, e a próxima alteração volta a avisar. A barra fixa continua
  igual (Cancelar = `ss-dirty#reset`).
- **Modal**: `Ss::DialogComponent` (também `global: true`) com form sujo pergunta antes de fechar por Esc, X, clique no
  fundo, outro `[data-ss-dialog-dismiss]` e `ss-dialog#close`/`elemento.ssDialog.close()`: "Descartar alterações?" na
  caixa da suíte (`Ss::ConfirmDialogComponent` do layout, tom `warn`, OK "Descartar"), com `window.confirm` de reserva.
  Confirmar fecha e descarta; recusar deixa aberto com os dados. Não perguntam: o envio que deu certo,
  `[data-ss-dialog-close]` na resposta, o cache do Turbo, o `turbo:frame-missing` e o frame global esvaziado pelo app.
  Esc vem pelo `keydown` no documento, valendo também com o foco fora do `<dialog>` (no Chrome o `cancel` do segundo
  Esc sem interação não é cancelável e fecharia sujo).
  Textos em `componentes_ui.form.discard_title`/`discard_message`/`discard_ok`. "Salvar e criar outro" traz o form novo
  limpo; ao fechar, o form deixa de contar como alterado e o frame limpo leva os listeners junto (nenhum aviso preso).

```erb
<%= ss_form_with model: [:web, @conta], dirty: true, data: { controller: "conta-form" } do |f| %>
  <%= f.ss_text_field :nome %>
  <%= render Ss::FormActionsComponent.new(form: f) %>          <%# Cancelar descarta sem perguntar %>
<% end %>
```

- Teste `rails/sample/test/components/v1_39_0_web_test.rb` e o `rails/sample/test/js/ss_dirty_dialog_check.mjs`
  (Chromium do Playwright com o Stimulus de verdade: limpo, sujo, recusar, confirmar, Esc duas vezes, valor posto por
  JS, Cancelar, 422 e a página); vitrine "Diálogo e folha" (modal com formulário); catálogo `ss-dialog-panel` (estado
  `form-sujo`). Sem par novo no Flutter: o aviso ao voltar com formulário sujo no app é outro card.

## v1.38.0: campo de arquivo na área de arrastar (f.ss_file_field)

Pedido de minhasuite/issues#200 (campos nativos do navegador, parte 1: arquivo). O `f.ss_file_field` era o input
nativo e mostrava "Choose File / No file chosen" no navegador em inglês. **Só web; API igual; muda o desenho.**

- `f.ss_file_field` desenha a área de arrastar do `Ss::FileDropComponent` (mesmo markup, CSS e controller
  `ss-file-drop`: zona, ícone, "Arraste aqui ou clique para escolher", linha de tipos, prévia com miniatura, nome,
  tamanho e ×) **dentro do `.ss-field`**: o rótulo com o `*` do obrigatório, a ajuda, o erro do servidor, o
  `.is-invalid` e o `aria-describedby`/`aria-invalid` ficam como nos outros `f.ss_*`. O input vai dentro da zona com
  `.ss-sr` (focável, nunca `display: none`): Tab foca, Enter ou espaço abre o seletor, o leitor de tela lê o rótulo
  (`aria-labelledby`) e, sem JS, o `required` ainda barra o envio. `accept:`, `multiple:`, `capture:` (câmera no
  celular), `id:`, `data:`, `help:`, `hide_label:` e `wrapper_class:` continuam valendo, e o `name` é o do form builder
  (também no `ss_fields` com `namespace:`).
- Com o `ss-validate` do `ss_form_with`, o obrigatório vazio mostra "Preencha este campo." embaixo e a zona ganha a
  borda de erro; o foco vai para o input e a zona mostra o contorno.
- `compact: true`: zona da altura de um campo, ícone pequeno e texto numa linha (a linha de tipos some abaixo de
  40rem), para o campo que se repete em cada item de uma lista. Prévia e × continuam.
- Tipo errado recusado com aviso, aqui e no `Ss::FileDropComponent`: arquivo fora do `accept:` (arrastado ou escolhido
  em "Todos os arquivos" no seletor) não entra no input e a área diz "Tipo não aceito: x.docx"
  (`componentes_ui.file_drop.rejected`); se nada servia, fica o que já estava escolhido. Antes o arrastar descartava em
  silêncio e o seletor aceitava.
- A linha de tipos em texto de gente nos dois (`ComponentesUi::FileTypes.text`): `"image/jpeg,application/pdf"` →
  "Tipos: JPG, PDF", `"image/*"` → "Tipos: imagens", `".xml,text/xml"` → "Tipos: XML".
- **Aviso aos produtos.** Todo produto que subir para a v1.38.0 recebe a área de arrastar no lugar do input nativo
  em todos os `f.ss_file_field`, sem mexer na chamada. Confira a largura (`wrapper_class:`) e use `compact: true` no
  campo que se repete numa lista. Spec de sistema que fazia `attach_file` no input visível passa a precisar de
  `make_visible: true` (o input agora é `.ss-sr`). Subiram nesta entrega o minhas-vendas e o meu-gestor.

```erb
<%= f.ss_file_field :foto, label: "Foto", accept: "image/jpeg,image/png", capture: "environment" %>
<%= f.ss_file_field :fotos, label: "Fotos", multiple: true, accept: "image/*", compact: true %>
```

- Teste `rails/sample/test/components/v19_web_test.rb` (o HTML novo) e `v1_38_0_web_test.rb`; catálogo `ss-file-color`
  (vazio, com arquivo, erro e compacto) e `ss-file-drop`. Sem par novo no Flutter: o app usa o seletor do sistema.

## v1.37.0: dinheiro no formulário (f.ss_money_field)

Pedido de minhasuite/issues#193 (campo de dinheiro único na suíte): cada produto digitava dinheiro de um jeito
(`ss_number_field` com `step: 0.01` e setinhas, máscara própria, texto solto com "R$" no rótulo). O
`Ss::MoneyInputComponent` já tinha a máscara, mas não entrava no `FormBuilder` (sem erro do model nem `*`). **Só web;
só acréscimo, com uma mudança de visual padrão (o número decimal à direita).** Par: `SsMoneyField` (app).

- **`f.ss_money_field :campo`**: o markup, o CSS e o Stimulus do `Ss::MoneyInputComponent` (`.ss-money-input`,
  `.ss-money-box`, `.ss-money-view`, `ss-money`), sem máscara nova: digita só número (empurra da direita, como no
  caixa), "R$" e centavos menores dentro do campo, valor à direita em DM Mono, `inputmode="numeric"` (teclado numérico
  no celular). O resto é o dos outros `f.ss_*`: rótulo pelo `human_attribute_name` com `*` pelo `validates presence`,
  `.is-invalid` no `.ss-field`, `.ss-field-error` com a mensagem do model, `aria-invalid`/`aria-describedby` no input
  visível, `help:`, `hide_label:`, `wrapper_class:`, `required:`, `id:` e `value:` (sobrepõe o model; form sem model).
  O `label` aponta para o input visível, que **não tem `name`**; só o hidden tem (o `field_name` do método).
- **Coluna decimal (padrão) ou em centavos (`cents: true`).** Decimal: o hidden manda reais com ponto e 2 casas
  (`"1234.56"`), que o Rails grava direto na coluna `decimal` (e o `tr(",", ".")` dos controllers aceita sem mudança).
  `cents: true`: manda o inteiro em centavos (`"123456"`), para `*_cents`. O valor inicial sai do model (ou de
  `value:`) nos dois modos, com sinal. **Vazio manda vazio, não 0**, mas digitar zeros ("0") é o valor zero
  (R$ 0,00, hidden `"0.00"`), para coluna `NOT NULL` poder gravar 0; em R$ 0,00 o backspace limpa o campo.
- `signed: false` é o padrão (a tecla "-" não inverte; passe `signed: true` onde negativo vale, como saldo inicial);
  `currency:` e `expression:` (conta, "45+12,50") vão ao controller como no componente.
- **`min:`/`max:` em reais** (o limite que o `number_field` tinha): fora da faixa o `ss-money` marca o campo inválido
  pelo `setCustomValidity` ("O valor máximo é R$ 80,00", textos `componentes_ui.money_input.min/max` em pt/en/es), que
  o `ss-validate` do `ss_form_with` mostra embaixo do campo e que barra o envio.
- **Largura pelo valor**: o campo do formulário tem até 14rem (`.ss-money-input.is-sized`, `v1370_dinheiro_web.css`;
  valor é campo de 8–18 caracteres na `ui-design` §2), sem esticar a linha toda. O `Ss::MoneyInputComponent` não muda.
- Stimulus `ss-money`: `unit` (`"cents"` padrão, `"decimal"`), `zero` (só zeros = 0, o `f.ss_money_field` liga), `min`/`max` (reais) e `minText`/`maxText`, todos opt-in;
  a conta saiu para `ssMoneyInput`/`ssMoneyHidden`/`ssMoneyCents` do `ss_intl.js` (testada em node por
  `rails/sample/test/js/ss_money_check.mjs`).

```erb
<%= ss_form_with model: @debt do |f| %>
  <%= f.ss_money_field :balance %>                                  <%# decimal: hidden "1234.56" %>
  <%= f.ss_money_field :price_cents, cents: true %>                 <%# centavos: hidden "123456" %>
  <%= f.ss_money_field :balance_initial, signed: true, help: "Pode ser negativo" %>
  <%= f.ss_money_field :amount, max: @doc.remaining, value: nil %>  <%# não deixa pagar mais que o saldo %>
<% end %>
```

**Padrões que mudaram.**

- **`f.ss_number_field` com `step` decimal alinha à direita sozinho.** `step` não inteiro (`0.01`, `"0.001"`, `0.5`) ou
  `"any"`, sem `align:`, põe `.ss-input-end` no input (número à direita, como na coluna da tabela). `step` inteiro ou
  sem `step` não muda; `align: :start` passado à mão desliga. Muda o visual padrão; API igual.
- Ao subir: troque o `f.ss_number_field ..., step: 0.01` de dinheiro (e o "R$" do rótulo ou do `prefix:`) pelo
  `f.ss_money_field`; o spec que preenchia `"100"` no campo passa a digitar como no caixa (`"10000"` = R$ 100,00) num
  spec de sistema com JS, ou manda o valor no hidden (`"100.00"`) num spec de request.

Teste `rails/sample/test/components/v1_37_0_web_test.rb` (decimal, centavos, vazio, erro do model, obrigatório,
alinhamento) e `rails/sample/test/js/ss_money_check.mjs`; catálogo `ss-money-input` e a vitrine "Dinheiro com conta e
seção de formulário" com o `f.ss_money_field` (com erro e obrigatório).

## v1.36.0: porcentagem no formato do idioma (ss_percent)

Pedido de minhasuite/issues#194 (formatadores da gem nos web, parte 1: minhas-vendas). A gem já tinha `ss_money` e
`ss_date`; faltava a porcentagem, que cada produto montava à mão (`"#{x}%"`). **Só web; só acréscimo; API igual.**

- `ss_percent(value, precision: 1, sign: false, locale: nil, minus: "-")`, ao lado do `ss_number`: o valor já vem em
  pontos percentuais (12.5 → "12,5%"). Separador decimal pelo idioma, pelo `ss_number` ("12,5%" em pt e es,
  "12.5%" em en), sem espaço antes do %. `sign: true` põe "+" no positivo (variação); o negativo usa o `minus:`
  ("-" por padrão, "−" tipográfico quando pedido), como no `ss_money`. Zero, também o que arredonda para zero, sai sem
  sinal ("0,0%"); `nil` devolve "—".

```erb
<%= ss_percent(12.5) %>                                       <%# 12,5% %>
<%= ss_percent(delta, precision: 0, sign: true, minus: "−") %> <%# +12% / −3% / 0% %>
```

- Par no app: o formato de % que o `SsPriceBoard.pct` e o seletor de cor já fazem (sem espaço antes do %). Teste
  `rails/test/helpers_test.rb` e `rails/sample/test/components/v1_36_0_web_test.rb`; catálogo `ss-formats` (novo:
  `ss_money`, `ss_date` e `ss_percent`).

## v1.35.0: grupo do menu fechado por padrão

Pedido de minhasuite/issues#189 (padrão único do menu lateral do web da suíte, regra na skill `ux-design`, seção
"4. Navegação"): o menu é feito de grupos recolhíveis e, em cada página, só o grupo da tela atual vem aberto. A regra
saiu dos produtos (o meu-financeiro calculava o `open:` e o minhas-vendas forçava "Vender" aberto) e mora na gem.
**Só web; muda o padrão; API igual.**

- `Ss::AppShellComponent`: o grupo sem `open:` vem **fechado** (antes vinha aberto) e abre sozinho quando um item dele
  tem `current: true`. `open: true` continua forçando o grupo aberto (tela sem item próprio que pertence ao grupo, como
  o detalhe de um card); `open: false` não fecha o grupo do item atual. Sem JS novo e sem lembrar o grupo aberto à mão
  entre páginas: tocar no título abre e fecha pelo `<details>`/`<summary>` nativo, que dá o estado ao leitor de tela.
  Na gaveta do celular vale o mesmo, com o item atual em `aria-current="page"`.
- **Aviso aos outros web.** Quem passa grupos sem `open:` e sem item atual vê os grupos fechados ao subir para a
  v1.35.0. Subiram nesta entrega o minhas-vendas, o meu-financeiro e o meu-gestor; o licencas, o meulog, o meu-cultivo,
  o minhas-compras e o minhas-viagens ganham o padrão quando subirem a tag por outro motivo (o licencas hoje abre
  todos os grupos por causa do padrão antigo). Quem precisa de um grupo sempre aberto passa `open: true`.

```erb
<%= render Ss::AppShellComponent.new(brand: "Minhas Vendas", nav: [
      { items: [{ label: "Painel", href: root_path, current: current_page?(root_path) }] },
      { title: "Vender", items: [{ label: "Pedidos", href: pedidos_path, current: true }] },  # aberto: tem o item atual
      { title: "Estoque", items: [{ label: "Produtos", href: produtos_path }] },               # fechado
      { title: "Compras", open: true, items: [...] }                                          # aberto à força
    ]) %>
```

- Teste `rails/sample/test/components/v1_33_0_web_test.rb`; catálogo `ss-shell` (comportamento novo). Sem par no
  Flutter: a gaveta do app (`SsSideMenu`) tem regra própria (lista-clara v1.1/v1.3).

## v1.34.0: página de erro do produto (404 e 500)

Pedido da suíte (minhasuite/issues#185): no meu-financeiro, no meu-gestor e no minhas-vendas, URL que não existe ou
erro interno mostrava a página padrão do Rails ou uma página em branco, fora da marca. **Só web**: o app não navega por
URL do servidor e trata o erro da API (JSON) na própria tela (`paridade.yml`, `so_web`).

- `Ss::ErrorPageComponent(product:, status: 404|500, home_url:, home_label: nil, icon: nil, set_title: true)`: a marca do produto em
  cima (quadrado no `--grad` com o `icon:` ou a inicial, e o nome, com link para `home_url`) e, no meio da tela, o
  `Ss::EmptyStateComponent` com a ilustração `:no_results` (404) ou `:error` (500, `role=alert`), a linha "Erro 404"
  em DM Mono e a ação "Ir para o Painel" (`home_url`). Textos em `componentes_ui.error_page.*` (pt-BR, en, es):
  404 "Página não encontrada" + "O endereço não existe ou mudou."; 500 "Algo deu errado do nosso lado" + "Já fomos
  avisados. Tente de novo em instantes.". Status fora de 404 vira 500. Não lê banco, sessão, tenant nem usuário; põe o
  título da aba (`content_for :title`) quando a página não pôs.
- Layout `layouts/componentes_ui/error` (na engine): `<html lang>` do locale, `ss_density_attrs`,
  `ss_theme_color_tag(dark: true)`, `ss_theme_head` (tema escolhido pela pessoa, ou o do sistema), `ss_density_head`,
  `ss_font_tags` e `stylesheet_link_tag "tailwind"` (a CSS do produto, com o `--accent` dele). Sem menu logado, sem
  `current_user`, sem importmap.
- CSS `.ss-error-page`, `.ss-error-brand`, `.ss-error-mark`, `.ss-error-panel`, `.ss-error-code`
  (`v1320_erro_web.css`): ocupa a tela (`100dvh`), marca centrada no celular e à esquerda a partir de 640 px.

**Como o produto liga** (o controller fica no produto, porque o JSON de erro da API e o destino do Painel mudam por
produto):

```ruby
# config/application.rb
config.exceptions_app = ->(env) { ErrorsController.action(:show).call(env) }

# app/controllers/errors_controller.rb: herda de ActionController::Base (sem login, tenant nem allow_browser)
class ErrorsController < ActionController::Base
  def show
    status = request.path_info.delete_prefix("/").to_i # o ShowExceptions chama com PATH_INFO = "/404", "/500"…
    respond_to do |f|
      f.html { render html: Ss::ErrorPageComponent.new(product: "Meu Produto", status:, home_url: "/").render_in(view_context),
                      layout: "componentes_ui/error", status: }
      f.json { render json: { error: … }, status: } # no formato do render_error da API do produto
      f.any { head status }
    end
  rescue StandardError
    render file: Rails.public_path.join("500.html"), layout: false, status: 500 # a página estática da marca
  end
end
```

`public/500.html` do produto: estático, da marca, com CSS em linha e `prefers-color-scheme` (sem asset compilado),
para quando a própria página de erro falhar. Testes: `rails/sample/test/components/v1_34_0_web_test.rb`; vitrine
"Carregando, offline e vazio" (Retorno e estados) e catálogo `ss-error-page`.

## v1.33.0: período e visões por um parâmetro na barra de filtros

Pedido da suíte (minhasuite/issues#178): cada produto filtrava a lista de um jeito (formulário com rótulos e datas
soltas no Vendas, De/Até em chips separados no Financeiro, nada nos Fluxos do Gestor) e as abas mudavam de peça. O
`Ss::FilterBarComponent` ganha o período e as visões que somam com os filtros. **Só web; tudo opt-in**: sem `period:` e
sem `view_param:` o HTML é o de antes.

```erb
<%= render Ss::FilterBarComponent.new(
      url: orders_path, placeholder: "Número ou cliente", shortcut: "/",
      views: [{ label: "Pedidos", params: {} }, { label: "Vendas do caixa", params: { origem: "caixa" } },
              { label: "Todos", params: { origem: "todos" } }],
      view_param: :origem,
      period: { from: :from, to: :to, label: "Período" },
      filters: [{ param: :status, label: "Situação", options: [["Aberto", "open"], ["Faturado", "invoiced"]] }]) %>
```

- **`period: { from:, to:, label:, legend:, shortcuts: }`**: o `Ss::DateRangeComponent` (atalhos Hoje, 7 dias, Este mês,
  Mês passado e os campos De/Até, `input type=date` no estilo da gem) no topo do form dos campos livres do "+ Filtro",
  com o "Aplicar". As datas entram como filtro livre de faixa (`param: [from, to]`): **um** chip "Período:
  01/12/2026–07/12/2026" ("a partir de …" / "até …" com uma data só), o × tira as duas e elas ficam fora dos campos
  escondidos do form. `label:` padrão "Período"; `legend:` e `shortcuts:` vão para o DateRange. Sem JS os campos e o
  "Aplicar" funcionam; só os atalhos dependem do `ss-date-range`. Junto com `with_fields` o período vem antes dos campos
  do app, com o título do grupo (`fields_label:`); sozinho, a legenda do DateRange é o título.
- **`view_param: :origem`**: a visão atual é a que bate **só** nesse parâmetro (a de `params: {}` vale quando ele está
  ausente), e o link da visão mantém a busca e os filtros (e o `url:`), tirando só a `page`. Sem `view_param:`, a regra de
  antes: a visão bate com todos os filtros ativos e o link dela descarta os filtros.
- CSS novo em `v1330_filtros_web.css` (De/Até lado a lado no painel de 22rem, sem a seta; no celular, abaixo de 40rem, o painel do "+ Filtro" se ancora na linha da barra e não passa da tela, mesmo com o botão no meio da linha). Textos `filter_bar.period`,
  `period_from`, `period_to` em pt/en/es. Catálogo: estado `v1330-periodo-visoes`; vitrine Dados e tabela. Teste:
  `rails/sample/test/components/v1_33_0_web_test.rb`. O Flutter não muda (o app tem os filtros dele).

### Abas e filtros de lista: qual peça usar

- **Aba que só muda o filtro da mesma lista** (Pedidos / Vendas do caixa / Todos, Todos / Com atrasados): `views:` da
  `Ss::FilterBarComponent`, com `view_param:` quando a aba precisa somar com a busca e os outros filtros.
- **Aba que leva a outra tela** (Fluxos / Processos, as seções de uma área): `Ss::SubnavComponent` da área.
- **`Ss::SegmentedComponent` não é filtro de lista**: é escolha dentro de um formulário ou troca de modo de exibição
  (lista/quadro).
- **Filtrar uma lista**: `Ss::FilterBarComponent` com a busca e `shortcut: "/"`, as opções como chips (filtro com
  `options:`), o período pelo `period:` e faixas (valor) como filtro livre com `with_fields`. Nada de formulário com
  rótulos e botão "Filtrar" em cima da lista.

## v1.32.0: título da aba nas configurações em áreas

Pedido de minhasuite/issues#172 (Configurações iguais no Meu Financeiro, no Minhas Vendas e no Meu Gestor): a aba do
navegador diz em que área a pessoa está, "Configurações › Empresa — Meu Gestor". A regra saiu do meu-gestor e mora na
gem. **Só web**; opt-in: sem `tab_title:`, o componente não toca no título.

- `Ss::SettingsLayoutComponent.new(title: "Configurações", tab_title: true)`: com uma seção `current: true`, grava
  `"<title> › <título da seção atual>"` em `content_for(:title, …, flush: true)`, trocando o que a view já gravou
  (`content_for :title, "Empresa"` não se soma). Sem seção atual (moldura de âncoras), nada muda. O sufixo do produto
  (" — Minhas Vendas") continua no layout.
- `Ss::SettingsLayoutComponent.tab_title("Configurações", "Empresa")` → `"Configurações › Empresa"` (sem área, `nil`):
  a mesma regra para quem precisa do texto antes de renderizar a moldura, como o layout que escreve o `<title>` antes
  de montar as áreas (minhas-vendas).

```erb
<%= render(Ss::SettingsLayoutComponent.new(title: "Configurações", tab_title: true)) do |s| %>
  <% s.with_section(id: "conta", title: "Minha conta", href: conta_path, current: true, form: {…}) { … } %>
<% end %>
<%# no layout do produto, o <title> junta content_for(:title) e o nome do produto com " — " %>
```

- Teste `rails/sample/test/components/v1_32_0_web_test.rb`. Sem par no Flutter (o app não tem aba de navegador).

## v1.31.0: `ss-reveal` com várias fontes e campos escondidos desligados

Pedido do meu-gestor (meu-gestor#148, formulário de meta): o campo depende de mais de uma escolha ("Tempo médio" **e** o
fluxo X mostram as fases do fluxo X) e o campo escondido não pode ir no POST. **Só web** (Stimulus `ss-reveal`);
opt-in: sem os atributos novos, o comportamento é o de antes (`hidden` só, uma fonte).

- **Várias fontes:** cada source ganha nome (`data-ss-reveal-name="metric"`) e o item diz a condição em
  `data-ss-reveal-when`: condições separadas por espaço valem juntas (E); `nome=a|b` vale se o valor é `a` ou `b`,
  `nome!=a|b` se não é nenhum; `nome=` = vazio, `nome!=` = preenchido. Um `<input type="hidden">` também é source (valor
  fixo, ex. o fluxo já escolhido pela página). `data-ss-reveal-for` continua lendo a fonte sem nome.
- **Desligar:** `data-ss-reveal-disable-value="true"` no controller põe `disabled` nos `input`/`select`/`textarea` dos
  itens escondidos (não vão no POST nem cobram `required`) e tira ao mostrar. O que nasceu `disabled` fica. Cada
  controller só religa o que ele desligou (`data-ss-reveal-off`), então o de dentro de outro não religa o que o de fora
  escondeu.
- Lista dependente: um `<select>` por opção da fonte, todos com o mesmo `name` e um `data-ss-reveal-when` cada; só o
  visível fica ligado e vai no POST.

```erb
<%= ss_form_with url: goals_path, data: { controller: "ss-reveal", ss_reveal_disable_value: true } do |f| %>
  <%= f.ss_select :metric, metrics, data: { ss_reveal_target: "source", ss_reveal_name: "metric", action: "change->ss-reveal#update" } %>
  <%= f.ss_select :flow, flows, data: { ss_reveal_target: "source", ss_reveal_name: "flow", action: "change->ss-reveal#update" } %>
  <% pipes.each do |p| %>
    <div data-ss-reveal-when="metric=avg_hours flow=pipe:<%= p.id %>"><%= f.ss_select :phase_key, fases(p), id: "fase_#{p.id}" %></div>
  <% end %>
<% end %>
```

- Catálogo `ss-reveal` (`rails/catalogo/index.html`); testes `rails/sample/test/components/v1_31_0_web_test.rb` e
  `rails/sample/test/js/ss_reveal_check.mjs` (Chromium do Playwright: o de antes, várias fontes, disable, aninhado e fonte
  fixa). O Flutter não muda: no app a tela monta só o que vale.

## v1.30.0: fichas de ordenação (SsSortChips)

Pedido do meu-financeiro (meu-financeiro#111: Pessoas, Carteira e Relatórios no app ganham escolha de ordem). As
fichas "Ordenar por" que o `SsDataTable` já mostrava no celular viram peça pública, para lista que não é tabela
(`SsListItem`, linhas de relatório). **Só Flutter**; o Rails não muda (o par web é o cabeçalho que ordena do
`Ss::DataTableComponent`, `.ss-sort` + `.ss-dt-arrow`).

- `SsSortChips(options: [SsSortOption('Nome'), SsSortOption('Saldo', descendingFirst: true)], selected:, ascending:,
  onChanged: (i, asc) {...}, label:, ascendingLabel:, descendingLabel:, padding:)`. Tocar noutra ficha escolhe ela no
  sentido inicial (crescente, ou decrescente com `descendingFirst`, para total, saldo e quantidade); tocar na escolhida
  inverte. `selected: null` = nenhuma escolhida (a ordem padrão da tela). A ordenação é do app: o widget só avisa.
- Leitor de tela: cada ficha é um botão "Ordenar por Nome, crescente", com o estado de selecionada; alvo de 48 no
  toque e no leitor (`SsTapTarget(semantics: true)`), com a ficha de 29 px no desenho.
- `SsSortArrow(active:, ascending:)`: a seta que gira com a mola (a mesma do cabeçalho do `SsDataTable`).
- O `SsDataTable` passou a desenhar as fichas com o `SsSortChips` (mesmo visual e mesmo comportamento).
- Catálogo `ss-sort-chips` (`flutter/test/catalogo_v1300.dart`); teste `flutter/test/v1300_test.dart`; `paridade.yml`.

## v1.29.0: tabela sem a caixa de 70vh por padrão

Pedido do meu-financeiro (meu-financeiro#106, Lançamentos): a `Ss::DataTableComponent` vinha numa caixa de `max-height:
70vh` com rolagem própria, dentro de uma página que também rola: duas rolagens na mesma tela. **Só CSS** (`v09_dados.css`);
a API fica igual e o Flutter não muda (o `SsDataTable` não tem caixa de altura fixa).

- **Padrão novo:** `.ss-dt-scroll` perde o `max-height: 70vh`. Sem `max_height:`, a tabela faz o que o `max_height: "none"`
  (v1.16.3) fazia: cresce com a página, sem rolagem vertical interna e sem cabeçalho fixo; a rolagem de lado continua na
  caixa (tabela larga no computador, `stack: false` no celular).
- **Quem quer a caixa:** `max_height: "28rem"` (ou outro valor) continua dando a caixa com o cabeçalho fixo. Para voltar
  exatamente ao de antes, `max_height: "70vh"`. `max_height: "none"` continua aceito (igual ao padrão).
- **Linha compacta (`mobile: :compact`):** a célula de meta vazia (ex. pessoa sem nome) some no celular, sem deixar
  "· ·" na 2ª linha (`td[data-mobile="meta"]:empty`). O bloco da coluna precisa devolver nada (sem espaço) quando não
  há valor.
- **Barra de seleção no celular (até 30rem):** a regra da v1.14 que a abria de borda a borda (`left`/`right` de .75rem)
  perdia para a do `engine.css` (mesma camada, vem depois), e a barra ficava centrada em `left: 50%`. Agora ela ocupa a
  largura da tela e, quando as ações não cabem (campo de categoria e vários botões, como em Lançamentos do
  meu-financeiro), quebra em outra linha por dentro, em vez de passar da borda da tela e deixar botões sem toque. Botão da barra sem ícone fica sem texto abaixo de 30rem (regra da v1.14): dê `icon:` a todos.
- Vitrine `dados_tabela` e catálogo (`ss-dt-v1163`, estado `pagina`) com os dois modos. Testes:
  `rails/sample/test/components/v1_29_0_web_test.rb` e `v1_16_3_web_test.rb`.

**Padrões que mudaram.**

- Tabela sem `max_height:` não tem mais cabeçalho fixo nem rolagem própria: ela rola com a página. Ao subir a tag, confira
  as telas com tabela comprida que dependiam do cabeçalho parado e passe `max_height: "70vh"` onde ele fizer falta.

## v1.28.1: Silenciar da central de avisos dentro do cartão no celular

Conserto de layout do `Ss::NotificationCenterComponent` (minhasuite/issues#163, visto no minha-automacao em
`/notificacoes`). **Só CSS** (`v19_produto.css`): a API (`mute:`, `actions:`) fica igual e o Flutter não muda.

- **Medido antes de mexer** (vitrine `pecas_v19_produto`, Playwright, `scrollWidth` × largura da tela): com o Silenciar em
  menu à direita das respostas ("Fechar", "Ignorar", "Silenciar"), a 390 px a lista aberta (`min-width: 12rem`, `left: 0`
  a partir do botão) ia até 397 px e a página ganhava 7 px de rolagem lateral. Com o menu fechado o principal já não vazava
  (o conserto de 560 px da v1.9.x segura o bloco), mas um rótulo longo no Silenciar ("Silenciar os avisos da cozinha", o
  `.ss-btn` é `nowrap`) esticava o cartão a 320 px além do recuo da página (borda direita de 283 para 304 px).
- **Celular (até 560 px):** os botões de resposta e o Silenciar quebram o rótulo em vez de esticar o cartão; a lista do
  Silenciar abre embaixo dos botões presa às bordas do cartão (largura do bloco), nunca a partir do botão.
- **Sempre:** a lista do Silenciar tem `max-width: min(20rem, 100vw - 1rem)`. Acima de 560 px a central fica como antes
  (lista a partir do botão, ler e arquivar no hover). O `.ss-menu`/`.ss-menu-btn` genérico não mudou.
- Vitrine: dois avisos novos (Silenciar em menu à direita e rótulo longo). Teste:
  `rails/sample/test/components/v1_28_1_web_test.rb`.

## v1.28.0: botão de enviar ocupado fora do Turbo

Pedido do minha-automacao (minhasuite/issues#151, "Sugerir com IA" na prévia do kit): a prévia de pacote responde 200 a
um POST e por isso roda com `data-turbo="false"`; ali o `submitting:` (`data-turbo-submits-with`) não faz nada, e o botão
que chama a IA ficava sem estado de espera.

- `Ss::ButtonComponent(busy: "Pedindo à IA…")`, par do `SsButton(loading:)`: num `<button type="submit">` liga o Stimulus
  `ss-busy`. Quando o form sai **por este botão** (e nenhum outro controller cancelou o envio, como o `ss-validate`), o form
  ganha `aria-busy="true"` (a regra que já existia trava todos os botões de enviar dele: sem duplo envio), e o botão ganha
  `aria-busy`, `aria-disabled`, o giro (`.ss-btn[aria-busy="true"]::after`, parado com reduzir movimento), o texto do
  `busy:` e, no quadro seguinte, `disabled` (o `name`/`value` do botão já foram no envio). Voltar pelo histórico
  (`pageshow`) devolve o botão como estava. `busy: true` = só trava e gira, sem trocar o texto.
- Sem `busy:`, igual à v1.27.1. Com o Turbo, os dois convivem (`submitting:` troca o texto pelo Turbo, `busy:` gira).
- Catálogo: estado `ocupado` no `ss-button`. Teste: `rails/sample/test/components/v1_28_0_web_test.rb`.

## v1.27.1: erro de entrar e chave solta lidos pelo leitor de tela

- `SsAuthError` é região viva (`Semantics(liveRegion: true, container: true)`): o TalkBack lê o erro do
  formulário de entrar assim que ele aparece, sem tirar o foco do campo ou do botão. Desenho e API iguais.
- `SsSwitch(semanticLabel:)` (opcional): a chave solta (fora da `SsSwitchRow`) vira um nó só para o leitor de
  tela, com nome, estado e toque ("Luz da sala, chave, ligada"). Um `Semantics(label:)` por fora não chegava no
  nó do toque, e o TalkBack falava só "chave" (o `ssA11yAudit` acusa "tocável sem rótulo"). Sem o parâmetro,
  igual à v1.27.0. Par web: o `label:` do `Ss::SwitchComponent`, que já existia.
  Achado na rodada de acessibilidade do Minha Automação (minhasuite/issues#127); o roteiro de leitor de tela
  das telas do cliente está em `minha-automacao/docs/acessibilidade.md`. Teste: `flutter/test/v1271_test.dart`.

## v1.27.0: botões no item da lista do sino

Pedido do minha-automacao (minhasuite/issues#128): avaliar um alerta da IA ("Correto" / "Falso alarme") direto no popover
do sino da web, sem abrir a central. O item do `Ss::NotificationListComponent` (o miolo do `Ss::NotificationBellComponent`
e a resposta da URL `src:` dele) ganha `actions:`, **opt-in**: sem ela o HTML é o da v1.26.0.

```erb
<%= render Ss::NotificationListComponent.new(frame_id: "ss-bell-list", items: @alertas.map { |a|
      { title: a.titulo, text: (a.avaliado? ? "Avaliado: #{a.veredito_humano}" : a.resumo), time: "há 2 min",
        href: alerta_lido_path(a), method: :patch, unread: a.nao_lido?, icon: "sparkles", tone: :warn,
        actions: (a.avaliado? ? [] : [
          { label: "Correto", href: avaliar_alerta_path(a), params: { veredito: "correto" }, variant: :primary },
          { label: "Falso alarme", href: avaliar_alerta_path(a), params: { veredito: "falso_alarme" } }]) } }) %>
```

- `actions: [{ label:, href:, method: (:post; :get = link), params: {}, variant: (:outline) }]`: até **3** botões (os
  demais são ignorados; item sem `label:` ou `href:` também), cada um um `Ss::ButtonComponent(size: :sm)`; `params:` vão
  como campos escondidos do `button_to` (como nas `actions:` do `Ss::NotificationCenterComponent`).
- Os botões ficam dentro do `<li class="has-actions">`, **depois** da linha e fora do form/link dela (form e botão não
  aninham), num `<div class="ss-bell-actions" role="group" aria-label="Ações: <título>">` alinhado ao texto (recuo do
  ícone com `.has-icon`), quebrando linha no popover de 390 px; o alvo é o do `.ss-btn-sm` (`--ss-target`). O fundo de
  hover passa a cobrir o item inteiro.
- O resultado volta no texto: depois do POST, o produto redireciona e o item vem com o veredito em `text:` e sem
  `actions:`.
- Texto: `componentes_ui.bell.actions` ("Ações: %{title}", pt/en/es). CSS em `v1270_sino_acoes_web.css` (só tokens).
  Catálogo: estado `v1270-sino-acoes` no `ss-bell`; vitrine "Sino de avisos e selo". Só web: no app os botões por aviso
  já existem no `SsNotificationCenter`/`SsNoticeCard`, e o `SsNotificationBell` só abre a central. Teste:
  `rails/sample/test/components/v1_27_0_web_test.rb`.

## v1.26.0: grade de escala com a pessoa

Pedido do meu-gestor (minhasuite/meu-gestor#133, parte 3a da escala mais simples): tocar no nome abre a folha da pessoa e
quem está sem padrão ganha a linha "sem padrão: conta como trabalhando todo dia" com **Pôr num padrão**. Parâmetros
novos, **opt-in**: sem eles o HTML e o widget são os da v1.22.0.

```erb
<%= render Ss::RosterGridComponent.new(..., frame: "escala-dia",
      people: [{ name: "Diego Alves", href: pessoa_path(diego),
                 note: "sem padrão: conta como trabalhando todo dia",
                 action: { label: "Pôr num padrão", href: pessoa_path(diego, por: 1) }, cells: [...] }]) %>
```

```dart
SsRosterGrid(..., onPersonTap: (p) => abrirPessoa(p), onPersonAction: (p) => porNumPadrao(p),
  people: [SsRosterPerson(name: 'Diego Alves', note: 'sem padrão: conta como trabalhando todo dia',
                          actionLabel: 'Pôr num padrão', cells: [...])])
```

- **Nome que abre a pessoa:** no web já era o `href:` da pessoa (link no `frame:`); no Flutter, `onPersonTap(pessoa)` faz
  o nome da 1ª coluna virar botão ("Ver Diego Alves" no leitor de tela). Na **lista do dia** (celular), o item continua
  abrindo o dia e entra à direita o botão "Ver <nome>" (ícone de pessoa, alvo de 44/48), nos dois lados.
- **Linha da situação:** `note:` (frase curta) e `action:` (`{ label:, href:, data: }`) ↔ `note:`/`actionLabel:` +
  `onPersonAction(pessoa)`. Na grade, uma linha de largura inteira logo abaixo da linha da pessoa, no fundo de aviso; na
  lista do dia, embaixo do item. O botão é lido como "Pôr num padrão: Diego Alves".
- Textos: `componentes_ui.roster.open_person` ("Ver %{name}") ↔ `SsRosterStrings.openPerson` ("Ver %s"; opcional no
  construtor). CSS em `v1260_escala_pessoa_web.css`. Catálogo: estados "pessoa" (web e Flutter) e "pessoa-lista"
  (Flutter). Testes: `rails/sample/test/components/v1_26_0_web_test.rb` e `flutter/test/v1260_test.dart`.

## v1.25.0: efeitos dos componentes de painel

Pedido de painel mais vivo (minhasuite/issues#87, parte 1: componentes e o painel do Meu Financeiro). Completa as peças
soltas; **ligado por padrão** nos produtos que subirem a tag (a aparência muda sem mexer no código):

- **Sparkline do web com gradiente e ponto final** (`ss_sparkline`, também dentro do `Ss::KpiCardComponent` e do
  `KpiStrip`): a área deixa de ser cor chapada a 14% e vira gradiente de 24% da cor até transparente, e o último valor
  ganha o ponto (halo a 22% + miolo), como o `SsSparkline` do Flutter. O id do gradiente é único por chamada (várias
  sparklines na página não dividem a cor). O ponto é um traço de comprimento zero com ponta redonda e
  `vector-effect: non-scaling-stroke`: sai redondo apesar do `preserveAspectRatio="none"`. A sparkline reserva 5 px à
  direita para o ponto não ser cortado pelo card que encosta na borda. **Desligar o gradiente:** `area: false` (o ponto
  fica sempre, como no Flutter).
- **Sparkline com transição ao trocar os dados:** no Flutter, `SsSparkline` vira `StatefulWidget` com o
  `SsChartTransition` (520 ms, construtor igual); a entrada que se desenha (700 ms) segue, e trocar os dados não
  redesenha do zero. No web, `.line`, `.area` e o ponto animam o `d` em .52s (morph do Turbo, turbo_stream), como os
  outros gráficos da v1.19. Série com outro número de pontos e movimento reduzido trocam direto. Sem parâmetro.
- **Hover dos cards tocáveis:** `SsStatCard` e `SsKpiCard` **com `onTap`** ganham, com o mouse em cima, a sombra de hover
  e sobem 2 px em `SsMotion.short`, com o cursor de clique (o toque continua encolhendo pelo `SsPressable`). Token novo
  `AppShadows.hover`/`hoverDark`/`hoverOf(context)`, espelho do `--shadow-hover` do web (claro; escuro e OLED). No web,
  `.ss-kpi-card.is-link:hover` (card com `url:`) passa a subir 2 px além da sombra. Sem `onTap`/`url:`, nada muda; com
  movimento reduzido, só a sombra. O `SsCard` genérico não muda. Sem parâmetro.
- **Entrada em cascata:** `Ss::KpiCardComponent` entra subindo (`ss-iv-rise`, 70 ms entre um e outro, até o 8º) pelo
  `--i`: `index:` escreve `style="--i:N"`, ou o pai com `data-controller="ss-in-view" data-ss-in-view-stagger-value="true"`
  dá o `--i` a cada filho e segura quem está fora da tela até aparecer (a lista de armados do `v09_acabamento.css`).
  `Ss::MasonryComponent` liga esse controller sozinho nos filhos, e o `SsMasonry` envolve cada filho num
  `SsReveal(index: i)`. **Desligar:** `enter: false` no `KpiCardComponent`, `stagger: false` no `MasonryComponent` e no
  `SsMasonry`. Movimento reduzido: aparece sem deslocar.

```erb
<div class="grid grid-cols-2 lg:grid-cols-4 gap-4" data-controller="ss-in-view" data-ss-in-view-stagger-value="true">
  <%= render Ss::KpiCardComponent.new(label: "Receitas", value: "R$ 8.240,00", money: true, spark: serie, url: receitas_path) %>
  …
</div>
<%= render Ss::KpiCardComponent.new(label: "Saldo", value: saldo, index: 2) %>   <%# --i sem o controller %>
<%= render Ss::KpiCardComponent.new(label: "Saldo", value: saldo, enter: false) %> <%# sem entrada %>
<%= render(Ss::MasonryComponent.new(max: 3, stagger: false)) { cards } %>
<%= ss_sparkline(serie, area: false) %>                                           <%# só a linha e o ponto %>
```

```dart
SsStatCard(label: 'Receitas', value: money(r), onTap: abrir) // hover sozinho com o mouse
SsMasonry(stagger: false, children: cards)
```

**Já existiam** (não mudaram): números contando (`SsAmount(countUp:)`, `SsOdometer` e o `Ss::OdometerComponent` no
`KpiCardComponent`, desde a v1.14) e a transição dos outros gráficos (`SsChartTransition` na linha, área, barra e tempo
do Flutter, v1.9; `d`/`cx`/`y` no CSS dos gráficos do web, v1.19). O gradiente da sparkline do Flutter também já existia.

API igual (só parâmetros novos com padrão). CSS em `v1250_painel_web.css`; catálogo: estados novos em `ss-sparkline`,
`ss-stat-card` e `ss-masonry` (`flutter/test/catalogo_v125.dart`) e em `ss-kpi-card`, `ss-spark-v16` e `ss-masonry`
(`rails/catalogo/index.html`). Testes: `flutter/test/v125_test.dart`, `rails/sample/test/components/v1_25_0_web_test.rb`
e `rails/test/helpers_test.rb`. Flutter e gem em 1.25.0 (o Flutter vem direto da 1.22.0: a v1.23.0 e a v1.24.0 foram só web).

## v1.24.0: campos livres e busca ao vivo no "+ Filtro"

Pedido do meu-financeiro (minhasuite/meu-financeiro#90): em Lançamentos a busca ocupava a linha toda num card com "Mais
filtros" recolhível. Para ficar igual ao Vendas e ao Gestor (busca de ~380 px e o chip "+ Filtro" ao lado), o
`Ss::FilterBarComponent` ganhou o que faltava: datas e faixa de valor no painel, busca que troca só a lista e o atalho "/".
Só web; o Flutter é igual à v1.23.0. **Tudo opt-in**: sem os parâmetros novos o HTML é o de antes (Vendas e Gestor não mudam).

```erb
<%= render(Ss::FilterBarComponent.new(search: :search, placeholder: "Buscar pela descrição  ( / )", shortcut: "/",
      url: lancamentos_path(month: "2026-12"),
      search_form: { frame: "trx-list", turbo_action: "advance", autosubmit: 350 },
      filters: [{ param: :settled, label: "Situação", options: [["Pago/Recebido", "yes"], ["Em aberto", "no"]] },
                { param: :from, label: "De", value_label: ->(v) { l(Date.parse(v)) } },
                { param: [:min_amount, :max_amount], label: "Valor", value_label: ->(min, max) { [min, max].compact.join("–") } }])) do |fb| %>
  <% fb.with_fields do %>
    <%= ss_fields do |f| %>
      <%= f.ss_date_field :from, label: "De", value: params[:from] %>
      <%= f.ss_date_field :to, label: "Até", value: params[:to] %>
    <% end %>
  <% end %>
<% end %>
```

- **Filtro livre** (entrada de `filters:` sem `options:`): vira chip com × (rótulo legível pelo `value_label:`, que recebe o
  valor cru) e não entra na lista de opções. `param:` em lista (`[:min_amount, :max_amount]`) dá **um** chip para a faixa, e
  o × tira os dois; o `value_label:` recebe um argumento por parâmetro (`nil` no que faltar). Sem `value_label:`, o valor cru.
- **`with_fields { }`**: os campos livres no topo do painel do "+ Filtro", num `<form class="ss-fb-fields">` GET com o título
  `fields_label:` (padrão "Período e valor"), os demais filtros ativos em campos escondidos (menos os do próprio form e a
  página) e o botão "Aplicar". Duas colunas (De + Até, Mín. + Máx.); `fieldset` ou `.ss-fb-full` ocupa a linha. Use as
  peças da gem (`ss_fields` + `f.ss_date_field`, `f.ss_text_field(inputmode: "decimal")`).
- **`search_form:` e `fields_form:`** `{ frame:, turbo_action:, autosubmit:, **html }`: `frame:` = `data-turbo-frame`,
  `turbo_action:` = `data-turbo-action`, `autosubmit:` liga o `ss-autosubmit` (Integer = delay em ms; `true` = o padrão de
  400). O resto vira atributo do `<form>` (`data:` soma). Com `autosubmit:` na busca entra um `<noscript>` "Filtrar".
- **`shortcut: "/"`**: `aria-keyshortcuts` no campo, e "/" fora de campo e sem diálogo aberto foca e seleciona a busca.
- **Busca num frame**: a barra não é redesenhada a cada letra, então o controller novo `ss-filter-bar` (só na raiz com
  `search_form: { frame: }` ou `shortcut:`) leva o texto atual da busca para os links (chips, opções) e para o form dos
  campos na hora do clique/envio, e tira a `page`. "Limpar filtros" continua indo ao `url:` puro.
- `active` ganhou `href:` (o link do ×) em cada item. CSS novo em `v1240_filtros_web.css` (painel de até 22rem, cabe em
  390 px). Catálogo: estado "campos livres"; vitrine Dados e tabela. Teste: `rails/sample/test/components/v1_24_0_web_test.rb`.

## v1.23.0: menu da empresa com uma só

Pedido do meu-financeiro (minhasuite/meu-financeiro#86): lá cada usuário tem um espaço só, e o card "Espaço" do menu lateral
ficava parado (`.is-single`), enquanto o do meu-gestor e do minhas-vendas abre um menu com a empresa atual e ações no pé.
Só web; o Flutter é igual à v1.22.0. **Parâmetro novo, opt-in**: sem ele o HTML é o de antes (o meu-gestor e o
minhas-vendas com uma empresa só não mudam).

```erb
<%= render Ss::AppShellComponent.new(brand: "Meu Financeiro", tenant_label: "Espaço", tenant_menu: :always,
      tenants: [{ name: current_tenant.name, detail: current_user.role_label, href: web_profile_path, current: true }],
      tenant_footer: [{ label: "Meu perfil", href: web_profile_path, icon: "user-circle" },
                      { label: "Pessoas do espaço", href: web_users_path, icon: "users" }]) %>
```

- `tenant_menu: :auto` (padrão) | `:always`. `:auto` é o de sempre: menu só com 2 ou mais empresas; com uma, o card parado
  (ou nada com `single_tenant: false`). `:always` desenha o `<details class="ss-shell-tenant">` também com uma: o resumo
  com marca, nome e `detail:`, o item atual com `aria-current` e o `tenant_footer:` no pé. Esc fecha e devolve o foco ao
  resumo, mesmo sem busca nem pé. Valor desconhecido cai no `:auto`; lista vazia não desenha o card.
- Menu recolhido e gaveta do celular: o mesmo do menu com 2+ (só a marca no recolhido, com a lista ao lado; na gaveta, abre
  embaixo do card). Nome longo: as 2 linhas e as reticências da v1.19.2, nome inteiro no `title=`.
- CSS igual. Catálogo: estado "uma empresa com o menu aberto"; vitrine "Menu com uma empresa só" (Layout e app). Teste:
  `rails/sample/test/components/v1_23_0_web_test.rb`.

## v1.22.0: grade de escala (Ss::RosterGridComponent ↔ SsRosterGrid)

Pedido do meu-gestor (minhasuite/meu-gestor#132, parte 2 da escala mais simples): a grade pessoa × dia era montada à mão
no produto (tabela com `<details>` no web, `Row` de células no app). Virou peça dos dois lados, genérica para escala de
turnos, agenda de sala ou reserva. **Peça nova**; nada muda nas que existem.

```erb
<%= render Ss::RosterGridComponent.new(caption: "Escala de 07/12 a 13/12", frame: "escala-dia", compact: false,
      legend: [{ code: "T", tone: :accent, label: "Trabalha" }, { code: "F", tone: :muted, label: "Folga" }],
      days: [{ date: Date.new(2026, 12, 8), note: "Natal", alert: "1 furo na cobertura" }, ...],
      people: [{ name: "Ana Souza", sub: "6x1 · 08:00–16:20", href: pessoa_path(ana),
                 cells: [{ code: "T", tone: :accent, label: "Trabalha", detail: "08:00–16:20", working: true,
                           href: dia_path(...), alert: "7º dia seguido" }, ...] }],
      empty: { title: "Sua equipe ainda está vazia.", primary: { label: "Convidar a equipe", url: pessoas_path } }) %>
```

```dart
SsRosterGrid(
  days: [SsRosterDay(DateTime(2026, 12, 8), note: 'Natal', alert: '1 furo na cobertura'), ...],
  people: [SsRosterPerson(name: 'Ana Souza', subtitle: '6x1 · 08:00–16:20', cells: [
    SsRosterCell(code: 'T', label: 'Trabalha', tone: SsRosterTone.accent, detail: '08:00–16:20', working: true), ...])],
  legend: [...], onTap: (pessoa, dia) => abrirDia(pessoa, dia), selectedDay: dia, onDayChanged: (d) => dia = d,
  compact: false, empty: SsEmptyState(...),
)
```

- **Grade:** 1ª coluna parada (nome + subtítulo), cabeçalho do dia com dia da semana, número, `note:` (ex. o nome do
  feriado) e a marca de `alert:` (furo); hoje em destaque (`aria-current="date"`). Célula com sigla e cor pelo `tone:`
  (`accent`, `success`, `warn`, `danger`, `muted`, `neutral`), ponto de aviso com `alert:`. A sigla é só visual: o leitor
  de tela lê "Ana Souza, terça 08/12: Folga" (e o aviso). Com `href:` a célula é link (com `frame:`, abre no turbo-frame,
  ex. o de um `Ss::DrawerComponent`); no Flutter, `onTap(pessoa, dia)`; sem eles, só leitura.
- **Legenda** numa linha acima da grade (`legend:`, mesmas siglas e tons). `SsRosterCode` ↔ `.ss-roster-code` é a sigla solta.
- **Semana e quinzena:** a semana cabe em 1280 px sem rolagem lateral; `compact: true` usa colunas estreitas.
- **Celular (abaixo de 600 px, nos dois lados):** a grade some e entra a **lista do dia**: faixa com os dias do período
  (hoje aberto; `selected:`/`selectedDay:` escolhe), e quem trabalha (antes) e quem folga no dia, com sigla, nome e
  `detail:` (horário ou situação). Nada de tabela com rolagem lateral. No web, ← → andam pela faixa (Stimulus `ss-roster`).
- **Estados:** sem pessoas, o `empty:` (`Ss::EmptyStateComponent`/`SsEmptyState`). No web, dentro de um `<turbo-frame>`,
  a troca de período mostra o esqueleto da grade (`[busy]`) e, se falhar, "Não deu para carregar a escala" com **Tentar
  de novo**. No app, carregando/erro/sem rede ficam com o `SsAsyncSliver` de quem usa.
- Textos em `componentes_ui.roster.*` (pt/en/es) ↔ `SsRosterStrings`. CSS em `v1220_escala_web.css`; catálogo
  `ss-roster-grid` e `ss-roster-code`; vitrine "Grade de escala" (Tempo e agenda). Testes:
  `rails/sample/test/components/v1_22_0_web_test.rb` e `flutter/test/v1220_test.dart`. Flutter sobe para 1.22.0 (o
  pacote estava em 1.19.0; v1.20 e v1.21 foram só web).

## v1.21.1: nome do ícone no Ss::NoteComponent

Pedido do meu-gestor e do minhas-vendas (minhasuite/issues#102): o `Ss::NoteComponent` imprimia o `icon:` como HTML cru, e
quem passava o nome do ícone (como no `Ss::ButtonComponent`) via a palavra ("search", "magnifying-glass") escrita ao lado da
frase, como na busca sem resultado de `/empresas`. Só web; o Flutter é igual à v1.19.0 (o `SsNote` já recebe ícone tipado).
**API igual**: o `icon:` passa a aceitar também o nome.

```erb
<%= render Ss::NoteComponent.new(text: "Nenhuma empresa com “xyz”.", icon: "search") %>
<%= render Ss::NoteComponent.new(text: "Nenhum alerta aberto", icon: ss_icon("check-circle", size: nil), tone: :success) %>
```

- `icon:` é a mesma regra do `ButtonComponent`: em branco, sem ícone; SVG já seguro (`ss_icon(...)`, o `icon(...)` dos
  produtos, qualquer coisa `html_safe`) passa como está, com o **mesmo HTML** da v1.21.0; o resto vira
  `ss_icon(nome, size: nil)`, e o `.ss-note-ico` continua dimensionando.
- Nome da v1 e da v2 do Heroicons valem pelos aliases do `ss_icon` (`"magnifying-glass"` → `data-icon="search"`). Nome
  desconhecido vira o `question-mark-circle`, nunca texto.
- **Padrão que mudou:** uma String com `<svg…>` que **não** está marcada como segura deixa de sair como HTML e passa a ser
  tratada como nome (vira o `question-mark-circle`). Nenhum produto fazia isso; passe `ss_icon(...)` ou `.html_safe`.
- Catálogo: estado "ícone pelo nome" no `ss-note`. Teste: `rails/sample/test/components/v1_21_1_web_test.rb`.

## v1.21.0: vazio da tabela com título e ação

Pedido da minhasuite/issues#97 (levantamento issues#88, D4): no web, a tabela sem linhas só mostrava uma frase
(`empty:` era texto). Minhas Vendas e Meu Gestor ficavam com "Nenhum cadastro encontrado." e mais nada, enquanto o
Meu Financeiro já usava o `Ss::EmptyStateComponent` com título, texto e "Limpar filtros" (ux-design 2). Só web; o
Flutter é igual à v1.19.0. **API igual**: a frase (`empty: "…"`) desenha o mesmo HTML de antes, byte a byte.

| Para | Web | App |
|---|---|---|
| Vazio da tabela com título, texto e ação | `Ss::DataTableComponent(empty: { title:, text:, variant: :nada \| :busca, primary: { label:, url: }, secondary: })` | `SsDataTable(emptyTitle:, emptySubtitle:)` (título e texto, já existia) |
| Vazio de busca pronto | `empty: { variant: :busca }` ("Nada encontrado", "Confira a busca ou tire os filtros.", "Limpar filtros") | — |
| Ação própria no vazio (form, botão) | `t.empty(title:, text:, variant:) { … }` | — |

```erb
<%= render(Ss::DataTableComponent.new(rows: @clientes, id: "clientes", caption: "Clientes",
      empty: (filtro_ativo ? { variant: :busca }
                           : { title: "Nenhum cliente ainda", text: "Cadastre o primeiro para fazer pedidos.",
                               primary: ({ label: "Novo cliente", url: new_cliente_path } if pode_criar) }))) do |t| %>
  <% t.column :nome, "Nome" %>
<% end %>
```

- `variant: :busca`: quem diz que há busca ou filtro é o app; o componente não adivinha quais parâmetros são filtro. Sem
  `title`/`text`/`primary`, os textos prontos (`componentes_ui.data_table.empty_search_title`, `empty_search_text`,
  `clear_filters`, pt/en/es). O "Limpar filtros" vai para o `request.path` mantendo só `sort` e `dir` (sem ordenação,
  o path puro). `primary: { url: pending_path }` troca só a URL (a fila que guarda o contexto no path);
  `primary: false` tira o botão.
- Slot `t.empty { … }`: o bloco entra em `.ss-empty-actions` no lugar de primary/secondary; título e texto vêm de
  `t.empty(title:, text:, variant:)` ou do Hash.
- `empty_art: false` com Hash ou slot: `EmptyState(art: false, compact: true)`, sem ilustração (tabela dentro de card).
- A arte vem do `Ss::EmptyStateComponent::ART` (`:nada` e a lupa do `:busca`); com Hash ou slot a célula não usa
  `.ss-empty`, para não sair a arte dobrada (o `::before` mais o SVG). A `<tr>` segue `.ss-dt-empty`, agora com `.is-state`.
- No celular (abaixo de 640 px) o vazio não vira cartão de linha (`mobile: :cards`) nem linha de lista
  (`mobile: :compact`): título, texto e botões ficam centralizados na largura da tabela; no `stack: false` o vazio fica
  preso à parte visível da rolagem de lado. CSS em `v1210_vazio_web.css` (só tokens).
- **Flutter:** o `SsDataTable` já tem `emptyTitle`/`emptySubtitle`; o botão no vazio do Flutter não entra nesta versão.
- Vitrine: Dados › Tabela (vazio com ação e vazio de busca). Catálogo: `ss-data-table`. Teste:
  `rails/sample/test/components/v1_21_0_web_test.rb`.

## v1.20.0: formulário de entrar igual nos produtos

Pedido do usuário (minhasuite/issues#76): o login web do meu-financeiro, do meu-gestor e do minhas-vendas montava o
formulário cada um do seu jeito. A disposição do meu-financeiro virou peça da gem. Só web: no app o login é tela do produto
(sessão pelo refresh token, sem "Lembrar-me"); o Flutter é igual à v1.19.0.

| Para | Web | App |
|---|---|---|
| O formulário de entrar (e-mail, senha, lembrar-me, esqueci, entrar, criar conta) | `Ss::LoginFormComponent.new(url:, forgot_url:, signup_url:, email:, return_to:, remember:)` + `with_google` | — (só web) |
| Botão do Google (GIS) na largura do contêiner | `Ss::GoogleButtonComponent.new(mode: :gis, …, width: :fill)` | — |

```erb
<% content_for :auth_title, "Entrar" %><% content_for :auth_subtitle, "no Meu Gestor" %>
<%= render(Ss::LoginFormComponent.new(url: login_path, forgot_url: forgot_password_path, signup_url: signup_path,
                                      email: params[:email], return_to: params[:return_to], remember: params[:remember_me] == "1")) do |c| %>
  <% if ENV["GOOGLE_CLIENT_ID"].present? %>
    <% c.with_google do %>
      <%= render Ss::GoogleButtonComponent.new(href: "/users/auth/google_oauth2") %>   <%# redirect (OmniAuth) %>
      <%# ou: o formulário oculto do credential + GoogleButtonComponent.new(mode: :gis, client_id:, callback:, width: :fill) %>
    <% end %>
  <% end %>
<% end %>
```

- Ordem: o slot `google` (o divisor "ou com e-mail" só aparece quando o slot vem), E-mail, Senha, a linha com "Lembrar-me"
  (`remember_me`, "1"/"0") à esquerda e "Esqueci minha senha" à direita, "Entrar" em largura inteira (48 px) e o pé "Não tem
  conta? Criar conta grátis". `forgot_url: nil`/`signup_url: nil` tiram o link. `return_to:` vira hidden só quando vem.
- Com `email:`, o campo vem preenchido e o foco vai para a senha; sem ele, para o e-mail.
- O envio é pelo Turbo: o botão trava e diz "Entrando…" (`data-turbo-submits-with`), sem JS do produto. Por isso o formulário
  não pode ter `data-turbo=false`: o produto responde o erro com **422** e o sucesso com **redirect 303**. O aviso (senha
  errada, limite de tentativas) é do layout (`Ss::CalloutComponent` dentro do `Ss::AuthLayoutComponent`), não do formulário.
- O slot pode trazer o que o GIS pede (o formulário oculto do `credential` e o callback global): fica antes do formulário,
  fora dele. `width: :fill` no `GoogleButtonComponent(mode: :gis)`: o Stimulus `ss-google-gis` mede o contêiner e passa a
  largura (200 a 400 px) ao Google; se o script já tinha desenhado, desenha de novo. O desenho dentro do iframe é do Google:
  não fica idêntico ao botão do modo redirect.
- **GIS com o Turbo** (todo `mode: :gis`, com ou sem `:fill`): o script do Google só desenha sozinho na carga inteira da
  página; na página que chega pelo Turbo (navegação ou a resposta 422 do login) o `ss-google-gis` inicializa pelo
  `g_id_onload` e desenha. **Tire o `<meta name="turbo-visit-control" content="reload">`** que o produto punha para o botão
  aparecer: com ele, a resposta 422 do login virava recarga e o aviso de senha errada sumia.
- Textos em `componentes_ui.login.*` (pt/en/es); `labels: { submit: "Acessar", … }` troca um a um.
- Classes: `.ss-login`, `.ss-login-google`, `.ss-login-form`, `.ss-login-row`, `.ss-login-forgot`, `.ss-login-submit`,
  `.ss-login-foot` (só tokens). Vitrine: Entrada (v1.7). Catálogo: `ss-login-form`. Teste:
  `rails/sample/test/components/v1_20_0_web_test.rb`.

## v1.19.2: nome e CNPJ inteiros no card da empresa da moldura

Pedido do meu-gestor e do minhas-vendas: no menu lateral do web, o card da empresa (`Ss::AppShellComponent(tenants:)`)
cortava o nome e o "CNPJ · papel" com reticências numa linha só. Só web; o Flutter é igual à v1.19.0. **API igual**: o
`detail:` continua vindo pronto do produto; o markup só ganha o `<span class="ss-shell-tenant-doc">` em volta do número.

- **Nome** (`.ss-shell-tenant-name`): quebra por palavra (`overflow-wrap: anywhere` para palavra sem espaço) em até 2 linhas
  (`-webkit-line-clamp: 2`) e só depois ganha reticências. O `title=` e o `aria-label` seguem com o nome inteiro.
- **Detalhe** (`.ss-shell-tenant-detail`): quebra nos espaços, sem reticências e sem partir palavra (`overflow-wrap: normal`),
  em até 2 linhas, com números tabulares. O CNPJ formatado não tem espaço e fica sempre inteiro; se não couber com o papel,
  o " · papel" desce para a linha de baixo. O número do documento (sequência de dígitos com `.`, `/` e `-`) sai num
  `<span class="ss-shell-tenant-doc">` com `nowrap`, porque o navegador quebraria depois da barra numa largura estreita (lista
  de troca do menu recolhido). O texto e o `detail:` não mudam.
- Com o menu recolhido, a lista de troca passa de 14rem para 16rem: nela o CNPJ e o papel cabem em 2 linhas, como no menu aberto.
- O rótulo do resumo (`.ss-shell-tenant > summary .ss-shell-label`) deixa de forçar uma linha só. Vale no resumo, na lista
  de troca (`.ss-shell-tenant-item`) e na empresa única (`.ss-shell-tenant.is-single`); a marca (1,9rem) e a seta ficam no
  centro, sem esticar. Menu recolhido: continua só a marca. Na gaveta do celular, o mesmo que no desktop.
- **Padrões que mudaram:** o card da empresa pode ter até 5 linhas (rótulo, 2 do nome, 2 do detalhe) e empurra o menu para
  baixo; a navegação já rola (`.ss-side-scroll`). Catálogo: estados "nome longo com CNPJ e papel" e "sem CNPJ".

## v1.19.1: botões do rodapé do diálogo com a mesma altura visível

Pedido do meu-financeiro: no modal de Novidades do web (`Ss::NewsDialogComponent`), o "Ver todas as novidades" parecia mais baixo
que o "Fechar". Só web; o Flutter é igual à v1.19.0 (o `showSsNewsDialog` já põe os dois botões com a mesma altura, agora com
teste). **API igual**; o desenho dos botões não muda.

- **Medido antes de mexer** (`getBoundingClientRect`, sample na v1.19.0 e meu-financeiro na v1.18.0, 1280 e 390 px): as duas
  caixas já tinham a mesma altura, 40 px com ponteiro fino e 44 px no toque (`max(--ss-control-h, --ss-target)`), com o mesmo topo.
- **Causa:** o "Fechar" tem `autofocus`, e o modal abre sozinho ao carregar a página. Sem nenhuma interação ainda, o navegador
  trata esse foco como `:focus-visible` e desenha o anel da gem (2 px com 2 px de afastamento, por fora do botão): a altura
  visível do "Fechar" passava a 48 px contra 40.
- **Correção:** o diálogo aberto sozinho (`Ss::DialogComponent(open: true)` e quem o usa, como o `NewsDialogComponent`) ganha
  `data-ss-quiet-focus` e o anel do foco inicial fica transparente até a primeira tecla (o `ss_dialog_controller` tira o atributo
  no primeiro `keydown`, e também ao fechar). O foco continua no `[autofocus]` (Enter fecha, o leitor de tela anuncia); Tab ou
  qualquer tecla devolve o anel. Aberto por botão ou por frame, nada muda. Regra em `v15_web.css`
  (`.ss-dialog-panel[data-ss-quiet-focus] :focus-visible`); `.ss-btn` e `.ss-dialog-panel-foot` não mudaram, então nenhum outro
  botão muda de altura.
- Vitrine: "Ajuda no menu: Aprenda e Novidades" ganhou o modal (botão "Abrir Novidades"; `?novidades=1` abre sozinho). Testes:
  `rails/sample/test/components/v1_16_0_web_test.rb` e `flutter/test/v1160_test.dart`. Catálogo igual (o anel é só do foco).

## v1.19.0: busca compacta na moldura

Pedido do minhas-vendas e do meu-gestor: o botão de busca da barra de cima do `Ss::AppShellComponent` parecia um campo de até
24rem, não aceitava digitação e ocupava espaço à toa. Agora o padrão é um **botão compacto**: a lupa e a tecla "Ctrl K", do
tamanho do conteúdo, com a altura, o raio, a borda e o fundo dos outros controles da barra. **API igual** (só o parâmetro novo,
opcional); muda o visual padrão da busca.

| Formato | Computador (≥ 1024 px) | Abaixo de 1024 px | Markup |
|---|---|---|---|
| `search_style: :compact` (padrão) | lupa + `Ctrl K`, largura pelo conteúdo (não cresce) | só a lupa, quadrado de `--ss-control-h` | `button.ss-shell-search.is-compact` com o `svg` e a `kbd.ss-kbd` |
| `search_style: :field` | o "campo" da v1.18.0: lupa, rótulo e `Ctrl K` em até 24rem | lupa e rótulo; abaixo de 721 px, só a lupa | `button.ss-shell-search` com o `<span>` do rótulo (HTML e CSS iguais aos da v1.18.0) |

- O rótulo (`search_label:` ou o I18n `app_shell.search`, "Buscar…") não aparece mais na tela: vai no `aria-label`. O `title=` é o
  rótulo sem as reticências finais + " (Ctrl+K)" (chave nova `app_shell.search_title`, pt/en/es: "Buscar (Ctrl+K)", "Search
  (Ctrl+K)", "Buscar (Ctrl+K)"); com `search_label: "Buscar pedido"`, "Buscar pedido (Ctrl+K)". Ganha `aria-keyshortcuts="Control+K
  Meta+K"`; com `search_action:` continua com `aria-controls` e `aria-haspopup="dialog"`.
- O botão fica no mesmo lugar (depois do menu e da marca, antes do canto direito): mesma ordem do Tab. Clique, Ctrl+K e Cmd+K abrem a
  mesma paleta (`ss-shell#search`, evento `ss-shell:search`); o controller não mudou. Foco pelo teclado: o contorno de 2 px
  `--accent` da gem, a borda `--accent` e o anel `--ring`. Hover: a borda puxa para o `--accent`, como antes.
- Valor desconhecido em `search_style:` cai no `:compact`.
- **Ao subir a tag:** se o produto passava `search_label:` com o atalho escrito (ex. "Buscar (Ctrl+K)"), tire: o `title=` já mostra
  o atalho, e o rótulo com o atalho viraria "Buscar (Ctrl+K) (Ctrl+K)". Quem quiser o formato antigo passa `search_style: :field`.
- CSS: `.ss-shell-search.is-compact` em `rails/app/assets/tailwind/componentes_ui/v09_layout.css`. Catálogo: `ss-shell` (estados
  "busca compacta", "busca compacta (celular)" e "busca no formato campo"). Vitrine: Layout do app. Teste:
  `rails/sample/test/components/v1_19_0_web_test.rb`. Só web: o app não tem o botão (a busca dele é o `SsSideMenu(search:)`).

## v1.18.0: campo desabilitado e somente leitura

Pedido do minhas-vendas (trava de somente leitura dos dados que vêm do ERP pelo integrador): o campo desabilitado quase não se
distinguia do normal. Agora os dois estados têm desenho próprio, iguais no web e no app. **API igual** (só parâmetros novos,
opcionais); muda o visual dos campos desabilitados e somente leitura.

| Estado | Web | App | Fundo | Texto | Cursor e foco |
|---|---|---|---|---|---|
| Desabilitado | `disabled` em `.ss-input` (input, `select`, `textarea`, `.ss-money`, `type=date`), no `.ss-affix` e no `.ss-money-input` | `enabled: false` no `SsTextField` (e no `SsMoneyField`, `SsPixKeyField`, `SsBoletoField`, `SsCepField`, `SsDocumentField`), `SsChoiceField`, `SsTimeField`, `SsDateField`, `SsDateTimeField` | `--field` com metade de `--line` ↔ `SsColors.fieldOff` | `--muted` ↔ `c.muted`, sem o esmaecimento do navegador (`opacity: 1`, `-webkit-text-fill-color`) | `not-allowed`; borda parada no hover e no foco, sem `--ring` |
| Somente leitura | `readonly` em `.ss-input` e no `.ss-affix`/`.ss-money-input` em volta | `readOnly: true` **sem** `onTap` no `SsTextField`; `readOnly:` novo no `SsMoneyField`, `SsChoiceField`, `SsDateField`/`SsDateTimeField` | o mesmo | `--ink-2` ↔ `c.ink2`, selecionável e copiável | `default`; sem `--ring`; no foco pelo teclado, contorno neutro de 2 px (`--muted`) |

- **Contraste** (texto sobre o fundo novo, WCAG): web `--muted` 5,37:1 no claro, 5,51:1 no escuro e 6,29:1 no OLED; `--ink-2`
  9,20 / 9,30 / 10,63. App `c.muted` 4,60 / 5,06 / 6,27; `c.ink2` 8,43 / 8,51 / 10,55. Os tokens neutros não mudam com a paleta;
  no alto contraste o `--muted` já é o `--ink-2`.
- `SsTextField(readOnly: true)` **com** `onTap` (o `SsMoneyField(keypad: true)` e os campos que abrem seletor) continua com o
  visual de editável: ali o `readOnly` é só o gatilho.
- Novos no app: `SsColors.fieldOff`; `SsDateField(enabled:, readOnly:)` e `SsDateTimeField(enabled:, readOnly:, adaptive:)`
  (desabilitado: chips sem toque e apagados; somente leitura: a data num `SsTextField` para ler e copiar);
  `SsMoneyField(readOnly:)` (sem teclado, sem calculadora e sem microfone); `SsChoiceField(readOnly:)` (a opção num
  `SsTextField` somente leitura, sem abrir a folha).
- Os campos de copiar da gem (`PixCardComponent`, `ContinueOnComponent`) já eram `readonly` e passam a ter esse visual.
- `select` com `readonly` não trava no navegador (o HTML ignora): para travar, use `disabled` (e um hidden com o valor, se precisar
  enviar).
- **Ao subir a tag:** tire o esmaecimento feito à mão no produto (`opacity-60` e afins em campo desabilitado ou travado, como no
  `products/_form` e no `people/_form` do minhas-vendas); somado ao novo, o texto perde o contraste AA.
- Fica igual: botões, switch, range, stepper e caixa de marcar desabilitados (já têm `opacity: .5` e `not-allowed`).
- CSS: `rails/app/assets/tailwind/componentes_ui/v1180_campos_web.css`. Catálogo: `ss-input`, `ss-field`, `ss-money-input`
  (web) e `ss-text-field`, `ss-money-field`, `ss-choice-field`, `ss-date-field` (app), com "desabilitado" e "somente leitura".
  Testes: `rails/sample/test/components/v1_18_0_web_test.rb` e `flutter/test/v1180_test.dart`.

## v1.17.0: botão com menu

Pedido do minhas-vendas: "Novo fornecedor" e "Novo cliente" lado a lado no cabeçalho viram um só botão "Novo" que abre os tipos.

| Para | Web | App |
|---|---|---|
| Um botão que abre a lista de ações do mesmo tipo | `Ss::MenuButtonComponent.new(label:, icon:, variant:, align:, items: [{ label:, href:, icon: }])` | `SsOverflowMenu(child:)` (já existia) |

```erb
<%= render Ss::MenuButtonComponent.new(label: "Novo", icon: "plus", align: :end, items: [
      { label: "Cliente", href: new_person_path, icon: "user" },
      ({ label: "Fornecedor", href: new_person_path(role: "supplier"), icon: "truck" } if pode) ]) %>
```

- Com 2 itens ou mais, o gatilho com a seta que gira; com 1, um `Ss::ButtonComponent` comum com o rótulo do item; sem itens, nada.
  Item `nil` sai da conta, então a condição de acesso fica na lista. `variant: :primary` (padrão) ou `:secondary` (o `.ss-menu-btn`
  de borda; com um item, o botão `:outline`). `align: :end` abre para a esquerda (`.is-end`). O `icon:` do gatilho vale no botão de
  um item.
- Feito sobre o `.ss-menu` (`details`/`summary`): Tab chega ao gatilho, Enter ou Espaço abre, Tab percorre os itens. O controller
  `ss-menu` da gem fecha com Esc (o foco volta ao gatilho), ao clicar fora, ao sair com o Tab, ao escolher e antes do cache do
  Turbo; o produto não escreve JS. A lista não sai da tela (390 px inclusive): alinha pela outra ponta do gatilho ou encosta na
  borda. No cabeçalho da `PageComponent`, aberta, fica por cima do conteúdo abaixo.
- O `.ss-menu` escrito à mão não muda. Vitrine: Página. Catálogo: `ss-menu-button`. Teste:
  `rails/sample/test/components/v1_17_0_web_test.rb`.

## v1.16.3: tabela com campo de rótulo escondido não estica a página

Achado do minhas-vendas (Inventário e Sugestão de compra): na `Ss::DataTableComponent`, o rótulo só para o leitor de tela
(`.ss-sr`/`sr-only`, `position: absolute`) dos campos da tabela tinha o `.ss-dt` como bloco de contenção, escapava do corte do
`.ss-dt-scroll` e esticava a página na altura da linha dele (área vazia embaixo, menu lateral curto). O `.ss-dt-scroll` agora é
`position: relative`. Fica documentado também o `max_height: "none"`: a tabela cresce com a página, sem rolagem vertical interna
e sem cabeçalho fixo; a rolagem de lado continua. Só CSS; API igual. Vitrine: Tabela de dados e filtros. Teste:
`rails/sample/test/components/v1_16_3_web_test.rb`.

## v1.16.2: caixa de marcar no repetidor com cabeçalho

Achado do meu-gestor (revisão das tarefas separadas pela IA): no `Ss::RepeaterComponent(header:)` os rótulos dos campos
ficam só para o leitor de tela em tela larga (`is-labels-hidden`), e a regra escondia também o `label.ss-check` do
`f.ss_check_box`, que é o próprio controle: a caixa sumia da linha. Agora a regra pula o `.ss-check` e a caixa aparece
com o texto ao lado (curto: "Pedir foto"). Só CSS; API igual. Teste: `rails/sample/test/components/v1_16_2_web_test.rb`.

## v1.16.1: novidades com a capa pequena no celular e em cima com letra grande

Ajuste das capturas do v1.16.0 nos produtos (minhas-vendas web e apps).

- **Web:** no celular a capa fica ao lado do texto em 7rem (antes ocupava a largura e só cabia uma novidade); no desktop
  segue 11rem. O "Ver vídeo" (`.ss-news-watch`) sem o recuo negativo: a borda do botão alinha com o texto.
- **App:** com a letra acima de 1,3x a capa vai para cima do texto, na largura do cartão (o texto não aperta nem corta);
  no tamanho normal segue ao lado (112 px). "Ver vídeo" virou `SsButton.text` com o rótulo alinhado ao título.

API igual. Testes: `flutter/test/v1160_test.dart` (posição da capa e do "Ver vídeo").

## v1.16.0: novidades depois de entrar (o modal curto)

Pedido do minhas-vendas e do meu-gestor: quando a pessoa entra e saiu novidade desde a última vez, um modal curto com
o que mudou, aberto sozinho uma vez. Peça nova nos dois lados, com o mesmo desenho.

- **Web:** `Ss::NewsDialogComponent.new(items:, all_url:, more: 0, id: "ss-news", title:, subtitle:, open: true)`. É um
  `Ss::DialogComponent` (Esc, X, Fechar e clique no fundo fecham; fecha antes do cache do Turbo, e voltar não reabre).
  Cada item `{ id:, title:, text:, date:, image:, video_url: }`: capa 16:9 com o botão de tocar (à esquerda no desktop,
  em cima no celular), data, título, uma frase (até 3 linhas) e "Ver vídeo" (`.ss-news-watch`). Rodapé "Ver todas as
  novidades" (`all_url:`, outra aba) + "Fechar" (primário, com o foco). Só os 3 primeiros itens aparecem; o resto
  soma em `more:` e vira "E mais N novidades em Ver todas as novidades." (`.ss-news-more`). Sem itens, não renderiza.
  O "visto" é do produto: ele só renderiza o modal quando há novidade e marca como vista (ao mostrar ou no evento
  `close` do `<dialog>`). CSS em `v1160_novidades_web.css`.
- **App:** `showSsNewsDialog(context, items: [SsNewsItem(id:, title:, text:, date:, imageUrl:, image:, onWatch:)],
  more:, onSeeAll:, title:, subtitle:)` volta quando a pessoa fecha (Fechar, voltar ou toque fora): é a hora de o app
  marcar como visto. Capa de 112 px à esquerda (tocar abre o vídeo, fora do leitor de tela), "Ver vídeo"
  (`SsButton.ghost`), "Fechar" (primário) e "Ver todas as novidades". `SsNewsDialog` é o conteúdo (catálogo e testes).

Textos pt/en/es: `componentes_ui.news_dialog.*` ↔ `SsStrings.newsDialogSubtitle`, `newsWatch`, `newsSeeAll`,
`newsMore(n)` (com padrão em português no construtor: quem monta o próprio `SsStrings` não quebra). `paridade.yml`:
`SsNewsDialog`/`showSsNewsDialog` ↔ `Ss::NewsDialogComponent`. Catálogo: `ss-news-dialog` (web: 3 novidades e mais 2,
uma novidade; Flutter: idem). Testes: `rails/sample/test/components/v1_16_0_web_test.rb` e `flutter/test/v1160_test.dart`.

## v1.15.0: troca de empresa com detalhe, busca e pé do menu (web)

Pedido do minhas-vendas (uma conta em várias empresas: o nome e o CNPJ da empresa sempre à vista e a troca com busca).
Só parâmetros novos e opcionais no `Ss::AppShellComponent`; sem eles o HTML é o de antes.

- **`detail:`** em cada item de `tenants:` (texto curto, ex. `"CNPJ 35.437.276/0001-16 · Gestor"`): linha pequena e apagada
  embaixo do nome (`.ss-shell-tenant-detail`, reticências) no nome parado (`.is-single`), no `<summary>` e em cada linha da
  troca (nome + detalhe num `.ss-shell-tenant-text`). Entra no `title=` e no `aria-label` ("Empresa: Nome · detalhe").
- **`tenant_search:`** (padrão automático: mais de 8 empresas; `true`/`false` força): campo de busca no topo do
  `.ss-shell-tenant-menu` (`input.ss-shell-tenant-search`, rótulo "Buscar empresa") que filtra as linhas por nome e detalhe
  sem acento nem maiúscula (dígitos do CNPJ também, com ou sem pontuação), com `.ss-shell-tenant-empty` ("Nenhuma empresa")
  quando nada casa. Ao abrir o menu o foco vai para a busca; ao fechar, o filtro limpa. O menu passa a rolar acima de
  70% da altura da tela.
- **`tenant_footer:`** `[{ label:, href:, icon:, method: }]`: links no pé do menu (`.ss-shell-tenant-foot`, depois de uma
  linha; cada um `.ss-shell-tenant-item.is-action` com o ícone num `.ss-shell-tenant-mark.is-icon`), ex. "Ver todas e criar
  empresa".
- Com busca ou pé, **Esc** dentro do menu fecha só o menu e devolve o foco ao resumo (`ss-shell#closeTenants`).

Textos em pt/en/es (`componentes_ui.app_shell.tenant_search`/`tenant_empty`). `paridade.yml`: sem par novo (no app a troca é
o `showSsPicker` com busca). Catálogo: estados `detalhe` e `busca-e-pe` em `ss-shell-tenant`. Teste:
`rails/sample/test/components/v1_15_0_web_test.rb`.

## v1.14.8: logo da empresa na moldura e no cabeçalho do menu do app

Pedido do minhas-vendas e do meu-gestor (logo do cliente no lugar da inicial).

- **Web:** cada item de `tenants:` do `Ss::AppShellComponent` aceita `logo:` (URL da imagem). O quadrado da empresa
  (`.ss-shell-tenant-mark`, no nome parado, no `<summary>` e nas linhas da troca de empresa) ganha `.has-logo` com o
  `<img alt="">` contido num fundo claro (logo larga ou com fundo transparente não some no menu escuro). Sem `logo:`,
  a inicial como antes. A imagem é decorativa: o nome segue ao lado, no `title=` e no `aria-label`.
- **App:** `SsIconTile(onGradient: true, image:)` passa a mostrar a imagem (antes o `onGradient` ignorava o `image:`),
  contida num fundo claro; carregando ou com falha, o ícone claro na cor da marca. Uso: a logo da empresa no
  cabeçalho do menu lateral, `SsSideMenu(leading: SsIconTile(Icons.storefront_rounded, onGradient: true, size: 46,
  image: NetworkImage(url)))`.

Nada muda para quem não passa `logo:`/`image:`. Catálogo: estado `logo` em `ss-shell-tenant` (web) e
`logo-no-gradiente` em `ss-icon-tile-image` (Flutter). Testes: `flutter/test/v1148_test.dart` e
`rails/sample/test/components/v1_14_8_web_test.rb`.

## v1.14.7: gráficos com tudo zero

Visto no `SsBarChart` do meu-tempo-app: com 7 dias sem uso (a lista cheia de zeros) o texto de vazio não aparecia (só
com a lista vazia), as guias iam para o topo (máximo + 8%) e para a metade, e o eixo dizia "1 min" duas vezes.

**Tudo zero (ou tudo nulo) é vazio.** O gráfico mostra o `SsChartEmpty` / `.ss-chart-empty` com o `empty:` de sempre;
sem ele, o texto novo "Sem dados no período" (`SsStrings.chartEmpty`, `componentes_ui.chart.empty`, em pt, en e es).
`treatZeroAsEmpty: false` / `treat_zero_as_empty: false` desliga e desenha no chão, como antes.

| Flutter | Web | Com tudo zero |
|---|---|---|
| `SsBarChart` | `Ss::BarChartComponent` | vazio (a linha ou a projeção com valor desenham normal) |
| `SsLineChart` | `Ss::LineChartComponent` | vazio |
| `SsAreaChart(empty:)` | `Ss::AreaChartComponent(empty:)` | vazio |
| `SsTimeChart` | `Ss::TimeSeriesChartComponent` | o vazio dele ("Sem leituras neste período") |
| `SsPeriodCompare(empty:)` | `Ss::PeriodCompareComponent(empty:)` | vazio no lugar do gráfico (sem a legenda no app) |
| `SsExplodedDonut(empty:)` | `Ss::DonutChartComponent(empty:)` | vazio no lugar do anel |
| `SsDivergingBars(empty:)` | `Ss::DivergingBarsComponent(empty:)` | vazio no lugar da lista |
| `SsFloatingBars(empty:)` | `Ss::FloatingBarsComponent(empty:)` | o texto dentro do card, no lugar das barras (`.ss-fbars-empty`) |
| `SsPillBars(empty:)` | — | vazio |

**Escala redonda, uma conta só.** `SsChartScale` ↔ `ComponentesUi::ChartScale` (mesmos casos de teste nos dois
lados): passo de 1, 2, 2,5 ou 5 × 10ⁿ, até 3 faixas, com o zero dentro nas barras e o `max:` como topo mínimo. Valores
iguais (todos 3: 0, 1, 2, 3) e minúsculos (0,001) também saem redondos. Com o `format:` do app, o passo cresce até
nenhuma guia repetir o texto (com minutos inteiros e máximo 1: só "1 min", não "1 min, 1 min"). Usam a escala
`SsBarChart`/`BarChartComponent` (em pé), `SsLineChart`/`LineChartComponent`, `AreaChartComponent` e o eixo Y do
`SsTimeChart`/`TimeSeriesChartComponent` (que escreve as casas do passo: 2,5 com uma casa, 0,001 com três;
`SsChartScale.decimals`, `stepDecimals` no JS). O `SsAreaChart` do app não tem guias; as barras proporcionais
(divergentes, pílulas, do card) seguem proporcionais ao maior valor.

**Muda o desenho:** o topo das barras e das linhas passa a ser uma marca redonda (5,4 → 6; com `max: 40` e um valor
50, 60). O `SsLineChart` sem `max:` continua sem o zero obrigatório, agora com as guias redondas em vez de mínimo,
meio e máximo. Nada muda na API; os parâmetros novos têm padrão.

Catálogo: estado `sem-dados-zero` no `ss-bar-chart` (Flutter) e no `ss-barc` (web). Testes:
`flutter/test/v1147_test.dart` e `rails/sample/test/components/v1_14_7_web_test.rb`.

## v1.14.6: `SsOtpField` sem o traço do tema

O campo invisível por baixo dos dígitos herdava do `inputDecorationTheme` do app a borda de foco e o fundo
(o `InputDecoration.collapsed` só zera `border`), e desenhava um traço colorido sob o rótulo (visto no
meu-tempo-app). Agora todas as bordas são `none`, sem preenchimento. Quem contornou no app pode tirar.

## v1.14.5: medidores e cartões de dado sem estourar com o texto grande

Só Flutter; o Rails é igual à v1.14.2. No tamanho normal o desenho não muda, então o catálogo fica como está.

Com o texto em 1,6x (o que o `ssA11yAudit` confere), num cartão estreito de duas colunas no celular, três peças
estouravam (visto no medidor do painel da minha-automacao-app):

| Peça | O que mudou |
|---|---|
| `SsGauge` | a faixa embaixo da meia-lua (o ponto e o rótulo) quebra linha em vez de estourar para a direita; faixa e `label:` centralizadas |
| `SsBigRing` | o miolo (número e `caption:`) fica dentro do anel, em 70% da largura, com a legenda quebrando linha, e encolhe inteiro (`FittedBox`) se ainda não couber |
| `SsThermostat` | o miolo do anel (estado, alvo e temperatura atual) igual ao do `SsBigRing`; o vão entre − e + encolhe num cartão mais estreito que o anel; o nome do modo nos chips quebra linha |

Conferidos sem mudança, no cartão de 150 e de 328 com o `ssA11yAudit` completo: `SsRings`, `SsKpiCard`,
`SsStatCard`, `SsDuoStat`, `SsValueTile` e `SsProgressRow`.

Testes: `flutter/test/v1145_test.dart` (as nove peças nos dois cartões, com o `ssA11yAudit` completo).

## v1.14.4: o SsDeviceTile limpo no ssA11yAudit e o SsPressable fora da árvore de acessibilidade

Só Flutter; o Rails é igual à v1.14.2. O desenho não muda, então o catálogo fica como está.

Na v1.14.3 a chave do `SsDeviceTile` passou a 48, mas a tela com tiles ainda reprovava no `ssA11yAudit` (visto no
Início da minha-automacao-app) por duas outras razões, agora resolvidas:

| Onde | O que mudou |
|---|---|
| `SsPressable(excludeFromSemantics: false)` | parâmetro novo: `true` tira o toque do `GestureDetector` da árvore de acessibilidade. Use quando o filho já tem o próprio `Semantics` com rótulo e as mesmas ações |
| `SsDeviceTile`: o toque do cartão | usa `SsPressable(excludeFromSemantics: true)`. Antes o cartão inteiro era um nó tocável **sem rótulo** por fora do nó "Luz: Ligado" |
| `SsDeviceTile`: o nó de detalhes ("Luz: Ligado", "Abrir detalhes") | o respiro do cartão (`cardPad - 4`) passou para dentro do nó, que agora cobre o cartão (fora o rodapé e a borda). Antes ele tinha a altura da linha (44 no padrão, 40 no compacto). A conta de empilhar (`SsDeviceTile.stackBelow`) desconta o respiro, então a troca entre linha e pilha cai na mesma largura |

Tocar, tocar e segurar, a chave e o rodapé funcionam como antes; o leitor de tela ouve o mesmo rótulo e a mesma
dica. Nos apps, tire o "sem `ssA11yAudit`" dos testes de tela com tiles de aparelho.

Testes: `flutter/test/v1144_test.dart` (o `ssA11yAudit` completo num painel com todos os modos do tile nas três
densidades, o nó de detalhes com o tamanho do cartão, o desenho igual, toque e toque longo, e o
`SsPressable(excludeFromSemantics:)`).

## v1.14.3: o explicar (e as outras folhas) acima da barra de abas e a chave do SsDeviceTile com 48

Só Flutter; o Rails é igual à v1.14.2. Nada muda no desenho, então o catálogo fica como está.

**Folhas e balões pelo `Navigator` raiz.** Numa tela de aba com `Navigator` próprio (o `StatefulShellRoute` do
go_router, dentro do `SsNavScaffold`), o `showModalBottomSheet` abria no `Navigator` da aba: a folha ficava no corpo
e a `SsNavBar` passava na frente dela. Visto no `SsExplain` (toque longo no número) em Relatórios do
minhas-vendas-app. Agora abrem pelo `Navigator` raiz, por cima da barra:

| Onde | O que mudou |
|---|---|
| `showSsSheet(useRootNavigator: true)` e `showSsSheet(detents:)` (`showSsDetentSheet`) | parâmetro novo, padrão `true`; `false` volta ao `Navigator` mais próximo |
| `showSsFilterSheet(useRootNavigator: true)` (e o `SsFilterBar`) | idem |
| `showSsPopover(useRootNavigator: true)` (e o `SsPopover`) | idem; continua ancorado no botão |
| `showSsExplain`/`SsExplain`, `showSsCaptureHub`, `showSsAiActionPreview`, `showSsSinceLastVisit` | passam pelo `showSsSheet`, então herdam |
| `showSsPicker` (folha com busca), `showSsPlanCompare`, a roda de data/hora do iOS (`ssWheelSheet`) | `useRootNavigator: true` fixo |

Diálogos (`showSsConfirm`, `showSsPrompt`), a paleta de comandos, a folha de ações do iOS, o speed dial, o visor de
imagem e o tour já abriam na raiz. Quem fecha a folha com o próprio contexto dela (`Navigator.pop(context)` no
`builder`, `SsSheet`, `SsPopover.close`) não muda; quem fechava com o contexto da **tela** (`Navigator.of(telaCtx).pop()`)
passa a fechar a tela da aba: use o contexto de dentro da folha. O `context.pop()` do go_router fecha a folha (ele
não passa de rota sem página que está por cima do shell).

**`SsDeviceTile`: a chave com 48 no toque e no leitor de tela.** O quadrado do ícone (a chave, com `onToggle:`)
desenha `iconTile + 2` (44 no padrão, 40 no compacto) e já tinha o toque de 48 pelo `SsTapTarget`, mas o nó do leitor
de tela era o do desenho, e o `ssA11yAudit` reprovava. Agora é `SsTapTarget(semantics: true)` por fora do `Semantics`
da chave: o nó tem 48 × 48, o desenho não muda. Nos apps, tire o "sem `ssA11yAudit`" dos testes de tela com tiles.
O `DeviceTileComponent` do web fica como está (o alvo de 44 px do web, v0.24).

Testes: `flutter/test/v1143_test.dart` (as folhas e o balão abertos de uma tela de aba com `Navigator` próprio no
`SsNavScaffold`, o toque no meio da barra caindo na folha, e o `ssA11yAudit` do tile no padrão e no compacto).

## v1.14.2: desfazer do arquivar e as arquivadas na central, iOS na CI e a origem do logo da Apple

Nada quebra: tudo o que entra é opcional. Sem os parâmetros novos, a central fica como na v1.14.1.

| Flutter | Rails | O que faz |
|---|---|---|
| `SsNotificationCenter(archive:, unarchive:)` | `Ss::NotificationCenterComponent(archive_undo: true)` | o aviso "Notificação arquivada" ganha "Desfazer" com a contagem. No app, arquivar vai ao servidor na hora e desfazer chama o `unarchive`; o item volta crescendo ao mesmo lugar (a animação do `SsUndoableRemoval`) e, se o `unarchive` falhar, sai de novo com o aviso de erro. No web, o aviso vira `ss-undoable`: sai encolhendo, e o PATCH do `archive_href:` só vai quando o tempo passa sem desfazer (desfazer não vai ao servidor). Sem `unarchive:`/`archive_undo:`, o aviso fica sem botão, como antes |
| `SsNotificationCenter(loadArchived: (page) → SsNotificationPage, initialView: SsNotificationView.inbox\|archived)`, `SsNotificationCenterController.show(view)`/`.view` | `Ss::NotificationCenterComponent(archived_url:, inbox_url:, archived: true)` | "Caixa de entrada \| Arquivadas" no topo (`SsSegmented` ↔ `Ss::SegmentedComponent` com links). Nas arquivadas não aparece a faixa de não lidas nem o ponto, e o sino não as conta. O vazio é próprio ("Nenhuma notificação arquivada"). No app a aba relê ao abrir |
| `SsNotificationCenter(unarchive:)` nas arquivadas | item `unarchive_href:` (ou `unarchive_url:`; `unarchive_method:`, padrão PATCH) com `archived: true` | "Desarquivar": no app, deslizar para a esquerda (também ação do leitor de tela); o item sai, a caixa de entrada é relida e, se falhar, ele volta com o aviso. No web, um botão de ícone (`inbox`) no lugar de ler e arquivar |

Textos novos em pt, en e es: `SsStrings.notifInbox`, `notifArchivedTab`, `notifUnarchive`, `notifUnarchived`,
`notifArchivedEmptyTitle`, `notifArchivedEmptyText` ↔ `componentes_ui.notification_center.inbox`, `archived_tab`,
`tabs`, `unarchive`, `archived`, `archived_empty`, `archived_empty_text`. CSS: `v1142_web.css` (`.ss-ncenter-tabs`).

```dart
SsNotificationCenter(
  load: repo.pagina,                          // a caixa de entrada
  loadArchived: (p) => repo.pagina(p, arquivadas: true),
  markRead: repo.marcarLida,
  archive: repo.arquivar,
  unarchive: repo.desarquivar,                // liga o "Desfazer" e o "Desarquivar"
  onOpen: (n) => context.push(rota(n)),
)
```

```erb
<%= render Ss::NotificationCenterComponent.new(archived: params[:arquivadas].present?, archive_undo: true,
      archived_url: notificacoes_path(arquivadas: 1), inbox_url: notificacoes_path, items: @avisos.map { |a|
        { id: a.id, title: a.title, at: a.created_at, unread: a.read_at.nil?, href: abrir_path(a), method: :patch,
          archive_href: arquivar_path(a), unarchive_href: desarquivar_path(a) } }) %>
```

**Ao subir nos produtos: tirar o `showSsUndo` por cima do aviso do pacote.** Os apps abrem um `showSsUndo` próprio
no quadro seguinte ao `archive:`, porque o pacote só mostrava "Notificação arquivada". O do meu-financeiro-app, por
exemplo, faz assim. Com a v1.14.2 o desfazer passa a ser da central, e o contorno deixa dois avisos de desfazer:

```dart
// Antes (contorno; o do meu-financeiro-app, notifications_screen.dart):
Future<void> _archive(String id) async {
  await api.postData<dynamic>('/notifications/$id/archive');
  WidgetsBinding.instance.addPostFrameCallback((_) => _offerUndo(id));
}
Future<void> _offerUndo(String id) async {
  if (!await showSsUndo(context, 'Notificação arquivada', icon: Icons.archive_outlined) || !mounted) return;
  await api.postData<dynamic>('/notifications/$id/unarchive');
  await _center.refresh();                    // o item voltava pela releitura, sem animação
}

// Depois: só as duas chamadas. A central mostra o desfazer e devolve o item ao lugar.
SsNotificationCenter(
  archive: (id) => api.postData<dynamic>('/notifications/$id/archive'),
  unarchive: (id) => api.postData<dynamic>('/notifications/$id/unarchive'),
  // …
)
```

O que sai: o `_offerUndo` (o `showSsUndo` no `addPostFrameCallback`) e o `refresh()` depois de desarquivar. O
endpoint de desarquivar é o que o contorno já chamava. Se algum produto não tiver, deixe `unarchive:` de fora até
criar, e o aviso fica como na v1.14.1. Para a aba, o produto precisa listar as arquivadas (por exemplo
`GET /api/v1/notifications?archived=1`) e passar `loadArchived:`. No web, `archive_undo: true` basta, porque o
arquivar só vai ao servidor depois do tempo. Quem já mostra `Ss::ToastComponent(undo_url:)` no redirect do arquivar
pode tirar esse aviso e ligar o `archive_undo:`, ou manter o aviso e deixar o `archive_undo:` desligado.

**iOS na CI.** `.github/workflows/ios.yml` compila a vitrine para iOS em release e sem assinatura
(`flutter build ios --release --no-codesign` em `flutter/example`) num `macos-latest` do GitHub, gratuito porque o
repo é público, em push na `main`, em tag `v*` e à mão. Não publica nada e não usa segredo: serve para provar que o
pacote compila no iOS. O `flutter/example/ios` foi criado com `flutter create --platforms=ios .` (bundle
`com.minhasuite.componentes`, o mesmo id do Android). Até o primeiro push na `main` o job não tinha rodado nenhuma
vez.

**Logo da Apple: continua o do Simple Icons.** O logo oficial ("Sign in with Apple Logo", PNG/PDF/SVG em
developer.apple.com/design/resources, num `.dmg`) baixa sem login, mas vem sob a *Apple Design Resources License*.
Ela só permite os recursos "para maquetes de interface de software que roda só em macOS, iOS, watchOS ou tvOS",
proíbe usá-los para outro sistema, embuti-los em software, redistribuí-los e modificá-los. Este pacote é público
(Apache 2.0) e desenha o botão no Android e no web, então o oficial não entra. O `SsAppleButton` e o
`Ss::AppleButtonComponent` ficam com o glifo do Simple Icons, agora com a origem num comentário. No iOS, quem
quiser o botão oficial usa o `SignInWithAppleButton` do plugin `sign_in_with_apple` (desenhado pelo sistema); no
web, o botão do Sign in with Apple JS.

Catálogo: estados `abas`, `arquivadas`, `arquivadas-vazio` e `desfazer` do `ss-notification-center` nos dois
lados (`flutter/test/catalogo_v19_produto.dart`, `rails/catalogo/index.html` gerado por
`rails/sample/script/catalogo_v19_produto.rb`). `paridade.yml`: sem par novo (a nota fica no par do `SsNotificationCenter`). Testes: `flutter/test/v1142_test.dart` e `rails/sample/test/components/v1_14_2_web_test.rb`.

## v1.14.1: subtítulo no comando, número à direita no campo e a saída dos testes da v1.14.0

Correção pequena, nos dois lados. Nada quebra na API; muda um padrão: o `SsMoneyField` passa a alinhar o valor à
direita, como o `.ss-money` do web já fazia (`textAlign: TextAlign.start` volta ao de antes).

| Flutter | Rails | O que faz |
|---|---|---|
| `SsCommand(icon, label, subtitle: 'Sala')` (na `showSsCommandPalette`/`SsCommandPalette` e na busca do `SsSideMenu(search: SsSideMenuSearch(…))`) | `Ss::CommandPaletteComponent(groups: [{ items: [{ label:, subtitle:, hint:, url: }] }])` (já existia desde a v0.10.1; agora com `aria-label`) | a 2ª linha do item, menor e apagada (o cômodo de um aparelho, a loja de um cliente); entra na busca ("quarto" acha os do quarto, com o trecho destacado também nela) e no que o leitor de tela diz: "Luz do teto, Quarto" (no web, "rótulo, subtítulo, dica"; sem o `aria-label` as duas linhas saíam coladas) |
| `SsTextField(textAlign: TextAlign.end)`; `SsMoneyField(textAlign:)` (padrão `TextAlign.end`) | `f.ss_text_field :qtd, align: :end` (e `:center`; vale em todo `f.ss_*` de texto: põe `.ss-input-end`/`.ss-input-center` no input, `v1141_web.css`); o `Ss::MoneyInputComponent` já vem à direita | número, quantidade, preço e % à direita dentro do campo, como na coluna da tabela (regra da `ui-design`) |
| `SsAdaptiveScaffold(tabTransition:)` (repassa ao `SsNavScaffold`; `null` é o corte seco) | — | a troca de aba da casca adaptável também se desliga (antes só o `SsNavScaffold` aceitava) |
| `find.ssValue('R$ 4.870,00')` (em `package:componentes_ui/testing.dart`) | — | acha o valor com ou sem odômetro (o `SsOdometer` com esse texto ou um `Text` igual) |

**Ao subir nos produtos: os testes que a v1.14.0 pode ter quebrado.**

- *KPI e cartão de número (app).* O `SsKpiCard`, o `SsStatCard`, o `SsPeriodCompare` e o `SsAmount(animate: true)`
  desenham cada dígito numa coluna, então `find.text('R$ 4.870,00')` deixa de achar. Escolha uma saída:
  ```dart
  import 'package:componentes_ui/testing.dart';
  expect(find.ssValue(r'R$ 4.870,00'), findsOneWidget);            // 1) não depende do odômetro
  final h = tester.ensureSemantics();                               // 2) pelo leitor de tela
  expect(find.bySemanticsLabel(RegExp(r'R\$ 4\.870,00')), findsWidgets); // RegExp: o card lê "Receita, R$ 4.870,00"
  h.dispose();
  const SsKpiCard(label: 'Receita', value: r'R$ 4.870,00', animate: false); // 3) no app ou só no teste: o texto de antes
  ```
  `find.bySemanticsLabel('R$ 4.870,00')` com texto exato não acha (o nome do card junta rótulo, valor e legenda).
  Reduzir movimento (`disableAnimations`) tira a rolagem, mas os dígitos continuam em colunas: não serve de saída.
- *KPI (web).* O `KpiCardComponent` vira o `Ss::OdometerComponent`: o texto do card fica com os rolos ("0123456789…").
  Procure `assert_selector "[data-ss-odometer-text-value='R$ 4.870,00']"` ou `assert_selector ".ss-kpi-card-value
  .ss-sr", text: "R$ 4.870,00"`, ou passe `animate: false`.
- *Troca de aba (app).* Teste que toca a aba e procura a tela nova com um `pump()` só vê a tela a meio caminho
  (opacidade < 1, mas ela já está na árvore). Use `pumpAndSettle()`, ou desligue: `SsNavScaffold(tabTransition: null)`
  ou `SsAdaptiveScaffold(tabTransition: null)`.
- *Outros padrões da v1.14.0 que têm chave:* o arrastar dos gráficos (`scrub: false` em `SsLineChart`,
  `SsAreaChart`, `SsBarChart`, `SsTimeChart`) e o ícone animado da barra (`SsNavItem(animatedIcon: false)`).

Catálogo: o estado "subtitulo" do `showSsCommandPalette` e "numero-direita" do `SsTextField`
(`flutter/test/catalogo_extras.dart`, `catalogo_onda2.dart`); o web não muda à vista (o subtítulo já estava no
catálogo). `paridade.yml`: sem par novo. Testes: `flutter/test/v1141_test.dart` e
`rails/sample/test/components/v1_14_1_web_test.rb`.

## v1.14.0: interface e animação (gráfico que se arrasta, período × anterior, linha que se expande, folha com 3 alturas, fundo de manchas, check que se desenha, cartão que inclina e a troca de aba)

A suíte mais bonita e agradável, nos dois lados com o mesmo nome. Tudo pelos tokens de movimento da v1.9 (`SsMotion` ↔
`--ss-dur-*`/`--ss-ease-*`/`--ss-bounce`; o teste reprova duração solta), com "reduzir movimento" desligando tudo
(`MediaQuery.disableAnimations` / `prefers-reduced-motion`) e **no máximo uma animação contínua por tela** (o fundo de
manchas ou o esqueleto, nunca os dois). Tokens novos de ritmo próprio: `SsMotion.pulse` (1,1 s) ↔ `--ss-dur-pulse` e
`SsMotion.ambient` (24 s) ↔ `--ss-dur-ambient`. Nada quebra na API: os parâmetros novos são opcionais. Duas mudanças
de padrão: o `SsKpiCard`/`SsStatCard` ↔ `KpiCardComponent` passam a rolar o número no odômetro (`animate: true`) e o
`SsNavScaffold` troca de aba com o eixo compartilhado (`tabTransition:`).

| Flutter | Rails | O que faz |
|---|---|---|
| `scrub:` (padrão `true`) e `onScrub: (int?)` em `SsLineChart`, `SsAreaChart`, `SsBarChart`; `SsTimeChart(scrub:)` com o `onScrub(DateTime?)` de sempre; `SsScrubDetector(onScrub:, onEnd:)` e `SsScrubDetector.indexAt` para o gráfico do produto | `scrub: true` (padrão `false`) em `LineChartComponent`, `AreaChartComponent`, `BarChartComponent` (em pé) e `TimeSeriesChartComponent`; controller `ss-scrub`, evento `ss-scrub:change` `{ index, label }` (`{ index, time }` no tempo; `index: null` ao soltar) | marcador que segue o dedo ou o mouse, valor e data no balão, vibração a cada ponto (`SsHaptics.selection` ↔ `haptic("selection")`), ← → Home End no web e o índice para a tela inteira acompanhar |
| `SsPeriodCompare(labels:, current:, previous:, title:, currentLabel:, previousLabel:, format:, higherIsBetter:, currentTotal:, previousTotal:, periods:, period:, onPeriodChanged:, onScrub:, card:)` | `Ss::PeriodCompareComponent(title:, labels:, current:, previous:, total:, previous_total:, money:, format:, higher_is_better: true, periods: [{ label:, href:, current: }], frame:, current_label:, previous_label:, delta:)` (`ss-period-compare`) | este período × o anterior no mesmo gráfico (o anterior como linha fantasma tracejada), o total no odômetro com o `SsDelta` (verde quando o sentido é bom) e a troca de período animada; arrastando, o número vira o do ponto contra o mesmo ponto do anterior |
| `SsExpandableRow(title:, subtitle:, value:, icon:, leading:, editor:, onSave: () → bool?, onCancel:, expanded:, onExpandedChanged:)` | `Ss::ExpandableRowComponent(title:, subtitle:, value:, url:, method: :patch, open:, save_label:, cancel_label:, edit_label:)` + bloco com os campos e slot `leading` (`ss-expandable-row`) | a linha se expande no lugar para a edição rápida: altura animada, foco no 1º campo, Salvar (o `false` mantém aberta para o erro), Cancelar e Esc devolvem o foco à linha |
| `SsSelectable`/`SsSelectionBar` (já animados: a barra sobe com a mola e o contador é o `SsOdometer`; agora com o `SsHaptics.selection`) | `Ss::SelectionBarComponent(actions: [{ label:, icon:, url:, method:, danger:, confirm: } \| { label:, href: }], name: "ids[]", label:)` + bloco com a lista (`.ss-select-item` ou `data-ss-selection-target=item\|all`), `ss-selection` (`ss-selection:change { ids, count }`) | seleção em massa: marcar com Shift (intervalo), a barra de ações entrando animada, o contador com odômetro, Esc limpa |
| `showSsSheet(detents: [.33, .5, 1], initialDetent:)`, `SsDetentSheet`, `showSsDetentSheet` | `Ss::DrawerComponent(detents: [0.33, 0.5, 1], detent:)` (no celular; alça `role=slider`, evento `ss-drawer:detent`) | folha com alturas fixas: arrastar a alça leva entre elas e, ao soltar, assenta com uma mola de verdade (a velocidade conta); abaixo da menor, fecha; ↑ ↓ na alça e "50% da tela" no leitor de tela |
| `SsNavItem(animatedIcon: true)` | `AppShellComponent(tabs: [{ label:, icon:, href:, current:, badge: }])`: a barra inferior do celular | ao virar a aba atual, o ícone chega girando ~20° com a mola e passa do contorno ao cheio |
| `SsMeshBackground(child:, colors:, animate:, radius:, veil:)`, `SsHeroCard(mesh: true)` / `SsHeroCard.custom(mesh: true)` | `Ss::MeshBackgroundComponent(tone: :deep\|:soft, animate: true)`, `HeroSectionComponent(mesh: true)` | manchas suaves da marca andando devagar atrás do cabeçalho de destaque; só gradientes radiais (sem desfoque), parado com reduzir movimento; o véu sobe sozinho até o texto claro passar de 4,5:1 em toda paleta (`SsMeshBackground.veilFor`, testado nas 30) |
| `SsKpiCard(animate: true)`, `SsStatCard(animate: true)`, `SsAmount(animate: false)` | `KpiCardComponent(animate: true)`, `ss_amount(text, animate: false)` (o `ss-odometer` da v1.9) | odômetro como padrão: o número parte dos zeros ao entrar e cada dígito gira ao mudar |
| `SsScreenHeader(collapseTint: true)` / `SsSliverHeader(collapseTint:)` | `PageComponent(collapse_tint: true)` (liga o `shrink`; `animation-timeline: scroll()`) | o título grande vira o pequeno e o fundo passa de transparente à superfície com sombra, junto com a rolagem |
| `SsSuccessCheck(size:, color:, filled:, play:, haptic:, sound:, label:, onDone:)`, `SsSounds.player = (SsSound s) => …` | `Ss::SuccessCheckComponent(size:, label:, sound: false, haptic: true)`, `.mark(css:)`, `ss-success-check` (`ssSuccess(el, { sound })`, evento `ss:sound { name: "success" }` no `window`) | o ✓ que se desenha (círculo e traço, com um pulinho), `SsHaptics.success` e o som curto opcional (o app fornece o player; o pacote só o gancho). Já no fim do `SsMorphButton`, do `SsSwipeToConfirm` e do `SsPixCard` pago (no web, `sound:` nos três) |
| `SsTiltCard(child:, enabled:, glass:, maxTilt: 6, radius:, shine:)` | `Ss::TiltCardComponent(glass: true, dense: false, href:)` (o `ss-tilt` responde ao toque; `data-ss-tilt-off`) | cartão de destaque que inclina ao toque ou ao mouse, com o reflexo de vidro seguindo; desligado com reduzir movimento e em tela de dados densos |
| `SsSharedAxisTransition(transitionKey:, index:, axis: SsSharedAxis.fadeThrough\|horizontal\|vertical)`, `SsTabHero(tag:, child:)`, `SsNavScaffold(tabTransition: SsSharedAxis.fadeThrough)` (padrão; `null` volta ao corte seco) | `AppShellComponent(tab_transition: true)` (`ss-tab-transition`, View Transitions com nome) + `ss_tab_hero(nome)` → `{ style:, data: }` (precisa do `ss_view_transitions_head`) | a troca de aba aparece esmaecendo e crescendo (fade through) em vez do corte seco; a peça com a mesma `tag` nas duas abas voa do lugar antigo ao novo |
| `SsSkeleton.of(child)` | `ss_skeleton_for(partial, count: 1, label:, css:, **locals)` | o esqueleto no formato real: sai da própria árvore (app: mede o widget e desenha um bloco por linha de texto, imagem, avatar e ícone tonal e o contorno dos cards; web: renderiza o partial e troca texto e imagem por blocos com o Nokogiri), com o pulso da v1.9; fora do toque e do leitor de tela ("Carregando…") |

**Limites.** O web do `ss_skeleton_for` precisa que o partial renderize com dados de exemplo nos `locals` (sem banco).
O scrub não vale para as barras deitadas. No app, a troca de aba anima só a chegada (o `IndexedStack` guarda as duas
telas; não há como pintar as duas juntas sem remontar), e o `SsTabHero` voa entre vagas de `IndexedStack`/`Offstage`.
O fundo de manchas do web não pausa fora da tela (só anima `transform`, o que é barato).

**Textos.** pt-BR, en e es: `SsInterfaceStrings` (`SsInterfaceStrings.of(context)`) ↔ `componentes_ui.interface.*` (as
mesmas chaves em snake_case; o teste do Flutter confere as chaves da gem). Acessibilidade: alvos de 48/44 (a alça da
folha tem 48), rótulos e valores no leitor de tela (a alça diz a altura; o comparador lê "R$ 4.870,00 neste período,
R$ 4.150,00 no anterior"), regiões vivas no que muda sozinho, `ssA11yAudit` nos testes novos.

**Ao subir nos produtos.** Teste que procura o valor de um `SsKpiCard`/`SsStatCard` com `find.text` passa a
`find.bySemanticsLabel` (os dígitos do odômetro são colunas) ou usa `animate: false`; o mesmo vale para o
`KpiCardComponent` no web (`animate: false`). Quem não quiser a troca de aba animada passa `tabTransition: null`.

**Onde cada peça entra nos produtos:**

- **meu-financeiro**: `SsPeriodCompare` em "Gastos do mês" (novembro × outubro, `higherIsBetter: false`); scrub com
  `onScrub` no gráfico de gastos para o total e a lista do dia acompanharem; `SsExpandableRow` no extrato para mudar o
  valor e a categoria sem abrir o lançamento; `SsTiltCard` no cartão de crédito; `SsHeroCard(mesh: true)` no saldo do
  início; `SsTabHero` do saldo entre Início e Extrato.
- **minhas-vendas**: `SsPeriodCompare` e scrub no painel de vendas (semana × anterior); seleção em massa
  (`SelectionBarComponent` com Shift) em pedidos e títulos; `SsExpandableRow` na quantidade e no desconto do item do
  pedido; `SsSuccessCheck` no pedido enviado e no Pix pago do PDV; `showSsSheet(detents:)` nos filtros do app de vendas
  externas.
- **meu-gestor**: `SsPeriodCompare` nos indicadores e metas; `SsSkeleton.of`/`ss_skeleton_for` nos cards de insight;
  `PageComponent(collapse_tint:)` nas telas longas de fluxo.
- **minhas-compras** e **minhas-viagens**: `showSsSheet(detents:)` no mapa/lista de ofertas e no "Onde comer";
  `SsTiltCard` no cartão da viagem e da conquista; `SsSuccessCheck` ao salvar o cupom lido.
- **meu-personal**, **meu-cultivo** e **meu-tempo**: `SsSuccessCheck` no treino concluído, na rega feita e no quiz
  respondido; `SsHeroCard(mesh: true)` no cabeçalho do dia; scrub nos gráficos de evolução.
- **Todos os apps**: o ícone animado da barra e a troca de aba com eixo compartilhado já vêm com a tag
  (`SsNavScaffold`); `SsScreenHeader(collapseTint: true)` nas telas principais; odômetro nos KPIs.

`paridade.yml`: 9 pares novos (`SsScrubDetector` → `js:ss-scrub`, `SsPeriodCompare`, `SsExpandableRow`, `SsDetentSheet`,
`SsMeshBackground`, `SsSuccessCheck`, `SsTiltCard`, `SsSharedAxisTransition`, `SsTabHero` → `helper:ss_tab_hero`),
`SsSelectionBar` ganha `Ss::SelectionBarComponent` e `js:ss-selection`, `SsSkeleton` ganha `helper:ss_skeleton_for`, e
3 apis (`SsSounds` → `js:ss-success-check`, `showSsDetentSheet`, `SsInterfaceStrings`). Vitrines: Novidades '1.14' e
as categorias "Movimento e transições", "Dados e gráficos", "Listas e tabelas", "Navegação e moldura" e "Retorno e
estados" (`rails/sample/app/views/vitrine/pecas_v1140.html.erb`). Catálogo: `flutter/test/catalogo_v1140.dart`
(`comV1140`) e as seções do `rails/catalogo/index.html` geradas por `rails/sample/script/catalogo_v1140.rb`. Testes:
`flutter/test/v1140_test.dart` e `rails/sample/test/components/v1_14_0_web_test.rb`. Capturas do web da v1.12, v1.13 e
v1.14 em 390 e 1440, claro e escuro, pela vitrine num container com o Playwright (`mcr.microsoft.com/playwright:v1.56.1-noble`).

## v1.13.0: confiança na IA e suíte (explicar o valor, prévia da IA, desde a última visita, continuar no outro aparelho, a suíte, o conflito, o valor falado e o modo discreto automático)

Peças que nenhum design system de mercado traz prontas, nos dois lados com o mesmo nome. Nada quebra na API: as peças
são novas e os parâmetros que entraram em peças antigas são opcionais. O pacote só **apresenta**: os dados, a IA,
gravar, desfazer, a lista de produtos, o reconhecimento de voz e os sensores são do produto (callback no app,
endpoint no web).

| Flutter | Rails | O que faz |
|---|---|---|
| `SsExplain(value:, title:, formula:, items: [SsExplainItem(label, value, subtitle:, onTap:)], more:, onMore:, onAskAi: () → Future<String>, onCancelAi:, child:)`, `SsExplainPanel(aiAnswer:)`, `showSsExplain` | `Ss::ExplainComponent(value:, title:, formula:, items: [{ label:, value:, href:, hint: }], more:, more_href:, ai_url:)` + bloco (`ss-explain`) | de onde vem o número: toque longo no app (e a ação "Ver de onde vem este valor" do leitor de tela), "?" no foco ou no hover no web; o valor, a fórmula ("Soma dos 23 lançamentos de nov"), o que compõe com link, "e mais N" e "Explicar com IA" com o `SsThinking`/`.ss-thinking` e Cancelar (a resposta que chega depois de cancelar é descartada) |
| `SsAiActionPreview(changes: [SsAiChange(id:, title:, subtitle:, fields: [SsFieldDiff(label, before:, after:)], selected:)], onApply:, onUndo:, onAdjust:, onCancel:)`, `showSsAiActionPreview` | `Ss::AiActionPreviewComponent(changes:, apply_url:, method:, param: "changes", adjust_href:, cancel_href:)` (`ss-ai-preview`) | o antes e depois campo a campo antes de a IA aplicar: removido (vermelho, riscado), novo (verde) e alterado (âmbar), sempre com o nome escrito; marcar e desmarcar cada alteração ("2 de 3 marcadas"), Aplicar (com a contagem), Ajustar, Cancelar; depois, o aviso "N alterações aplicadas · Desfazer" (`showSsUndo` ↔ `Ss::ToastComponent(undo_url:)`) |
| `SsChatActionCard(onReview:, reviewLabel:)` | `Ss::ChatActionComponent(review_dialog: "id")` | "Ver alterações" na ação que o assistente sugeriu: abre a prévia (folha no app, `Ss::DialogComponent` no web) |
| `SsSinceLastVisit(since:, items: [SsSinceItem(value:, label:, icon:, tone:, onTap:, actionLabel:)], store: SsLastVisit(read:, write:), autoHide:)`, `showSsSinceLastVisit` | `Ss::SinceLastVisitComponent(since:, items:, storage_key:, auto_hide:, src:)` (`ss-since`) | "Desde ontem às 18h: 3 pedidos novos, R$ 1.240 recebidos, 1 tarefa atrasada", com os números rolando (`SsOdometer(rollIn:)` ↔ `Ss::OdometerComponent(roll_in:)`) e uma ação em cada item; some em 12 s (não com o leitor de tela ligado) ou no "Entendi" e grava a visita (armazenamento do app ↔ `localStorage["ss-last-visit"]`; com `src:`, o web busca o resumo com o `%{since}` guardado) |
| `SsContinueOn(url:, target: SsContinueTarget.computer\|phone, onShare:)`, `showSsContinueOn`, `SsHandoff.link/encode/decode` | `Ss::ContinueOnComponent(url:, target: :phone\|:computer, state:, handoff_url:, form:)`, `ComponentesUi::Handoff`, `ss_handoff_link` (`ss-continue-on`) | "Continuar no celular" (web: QR do link profundo da tela atual) e "Continuar no computador" (app: o link e o QR); o estado (filtros, rascunho) vai no link em JSON base64url, igual nos dois lados (`docs/v1130/handoff.json`); no web, com `handoff_url:` + `form:`, o rascunho do formulário vai ao endpoint do produto, que devolve `{ url:, svg: }` (`Ss::ContinueOnComponent.payload(url)`) |
| `SsSuiteSwitcher(products: [SsSuiteProduct(id:, name:, icon:, color:, lastUsedAt:, badge:, active:, current:, description:, onOpen:, onDiscover:)])`, `SsSuiteSwitcher.section(context, …)` (menu lateral), `showSsSuiteSwitcher` | `Ss::SuiteSwitcherComponent(products: [{ id:, name:, icon:, color:, href:, last_used_at:, badge:, active:, current:, description:, discover_href: }])` no slot novo `with_suite` do `Ss::AppShellComponent` (ao lado do avatar) | os apps que a conta usa (ícone na cor do produto, nome, "Usado há 3 dias"/"Você está aqui", selo de avisos lido como "3 avisos") e "Conhecer" os outros; o pacote não sabe quais produtos existem |
| `SsConflictResolver(fields: [SsConflictField(key:, label:, mine:, theirs:)], onResolve: (Map<String, SsConflictSide>), mineAt:, theirsAt:, theirsBy:)`, `SsSyncPanel(conflictCount:, onResolveConflicts:)` | `Ss::ConflictResolverComponent(fields:, url:, method: :patch, param: "resolve", mine_at:, theirs_at:, theirs_by:)` (`ss-conflict`) | "Sua versão" × "Versão do servidor" campo a campo (só os diferentes; os iguais viram uma linha), "Ficar com a minha"/"Ficar com a do servidor" e "Salvar escolha"; no app abre da linha "2 registros em conflito · Resolver" do `SsSyncPanel`; no web serve ao registro velho (`lock_version`) |
| `SsSpeech.parseAmountPtBr(texto)`, `SsMoneyField(onVoice: () → Future<String?>)`, `SsSpokenAmount` | `ComponentesUi::Speech.parse_amount`, `ss_spoken_amount`, `Ss::MoneyInputComponent(voice: true)` (`ss-spoken-amount`, `ss_speech.js`) | o valor falado em centavos: "cento e vinte e três e cinquenta" → 123,50; "mil e duzentos reais" → 1.200,00; "dois mil e quinhentos e noventa centavos" → 2.500,90; "R$ 12,50" e "doze e meio" → 12,50. Os 86 casos de `docs/v1130/fala.json` passam no Dart, no Ruby e no JS. O microfone aparece no campo; o reconhecimento é do app (no web, o `SpeechRecognition` do navegador, quando existe, ou o evento `ss-spoken-amount:text` do produto) |
| `SsPrivacyScope(hidden:, auto: SsPrivacyAuto(signals: [SsPrivacySignal('face_down')], background:, blurSnapshot:))`, `SsPrivacyScope.autoReasonsOf` | `data-ss-privacy-auto-value="true"` no `ss-privacy` (evento `ss-privacy:auto` { reason, on }) | modo discreto automático: os valores somem enquanto um sinal do app está ligado (celular virado para baixo, tela compartilhada), com o app fora da frente (e a miniatura dos recentes desfocada) e, no web, na aba escondida (`visibilitychange`) e quando a própria página compartilha a tela (`getDisplayMedia`) |

**Regras do valor falado.** Grupos de até 999 por extenso, com "mil/milhão/bilhão" multiplicando (em ordem decrescente);
a palavra que não cabe mais no grupo começa os centavos ("doze e cinquenta", "cem e cinquenta" = 100,50); "reais"
fecha os reais; "centavos" no fim de um número de mil ou mais separa a dezena final (abaixo de mil conta ao pé da
letra: "noventa e nove centavos" = 0,99); "e meio" é 50 centavos, menos depois de "mil"/"milhão" ("um milhão e meio");
"vírgula" como na escrita; algarismos soltos ou misturados ("2 mil e 500", "1,5 mil", "12.50"); "menos" no começo.
A frase que não fecha ("mil mil", centavos acima de 99, "1234,567") dá `null`/`nil` e o campo avisa sem mexer no valor.

**Textos.** pt-BR, en e es: `SsTrustStrings` (`SsTrustStrings.of(context)`) ↔ `componentes_ui.trust.*` (as mesmas
chaves em snake_case). Acessibilidade: alvos de 48/44, rótulos do leitor de tela em toda peça (o diff é falado como
"Categoria. Alterado. Antes: Outros. Depois: Mercado"), regiões vivas no que muda sozinho, reduzir movimento e
durações só pelos tokens (`SsMotion` ↔ `--ss-dur-*`; o teste reprova duração solta); `ssA11yAudit` nos testes novos.

**Onde cada peça entra nos produtos:**

- **meu-financeiro**: `SsExplain` nos totais do mês, no saldo e nos pontos do gráfico de gastos (com o "Explicar com
  IA" do assistente); `SsAiActionPreview` na recategorização e na conciliação que a IA sugere; `SsMoneyField(onVoice:)`
  no lançamento rápido; `SsPrivacyScope(auto:)` no app inteiro; `SsSinceLastVisit` na abertura ("2 lançamentos do
  cartão, 1 conta vence amanhã").
- **minhas-vendas**: `SsSinceLastVisit` no painel ("3 pedidos novos, R$ 1.240 recebidos"); `SsConflictResolver` no
  app de vendas externas (pedido mudado offline e no escritório), aberto do `SsSyncPanel`; `SsContinueOn` do pedido no
  celular para o computador e do relatório do web para o celular; `SsExplain` nos KPIs do painel e na comissão.
- **meu-gestor**: `SsExplain` nos insights e indicadores (de onde vem a meta, o ranking); `SsAiActionPreview` antes de
  a IA mexer em fluxo, escala ou checklist; `SsSuiteSwitcher` com o minhas-vendas ao lado.
- **minhas-compras** e **minhas-viagens**: `SsAiActionPreview` no cadastro por foto/cupom (o que a IA leu × o que já
  estava) e `SsMoneyField(onVoice:)` no gasto da viagem.
- **Todos os produtos**: `SsSuiteSwitcher` no menu lateral (`SsSuiteSwitcher.section`) e no web ao lado do avatar
  (`with_suite`), com a lista que vem da API de licenças (`licencas`).

`paridade.yml`: 9 pares novos (`SsExplain`, `SsExplainPanel`, `SsAiActionPreview`, `SsSinceLastVisit`, `SsContinueOn`,
`SsSuiteSwitcher`, `SsConflictResolver`, `SsSpokenAmount` → `js:ss-spoken-amount`; `SsPrivacyScope` ganha o
`js:ss-privacy`) e 8 apis (`SsSpeech`, `SsHandoff`, `SsTrustStrings`, `SsLastVisit` e os `showSs*`). Vitrines: Novidades
'1.13' e as categorias "Conversa, IA e avisos", "Navegação e moldura", "Retorno e estados" e "Formulários e entrada"
(`rails/sample/app/views/vitrine/pecas_v1130.html.erb`). Catálogo: `flutter/test/catalogo_v1130.dart` (`comV1130`) e as
seções do `rails/catalogo/index.html` geradas por `rails/sample/script/catalogo_v1130.rb`. Testes:
`flutter/test/v1130_test.dart` e `rails/sample/test/components/v1_13_0_web_test.rb`.

**Ao subir nos produtos:** nada a trocar. Quem já usa `SsPrivacyScope` ganha o automático passando `auto:`; o
`SsMoneyField` só mostra o microfone com `onVoice:`.

## v1.12.0: Kit Brasil (Pix, boleto, NF-e, CEP, CPF/CNPJ) e o colar inteligente

Peças do Brasil nos dois lados, com o mesmo nome e a mesma conta. Nada quebra na API; tudo é novo. O pacote só
**exibe e confere**: gerar a cobrança, saber que pagou, buscar CEP/CNPJ e abrir a câmera são do produto (callback no
app, endpoint no web). Sem pacote nem gem nova: o QR Code é um gerador pequeno próprio (puro-Dart `SsQrCode` e Ruby
`ComponentesUi::Qr`, modo byte, versões 1 a 40, correção M, a mesma matriz nos dois, conferida módulo a módulo e
lida por um decodificador de QR na verificação).

| Flutter | Rails | O que faz |
|---|---|---|
| `SsPixCard(code:, amountCents:, receiver:, expiresAt:, status: SsPixStatus.waiting\|paid\|expired, qr:, onCopy:, onExpired:, onRegenerate:)` | `Ss::PixCardComponent(code:, amount_cents:, receiver:, expires_at:, status:, qr:, regenerate_href:)` | QR gerado do copia e cola (ou o pronto do PSP), valor e recebedor (lidos do BR Code se não vierem), validade com contagem (zera → expirado sozinho), "Copiar código" com retorno, pago com o ✓ na mola (`SsMotion.spring`/`--ss-bounce`, reduzir movimento desliga) e expirado com "Gerar outro código" |
| `SsPixKeyField(type:, onChanged: (chave, tipo))` | `f.ss_pix_key(:campo, type:)` (`ss-pix-key`) | detecta CPF, CNPJ, telefone, e-mail ou aleatória enquanto digita, mostra o tipo embaixo, formata ao sair; a chave da API sai de `SsBr.pixKeyNormalize`/`Br.pix_key_normalize` |
| `SsBoletoField(onChanged:, onScan:)` + `SsBoletoMask` | `f.ss_boleto(:campo)` (`ss-boleto`) | linha digitável de 47 (bancário) ou 48 (arrecadação) com máscara, DV módulo 10/11, valor e vencimento embaixo (vencido em âmbar); colar o código de barras de 44 vira a linha; no app, "Ler código de barras" pelo `onScan` (a câmera é do app) |
| `SsCepField(onLookup: (cep) → SsAddress?, street:, district:, city:, state:, onAddress:, autoLookup:)` | `f.ss_cep(:campo, lookup_url: "/cep/%{cep}", fill: { street: "id", … })` (`ss-cep`) | máscara e, com os 8 dígitos, o endpoint do produto preenche os campos ligados; não achou/falhou diz e deixa preencher; resposta velha não passa por cima |
| `SsDocumentField(kind: SsDocumentKind.any\|cpf\|cnpj, onLookup: (cnpj) → razão?)` | `f.ss_document(:campo, kind:, lookup_url: "/cnpj/%{cnpj}")` (`ss-document`) | o `mask: :document` com detecção CPF/CNPJ (o alfanumérico de 2026 também: DV com ASCII − 48), DV e a razão social embaixo |
| `SsNfeCard(accessKey:, issuer:, issuerCnpj:, issuedAt:, amountCents:, status: SsNfeStatus.*, qrUrl:, onOpen:)` | `Ss::NfeCardComponent(access_key:, issuer:, issuer_cnpj:, issued_at:, amount_cents:, status:, qr_url:, open_href:)` | chave em 11 blocos de 4 com copiar e o DV conferido (errado: aviso), modelo/número/série/CNPJ lidos da chave, data, valor, situação e o QR da consulta |
| `SsSmartPaste(actions: {SsPasteType.boleto: [SsPasteAction('Pagar', (m) => …, primary: true)]}, onDetected:)` | `Ss::SmartPasteComponent(actions: { boleto: [{ label:, href: "…%{value}", method:, icon:, primary: }] })` (`ss-smart-paste`) | o colar inteligente (abaixo) |
| `SsQrImage(data:, size:, semanticLabel:)` / `SsQrCode.encode` | `ss_qr_svg(texto, label:)` / `ComponentesUi::Qr` | o QR, módulo escuro em fundo claro em qualquer tema |

**Colar inteligente.** A pessoa cola qualquer coisa e o cartão diz o que é ("Isso parece um boleto de R$ 123,45 com
vencimento em 10/12/2026") com as ações que o produto registrou para o tipo. O detector é puro e igual nos três
lados: `SsPasteDetector.detect(texto) → SsPasteMatch` (Dart), `ComponentesUi::PasteDetector.detect` (Ruby, para o
servidor e a 1ª pintura) e `ssDetect` do `ss_br.js` (o retorno ao vivo no Stimulus). Tipos, na ordem: `pix` (copia e
cola, BR Code EMV com CRC16), `url` (com a chave da NFC-e dentro vira `nfe`), `date`, os só de números (`boleto`
47/48, `nfe` ou código de barras 44, `cnpj`, `cpf` ou `phone` 11, `phone` 10, `cep`), `phone` (+55), `email`,
`pix_key` (aleatória), `cnpj` alfanumérico, `money` (R$), `url` (domínio solto) e `text`. `valid` diz se o DV (ou o
CRC, ou a data) confere; com DV errado o cartão avisa e não mostra ação. CPF, CNPJ, telefone e e-mail válidos têm
`also: [pix_key]`, então mostram também as ações de chave Pix. `fields` tem as mesmas chaves nos três (`amount_cents`,
`due_date`, `name`, `key`, `uf`, `model_name`, `domain`…). Os 57 exemplos de `docs/v1120/exemplos.json` (gerados por
`rails/sample/script/exemplos_v1120.rb`, com DV calculado e sem dados de pessoas reais, mais as matrizes do QR) passam
nos três: no teste do Dart, no do Ruby e no `rails/sample/test/js/ss_br_check.mjs` (node; o teste Ruby roda quando há
node no PATH).

**Contas e formatadores.** `SsBr` (Dart) ↔ `ComponentesUi::Br` (Ruby) ↔ `ss_br.js`: `cpfValid`, `cnpjValid`
(alfanumérico), `documentKind`, `phoneValid`/`phoneE164`, `pixKeyType`, `mod10`, `mod11Bank`, `mod11Dv`,
`boletoLineFromBarcode`; `SsBoleto.parse` (vencimento pelo fator, no ciclo novo de 22/02/2025 quando é o mais perto de
hoje), `SsNfeKey.parse`, `SsPixCode.parse`/`build` (o copia e cola estático, para exemplo e Pix de balcão sem PSP).
Formatadores: `SsFormats.brl.cpf/cnpj/cep/phoneBr/boleto/nfeKey` ↔ `ss_cpf`, `ss_cnpj`, `ss_cep`, `ss_phone_br`,
`ss_boleto`, `ss_nfe_key` (e `ss_document`, `ss_paste_summary`).

**Textos.** pt-BR, com en e es só traduzindo a interface (o formato do dado continua o brasileiro): `SsBrStrings`
(`SsBrStrings.of(context)`, pelo idioma do `SsStrings`) ↔ `componentes_ui.br.*` (as mesmas chaves em snake_case; os
moldes da frase do colar vão ao JS). Acessibilidade: alvos de 48/44 (`--ss-target`), retorno embaixo dos campos como
região viva, QR com nome no leitor de tela, `ssA11yAudit` nos testes novos (padrão e compacto); movimento pelos tokens.

**Quem se beneficia:**

- **minhas-vendas**: `SsPixCard` no PDV e no pedido (Pix da cobrança), `SsBoletoField` nas contas a pagar,
  `SsNfeCard` na entrada pela NF-e e no pedido faturado, `SsDocumentField` com a razão social no cadastro de cliente e
  fornecedor, `SsCepField` no endereço.
- **meu-gestor**: `SsNfeCard` no recebimento de compra (NF-e × pedido) e o colar inteligente para conferir a chave.
- **meu-financeiro**: `SsBoletoField` e `SsSmartPaste` para lançar boleto, Pix (copia e cola ou chave) e valor colados;
  `SsPixKeyField` nos favorecidos.
- **minhas-compras**: `SsNfeCard` e o colar com a URL do QR da NFC-e do cupom (vira `nfe` com a chave).

Vitrine: `rails/sample/app/views/vitrine/pecas_v1120.html.erb` em "Comércio e finanças" e "Formulários e entrada"
(Novidades da v1.12), com os endpoints de exemplo `/demo/cep/:cep` e `/demo/cnpj/:cnpj`. Catálogo:
`flutter/test/catalogo_v1120.dart` (`comV1120`) e as seções `ss-pix-card`, `ss-nfe-card`, `ss-smart-paste` e
`ss-br-fields` do `rails/catalogo/index.html` (`rails/sample/script/catalogo_v1120.rb`). `paridade.yml`: 8 pares novos
e 8 apis. Testes: `flutter/test/v1120_test.dart` e `rails/sample/test/components/v1_12_0_web_test.rb`.

## v1.11.0: adaptativa (o pacote pronto para os apps irem ao iOS sem perder o padrão da suíte)

Os apps da suíte rodam no iOS com o mesmo pacote. Nada quebra na API: os parâmetros novos são opcionais e, no
Android, nenhum desenho muda. No iOS, as peças abaixo trocam o desenho e o comportamento pelo do sistema, com a
mesma API e a mesma volta. Tudo foi testado no Fedora, sem Mac, com `ThemeData(platform: TargetPlatform.iOS)` e
`debugDefaultTargetPlatformOverride` nos testes de widget (`flutter/test/v1110_test.dart`).

**Detecção e saída.** `SsPlatform.of(context)` lê `Theme.of(context).platform` (iOS e macOS contam como Apple);
`SsPlatform.cupertino(context, adaptive:)` decide. Toda peça adaptativa tem `adaptive` (padrão `true`); `false` fica
no desenho da suíte. Para o app inteiro: `MaterialApp(builder: (c, child) => SsPlatformScope(adaptive: false, child:
child!))`, que também prende a rolagem (sem elástico). `SsPlatform.backIcon` (o "‹" no iOS), `SsPlatform.scrollPhysics`
e `SsPlatform.actionSheetMax` (8). No web, `ss_platform`/`ss_apple_platform?` dizem a plataforma pelo User-Agent
(o desenho web não muda).

**Peças Cupertino.** No Flutter 3.50, o `package:flutter/cupertino.dart` está obsoleto (como o Material, saiu do SDK):
as peças vêm do pacote `cupertino_ui` (^1.1.1), de que o `material_ui` já dependia; o pacote passa a depender dele
direto. Os apps não importam nada do Cupertino: a conformidade continua reprovando `Cupertino*` no app.

| Peça | No iOS (com `adaptive`) |
|---|---|
| `AppTheme.build` | `CupertinoPageTransitionsBuilder` no iOS e no macOS (voltar de arrastar da borda); o Android segue o voltar preditivo |
| `SsSwitch` / `SsSwitchRow` | desenho e arrasto do `CupertinoSwitch`, trilha na cor da marca, alvo de 48 e o mesmo haptic; a linha não espalha tinta |
| `showSsDatePicker` / `showSsTimePicker` / `SsDateField` / `SsTimeField` | a roda do `CupertinoDatePicker` numa folha (Cancelar, título, Confirmar na cor da marca), com os limites, o `selectableDayPredicate`, 24 h e dia/mês/ano pelo idioma |
| `showSsPicker` | com `items:` de até 8 (sem `load`, `allowCustom`, `noneLabel`, `actions`, `itemBuilder`): a folha de ação do iOS com o `title`; o resto segue a folha de busca |
| `SsOverflowMenu` / `SsContextMenu` | a folha de ação (`CupertinoActionSheet`): destrutiva em vermelho, ✓ das marcadas, Cancelar separado; o ⋮ vira ⋯ |
| `showSsConfirm` | `CupertinoAlertDialog`: Cancelar à esquerda; com `danger`, a confirmação é a destrutiva (vermelha) e o Cancelar fica em negrito |
| listas do pacote | rolagem com elástico (`BouncingScrollPhysics`), que o `ScrollConfiguration` do `MaterialApp` já tira da plataforma do tema; `SsPlatformScope(adaptive: false)` prende |
| `SsPullToRefresh` | `CupertinoSliverRefreshControl` como 1ª fatia (`ListView`, `GridView`, `CustomScrollView` e conteúdo solto); quem monta a própria rolagem (`SingleChildScrollView`, `NestedScrollView`, `SsSelfScrolling`) fica com o indicador da suíte. `SsScreenHeader(onRefresh:)` põe o controle do iOS logo abaixo do cabeçalho |
| `SsHaptics` | seleção → `selectionClick`; sucesso, aviso e erro → `successNotification`/`warningNotification`/`errorNotification` (um toque, o `UINotificationFeedbackGenerator`); `SsHaptics.adaptive = false` volta ao mapa do Android |
| `SsSheet` / `showSsSheet` | o × de fechar no canto (lá não há voltar do sistema); `showClose:` força ou tira; `dismissible: false` não tem × |
| `SsScreenHeader` / `SsTopBar` | o "‹" do iOS no voltar automático |
| `SsNavBar` | continua a da suíte (é a marca); já soma o `viewPadding.bottom` (o home indicator, 34) |

**Voltar no iOS e o menu lateral.** No iOS, voltar é arrastar da borda esquerda, justo onde ficam a alça e a faixa do
`SsSideMenuHost`. Com `adaptive` e no iOS:

- **rota empilhada** (a tela do host está por cima de outra, ou um `Navigator` de dentro do `child` pode voltar, como
  o `ShellRoute` do go_router com uma tela aberta, lido pela `NavigationNotification`): a alça e a faixa saem, a dica
  ao abrir não roda e o voltar do sistema vence. O menu ainda abre por `SsSideMenuHostState.open()`;
  `SsSideMenuHostState.yieldsToBack` diz se cedeu;
- **telas principais** (a raiz): a alça fica, como no Android;
- `SsSideMenuHost(adaptive: false)` / `SsNavScaffold(adaptive: false)` deixa a alça sempre.

Toda tela empilhada do pacote tem voltar ou fechar visível: `SsScreenHeader` e `SsTopBar` (voltar automático com
`canPop`), `SsFullscreenPage` (×) e `SsSheet` (× no iOS; no Android, o voltar do sistema). Ilha dinâmica e texto
grande: o `SsScreenHeader` desce pelo `MediaQuery.padding.top`, o `SsTopBar` e a `SsFullscreenPage` ficam no
`AppBar` do `Scaffold` (área segura), a folha abre com `useSafeArea` e fica abaixo da ilha; os testes conferem com
`padding.top = 59`, `bottom = 34` e texto 1,6×.

**Entrar com a Apple.** `SsAppleButton(onPressed:, style: black|white|outline, label: continueWith|signIn, text:)` no
desenho das Human Interface Guidelines: logo da Apple (o glifo em SVG de 24 × 24, o mesmo `<path>` nos dois lados),
"Continuar com a Apple"/"Entrar com a Apple" (pt, en, es: `SsStrings.appleContinue`/`appleSignIn`), altura 50 e raio
14 como o `SsGoogleButton`; sem `style`, preto no claro e branco no escuro. `SsAppleButton.icon` é o quadrado só com o
logo. Espaço na entrada: `SsAuthLayout(providers: [SsGoogleButton(onTap: g), SsAppleButton.icon(onPressed: a)])` (vale
no `.cartaz` e no `.folhinha`; a linha é o `SsAuthProviders`). Web: `Ss::AppleButtonComponent(href:, label: :continue |
:sign_in | "texto", style: :black | :white | :outline, method: :post | :get, compact:)` e o slot `with_provider` do
`Ss::AuthLayoutComponent` (`.ss-auth-providers`). Sem `href:`, é um `<button type=button>` para o Sign in with Apple JS,
que fica com o produto (script, `AppleID.auth.init` e o clique). O texto usa a Manrope do tema, não a SF do sistema.

**Compras no iOS.** No iOS, recurso digital (plano Pro/Max, cota de IA, conteúdo) **só pode ser vendido pela compra
dentro do app da Apple** (StoreKit; diretriz 3.1.1 da App Store): nada de botão, link ou texto levando ao checkout web
(`/assinar/<produto>` das Licenças, Mercado Pago). As peças de plano não amarram a loja: `SsPlanOffer(ctaLabel:,
onBuy:)` e `SsPlansView(onRestore:, onManage:)` recebem o texto e a ação do app (no iOS, a compra da Apple e o
"Restaurar compras"). Nada no pacote abre URL nem leva a checkout web (conferido em `lib/`). Venda de bem ou serviço
físico (pedido do minhas-vendas) continua fora da regra.

**Checklist do que um app da suíte precisa para ir ao iOS** (o pacote cobre o desenho; o resto é do app):

- [ ] **Mac ou runner macOS**: o build do iOS (`flutter build ipa`) só roda no macOS com Xcode. Nesta máquina (Fedora)
      não há; a CI precisa de um runner `macos-*` do GitHub ou de um Mac na rede. O desenho se confere aqui pelos testes.
- [ ] **Entrar com a Apple**: app com entrada pelo Google precisa oferecer também uma entrada com a mesma proteção de
      privacidade (diretriz 4.8); a da Apple é a que passa sem discussão. Capability "Sign in
      with Apple" no Xcode, o `sign_in_with_apple` no app, o Services ID e a chave no Apple Developer, e o backend que
      valida o `identityToken`. Na tela, `SsAppleButton` no `providers:`.
- [ ] **Compra pela Apple**: produtos e assinaturas no App Store Connect, `in_app_purchase` (StoreKit 2), validação do
      recibo no servidor e o aviso às Licenças. Nenhum caminho para o checkout web no iOS. "Restaurar compras" visível.
- [ ] **Textos de permissão no `Info.plist`** (em pt-BR, dizendo para quê): `NSCameraUsageDescription` (foto, cupom),
      `NSPhotoLibraryUsageDescription`, `NSMicrophoneUsageDescription` (ditado), `NSLocationWhenInUseUsageDescription`,
      `NSFaceIDUsageDescription` (biometria do `SsLockScreen`), `NSContactsUsageDescription` se usar. Sem o texto, o
      app cai ao pedir.
- [ ] **Rede local**: o que fala com aparelho na rede (minha-automacao, impressora) precisa de
      `NSLocalNetworkUsageDescription` e do `NSBonjourServices` com os tipos (`_hap._tcp` etc.); HTTP sem TLS precisa
      de exceção no `NSAppTransportSecurity`.
- [ ] **HealthKit** (meu-personal): capability HealthKit, `NSHealthShareUsageDescription`/`NSHealthUpdateUsageDescription`
      e o pacote `health` no lugar do Health Connect do Android.
- [ ] **WidgetKit**: o widget da tela inicial do iOS é uma extensão em Swift (WidgetKit) com App Group para ler os dados
      do app (`home_widget`); o widget Android não serve lá.
- [ ] **Push**: APNs (chave .p8 no Firebase) e a capability Push Notifications.
- [ ] **TestFlight**: conta Apple Developer (US$ 99/ano), app no App Store Connect, assinatura (certificado e perfil),
      build pela CI no macOS e o teste interno no TestFlight antes da revisão; a ficha pede capturas do iPhone (6,9") e,
      se o app roda no iPad, do iPad (13").
- [ ] **Exclusão de conta dentro do app** (diretriz 5.1.1(v)), como já pede a Play.

Fora desta versão: a roda e a folha de ação usam o desenho do iOS mas com a fonte do tema (a SF não está no pacote
nem nos testes); a `SsNavBar`, a alça e a casca continuam as da suíte; o `SsDateField` segue com os chips de atalho.

### Acertos da v1.10 (web)

- `--ss-viewer-bg` (o fundo do visor de foto) sem `black`: `color-mix(…, var(--side))`.
- `CurvedHeaderComponent(tone: :dark)` quase sumia no tema escuro (o `--side` é quase a página): agora
  `color-mix(in srgb, var(--side) 82%, var(--ink))`, que levanta no escuro e quase não muda no claro.
- As ondas do `PulseAvatarComponent` quase não apareciam no claro: 34% da cor e um aro de 1,5 px; no escuro, as de antes.

O `paridade.yml` ficou com 298 pares, 13 apis, 34 só app, 10 só web e nenhuma dívida (novos: `SsAppleButton` ↔
`Ss::AppleButtonComponent`, `SsAuthProviders` ↔ `Ss::AuthLayoutComponent`, `SsPlatform` ↔ `helper:ss_platform` e
`SsPlatformScope` só app). Catálogo: `flutter/test/catalogo_v1110.dart` (`comV1110`; o `Estado(plataforma:)` força a
plataforma do estado, também na vitrine do app) e as seções `ss-apple-btn`, `ss-curved-v1110` e `ss-pulse-v1110` do
`rails/catalogo/index.html` (`rails/sample/script/catalogo_v1110.rb`). Vitrine web: `pecas_v1110` em "Novidades
(v1.11)". Testes: `flutter/test/v1110_test.dart` e `rails/sample/test/components/v1_11_0_web_test.rb`.

## v1.10.0: a dívida de paridade zerada (21 pares web e 5 peças novas no app)

A regra da suíte é web e app com as mesmas funcionalidades, e o `paridade.yml` diz qual peça de um lado responde pela do
outro. Esta versão fecha o que estava anotado como dívida: as seções `divida:` e `divida_app:` ficam vazias (`{}`), e os
dois testes de paridade (`flutter/test/v19_paridade_web_test.dart` e `rails/sample/test/components/v19_paridade_web_web_test.rb`)
cobram que continue assim. Nada quebra na API. O `Ss::EmptyStateComponent(illustration:)` passa a ler o SVG do
`Ss::IllustrationArtComponent`, com a mesma saída.

### Web: os pares Rails das 21 peças que só existiam no Flutter

Componente, Stimulus e CSS (`rails/app/assets/tailwind/componentes_ui/v1100_web.css`, importado no `engine.css`). O CSS
usa só tokens, com `--on-accent` no lugar do branco e as durações dos `--ss-dur-*`, e respeita a densidade, o alvo de 44
(`--ss-target`) e o reduzir movimento. Os textos ficam em `componentes_ui.*` (pt/en/es), os mesmos do `SsStrings`.
Vitrine: `rails/sample/app/views/vitrine/pecas_v1100.html.erb`. Catálogo: `rails/catalogo/index.html` (gerado por
`rails/sample/script/catalogo_v1100.rb`).

| Flutter | Rails | Controller |
|---|---|---|
| `SsAttachBar` | `Ss::AttachBarComponent(items: [{ icon:, label:, accept:/name:/form: (arquivo) \| href: \| data: (botão), tone: 1..6, color: }], size:)` | — (CSS) |
| `SsCardStack` | `Ss::CardStackComponent(card_height:, peek:, gap:, initially_open:)` + `with_card`; evento `ss-card-stack:change { open }` | `ss-card-stack` |
| `SsCurvedHeader` | `Ss::CurvedHeaderComponent(title:, subtitle:, tone: :brand\|:dark, curve:, overlap:, back_href:, back_label:, heading:)` + `with_leading`/`with_action`/`with_bottom`; conteúdo que sobe: `.ss-curved-body` | — |
| `SsDial` | `Ss::DialComponent(value:, name:, min:, max:, step:, label:, caption:, format: "%.1f°", size:, ticks:, disabled:)`; `role=slider`, hidden `name:`, `ss-dial:change { value }` | `ss-dial` |
| `SsDuoStat` | `Ss::DuoStatComponent(items: [{ label:, value:, icon:, href: }] × 2, index:, name:)`; `ss-duo:change { index }` | `ss-duo` |
| `SsFloatingBars` | `Ss::FloatingBarsComponent(values:, labels:, selected:, format: :qty\|:money\|:integer\|lambda\|"%…", title:, value:, height:, href: "…%{index}")`; `ss-floating-bars:change { index }` | `ss-floating-bars` + `ss-in-view` |
| `SsGoalCard` | `Ss::GoalCardComponent(text:, action_label:, href:, icon:, action_data:)` + `with_art` | `ss-in-view` |
| `SsHexButton` | `Ss::HexButtonComponent(href:, label:, icon:, size:, type:, form:, name:, value:, disabled:)` | — |
| `SsIllustratedSplit` | `Ss::IllustratedSplitComponent(title:, text:, illustration:, action_label:, action_href:, secondary_label:, secondary_href:, page:, pages:, heading:)` + `with_art` | — |
| `SsIllustrationArt` | `Ss::IllustrationArtComponent(:empty\|:offline\|:no_results\|:all_done\|:error, size:)`; o `EmptyStateComponent::ILLUSTRATIONS` agora lê daqui (API igual) | — (CSS do v1.9) |
| `SsIllustrationStage` | `Ss::IllustrationStageComponent(height:, padding:)` + bloco | — |

| `SsImageViewer` / `showSsImageViewer` | `Ss::ImageViewerComponent(src:, title:, semantic_label:, max_scale:, thumb_size:, inline:)` + `with_trigger`, `with_action` | `ss-image-viewer` |
| `SsMonthGrid` | `Ss::MonthGridComponent(month:, selected:, url: "…%{date}", name:, month_url: "…%{month}", markers:, today:, turbo_frame:)` | `ss-month-grid` |
| `SsPeoplePicker` | `Ss::PeoplePickerComponent(people:, name:, selected:, add_url:, add_label:, legend:)` (checkbox por pessoa) | — (CSS `:has(:checked)`) |
| `SsPopOutCard` | `Ss::PopOutCardComponent(title:, subtitle:, price:, image_url:, url:, add_url:, add_method:, add_params:, image_height:, pop_out:, tone:, action_icon:, action_label:)` + `with_image` | — |
| `SsProfileHero` | `Ss::ProfileHeroComponent(name:, photo_url:, status:, online:, metrics: [[valor, rótulo]])` + `with_leading`, `with_action` | — |
| `SsPulseAvatar` | `Ss::PulseAvatarComponent(name:, active:, size:, tone:, status:)` (bloco troca o avatar) | — |
| `SsRecurringCard` | `Ss::RecurringCardComponent(schedule:, amount:, time:, destination:, done:, url:, menu_url:)` + `with_menu` | `ss-odometer` (valor) |
| `SsShapeIcon` | `Ss::ShapeIconComponent(icon:, shape: :losango\|:hexagono, tone:, filled:, size:, label:)`; `Ss::ShapeIconComponent.path(shape, s)` | — |
| `SsThumbRail` | `Ss::ThumbRailComponent(images:, selected:, target:, url: "…%{index}", thumb_size:, height:)` | `ss-thumb-rail` |
| `SsVerticalSlider` | `Ss::VerticalSliderComponent(name:, value:, min:, max:, step:, label:, suffix:, precision:, format:, height:, width:, tone:, disabled:)` | `ss-vslider` |


Notas:

- Textos novos: `card_stack.open/close`, `curved_header.back`, `hex_button.start`, `illustrated_split.page`,
  `image_viewer.*`, `month_grid.*` e os das outras peças do lote B (ver `componentes_ui.pt-BR.yml`, no fim).
- O `Ss::PopOutCardComponent` segue a API do `SsPopOutCard` (o cartão de planta e produto do app). O
  `Ss::ProductCardComponent` (a grade da loja, com selo) continua separado e agora tem o `SsProductCard` como par.
- O fundo do visor de imagem é `--ss-viewer-bg`: a marca funda misturada ao preto, como o `headerDarkBg` do app.
- O `SsImageViewer` no web é um `<dialog>` com zoom por roda, pinça, duplo clique, botões e teclado (+ − 0 e setas).
  Também dá para arrastar a foto ampliada, e o Esc fecha. O `SsMonthGrid` usa links (`url:`) ou botões com `name:`,
  e o PageUp/PageDown troca o mês.

### App: os pares Flutter que faltavam (`flutter/lib/src/v1100/`)

Saíram do `so_web` o `FilterBarComponent`, o `JobProgressComponent`, o `TreeViewComponent` e o `PopoverComponent`,
porque o celular também precisa deles. O `ProductCardComponent` saiu do `divida_app`.

| Rails | Flutter |
|---|---|
| `Ss::ProductCardComponent` | `SsProductCard(name:, price:, text:, image:/imageUrl:, onTap:, action: SsProductAction(label, onPressed, icon:), badge:, overhang: 64)` |
| `Ss::FilterBarComponent` | `SsFilterBar(filters: [SsFilterGroup(param:, label:, options: [SsFilterOption(label, value)], multiple:)], values: SsFilterValues, onChanged:, views: [SsFilterView(label, values:, count:)], count:, onSearch:, searchHint:)` |
| `Ss::FilterBarComponent` | `SsFilterSheet(filters:, values:, count:, onApply:, title:)` e `showSsFilterSheet(context, …) → Future<SsFilterValues?>`: "Mostrar N resultados" ao vivo (o `count` pode ser assíncrono, e a resposta velha não passa por cima da nova), chips do que está ativo e "Limpar filtros". Utilitários em `SsFilters.active/toggle/remove/same/count` |
| `Ss::JobProgressComponent` | `SsJobProgress(title:, state: SsJobState.queued\|running\|done\|failed, progress:, steps:, currentStep:, stages: [SsJobStage(name, status:, duration:, durationLabel:, detail:)], total:, detail:, error:, onOpenResult:, resultLabel:, onRetry:, onCancel:, cancelling:, flush:)` |
| `Ss::TreeViewComponent` | `SsTreeView(nodes: [SsTreeNode(label, id:, value:, count:, children:, open:, onTap:)], label:, wrap:, selection: none\|single\|multiple, selected:, onSelectionChanged:)`. No modo múltiplo, o galho marca as folhas e fica "misturado" quando só parte está marcada |
| `Ss::PopoverComponent` | `SsPopover(label:, child:, title:, icon:, triggerBuilder:, placement: bottomStart\|bottomEnd\|topStart, maxWidth: 352)`, `showSsPopover(anchorCtx, …)` e `SsPopover.close(ctx)`: ancorado, com seta, fecha ao tocar fora, no voltar e no Esc, e abre para cima quando falta espaço embaixo |

Textos novos no `SsStrings` (pt/en/es): `filters`, `filtersActive`, `filterClear`, `filterShow`, `filterRemove`,
`filterButton`, `filterShowResults`, `jobQueued`, `jobRunning`, `jobDone`, `jobFailed`, `jobError`, `jobResult`,
`jobTotal`, `jobStageDone`, `jobStageFailed`, `jobStageSkipped`, `jobStageRunning`, `jobStagePending`, `treeLabel` e
`treeCount`.

Ficou assim o `paridade.yml`: 296 pares, 12 apis, 33 só app, 10 só web e nenhuma dívida (antes eram 269 pares, 10
apis, 14 só web, 21 dívidas web e 1 dívida app). As vitrines passam a mostrar a v1.10 em "Novidades"
(`versaoNovidades`/`NOVIDADES`). Catálogo: `flutter/test/catalogo_v1100.dart` (`comV1100`). Testes:
`flutter/test/v1100_test.dart` (com `ssA11yAudit`) e `rails/sample/test/components/v1_10_0_web_test.rb`.

## v1.9.3: o que a conferência no emulador dos 8 apps achou

Conferência das peças v1.9 nos 8 apps, no emulador Android, em 27/11/2026. Nada quebra na API; `SsSideRail(edgeToEdge:)`,
`SsSideMenuHost.gestureFreeLeft`, `SsNavBar.minLabelSize`, `SsQuota.quotaText`, `ssJoinSentences` e o `target:` do
`Ss::ButtonComponent` são novos.

- **`SsSideMenuHost`: a alça e a faixa de arrastar saem da faixa de gesto do sistema.** No Android com navegação por
  gestos, o arraste que começa nos primeiros ~24 dp da borda é o "voltar" do sistema e não chega ao app: arrastar a alça,
  como o tour manda, voltava e fechava o app na 1ª aba. O Flutter 3.50 não tem como pedir a exclusão do gesto (o
  `View.setSystemGestureExclusionRects` do Android não está no canal da plataforma; conferido no `flutter.jar` do engine),
  então a alça e a faixa começam em `SsSideMenuHost.gestureFreeLeft(mq)` (`systemGestureInsets.left` + `padding.left`).
  Com gesto, a pílula fica solta da borda, com as duas pontas arredondadas; tocar nela abre o menu e arrastar a partir dela
  também. Na navegação por botões, no iOS e nos testes (inset 0) continua colada na borda. A pílula passa a ficar por cima
  dos primeiros pixels do conteúdo (lista com margem de 16), em opacidade baixa.
- **`SsAdaptiveScaffold`/`SsSideRail` na tela larga**: cada aba do trilho é um nó do leitor de tela com o toque
  (`"Início, aba 1 de 5"`, selecionada, o mesmo texto da `SsNavBar`). Antes o `excludeSemantics` tirava o toque e o
  Android não listava as abas. `railHeader`/`railFooter` são grupos próprios. Com `edgeToEdge: true` (o
  `SsAdaptiveScaffold` liga) o trilho pinta sob a barra de status, a de navegação e o recorte da esquerda, e afasta o
  conteúdo pelo `MediaQuery.padding`; antes o `SafeArea` deixava uma faixa clara no topo.
- **`SsNotificationBell`**: um nó só, "Notificações, 3 não lidas", com o plural de `SsStrings.notifUnreadCount`
  ("1 não lida"; en "Notifications, 3 unread"; es "Notificaciones, 1 no leída"), com o número de verdade acima de 99.
  Antes o leitor lia só o "3" do selo. **Padrão que mudou:** o nome padrão era "Avisos" e agora é `SsStrings.notifications`
  (`label:` passou a `String?`). Quem quer "Avisos" passa `label: 'Avisos'`. Teste que procurava a dica
  `'Avisos, 3 não lidos'` passa a procurar `'Notificações, 3 não lidas'`. No web o sino segue "Avisos" (é o título
  visível do popover) e ganhou o singular: "Avisos, 1 não lido" (`componentes_ui.bell.unread_single`, também no
  `ss-bell` ao atualizar a contagem).
- **Selo largo** ("12", "99+") no `SsIconButton(badge:)`: cresce para a esquerda (a ponta direita fica onde fica a do selo de
  um dígito). O sino limita a escala de texto do selo a 1,3×. Com texto 1,6× o "99+" era cortado na borda do botão.
- **`SsNavBar` com texto 1,6×**: o rótulo da aba encolhe só ele até caber, com 2 de respiro de cada lado e piso em
  `SsNavBar.minLabelSize` (10). Só abaixo do piso termina em "…". Antes saía "Lançam…" e "Assisten…". Ícone e alvo de toque
  não mudam.
- **`SsStatCard`**: o rótulo quebra em até 3 linhas em vez de cortar. Se a palavra mais longa não cabe ao lado do ícone
  (2 colunas de 360 a 1,6×), o ícone sobe e o rótulo fica com a largura toda, sem partir a palavra.
- **`SsNotificationTile`**: o texto do leitor não repete a pontuação ("Chegou o boleto. 10:30", e não "boleto.. 10:30"):
  `ssJoinSentences`.
- **`SsQuota`**: números a partir de 1.000 com o milhar do `SsFormats` ("36 de 1.500 este mês"; "1,500" com
  `SsFormats.usd`). O `SsStrings.quotaUsed` continua recebendo inteiros (`SsQuota.quotaText`).
- **Alvos de 48**: `SsFilterChip` também na largura (rótulo curto como "Pix" dava 41). No `SsTextField` o nó do campo
  tem 48 (no compacto media 33), menos com `suffix:`, para o botão de dentro (mostrar senha) continuar um nó próprio.
- **Web, `Ss::ButtonComponent(target:)`**: no link (`<a>`), com `rel="noopener"` (`rel:` troca). Em `<button>`/`button_to`
  não tem efeito. No `Ss::NotificationCenterComponent`, a ação `:get` com URL externa (http/https de outro host) abre em
  outra aba (`target="_blank" rel="noopener"`, sem o `data-turbo-frame`); `target:` na ação troca.
- Catálogo: estados `fora-do-gesto` (`ss-side-menu`), `ate-o-topo` (`ss-side-rail`), `texto-1-6` (`ss-nav-bar`,
  `ss-stat-card`, `ss-notification-bell`) e `cota-milhar` (`ss-plan`), em `flutter/test/catalogo_v19_3.dart`. Testes:
  `flutter/test/v193_test.dart` e `rails/sample/test/components/v1_9_3_web_test.rb`.

**Ao subir nos apps:** o texto do tour que diz "arraste da borda" continua valendo (a faixa de arrastar começa logo
depois da faixa do sistema), mas "toque na alça" é o caminho que sempre funciona; teste de app que procurava o sino por
`'Avisos, N não lidos'` muda para `'Notificações, N não lidas'` (ou passe `label:`).

## v1.9.2: alvos de 48 que faltavam, anexos no assistente, chave do botão central e o aviso rico

Achados dos apps ao adotar a v1.9.1 (`ssA11yAudit`) e o que a minha-automacao precisa para trocar a página de avisos feita
à mão. Nada quebra; o que entra na API é opcional.

- **Alvo de 48** (o desenho é o mesmo; o toque e o nó do leitor de tela crescem por fora, com o `SsTapTarget(semantics: true)`):
  `SsSearchField` (o campo media 44, 36 no compacto; o ✕ Limpar também), `SsListItem` com `leading:` e sem subtítulo (44: o
  nó da linha passa a 48; com `trailing:`, que pode ter botão próprio, a linha cresce até 48 para não fundir os nós), a ação
  do `SsSection` ("Ver todos", 40) e a do `SsSectionHeader(action:)` (uma ação só; `Row`/`Wrap` de ações ficam como estão,
  cada botão com o próprio alvo). Na varredura das peças v1.9: o "CANCELAR" do `SsWizard` (`SsStepTopBar`) e o "Tentar de
  novo" da mensagem com erro do `SsAssistantView` (40 no compacto), e o véu do `SsTour`, que era um nó tocável sem nome.
  `SsNotificationCenter`, `SsCaptureHub`, `SsWhatsNewList`, `SsAdaptiveScaffold` e `SsSyncPanel` passaram sem achado.
- **`SsAssistantView(attachments:, onRemoveAttachment:)`**: os anexos pendentes (`SsChatAttachment`) em chips na barra do
  campo, como no `SsChatInput`; com anexo, enviar vale sem texto (o `onSend` recebe `''`). O botão de anexar continua no
  `inputLeading:`. Web: o `Ss::AssistantComponent` não tem envio de arquivo, então não há par (fica como dívida, se um produto
  pedir).
- **Chave do botão central**: `SsNavBar(centerKey:)` ou `SsNavCenter(..., key:)`, para o `SsTour` apontar para ele
  (`SsTourStep(target: centro, …)`).
- **Aviso rico** no `SsNotificationCenter` ↔ `Ss::NotificationCenterComponent`, tudo opcional por aviso:

  | | Flutter (`SsNotificationItem`) | Web (item do `items:`) |
  |---|---|---|
  | Nível | `level: SsNotificationLevel.info/.warning/.critical` | `level: :info/:warning/:critical` |
  | Foto | `image:` (widget do app, ex. `SsNetImage`) | `image:` (URL), `image_alt:` |
  | Respostas | `actions: [SsNotificationAction('Fechar', () => …, icon:)]` | `actions: [{ label:, href:, method: (:patch; :get = link), params:, icon: }]` |
  | Silenciar | `onMute:`, `muteLabel:` (escolher as horas é do app) | `mute: { href:, method:, params:, label: }` ou `mute: { options: [{ label:, href: }] }` (menu) |

  Aviso e crítico ganham o tom semântico (âmbar, vermelho) no ícone e no contorno, o ícone do nível e o selo "Aviso"/"Crítico"
  (no leitor de tela também); `info` fica como antes; `icon:`/`tone:` passados ganham. A foto vai embaixo do texto (16:9) e os
  botões numa faixa embaixo, alinhados ao texto (o 1º cheio, os outros fantasma, "Silenciar" por último). No app, responder dá o
  aviso por lido (como abrir) e, com botões, o topo continua o toque de abrir e cada botão é um nó próprio. Textos novos:
  `SsStrings.notifLevelInfo/Warning/Critical`, `notifMute` ↔ `componentes_ui.notification_center.level_*`, `mute`.
- Catálogo: estados `rico` (`ss-notification-center`) e `anexos` (`ss-assistant`); vitrine Rails "Central de notificações,
  assistente e captura" com o aviso rico. Testes: `flutter/test/v192_alvos_test.dart` (o `v192_test.dart` é da v0.19.2) e
  `rails/sample/test/components/v1_9_2_web_test.rb`.

**Ao subir nos apps:** a minha-automacao troca a folha com o `SsNoticeCard` (aberta ao tocar o aviso com botões, foto ou
silenciar) pelos campos novos do `SsNotificationItem`, e o `/notificacoes` do web pelos do `Ss::NotificationCenterComponent`.

## v1.9.1: alvos de toque de 48 e a cota com texto grande

Achados do `ssA11yAudit` nos apps (meu-personal-app e meu-cultivo-app, 27/11/2026). Nada quebra e o desenho é o mesmo;
o que entra na API é opcional (`semantics:`, `handleKey:`, `itemKeys:`).

- `SsTapTarget(semantics: true)`: além do toque, o nó do leitor de tela (e da auditoria) tem a área de `minSize`; a
  semântica do filho vira um nó só. Ligado onde o filho é um alvo só: cada segmento do `SsSegmented`, cada aba do
  `SsTabsUnderline`/`SsCountTabs`, `SsFilterChip` (e os atalhos do `SsAssistantView`), `SsButton` em todas as variantes
  (`small`, `.text`; com isso o "Marcar todas como lidas" do `SsNotificationCenter`, o botão do `SsPlanLocked` e os do
  `SsChatActionCard`), `SsChoiceField`/`SsTimeField`, − + do `SsStepper` e o `SsMorphButton`. O `SsButton` passa a ter 48
  de largura de toque também (um "Ok" curto). Peça com vários tocáveis dentro (chip com ✕, a faixa inteira) fica sem.
- Faixa de atalhos do `SsAssistantView`: 48 de altura com o chip no meio, para a rolagem não cortar o alvo.
- `SsQuota`: o texto quebra em até 2 linhas e termina em "…" (estourava com rótulo longo e texto 1,6×).
- `SsTour` alcança a alça do menu e as abas: `SsSideMenuHost(handleKey:)` / `SsNavScaffold(handleKey:)` e
  `SsNavBar(itemKeys:)` (uma `GlobalKey` por aba), para usar em `SsTourStep(target:)`.
- `ssA11yAudit` não trava mais quando o teste trocou o `FlutterError.onError` por um que não repassa ao binding (o
  `flutter_test` esperava até o tempo limite): a falha é registrada direto no teste, que falha na hora com a lista.
- Web, no celular (`pointer: coarse`): cada opção do `.ss-seg` e o `.ss-chip` tocável ganham a área de `--ss-target`
  invisível em volta (o desenho não muda) e o `.ss-btn` chega a `--ss-target` de altura, como o `.ss-btn-sm` já fazia.
- `test/v191_alvos_test.dart`: o `ssA11yAudit` nas peças interativas mais usadas, no compacto e no padrão.

## v1.9.0: movimento, transições, peças repetidas dos apps, paridade e as vitrines por categoria

Pedido do usuário em 24/11/2026 (lista de melhorias de componentes, animação e UI/UX). Tudo aditivo:
nenhuma API mudou de forma incompatível. A API completa de cada área está em `docs/v19/`.

| Área | Flutter | Web | Doc |
|---|---|---|---|
| Peças que os apps repetiam | `SsNotificationCenter` (+ `SsNotificationTile`), `SsAssistantView`, `SsCaptureHub`/`showSsCaptureHub` | `NotificationCenterComponent`, `AssistantComponent` (`ss-assistant`, polling), `CaptureHubComponent` | `docs/v19/produto.md` |
| Movimento | tokens `SsMotion.short/medium/long`, `standard/enter/exit/spring`, distâncias; `SsHaptics` (selection, limit, success, warning, error); skeleton que vira conteúdo no `SsAsyncBody`; `SsUndoableRemoval`; `SsAnimatedItem` (v1.94); "Cores do sistema" no `SsAppearanceController(systemColor:)` | `--ss-dur-*`, `--ss-ease-*`, `--ss-dist-*`; `ss-haptics`; `ss-skeleton`; `UndoableRemovalComponent` (`ss-undoable`); `AnimatedListComponent` (`ss-animated-list`, v1.94) | `docs/v19/movimento.md` |
| Transições | `SsOpenContainer`/`SsOpenRoute`/`SsOpenPage` (lista → detalhe), voltar preditivo no `AppTheme.build` (o app põe `android:enableOnBackInvokedCallback="true"`), gráficos que deslizam entre dados, `SsEmptyState(illustration:)`, `SsCelebrate(kind:, gate:)` | View Transitions (`ss_view_transitions_head`, `ss_view_transition_name`), animações por rolagem (`animation-timeline`), `EmptyStateComponent(illustration:)`, `CelebrateComponent` | `docs/v19/transicoes.md` |
| Peças do web no app | `SsGantt`, `SsTour`, `SsWizard`, `SsDateRangeField`, `SsOtpField`, `SsTagField`, `SsAuditTrail`, `SsReviewCard`, `SsPersonCard`, `SsBentoGrid`, `SsWhatsNew`, `SsSkeleton`, `SsSplitView`/`SsAdaptiveScaffold` | `WizardComponent(with_summary, save_later_label:)` | `docs/v19/paridade_app.md` |
| Peças do app no web | `SsNavBar(hideOnScroll:)`, `SsSideMenu(search:)` (Ctrl+K), `SsSyncStatus`/`SsSyncPanel`, `SsListItem(contextActions:, swipeStart:, swipeEnd:)`, `ssA11yAudit(tester)` (testing.dart) | `SwipeToConfirm`, `HoldToConfirm`, `SnapCarousel`, `StoryRing`, `Odometer`, `MorphButton`, `Burst`, `HeatCalendar`, `BigRing`, `Rings`, `DateStrip`, `SplitSlider`, `SyncStatus` | `docs/v19/paridade_web.md` |
| Paridade | `paridade.yml` na raiz: o par de cada peça (ou a exceção com motivo, ou a dívida). O teste dos dois lados falha com peça num lado só sem registro | | `paridade.yml` |
| Vitrines | Por categoria de uso (16, iguais nos dois lados); `example/lib/categorias.dart` + `test/categorias_test.dart` (peça sem categoria falha) | 1ª linha da página: `grupo:`, `tambem:`, `versao:`; `test/vitrine_test.rb` (página fora do menu falha) | — |
| Correções | `SsPagedList(onRefresh:)` sem altura infinita | `ss-validate` não engole o clique do botão logo abaixo do campo | — |

**Demonstração:** https://demo.minhasuite.com (vitrine web; `/app/` = vitrine do app; `/componentes-demo.apk`),
atualizada a cada push na `main` pelo `.github/workflows/demo.yml`; cada tag anexa o APK à release.

**Ao subir nos apps:** `android:enableOnBackInvokedCallback="true"` no manifesto; trocar central de avisos,
aba do assistente e folha de captura feitas à mão pelas peças; `ssA11yAudit` nos testes de tela; tirar o
contorno `ponytail:` do `SsPagedList` (minhas-vendas-app).

## v1.8.3: chat sem `required` no campo

Achado da gravação das aulas do meu-gestor (23/11/2026): o balão "Preencha este campo." voltou no `Ss::ChatComponent`
ao parar o mouse no campo vazio. O `novalidate` da v1.4.1 barra o balão do envio, mas o Chrome mostra a mensagem de
validação ao passar o mouse em todo campo `required` inválido, com ou sem `novalidate`. O textarea troca `required`
por `aria-required="true"` (o leitor de tela continua sabendo); o envio vazio segue barrado pelo `ss-chat`. Nada quebra
na API; teste de produto que procurava `textarea[required]` no chat passa a procurar `[aria-required=true]`.

## v1.8.2: tempo relativo sem quebrar o número da unidade e ranking em 2 linhas

Achados das telas de "Pediram e não tinha" (minhas-vendas e meu-gestor, 22–23/11/2026):

- **Tempo relativo com espaço não separável** (U+00A0) entre o número e a unidade, nos dois lados: `timeAgo` e
  `SsStrings.ago*` (pt/en/es), `SsCameraTile.formatAge`, `SsTimeFormat.duration` ↔ `Ss::CameraTileComponent`
  (`camera_tile.age_*` nos locales e no padrão). "há 14 h" não deixa mais o "h" sozinho na linha de baixo.
  **Padrão que mudou:** teste de produto que compara `timeAgo(...)` com `'há 2 h'` (espaço comum) quebra; compare com
  `'há 2\u00A0h'` ou monte o esperado com o próprio `timeAgo`.
- **`SsRankList` / `RankListComponent`: o nome vai a até 2 linhas** (antes 1 linha com "…", que cortava com texto
  1,6×). No web, `.ss-rank-label` com `line-clamp: 2` e o nome inteiro no `title`. Nada muda na API.

## v1.8.1: a linha de progresso não corta o valor

`SsProgressRow`: a linha de baixo ("R$ 35,00 de R$ 40,00" e "Restam…") quebra quando não cabe, em vez de cortar o valor
com reticências (texto 1,6×, valores longos em reais), e o rótulo vai a 2 linhas. Achado no orçamento de prêmios do
Meu Gestor. Nada muda na API.

## v1.8.0: cartão de conquista

Pedido do meu-gestor (gamificação, fase 2: "Meus pontos" › Conquistas, web e app), genérico para qualquer produto. Tudo
aditivo; nada quebra. Testes em `rails/sample/test/components/v180_web_test.rb` e `flutter/test/v180_test.dart` (com
`CONQUISTA_SAIDA=<pasta>` grava as capturas: 360 em 2 colunas, claro, escuro, OLED e texto 1,6×); CSS em
`v180_conquista_web.css`; vitrine `pecas_v180`; catálogo `ss-achievement` nos dois lados (`rails/sample/script/catalogo_v180.rb`,
`flutter/test/catalogo_v180.dart`).

| Peça | Web | Flutter |
|---|---|---|
| Cartão | `Ss::AchievementCardComponent(title:, description:, icon: "trophy", earned: false, caption: nil, progress: nil, progress_label: nil, href: nil)` (`.ss-card.ss-achievement` + `.is-earned`/`.is-locked`) | `SsAchievementCard(title:, description:, icon: Icons.verified_outlined, earned: false, caption:, progress:, progressLabel:, onTap:)` |
| Grade | `.ss-achievement-grid` (auto-fill, mínimo 14rem; uma coluna em 390) | `Row`/`Wrap` do app (sem altura fixa, serve em 2 colunas de 360) |
| Textos | `componentes_ui.achievement.{label,earned,missing}` (pt/en/es) | `SsStrings.achievementLabel`, `achievementEarned`, `achievementMissing` (obrigatórios no construtor, como os da v1.6) |

- **Conquistada** (`earned`): medalhão na cor da marca (`--accent`/`accentText` sobre `--accent-soft`), título em `ink`,
  o selo "Conquistada" e o `caption` ("em 12/11").
- **Ainda não**: medalhão apagado (`--field` com contorno `--line`, ícone `muted`); com `progress` (0 a 1) a barra fina
  (`.ss-progress` com `role="progressbar"` e "Falta: 12 de 30 dias" / `SsProgress`) e o `progress_label`. Sem progresso, sem rodapé.
- **Ícone**: o padrão é o "trophy" do conjunto da suíte, que é apelido do `badge-check` (Heroicons v1 não tem troféu):
  `ss_icon("trophy")` no web e `SsIcons.named('trophy')` (= `Icons.verified_outlined`) no Flutter, o mesmo desenho.
- **Leitor de tela**: no Flutter um nó só, "Conquista: título. Conquistada em 12/11. A regra." (ou "Falta: 12 de 30 dias.");
  no web o título leva "Conquista:" em `.ss-sr`. Com `href`/`onTap` o cartão é link/botão.
- **Texto grande**: nada tem altura fixa; o selo quebra depois do ícone, nunca no meio da palavra.

```erb
<div class="ss-achievement-grid">
  <%= render Ss::AchievementCardComponent.new(title: "Primeiro turno coberto", description: "Cobriu um turno aberto.", earned: true, caption: "em 12/11") %>
  <%= render Ss::AchievementCardComponent.new(title: "30 dias seguidos", description: "Sequência de 30 dias.", icon: "fire", progress: 0.4, progress_label: "12 de 30 dias") %>
</div>
```

```dart
SsAchievementCard(title: '30 dias seguidos', description: 'Sequência de 30 dias.', icon: SsIcons.named('fire'),
  progress: 12 / 30, progressLabel: '12 de 30 dias')
```

## v1.7.1: o botão do Google sem caixa branca no escuro

`Ss::GoogleButtonComponent(mode: :gis)` no tema escuro: o Chrome pintava de branco o fundo do iframe do Google (a página
em `color-scheme: dark`, a do botão em light), e ficava uma caixa branca em volta da pílula, bem à vista no papel escuro
do `:cartaz`. Todo iframe do GIS (`accounts.google.com/gsi/`, do componente ou montado pelo produto) passa a usar
`color-scheme: light` e o fundo volta a ser transparente. Só CSS (`v20_web.css`);
teste em `v170_web_test.rb`. Nada quebra.

## v1.7.0: tela de entrada "Cartaz + papel"

A proposta B escolhida pelo usuário em 19/11/2026 (`propostas/cartaz-landings-login/`): a entrada abre como as capas dos
vídeos e o portal, em cartaz na cor do produto, e o formulário fica no papel do Lista Clara. Aditivo: `:sheet`, `:wall` e
`:pad` (a Folhinha) seguem iguais. Testes em `rails/sample/test/components/v170_web_test.rb` e `flutter/test/v170_test.dart`
(com `CARTAZ_SAIDA=<pasta>` grava as capturas de 390 e 1440 em claro, escuro, OLED, alto contraste e texto 1,6×); CSS em
`v170_cartaz_web.css`; vitrine `pecas_v170` (`?tela=1` abre sozinha, com `?tema=claro|escuro|oled`, `?paleta=<slug>`,
`?contraste=alto`, `?produto=gestor|financeiro|central`, `?erro=1`); catálogo `ss-auth-cartaz` nos dois lados
(`rails/sample/script/catalogo_v170.rb`, `flutter/test/catalogo_v170.dart`).

| Peça | Web | Flutter |
|---|---|---|
| Tela de entrada | `Ss::AuthLayoutComponent(variant: :cartaz, layout: :split, word:, facts:, icon:)` + os parâmetros de sempre (`product:`, `tagline:`, `title:`, `subtitle:`, `brand:`, `brand_href:`, `links:`) | `SsAuthLayout.cartaz(product:, title:, subtitle:, tagline:, word:, layout: SsCartazLayout.split, facts:, icon:, brand:, footer:, children:)` (widget `SsAuthCartaz`) |
| Cores do cartaz | `--brand-deep`, `--brand-from` e `--brand-to` por `data-palette` no `paletas.css` (gerado; a violeta no `:root`) e no `ss_brand_style`/`ComponentesUi.brand_css` | `SsColors.brandDeep/brandFrom/brandTo` (já existiam) e `SsCartazColors.of(context)` com a conta pronta |
| Fontes | `--ss-font-display` (Big Shoulders Display 900, `ss_display_font_tag`) e `--font-mono` (DM Mono 500, já no `ss_font_tags`) | `AppTheme.display` e `AppTheme.number` |

- **O cartaz:** a marca, o ícone e o nome do produto, o `tagline:` grande na fonte de exibição, a linha de dados `facts:`
  em DM Mono e a palavra gigante `word:` cortada pela borda (padrão: a última palavra do `product:` em minúsculas). A palavra
  é decorativa: `aria-hidden` / `ExcludeSemantics`. O `h1` é o título do papel.
- **Cor:** `--brand-deep` no claro; no escuro e no OLED, `--brand-deep` a 52% com a `--page`, a mesma regra do portal. O
  `gerar.py` reprova paleta com texto branco abaixo de 7:1 ou texto secundário (branco a 82%) abaixo de 4,5:1 sobre o cartaz,
  no claro, no escuro do web e do Flutter e no OLED. As 30 paletas passam.
- **O papel:** `--page` / `c.page`, sem caixa em volta; no web os campos e o botão do Google ficam em `--surface`. Em cima,
  "Parte da MinhaSuite" em DM Mono (`componentes_ui.auth.part_of` / `SsStrings.authPartOf`, pt/en/es; nenhum texto novo).
- **Celular:** abaixo de 860 px no web (840 no Flutter) o cartaz vira uma faixa de 240 px em cima, sem a linha de dados, e o
  papel desce. Sem rolagem lateral em 390.
- **Movimento:** ao abrir, uma passada de cor varre o cartaz uma vez (1 s) e a palavra entra deslizando. "Reduzir
  movimento" desliga (`prefers-reduced-motion` / `MediaQuery.disableAnimations`). `motion:`, `error:`, `date:` e `note:` não
  valem no `:cartaz`.
- **Acessibilidade:** foco visível em branco sobre o cartaz e na cor da marca no papel; alto contraste deixa o texto
  secundário do cartaz em branco inteiro.

```erb
<%= render(Ss::AuthLayoutComponent.new(product: "Minhas Vendas", tagline: "A venda não para.", variant: :cartaz,
                                       word: "vendas", facts: %w[Web Windows Caixa App], icon: "chart-bar",
                                       title: content_for(:auth_title) || "Entrar", subtitle: content_for(:auth_subtitle),
                                       brand_href: "https://www.minhasuite.com/", links: [["Termos", terms_path]])) do %>
  …
<% end %>
```

```dart
SsAuthLayout.cartaz(product: 'Minhas Vendas', tagline: 'A venda não para.', word: 'vendas',
  facts: const ['Web', 'Windows', 'Caixa', 'App'], title: 'Entrar', subtitle: 'no Minhas Vendas', children: [...])
```

**Padrões que mudaram.** Nenhum. Para trocar a Folhinha pelo cartaz no produto, mude `variant: :wall` para `variant: :cartaz`
e passe `word:`/`facts:`/`icon:` se quiser; o resto do layout de entrada fica igual.

## v1.6.0: ajuda na moldura e no menu lateral (Aprenda e Novidades)

Fase 1 do portal de aulas e novidades (www.minhasuite.com/&lt;produto&gt;/aprenda e /novidades), pedido em 18/11/2026 para
o minhas-vendas e o meu-gestor; serve a qualquer produto com portal. Tudo aditivo; nada quebra. Testes em
`rails/sample/test/components/v160_web_test.rb` e `flutter/test/v160_test.dart`; CSS em `v160_ajuda_web.css`; vitrine
`pecas_v160`; catálogo `ss-help` (`rails/sample/script/catalogo_v160.rb`) e `ss-help-menu` (`flutter/test/catalogo_v160.dart`).

| Peça | Web | Flutter |
|---|---|---|
| Ajuda | `Ss::HelpMenuComponent(learn_href:, news_href:, unseen_news:, items:)` no slot novo `with_help` do `Ss::AppShellComponent` (barra de cima, antes do sino, no computador e no celular): botão "?" com o ponto da marca quando há novidade não vista e o popover com **Aprenda** (videoaulas) e **Novidades**, os dois em outra aba; o selo "2 novas" na linha. Clicar em Novidades apaga ponto e selo na hora (Stimulus `ss-help`) e fecha o popover. `news_href: nil` esconde Novidades | `SsHelpMenu.section(context, onLearn:, onNews:, unseenNews:, extra:)`: a `SsSideMenuSection` "Ajuda" com as mesmas duas linhas e o mesmo selo. Sem `onNews`, só Aprenda |
| Linha que abre fora | `{ external: true }` já existia no menu (v0.20) | `SsSideMenuItem(external: true)`: ícone de saída à direita e "abre no navegador" no leitor de tela |
| Selo em texto na linha do menu | `.ss-badge.ss-badge-accent` | `SsSideMenuItem(badgeLabel: '2 novas')`: `SsBadge` na cor da marca; ganha do `badge:` (contagem vermelha) e do ícone de saída |
| Textos | `componentes_ui.help.*` (pt/en/es) | `SsStrings.helpTitle`, `helpLearn`, `helpLearnNote`, `helpNews`, `helpNewsNote`, `helpNewsUnseen(n)`, `opensOutside` (obrigatórios no construtor, como os da v1.3) |

Guardar o "visto até" é do produto (por usuário, no servidor): o `news_href`/`onNews` passa por uma rota do produto que
grava e leva ao portal. Ponto e selo são da marca, não o vermelho do sino: novidade não é alerta.

```erb
<% s.with_help do %>
  <%= render Ss::HelpMenuComponent.new(learn_href: "https://www.minhasuite.com/vendas/aprenda/",
                                       news_href: (novidades_path if portal.news?), unseen_news: portal.unseen) %>
<% end %>
```

```dart
SsSideMenu(sections: [
  ...,
  SsHelpMenu.section(context, onLearn: () => abrir(aprenda), onNews: temNovidade ? abrirNovidades : null, unseenNews: 2),
])
```

## v1.5.2: sino de avisos no topo, o selo como componente e o tile de aparelho que empilha quando estreito

Pedidos do minha-automacao (branches `shell-sino` e `paineis-ia`, feitos no branch `onda7` como v0.25.0 e juntados ao `main` na v1.5.2 em 18/11/2026; CSS em `v152_sino_web.css`, catálogo Flutter em `catalogo_sino.dart`, testes em `sino_test.dart` e `sino_web_test.rb`). Tudo aditivo; nada quebra.

### Sino de avisos e selo

Pedido do minha-automacao (notificações no padrão de mercado e selos iguais em toda tela).

- **Web** `Ss::NotificationBellComponent` (par do `SsNotificationBell`): o sino com o contador de não lidos (0 some,
  acima de 99 vira "99+") e o popover com os últimos avisos, "marcar todas como lidas" (`read_all_href:`, PATCH),
  engrenagem das preferências (`settings_href:`) e "ver todos" (`all_href:`). Lista por `items:` ou por `src:`
  (`<turbo-frame>` lazy, recarregado ao reabrir; a URL devolve o `Ss::NotificationListComponent.new(frame_id:, items:)`).
  Contador vivo por `count_url:` (JSON `{ count }`) a cada `every:` ms, com a aba visível, ao voltar e ao abrir;
  controller `ss-bell` dispara `ss-bell:change` (`{ count }`). Item com `method:` vira `button_to` (abrir marca como lido).
- `Ss::AppShellComponent#with_bell { … }`: o sino no canto direito da barra de cima (computador e celular), entre o
  `top` e o `user`; a barra do computador não some com só o sino.
- `Ss::BadgeComponent` (par do `SsBadge`): o `.ss-badge` como componente (tone:, icon:, dot:, solid:, mono:, href:
  com `link_data:`); `a.ss-badge` ganhou o contorno da marca ao passar.
- **Flutter** `SsNotificationBell(count:, onPressed:)`: o `SsIconButton` com o número no selo e o nome lido com a
  contagem (`label:`, `unreadLabel:`).
- Vitrine "Sino de avisos e selo (v0.25)"; testes em `rails/sample/test/components/v25_web_test.rb` e
  `flutter/test/v25_test.dart`; CSS em `v25_web.css`; catálogo Flutter em `flutter/test/catalogo_v25.dart`, web por
  `rails/sample/script/catalogo_v025.rb`; catálogo `ss-bell`, `ss-badge-c` e `ss-notification-bell`.

### Tile de aparelho bem estreito

- `Ss::DeviceTileComponent`/`SsDeviceTile` bem estreitos (abaixo de 10rem / 150 px, ex. 3 por linha numa coluna de 1/3)
  empilham: ícone e ⋯ em cima, nome (até 2 linhas) e estado embaixo, em vez de cortar o nome em "Vi g…". Só CSS
  (contêiner `ss-device`, em `v23_web.css`) e layout do Flutter; testes em `flutter/test/v10_controles_test.dart`,
  catálogo `flutter/test/catalogo_v10_controles.dart` e `rails/catalogo/index.html`.

## v1.5.1: a entrada mais calma

Pedido do usuário em 17/11/2026 (login com cores fortes). Só CSS, em `v151_web.css`; a marcação não muda e vale para
todas as variações do `Ss::AuthLayoutComponent`.

| O quê | Como fica |
|---|---|
| Faixa do produto (`.ss-auth-band`) | Fundo `--accent-soft`, fio de 3px em `--accent` e o nome em `--accent` (era bloco sólido em `--accent-solid` com texto branco) |
| Botão principal na entrada (`.ss-auth .ss-btn-primary`) | Cor sólida `--accent-solid`, sem o degradê, a sombra colorida e o brilho que passa. Fora da entrada o botão segue igual |
| Carimbo do `motion: true` | Na cor do produto (`--accent`), não mais em `--danger` |
| Sombra da folha | Mais leve |

Teste: `rails/sample/test/components/v151_web_test.rb`. O par no Flutter (`SsAuthLayout.folhinha`) segue com a faixa
sólida: dívida aberta, junto com a do `motion:`.

## v1.4.1: chat sem o balão nativo, scrollspy da seção certa e `ss-reveal` com rádios

Achados das videoaulas do meu-gestor (17/11/2026). Só web; nada quebra na API. Teste em
`rails/sample/test/components/v141_web_test.rb` (falha na v1.4.0); catálogo: comportamentos novos em `ss-chat-panel` e
`ss-settings`.

| Peça | O que mudou |
|---|---|
| `Ss::ChatComponent` | O formulário tem `novalidate`: com o campo vazio, parar o mouse nele fazia o Chrome mostrar o balão "Preencha este campo." (o `required` continua para o leitor de tela; o `ss-chat` já não envia vazio) |
| `ss-scrollspy` (`SettingsLayoutComponent`) | A seção marcada é a última cujo topo passou da linha de leitura (30% da janela, no máximo 200 px); no fim da página, a última. Antes valia a primeira seção visível numa faixa, e a de cima, ainda com a borda à vista, ganhava (recarregar em `#vendas` marcava "Plano"). A âncora da URL marca a dela ao abrir; clicar no menu marca na hora |
| `ss-reveal` | O `source` pode ser um grupo de rádios: vale o valor do marcado. `f.ss_radio_buttons(..., data: { ss_reveal_target: "source", action: "change->ss-reveal#update" })` |

## v1.4.0: a folhinha da entrada reage (`AuthLayoutComponent(motion: true)`)

Pedido do usuário em 17/11/2026 (landings e login mais vivos). Só web, aditivo: sem `motion:` nada muda. O par no
Flutter (`SsAuthLayout.folhinha`) fica para depois e é dívida aberta.

| O quê | Como fica |
|---|---|
| `motion: true` (só `variant: :wall`) | Ao enviar o formulário ou tocar em "Entrar com o Google", a folhinha se solta do pino e cai; por baixo aparece a folha seguinte (mesma largura e altura) com a saudação da hora (Bom dia até 12h, Boa tarde até 18h, Boa noite), "Abrindo o &lt;produto&gt;…" com a barra enchendo e o carimbo "Em dia". O envio **não espera** a animação |
| `error: true` | A folha treme ao abrir. Use quando a página volta com o erro de login (ex.: `error: flash[:alert].present?`). Se o Turbo devolver falha sem trocar a página, a folha volta ao pino e treme |
| Reduzir movimento | A folha só some, nada treme; carimbo e barra já aparecem prontos |
| Textos | `componentes_ui.auth.greetings`, `opening` (`%{product}`) e `stamp`, em pt/en/es |

Peças: controlador `ss-auth` (`ss_auth_controller.js`), CSS em `v140_web.css`, teste em
`rails/sample/test/components/v140_web_test.rb`, vitrine `pecas_v140` (envie o formulário; `?erro=1` abre tremendo),
catálogo `ss-auth-motion` (`rails/sample/script/catalogo_v140.rb`).

```erb
<%= render(Ss::AuthLayoutComponent.new(product: "Meu Gestor", tagline: "A loja em dia, sem planilha.", title: "Entrar",
                                       variant: :wall, motion: true, error: flash[:alert].present?)) do %>
  …
<% end %>
```

## v1.3.1: `SsMenuView(appearanceController:)`

A tela de configurações dos apps mostra a aparência completa (`SsAppearancePanel`: tema, preto total, cores e
densidade) no lugar do seletor simples de tema, sem duplicar. `themeMode`/`onThemeMode` deixam de ser obrigatórios
(sem `appearanceController`, o seletor simples segue igual).

## v1.3.0: aparência em todos os produtos e a alça do menu na borda

Pedido do usuário em 17/11/2026. Tudo aditivo, menos o botão de menu automático da v1.1, que sai.

| O quê | Como fica |
|---|---|
| Botão de menu nos cabeçalhos | **Sai** (era da v1.1): `SsScreenHeader`/`SsTopBar` voltam a mostrar só a seta de voltar. A dica ao abrir o app e a alça bastam |
| Alça do menu | Pílula pequena na cor da marca, **sempre à vista** na borda esquerda com o menu fechado (tom suave). No fim da dica ao abrir o app ela pulsa duas vezes e assenta. Tocar abre o menu; o arraste que começa nela também. Só a área da alça recebe o toque (o resto da borda segue com a tela) |
| Aparência no app | `SsAppearance` (paleta, tema, preto total, densidade; `toJson`/`fromJson`), `SsAppearanceController(brand:, read:, write:)` (guarda onde o app disser e monta os temas em cache; o `MaterialApp` ouve: `theme: c.theme(Brightness.light)`, `darkTheme: c.theme(Brightness.dark)`, `themeMode: c.value.themeMode`) e `SsAppearancePanel(controller:)`, a seção pronta: tema, preto total, cores (a **Cor do app** primeiro, depois as 30 paletas) e densidade. Textos novos no `SsStrings`: `appearanceTheme`, `appearanceOled`, `appearanceOledHint`, `appearanceColors`, `appearanceAppColor` |
| Aparência no web | `Ss::ThemeSwitcherComponent(app_palette: "ambar")`: a 1ª ficha é a "Cor do app" (a paleta do produto) e a violeta vira ficha comum. `ss_theme_head` no `<head>` (antes do CSS) guarda a paleta do produto em `data-palette-default` e aplica tema, paleta e OLED escolhidos antes da 1ª pintura. No controlador `ss-theme`, "none" volta para a paleta do produto, não para a violeta |

```dart
final aparencia = SsAppearanceController(
  brand: SsBrand.ambar,
  read: () => storage.read(key: 'aparencia'),
  write: (v) => storage.write(key: 'aparencia', value: v),
)..load();
// Configurações › Aparência:
SsAppearancePanel(controller: aparencia)
```

```erb
<%# <head>, antes do stylesheet %>
<%= ss_theme_head %>
<%# configurações %>
<%= render Ss::ThemeSwitcherComponent.new(app_palette: "ambar") %>
```

## v1.2.2: o rótulo do campo é o nome dele no leitor de tela

Achado 17 das videoaulas do minhas-vendas (app). O `SsTextField` só dava o rótulo ao campo com `hideLabel: true`; com o
rótulo visível (o `SsFieldLabel` acima da caixa), o campo ficava sem nome fora de lista e, dentro de `ListView`, o
rótulo só chegava como dica do `EditText`. Agora, sempre que há `label:`, o campo leva `Semantics(label:)` e o rótulo
visível fica em `ExcludeSemantics` (não é lido duas vezes). Vale para o `SsMoneyField` (que monta um `SsTextField`); no
`SsChoiceField` e no `SsTimeField` o botão já dizia rótulo e valor, e o rótulo visível passa a ficar fora da semântica.
Teste: `flutter/test/v122_test.dart` (dentro e fora de `ListView`). Catálogo: comportamento novo em `ss-text-field`,
`ss-money-field`, `ss-choice-field` e `ss-time-field` (`flutter/test/catalogo_v122.dart`). Só Flutter.

**Padrões que mudaram.** Teste de app que achava o rótulo como texto solto na semântica (`find.bySemanticsLabel('CNPJ')`
num nó que não é o campo) passa a achar o próprio campo (o nó do `EditableText` com o rótulo).

## v1.2.1: linha do tempo sem passo escondido e o stepper com vírgula

Dois achados da loja online do minhas-vendas. Testes em `rails/sample/test/components/v121_web_test.rb`; CSS em
`v121_web.css`; catálogo: seções `ss-htl-v121` e `ss-stepper-decimals` (`rails/sample/script/catalogo_v121.rb`). Só web.

| Peça | O que mudou |
|---|---|
| `Ss::TimelineHorizontalComponent` (`.ss-htl`) | Cada marco tinha 12,5rem fixos e a lista rolava de lado: na ficha do pedido online a 1536 px "Entregue" ficava fora do cartão e, no celular (acompanhamento público), só "Recebido" e "Confirmado" apareciam. Agora os marcos **dividem a largura** (o texto quebra; nada rola) e, quando a própria lista tem **menos de 36rem** (container query: cartão estreito ou celular), ela **fica em pé**: um marco por linha, a bolinha à esquerda e o fio descendo até a próxima. Mesma marcação; só CSS. O Flutter não tem a peça horizontal (o `SsTimeline` já é em pé) |
| `Ss::StepperInputComponent(decimals: N)` | Par do `SsStepper(decimals:)`. Com `decimals:` (> 0) o campo vira texto com `inputmode=decimal` e mostra o número no idioma da página com N casas ("0,5" em pt-BR; o `<input type=number>` do Chromium mostrava "0.5"). O `ss-stepper` lê e escreve pelo `Intl` com o `lang` do `<html>` ("0,5" e "0.5" valem), faz o −/+ (texto não tem `stepUp`) e prende em `min:`/`max:` (vão em `data-min`/`data-max`/`data-step`). **Ao servidor vai o ponto**: o `name:` fica num `<input type=hidden>` ("0.5", target `raw`) atualizado a cada mudança; o campo visível não tem `name`. Quem lê o `event.target.value` do `change` recebe o texto do idioma ("0,5"); quem lê `form.elements[name]`, o ponto. Sem `decimals:`, igual a antes |

**Padrões que mudaram.** A linha do tempo horizontal deixa de rolar: quem contava com a rolagem (muitos marcos num
espaço curto) passa a ver os marcos estreitos com o texto quebrado ou, abaixo de 36rem, a lista em pé.

## v1.2.0: linha de item compacta no celular, foco fora da barra do topo, eixo que não cola e o nome da caixa da linha

O que a auditoria de UX de novembro (V02, P03, U03) e as videoaulas (achado 14) do minhas-vendas acharam nas peças
genéricas. Tudo aditivo na API (parâmetros novos, opcionais): por isso 1.2. Testes em
`rails/sample/test/components/v120_web_test.rb` e `flutter/test/v120_test.dart`; CSS em `v120_web.css`; catálogo:
seções `ss-repeater-compact` e `ss-v120-correcoes` em `rails/catalogo/index.html` (`rails/sample/script/catalogo_v120.rb`)
e os estados `compacto`/`compacto-aberto` do `ss-repeater` e `doze-meses` do `ss-bar-chart` (`flutter/test/catalogo_v120.dart`).

| Peça | Flutter | Rails / CSS | No lugar de |
|---|---|---|---|
| Linha compacta do repetidor | `SsRepeater(mobile: SsRepeaterMobile.compact, compactBelow: 768)` + `SsRepeater.cells([SsRepeaterCell(produto), SsRepeaterCell(lote, role: SsRepeaterRole.detail), SsRepeaterCell(qtd, role: SsRepeaterRole.inline)], detailsOpen:)`; compacto, o cabeçalho some e os campos mostram o rótulo com `hideLabel: !SsRepeater.compactOf(context)`; as células recolhidas continuam montadas (texto e validador do `Form`); `detailsOpen: true` abre (campo com erro). Texto `SsStrings.repeaterDetails` (opcional no construtor) | `RepeaterComponent(mobile: :compact, details_label:)` + `r.cell(:primary \| :inline \| :detail) { … }` dentro do `r.row`: abaixo de 48rem `primary` na linha inteira, `inline` lado a lado numa linha, `detail` atrás do botão "Detalhes" da linha (`.ss-repeater-more`, `aria-expanded`, Stimulus `ss-repeater#details` põe `.is-open`); detalhe com erro aparece fechado; em tela larga a `.ss-repeater-cell` é `display: contents` e nada muda. Texto `componentes_ui.repeater.details` | 7 campos empilhados por item do pedido no celular |
| Foco e âncora abaixo da barra do topo | — | `html:has(.ss-shell-top) { scroll-padding-top: var(--ss-top-room) }`: a altura da `.ss-shell-top` (a mesma conta do `min-height`/`padding` dela, na densidade) + área segura + respiro; sem barra no computador (`.is-bare`, ≥1024px), 0 | o produto medir a barra à mão (`scrollBy` com a altura da `.ss-shell-top` no caixa do minhas-vendas) |
| Rótulos do eixo X que não colam | `ssAxisLabelStep(labels, slot:, style:)`: o passo sai da largura medida do maior rótulo (antes 44 px fixos) e a contagem parte do `active` | `BarChartComponent`/`LineChartComponent`: `label_every` automático pela largura do maior rótulo (~8,7 unidades por letra + 8; antes 26 fixas) e a partir do `active:`; `label_every:` ainda força | "MARABR" nos doze meses em 360 px |
| Nome da caixa de seleção da linha | (o `SsDataTable` não tem seleção) | `DataTableComponent(selectable: true, select_label:)`: "Selecionar <título da linha>" (coluna `mobile: :title` ou a 1ª coluna, sem HTML); `select_label: ->(row) { "…" }` (texto inteiro) ou `:campo` (entra no "Selecionar %{name}"); sem texto, "Selecionar linha N" (posição). Textos `data_table.select_named` pt/en/es | "Selecionar linha 0b6f3f5e-…" (o uuid) |

Uso no pedido (minhas-vendas): `RepeaterComponent.new(..., mobile: :compact)` e, na linha, `r.cell(:primary) { produto }`,
`r.cell(:detail) { descrição + lote }`, `r.cell(:inline) { qtd + unitário }`, `r.cell(:detail) { desconto }`,
`r.cell(:inline) { total }`. O par Flutter existe, mas o app do minhas-vendas monta o pedido em folhas próprias (sem
`SsRepeater`): fica para quem usar o repetidor no app.

**Padrões que mudaram.**

- **Rótulos do eixo X do `BarChartComponent`/`LineChartComponent`/`SsBarChart`:** com `active:`, a contagem de N em N
  parte do ativo (antes do 1º, e o ativo era desenhado além da conta, colado no vizinho): com 30 dias e `active: 9` saem
  15 rótulos, não 16. Rótulo longo ("Seg 10/11") sai de N em N onde antes saía inteiro e encostado (web) ou cortado em
  "Se…" (Flutter). Teste de produto que contava os rótulos do eixo pode mudar.
- **`aria-label` da caixa de cada linha** do `DataTableComponent(selectable: true)`: de "Selecionar linha <id>" para
  "Selecionar <título>". Teste de produto que procurava a caixa pelo rótulo antigo precisa do novo.
- **`scroll-padding-top`** no `html` de toda página com a moldura: âncora (`#campo`), `scrollIntoView()` sem opções e o
  foco que rola a página param abaixo da barra do topo. Contorno do produto que somava a altura da barra à mão fica
  redundante (rolaria duas vezes).

## v1.1.0: menu lateral mais bonito e com o botão nas telas principais

Pedido do usuário em 17/11/2026 (os apps tiram a aba "Mais" da barra de baixo e põem as opções dela no menu lateral).
Tudo aditivo na API; muda o desenho do `SsSideMenu` e o cabeçalho das telas principais.

| O quê | Como fica |
|---|---|
| Linhas amarelas embaixo do título | O painel do `SsSideMenuHost` fica dentro de um `Material` (transparente). Sem ele, o texto do cabeçalho ganhava o sublinhado amarelo duplo de depuração do Flutter: o host fica por cima do `Scaffold` |
| Cabeçalho | Cartão no gradiente da marca com o ícone do app (`SsSideMenu(icon:)`, num quadrado translúcido; ou `leading:`), o nome na fonte de exibição (`AppTheme.display`, branco) e a conta (`subtitle:`) embaixo, com dois círculos claros de acabamento |
| Versões | No pé, num tom apagado (`muted2`): `<title> <version> · componentes_ui <ssComponentesUiVersion>`. `SsSideMenu(version: '1.4.0 (123)')` vem do app (`package_info_plus`); `ssComponentesUiVersion` é constante do pacote (o teste confere com o pubspec) |
| Dica ao abrir o app | Sai a pílula "Arraste para abrir o menu" (rápida demais para ler); ficam a fresta com os ícones e a borda que pisca. `SsStrings.sideMenuHint` continua, sem uso |
| Botão de menu | `SsScreenHeader` e `SsTopBar` numa tela principal (sem voltar) dentro de um `SsSideMenuHost` ganham sozinhos o botão de menu no lugar da seta (`Icons.menu_rounded`, "Abrir o menu"). Com `leading:` próprio, vale o do app |

## v1.0.2: `find.ssTooltip` com um alvo só por tooltip

Na v1.0.1 ele achava o `Tooltip` e o `RawTooltip` de dentro (o `tap` reclamava de dois alvos). Agora segue a regra do
`find.byTooltip`: o `RawTooltip` pela semântica, e o `Tooltip` só quando fica fora da semântica ou sem mensagem.

## v1.0.1: `find.ssTooltip` para os testes dos apps (material_ui)

`package:componentes_ui/testing.dart` (só em `test/`): `find.ssTooltip(Pattern)`, o `find.byTooltip` que acha também o
`Tooltip` do `material_ui`. O do `flutter_test` olha o `RawTooltip` pela semântica e, com `excludeFromSemantics: true`
(o `SsHeaderAction`), só o `Tooltip` do Material do SDK, outro tipo desde o 3.50: o teste que tocava o sino ou uma ação
do cabeçalho deixa de achar. Troque `find.byTooltip(` por `find.ssTooltip(` (mesmo comportamento) e importe o
`testing.dart`. O `ssPreloadFonts` também sai por ele. O `flutter_test` passou para `dependencies` do pacote (só esse
arquivo o importa; o app não leva nada a mais).

## v1.0.0: Flutter 3.50 e o Material fora do SDK (`material_ui`)

O Flutter 3.50 (11/11/2026) descontinuou `package:flutter/material.dart` e `cupertino.dart`: o Material
virou o pacote `material_ui`, e o `flutter analyze` reprova cada import antigo (`deprecated_member_use`).
Os apps da suíte estavam presos na 3.47.9 por isso. **Quebra a API** (por isso a 1.0): o `ThemeData`,
`TextTheme`, `ColorScheme`… do `material_ui` são **outros tipos** que os do SDK, então o pacote e o app
precisam estar do mesmo lado. Só Flutter; a gem não muda (a versão sobe junto porque a tag é uma só).

| O quê | Como fica |
|---|---|
| Import | `package:material_ui/material_ui.dart` (reexporta `package:flutter/widgets.dart`) no lugar de `package:flutter/material.dart`. Migração: `dart fix --apply --code=migrate_design_widgets` |
| SDK | `environment: sdk ^3.14.0, flutter >=3.50.0` (no pacote); a CI do app vai para `flutter-version: 3.50.0` |
| Localização | `localizationsDelegates: [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates]` (o `GlobalMaterialLocalizations` do `material_ui`); o import do `flutter_localizations` sai (dá `ambiguous_import`) |
| Tema | `AppTheme` monta a Manrope estilo a estilo (`GoogleFonts.manrope(textStyle:)`): o `GoogleFonts.manropeTextTheme` devolve o `TextTheme` do SDK. Pacote de terceiros que devolve tipo do Material do SDK tem o mesmo problema |
| Testes | `ssPreloadFonts()` (novo): no Flutter 3.50 a fonte que termina de carregar no meio do teste agenda o aviso "fontes do sistema mudaram" e o `testWidgets` reprova com "An animation is still running even after the widget tree was disposed". Todo app põe em `test/flutter_test_config.dart`: |
| Conformidade | regra nova `material-sdk`: `conferirConformidade` reprova `package:flutter/material.dart` em `lib/` |

```dart
// test/flutter_test_config.dart
import 'dart:async';
import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await ssPreloadFonts();
  await testMain();
}
```

Roteiro por app: `pubspec` com `ref: v1.0.0` e `material_ui: ^1.11.1` → `dart fix --apply --code=migrate_design_widgets`
→ delegates de localização → `test/flutter_test_config.dart` → `flutter-version: 3.50.0` no `ci.yml` e no
`deploy-play.yml` → `flutter analyze` e `flutter test` na 3.50.

A imagem `ghcr.io/cirruslabs/flutter` parou na 3.44.0: para rodar local, monte uma com o SDK oficial por cima dela
(`FROM ghcr.io/cirruslabs/flutter:stable` + `rm -rf /sdks/flutter` + o `flutter_linux_3.50.0-stable.tar.xz` de
`storage.googleapis.com/flutter_infra_release` em `/sdks`) e use `localhost/flutter:3.50.0` nos comandos abaixo.

## v0.28.1: etiqueta do grupo recolhível com fundo opaco (AA)

`Ss::CollapsibleComponent(label:, tone:)`: a etiqueta à direita do título (`.ss-collapse-label`) tinha o
fundo na cor do tom a 14% sobre transparente, e o contraste dependia do que estivesse atrás (4,08–4,40:1
sobre a página clara, medido pela auditoria do meulog no "on" de sucesso). Agora o fundo é o suave opaco do
tom, o mesmo dos selos (`--success-soft`, `--warn-soft`, `--danger-soft`, `--accent-soft`; `--field` no
neutro; info misturado à superfície). Mudança só de cor, sem API.

## v0.28.0: texto apagado AA, faixa de status por dia, busca solta e o que o meulog montou à mão

A segunda rodada do meulog: o que a migração dele montou com peças existentes vira peça ou parâmetro, e o texto
apagado passa a 4,5:1 sobre superfície tingida. Vitrine Rails: "Monitor de erros (v0.28)"; catálogo: `ss-day-strip`,
`ss-filter-input`, `ss-v28-correcoes` (web) e `ss-day-strip` + os estados v0.28 de `ss-bar-chart`, `ss-list-item` (Flutter).

| Peça / parâmetro | Web (Rails) | Flutter |
|---|---|---|
| Faixa de status por dia (página de status; dias com respiro, sem dado vazado) | `Ss::DayStripComponent(days:, title:, start_label:, end_label:, height:, show_title:)`; dia `{ date:, tone: :ok/:warn/:bad/:none, text:, label: }` | `SsDayStrip(days:, title:, startLabel:, endLabel:, height:, showTitle:)` + `SsDay(label, SsDayTone.x, text:)` |
| Busca solta do `ss-filter`, sem `<form>` | `Ss::FilterInputComponent(label:, placeholder:, id:, value:)` (já sai com `data-ss-filter-target="input"` e Esc) | — (o app usa `SsSearchField`) |
| Busca que abre a partir da lupa (v1.101.0, busca secundária; opcional) | `Ss::FilterInputComponent(collapsible: true, align: :end)` (lupa em `<button>` com `aria-expanded`, Stimulus `ss-search-toggle`, Esc em dois tempos) | `SsSearchField(collapsible: true, collapsedAlignment:)` |
| Topo fixo da escala (pequenos múltiplos) | `BarChartComponent(max:)`, `LineChartComponent(max:)` | `SsBarChart(max:)`, `SsLineChart(max:)` |
| Nome do QR para o leitor de tela | `QrCardComponent(qr_label:)` | `SsQrCard(qrLabel:)` |
| Título em 2 linhas / subtítulo inteiro | `CardHeaderComponent(wrap: true)`; `ListItemComponent(subtitle_wrap: true)` (sem ele, o texto inteiro no `title=`) | `SsCardHeader(titleMaxLines:)` (já havia); `SsListItem(subtitleMaxLines:)` |
| Ordenar com rótulo de ação | `DataTableComponent`: o link diz "Total: ordenar decrescente" (I18n `data_table.sort_action`) | — |
| Menu de seções sem item atual | `SubnavComponent`: mostra o `label:`; `count_label:` ("%{n} itens"; `false` tira) | — |
| Fonte extra de uma página | `ss_display_font_tag(self_hosted: true)` no slot `:ss_head`; o layout chama `ss_page_head` no `<head>` | — |
| `ss_select(multiple: true, include_hidden: false)` | aceito (sem o `""` escondido) | — |

```erb
<%= render Ss::DayStripComponent.new(title: "Disponibilidade, 30 dias", start_label: "há 30 dias", end_label: "hoje",
      days: leituras.map { |d| { date: d.dia, tone: d.tom, text: d.resumo } }) %>
<div data-controller="ss-filter">
  <%= render Ss::FilterInputComponent.new(label: "Buscar no manual", placeholder: "Filtrar os verbetes") %>
  <% verbetes.each do |v| %><%= render Ss::ListItemComponent.new(title: v.titulo, data: { ss_filter_target: "item" }) %><% end %>
</div>
<%= render Ss::BarChartComponent.new(title: classe, labels: dias, series: [{ name: classe, values: v }], max: maior_de_todos) %>
<%# na página que precisa da fonte de exibição (o layout tem <%= ss_page_head %> no <head>): %>
<% content_for :ss_head, ss_display_font_tag(self_hosted: true) %>
```

**Correções (web):** `MasonryComponent` não despeja mais o card mais alto numa coluna a mais quando o pai define a
altura (`align-self: start; height: auto`); `AsideLayoutComponent` não alarga a página com filho largo (colunas
`minmax(0, 1fr)`); `.ss-value-row` quebra o valor longo em vez de estourar a 390 px; `f.ss_fieldset` funciona dentro da
seção com `form:` do `SettingsLayoutComponent` (antes `NoMethodError`: o builder chamava o helper no componente).

**Padrões que mudaram.**
- **Texto apagado (web, claro):** `--muted` de `#6e6a88` para `#615e78` (mesmo matiz, mais escuro). Media 3,74–4,44:1
  sobre o brilho do fundo da página (o `--glow` da marca + o azul do canto) e sobre o suave da marca (o × do
  `.ss-fb-chip`, o `.ss-collapse-label`); agora o pior caso, nas 30 paletas, é 4,51:1 (Neon pop, sobre o brilho). O
  escuro/OLED do web (`#9a96b8`, pior 4,72:1) e o Flutter (`#636981` claro, pior 4,52:1; `#9aa0bd` escuro, 5,17:1) já
  passavam e não mudam. O `paletas/gerar.py --check` passa a conferir o texto apagado nos dois lados, nos três temas e
  em todas as paletas (página, superfície, campo, suave e brilho), e que o valor é o do `engine.css`/`app_theme.dart`.
- `SubnavComponent` sem item atual mostrava o primeiro item como atual no menu do celular; agora mostra o rótulo.
- `SsStrings` ganhou `qrLabel`, `dayStripOk`, `dayStripWarn`, `dayStripBad`, `dayStripNone` (obrigatórios no
  construtor, como os da v0.26/v0.27): quem monta um `SsStrings` à mão precisa passá-los (o `copyWith` não).

## v0.27.0: menu lateral com a dica de arrastar e a casca única das abas

Pedido do usuário em 16/11/2026 para todos os apps. Só Flutter: o gesto de arrastar da borda e a barra de abas com o
círculo são do app (no web o menu lateral já é o do `Ss::AppShellComponent`). Tudo aditivo. Catálogo: `ss-side-menu`
(aberto, espiando, borda) e `ss-nav-scaffold` (`flutter/test/catalogo_v27.dart`). Testes: `flutter/test/v27_test.dart`.

| Peça | O que faz |
|---|---|
| `SsNavScaffold(body:, navBar:, sideMenu:)` | **Casca única das abas**: no lugar de `PopScope` + `Scaffold(bottomNavigationBar: SsNavBar(...))` no `MainShell` de cada app. A **faixa acima da barra** (os 22 px onde o círculo sobe) **fica transparente**: o corpo vai até a borda da barra e passa por trás dela, em vez de uma tira do fundo cortando a lista (com a sombra da barra mudando dentro dela a cada troca de aba). O corpo recebe `MediaQuery.padding.bottom = SsNavBar.rise`, então lista com padding padrão e `SafeArea` não ficam embaixo do círculo. O voltar do sistema fecha o menu; fora da 1ª aba vai para ela (`backToFirstTab`); na 1ª, sai |
| `SsSideMenuHost(menu:, child:)` | Menu lateral por cima da tela: abre arrastando da borda esquerda (a faixa fica depois de `systemGestureInsets`, sem brigar com o voltar do Android) ou por `SsSideMenuHost.maybeOf(context)?.open()`; abre com a mola da suíte, fecha arrastando, tocando fora, no voltar ou ao tocar numa linha. **Dica a cada abertura do app** (`peek`, uma vez por processo): o painel abre uma fresta com a coluna de ícones, a pílula "Arraste para abrir o menu" entra com mola e a seta cutuca duas vezes, o painel volta e a borda pisca duas vezes na cor da marca. Não segura o toque (tocar na fresta abre). Sem dica com "reduzir movimento" |
| `SsSideMenu(title:, subtitle:, leading:, sections:, footer:)` | O painel: cabeçalho, seções (`SsSideMenuSection(items, title:)`) de `SsSideMenuItem(icon, label, activeIcon:, subtitle:, onTap:, selected:, badge:, danger:)`, linhas que entram em cascata conforme o painel abre. No `SsNavScaffold` as abas entram como 1ª seção (`tabsInMenu`), com a atual marcada |

Textos novos no `SsStrings` (pt/en/es): `sideMenu`, `sideMenuOpen`, `sideMenuHint`.

```dart
// MainShell de cada app (o mesmo desenho em todos):
return SsNavScaffold(
  body: navigationShell,
  navBar: SsNavBar(items: _tabs, currentIndex: navigationShell.currentIndex, onTap: _go),
  sideMenu: const SsSideMenu(title: 'Minhas Vendas', sections: [/* atalhos do app, opcional */]),
);
```

**Padrões que mudaram:** nada muda sem `SsNavScaffold`. Quem trocar o `Scaffold` pelo `SsNavScaffold` passa a ter o
conteúdo por trás da faixa do círculo: o fim da lista precisa do respiro normal (o `padding` padrão do `ListView` já
lê os 22 px; `ListView(padding: EdgeInsets.all(16))` explícito fica com 16 + nada, então o último item pode passar por
trás do círculo: some com `safeListPadding`/`SsFab.clearance` ou somando `MediaQuery.paddingOf(context).bottom`).

## v0.27.0 (meulog): gráficos sem Chart.js, ícones de monitor de erros e fontes sem CDN

O que a migração do meulog (monitor de erros self-hosted, Bootstrap → componentes-ui) pediu. Tudo aditivo: sem os
parâmetros novos, nada muda. Vitrine Rails: "Monitor de erros (v0.27)" (`pecas_v027`); catálogo: `ss-linec`,
`ss-barc-horizontal`, `ss-chart-mark`, `ss-icon-v27` (`rails/sample/script/catalogo_v027.rb`) e, no Flutter, os estados
novos em `ss-line-chart`/`ss-bar-chart` (`flutter/test/catalogo_v27_graficos.dart`). Testes:
`rails/sample/test/components/v27_web_test.rb`, `flutter/test/v27_graficos_test.dart`.

| Peça | Flutter | Rails / CSS |
|---|---|---|
| Linhas por categoria (retas, várias séries, anterior tracejada, áreas empilhadas, vazio) | `SsLineChart(curved: false, markers:, empty:)` + `SsSeries(dashed: true)` (empilhado só no web) | `Ss::LineChartComponent(labels:, series:, title:, stacked:, format:, height:, width:, label_every:, legend:, show_title:, active:, dots:, markers:, empty:)` · `.ss-linec` |
| Barras deitadas (rótulo longo à esquerda com reticências, valor no fim) | `SsBarChart(horizontal: true)` | `BarChartComponent(horizontal: true)` · `.ss-barc.is-horizontal` |
| Cor por valor numa série (a categoria "Outros" apagada) | `SsSeries(colors: [null, …, c.muted])` | série `{ tones: [nil, …, :muted] }` ou `{ colors: [nil, "var(--…)"] }` |
| Marcas verticais (deploy, incidente, nota) | `markers: [SsChartMarker(at:, label:, kind: SsChartMarkerKind.deploy)]` em `SsBarChart` e `SsLineChart` | `markers: [{ at:, label:, kind: :deploy/:incident/:note }]` em `BarChartComponent` e `LineChartComponent` · `.ss-chart-mark` |
| Vazio do gráfico | `empty:` → `SsChartEmpty` | `empty:` → `.ss-chart-empty` |
| Ícones do monitor de erros | `SsIcons.named('bug')` … | `ss_icon("bug")` … |
| Fontes servidas pelo app (rede fechada) | — (o pacote já empacota) | `ss_font_tags(self_hosted: true)` |

```erb
<%= render Ss::LineChartComponent.new(title: "Ocorrências por dia", labels: dias, width: 1100,
      series: [{ name: "Agora", values: agora }, { name: "Semana anterior", values: antes, tone: :muted, dashed: true }],
      markers: deploys.map { { at: _1.dia, label: _1.versao, kind: :deploy } }, empty: "Sem dados no período") %>
<%= render Ss::BarChartComponent.new(title: "Erros por classe", horizontal: true, labels: classes,
      series: [{ name: "Ocorrências", values: totais, tones: [*Array.new(classes.size - 1), :muted] }]) %>
```

**Marcas.** Traço tracejado de cima a baixo no rótulo `at:` e o nome no alto (DM Mono 11); deploy em `--ss-info`,
incidente em `--danger`, nota em `--muted` (kind desconhecido = nota). Duas no mesmo rótulo empilham o texto e a área de
cima cresce 13 px por linha. Entram na dica do rótulo, numa coluna "Marcas" da tabela do leitor de tela (pt/en/es:
`componentes_ui.chart.markers` e `chart.marker.*`) e, no Flutter, no rótulo de semântica. Não valem no deitado.

**Fontes sem CDN.** `ss_font_tags` junta o que cada layout escrevia à mão:

```erb
<%= ss_font_tags %>                                    <%# Google Fonts, como antes (padrão) %>
<%= ss_font_tags(self_hosted: true) %>                 <%# Manrope 400–800 e DM Mono 400/500 da própria gem %>
<%= ss_font_tags(self_hosted: true, display: true) %>  <%# e a Big Shoulders Display (tela de entrada) %>
```

Os woff2 ficam em `rails/app/assets/fonts/componentes_ui/` (OFL 1.1, com as licenças ao lado) e os `@font-face` em
`rails/app/assets/stylesheets/componentes_ui/fonts.css` / `fonts_display.css`, servidos pelo **Propshaft** (fora do
Tailwind): ele troca cada `url()` pelo caminho com digest. O helper ainda faz `preload` da Manrope 400 e 700. Nenhuma
requisição sai do app (a vitrine passou a carregar assim; CSP `font-src 'self'` basta).

**Ícones.** 16 novos no `ss_icon`/`SsIcons` (desenho do Lucide, ISC, `rails/icones/LICENSE-lucide`, redesenhado no traço
24/2 do conjunto): `activity`, `bug`, `git-branch`, `git-merge`, `robot`, `broadcast`, `webhook`, `tree-structure`,
`signpost`, `stack`, `brackets-curly`, `file-code`, `file-csv`, `hard-drives`, `gauge`, `compass`. Apelidos novos
(nomes do Lucide e do Phosphor): `heartbeat`/`pulse` → activity, `bot` → robot, `network`/`tree-view`/`flow` →
tree-structure, `layers` → stack, `braces`/`code-json` → brackets-curly, `file-spreadsheet` → file-csv,
`hard-drive`/`server-stack` → hard-drives, `kanban`/`columns` → view-boards, `palette` → color-swatch, `prohibit` → ban,
`funnel` → filter, `arrows-merge`/`git-pull-request` → git-merge, `live`/`radio` → broadcast e, do Phosphor, `gear`,
`gear-six`, `list`, `list-bullets`, `house`, `info`, `warning`, `warning-circle`, `warning-octagon`, `copy`,
`pencil-simple`, `note-pencil`, `notebook`, `book`, `arrows-clockwise`, `envelope`, `globe-hemisphere-west`, `moon-stars`,
`buildings`, `currency-circle-dollar`, `chart-line-up`, `shield-warning`, `puzzle-piece`, `package`, `paperclip`,
`upload-simple`, `tray-arrow-down`, `lightbulb`, `question`, `bookmark-simple`, `door-open`, `caret-*`,
`sliders-horizontal`, `hand-pointing`, `map-trifold`, `list-checks`, `squares-four`, `arrows-left-right`, `file-text`,
`clipboard-text`, `user-circle-gear`, `trash-simple`, `magnifying-glass-plus`.

**Padrões que mudaram:** nenhum. `SsSeries` ganhou `dashed:` e `colors:` opcionais; `SsLineChart` continua curvo por
padrão (`curved: false` é o que o web faz).

**Contraste do menu (web).** A auditoria de acessibilidade do meulog mediu os títulos de grupo do
`AppShellComponent` (`.ss-nav summary`, 45% da tinta do menu) em 3,4–3,9:1 e o rótulo "Empresa/Conta"
da troca de empresa (50%) em 4,0–4,3:1, abaixo de 4,5. Os dois passam a 62% (≥ 5,6:1 no claro e no
escuro); o hover do título de grupo vai a 85%. Mudança só de cor, sem API.

## v0.26.0: conversa entre pessoas (cliente e atendente)

Pedido do minhas-vendas (atendimento do WhatsApp: a atendente da loja conversa com o cliente). O chat da suíte só sabia
"eu × assistente de IA"; agora a mesma peça desenha uma conversa entre pessoas. Tudo aditivo: sem os parâmetros novos, o
chat é o da v0.25. Catálogo: estados `pessoas` e `situacoes` no `ss-chat` e o `ss-chat-divider` novo
(`flutter/test/catalogo_v26.dart`); seções `ss-chat-pessoas`, `ss-chat-divider` e `ss-bubble-media` em
`rails/catalogo/index.html` (`rails/sample/script/catalogo_v026.rb`). Testes: `flutter/test/v26_test.dart` e
`rails/sample/test/components/v26_web_test.rb`. CSS em `v26_web.css`.

| Peça | Flutter | Rails / CSS |
|---|---|---|
| A outra pessoa | `SsChatBubble(fromMe: false, aiMark: false)`: à esquerda, na superfície, **sem** o ✦ (o horário encosta na bolha) | `Ss::ChatComponent::Message.new(from: :them, ...)` → `.ss-bubble.is-them[data-from=them]` |
| Quem escreveu | `author: 'Ana · pelo celular'`: legenda pequena em negrito no alto da bolha (apagada; no meu, branco translúcido) | `author: "Ana · pelo celular"` → `<span class="ss-bubble-author">` no alto da bolha |
| Situação | `SsChatStatus.sending/sent/delivered/read/failed` (novos: `delivered` ✓✓ apagado, `read` ✓✓ em `accentText`); nome no leitor de tela por `SsStrings.chatDelivered`/`chatRead` | `status: :sending/:sent/:delivered/:read/:failed` → `<small class="num ss-bubble-foot"><span class="ss-bubble-time">…</span><span class="ss-bubble-status" data-status="read"><svg/><span class="ss-sr">Lida</span></span></small>`; `:failed` mostra "Não enviada" à vista no tom de perigo (na bolha da marca, numa pílula da superfície); lida na marca (`--accent`; na bolha da marca, `--on-accent` cheio). Textos em `chat.status.*` (pt-BR, en, es) |
| Separador de dia | `SsChatDivider(label: 'Hoje')` | `Ss::ChatDividerComponent.new(label: "Hoje")` → `<div class="ss-chat-divider" role="separator" aria-label="Hoje"><span>Hoje</span></div>` |
| Mídia na bolha | `child:` (já existia) | `<img>`/`<video controls>`/`<audio controls>` com `class="ss-bubble-media"` (até a largura da bolha; o áudio com 16rem no mínimo) e documento como `<a class="ss-bubble-file"><svg/><span>nome.pdf</span><span class="ss-bubble-file-meta">PDF · 84 KB</span></a>` |

Assinaturas:

```ruby
Ss::ChatComponent::Message.new(from: :me | :ai | :them, text: nil, time: nil, status: nil, author: nil, **rest)  # status: :sending, :sent, :delivered, :read, :failed
Ss::ChatDividerComponent.new(label:, **rest)
```

```dart
enum SsChatStatus { sending, sent, delivered, read, failed }
SsChatBubble({String? text, Widget? child, required bool fromMe, String? time, SsChatStatus? status, String? author, bool aiMark = true})
SsChatDivider({required String label})
```

**O bloco do `Ss::ChatComponent` entra dentro do log.** O que vem no bloco é renderizado dentro do `.ss-chat`
(`id="<id>-messages"`, `role="log"`), depois do slot `messages`: dá para intercalar mensagens e separadores renderizando
direto, e o Turbo Stream `append` em `Ss::ChatComponent.messages_id(id)` continua caindo no mesmo lugar. O slot `empty` só
aparece sem mensagem nenhuma (nem no slot, nem no bloco).

```erb
<%= render(Ss::ChatComponent.new(id: "conversa", url: conversa_mensagens_path(@conversa), echo: false, placeholder: "Responder")) do %>
  <% @mensagens.group_by(&:dia).each do |dia, msgs| %>
    <%= render Ss::ChatDividerComponent.new(label: dia) %>
    <% msgs.each do |m| %>
      <%= render Ss::ChatComponent::Message.new(from: m.da_loja? ? :me : :them, author: m.autor, text: m.texto, time: m.hora, status: m.situacao) %>
    <% end %>
  <% end %>
<% end %>
```

```dart
ListView(children: [
  const SsChatDivider(label: 'Hoje'),
  SsChatBubble(text: m.texto, fromMe: m.daLoja, aiMark: false, author: m.autor, time: m.hora, status: m.situacao),
]);
```

Com `echo: true` (padrão) a bolha da pessoa entra na hora ao enviar, como antes; numa conversa entre pessoas costuma ser
melhor `echo: false` e a resposta do envio (`turbo_stream.append`) trazer a mensagem com `status: :sending`/`:sent`, e
depois um `replace` dela quando chegar entregue/lida. O "pensando" (`thinking:`) é da IA: numa conversa entre pessoas não
precisa ligar.

**Como cada produto adota:** subir a tag; nada muda sem os parâmetros novos. **Padrões que mudaram:** nenhum (o bloco do
`ChatComponent` antes era ignorado; agora entra no log). **Textos novos:** Rails `chat.status.{sending,sent,delivered,read,failed}`,
Flutter `SsStrings.chatDelivered` e `chatRead` (pt, en, es).

## v0.25.2: o botão do cabeçalho com selo tem nome no leitor de tela

Achado das videoaulas do meu-gestor (15/11/2026): no `SsHeaderAction` com `badge`, o leitor de tela lia só o número do
selo ("7") e o botão ficava sem nome (conferido pelo `uiautomator` no emulador), embora o produto passasse
`tooltip: 'Notificações, 7 novas'`. Agora o nome do botão é o `tooltip`, uma vez só (o `Tooltip` fica fora da semântica e o
ícone com o selo vira só visual); o balão do toque longo continua. Teste que reproduz (falha na v0.25.1):
`flutter/test/ss_header_action_test.dart`. Só Flutter; o web não muda.

**Como cada produto adota:** subir a tag; nada de código. Quem usa selo no `SsHeaderAction` deve pôr no `tooltip` o que o
número quer dizer ("Notificações, 7 novas"), porque o número sozinho não é mais lido.

**Padrões que mudaram.** O `tooltip` do `SsHeaderAction` é o rótulo do botão no leitor de tela (antes ia como dica, e o
selo virava o rótulo).

## v0.25.1: o rótulo da barra de abas volta para a Manrope

Regressão da v0.25.0: o rótulo das abas da `SsNavBar` ficava num `AnimatedDefaultTextStyle` com um `TextStyle` novo, sem
família; ele troca o estilo herdado inteiro, então o rótulo saía na fonte do sistema no celular (e em caixinhas nas capturas
de teste, que não têm fonte do sistema). Agora o estilo do rótulo leva a família do tema
(`Theme.of(context).textTheme.bodyMedium?.fontFamily`, o mesmo padrão do `SsTabBar`). Teste que reproduz (falha na v0.25.0):
"rótulo da aba usa a fonte do tema" em `flutter/test/ss_nav_bar_test.dart`. Conferido no Flutter 3.44 e 3.47.9. Só Flutter;
o web não muda.

**Como cada produto adota:** subir a tag; nada de código. Apps com `SsNavBar` na v0.25.0 (minhas-vendas-app, meu-gestor-app)
devem subir; conferir uma captura da barra com o rótulo na Manrope.

**Padrões que mudaram.** Nenhum (volta ao desenho pretendido na v0.25.0).

## v0.25.0: rodada 5 da auditoria de UX (grupo recolhível no celular e a barra de abas do app)

Três achados de peça genérica: o grupo recolhível que alargava a página no celular (minhas-vendas, onda 2: Configurações ›
Vendas e preços em 390 px) e a barra de abas do app (meu-gestor-app: a aba ativa sem rótulo; o círculo dela sumindo no
escuro). Testes que reproduzem cada achado (falham na v0.24.0): `rails/sample/test/components/v25_web_test.rb` e
`flutter/test/v25_test.dart`. Catálogo: `flutter/test/catalogo_v25.dart` (estados e comportamentos novos em `ss-nav-bar` e
`ss-collapsible`) e a seção `ss-collapsible-v25` em `rails/catalogo/index.html` (`rails/sample/script/catalogo_v025.rb`).
CSS em `v25_web.css`; conferido no Chromium em 390 e 1440 (claro e escuro) e no Flutter 3.44 e 3.47.9.

| Achado | Rails / CSS | Flutter |
|---|---|---|
| Título do grupo recolhível não quebra e alarga a página (735 px num celular de 390) | `CollapsibleComponent`: o `.ss-collapse-title` quebra linha (até 2, depois reticências; `overflow-wrap: anywhere`) com o texto inteiro no `title=`; `.ss-collapse` com `min-width: 0; max-width: 100%` (cabe no pai mesmo como item de grid/flex); seta, contagem e selo não encolhem | `SsCollapsible`: título em até 2 linhas (era 1), o mesmo do web |
| A aba ativa da barra vira só ícone (sem "Hoje") | — (o web não tem barra de abas embaixo) | `SsNavBar`: **todas as abas mostram o rótulo**; o da aba atual fica no lugar dela, embaixo do círculo, na tinta da marca (`accentText`, negrito); só o ícone dela sai da barra (está no círculo). Leitor de tela: "Hoje, aba 1 de 4", selecionada, agora **com a ação de tocar** no nó da aba (o `excludeSemantics` tirava a do `InkResponse`) |
| O círculo da aba ativa (surface sobre surface) quase some no escuro | — | `SsNavBar`: anel de 2 px (`SsNavBar.ringWidth`) na `SsNavBar.ringColor(c)` = `c.inkFor(c.accent)` (≥ 4,5:1 sobre a barra e a página em todas as 30 paletas, claro, escuro e OLED; 7:1 no alto contraste; o mínimo de borda é 3:1) e, no escuro/OLED, miolo em `field` (um degrau acima da barra). De quebra: com contagem (`badge:`) na aba atual, o ícone do círculo ficava preso no canto de cima; agora fica no centro |

**Como cada produto adota** (subir a tag; nada de código obrigatório):

- **minhas-vendas (web):** Configurações › Vendas e preços ("Avançado: kit, margem e vencimento") deixa de alargar a página
  em 390 px só com a tag. Conferir em 390 e 1440 as telas com `CollapsibleComponent`.
- **meu-gestor-app:** a barra de abas mostra "Hoje" na aba ativa e o círculo aparece no escuro/OLED só com a tag. Teste de
  widget do produto que procurava o rótulo da aba atual com `findsNothing` (ou que contava `find.text('Hoje')`) passa a achá-lo.
- **Outros apps com `SsNavBar`** (meu-financeiro, meu-personal, meu-cultivo, minhas-compras, minhas-viagens, minhas-vendas-app):
  recebem o rótulo da aba ativa, o anel e o ícone centrado ao subir a tag; conferir a barra em claro, escuro e OLED.
- **Outros webs com `CollapsibleComponent`:** o título passa a quebrar em vez de cortar numa linha.

**Padrões que mudaram.**

- **`SsNavBar`**: a aba atual mostra o rótulo (antes o lugar dela na barra ficava vazio) e o círculo ganha anel na cor da
  marca em todo tema (no claro também: o anel substitui a separação que só a sombra fazia); no escuro o miolo do círculo é
  `field` em vez de `surface`. Cada aba no leitor de tela agora tem a ação de tocar.
- **`SsCollapsible` / `CollapsibleComponent`**: título em até 2 linhas (antes 1 linha com reticências; no web o nowrap
  podia alargar a página).

## v0.24.0: o que a auditoria de UX de novembro achou nas peças genéricas (minhas-vendas e meu-gestor)

Os achados marcados como componentes-ui nos relatórios `minhas-vendas-workspace/docs/auditoria-ux-2026-11/RELATORIO.md`
(C01–C04) e `meu-gestor-workspace/docs/auditoria-ux-2026-11/RELATORIO.md` (B05, B06, B07, B10, B13, B16, B18, U07, U08, U14).
Quase tudo é aditivo; o que muda desenho padrão está em "Padrões que mudaram". Testes que reproduzem cada achado (falham na
v0.23.6): `rails/sample/test/components/v24_web_test.rb` e `flutter/test/v24_test.dart`. Vitrine Rails "Auditoria de UX (v0.24)"
(`?empresas=1|2` mostra a troca de empresa). Catálogo: `flutter/test/catalogo_v24.dart` (`ss-ai-insight-card` novo e estados/
comportamentos em `ss-data-table`, `ss-button`, `ss-fab`, `ss-choice-field`, `ss-menu`) e as seções `ss-data-table-compact`,
`ss-actions-v24`, `ss-settings-v24`, `ss-shell-tenant` e `ss-ai-card-v24` em `rails/catalogo/index.html`
(`rails/sample/script/catalogo_v024.rb`). CSS em `v24_web.css`; conferido no Chromium (390 com toque, 1440 e 1536).

| Achado | Rails / CSS | Flutter |
|---|---|---|
| C01 lista no celular vira cartões enormes | `DataTableComponent(mobile: :compact)` + `t.column(..., mobile: :title \| :value \| :meta \| :badge \| :hide)`: abaixo de 640 px, uma linha de lista em duas linhas (título e valor em cima; metas com `·` e o selo embaixo). Sem papel: 1ª coluna = título, 1ª de dinheiro = valor, resto = meta; ações no fim, seleção/expansão antes do título; o total vira "Total ……… valor". `stack: false` vence | `SsDataTable(mobile: SsDataTableMobile.compact)` + `SsDataColumn(mobile: SsDataSlot.title \| value \| meta \| badge \| hide)` (sem papel: 1ª = título, 1ª `numeric` = valor) |
| C02/U14 seletor de empresa com uma empresa só; nome cortado seco | `AppShellComponent`: menu de troca só com 2+ empresas; com uma, o nome parado (`.ss-shell-tenant.is-single`, sem seta nem menu); `single_tenant: false` esconde. Nome em `.ss-shell-tenant-name` com reticências e o nome inteiro no `title=` | — (o app não tem a moldura do web) |
| C04/E02/B07 Configurações numa página com vários Salvar | `SettingsLayoutComponent`: `s.with_section(..., form: { model:, url:, method: }, save_label:, save_always:)` faz da área um formulário (com `ss-validate`) com o próprio Salvar numa `StickyActionBarComponent` que só aparece quando aquela área muda (campos pelo `sec.form`); `href:` + `current:` fazem do menu a navegação entre áreas em páginas (sem scrollspy, só a atual aparece) | — (no app, Configurações é o `SsMenuView`) |
| C04/E02b/V02 `.ss-actions` flutua sobre o campo | `.ss-actions` vira faixa opaca de largura inteira (`grid-column: 1 / -1`), presa embaixo só dentro do próprio form; a página com barra fixa ganha `scroll-padding-bottom` e os campos `scroll-margin-bottom` (`--ss-bar-room`): o foco por Tab, o 1º campo com erro e a âncora param acima da barra | `SsStickyActionBar` já vai no `bottomNavigationBar:` (reserva o espaço); nada a mudar |
| B10 a busca rápida precisa de dois Esc | `ss-command`: **um Esc fecha**, com ou sem texto (o padrão de VS Code, GitHub, Linear e das paletas cmdk; antes o 1º Esc do `input type="search"` só limpava). Ao fechar, o foco volta a quem abriu (ou sai do campo) e os atalhos de uma tecla (`?`, `g p`) respondem de novo | — |
| B05/B06 Pergunte à IA transborda; tabela da resposta cortada | `.ss-chat-empty` não passa da largura do painel (perguntas de exemplo quebram linha); `.ss-bubble` com tabela ocupa a largura e a tabela (`DataTableComponent` ou `<table>` solta) rola de lado dentro dela, sem partir palavra | — |
| U07 toques de 32 px no celular | Só com `@media (pointer: coarse)`: `.ss-btn-sm`, `.ss-tab`, `.ss-subnav a`, `.ss-settings-nav a`, paginação e itens da troca de empresa com `min-height: var(--ss-target)` (44; 48 no confortável); `.ss-icon-btn`, `.ss-dt-toggle` e `.ss-shell-collapse` ganham área de toque invisível de 44 sem mudar o desenho. Busca da barra de cima com `aria-label`; link da marca com o nome | já era 48 (`SsTapTarget`) |
| B13 balão "Preencha este campo" ao passar o mouse | Causa: o Chrome mostra a mensagem de validação como dica do campo inválido enquanto o form valida sozinho. `ss_form_with(validate: :ss)` (padrão) liga o Stimulus `ss-validate`: põe `novalidate` no form (pelo JS: sem JS fica a validação do navegador), confere ao sair do campo e ao enviar, mostra a mensagem em `.ss-field-error` (cria se o campo não tinha), foca o 1º errado e para o envio; `formnovalidate` envia sem conferir. `validate: :native` deixa como era | — |
| U08/U12 botão flutuante cobre o conteúdo | Página com `.ss-fab`/`.ss-speed-dial` ganha `scroll-padding-bottom` (o foco não para embaixo dele) e, fora da moldura, folga no fim do `<body>` (na moldura ela já vinha no `.ss-shell-main`) | `SsFab.clearance(context)` e `safeListPadding(context, fab: true)`: a folga do botão no fim da lista |
| B16 IA trava a tela | `AiInsightCardComponent(thinking: true, cancel: { label:, url:, method: } \| { label:, data: })` e `thinking_hint:` ("Pode continuar usando a tela."; `""` tira) | **novo** `SsAiInsightCard` (par do componente web): selo IA, `confidence`, `whenText`, `title`, `text`/`child`, `sources`, `onApply`/`onDismiss` e `thinking` com a espera dentro do cartão, segundos depois de `showElapsedAfter` (5 s) e `onCancel`. Textos `SsStrings.aiBadge`, `aiThinking`, `aiThinkingHint`, `aiApply`, `aiDismiss`, `aiSources`, `aiConfidence` |
| B16 "Explicar com IA" sem nó próprio | — | `SsButton` é nó próprio de acessibilidade (`Semantics(container:, button:, enabled:)`) |
| B18 teclado reabre sozinho | — | `SsMenuView`: tocar fora da busca solta o foco dela, e abrir um item (`SsMenuCard`/`SsMenuRow`) solta o foco antes; `SsChoiceField`, `SsDateField`/`SsDateTimeField` e `SsTimeField` soltam o foco antes de abrir a folha (fechar não reabre o teclado) |

**Como cada produto adota** (subir a tag; o resto é opcional e por tela):

- **minhas-vendas (web):** listas de Pedidos, Produtos, Caixas, Contas… com `mobile: :compact` e o papel de cada coluna (C01/U01);
  Configurações em áreas com `SettingsLayoutComponent(form:)` ou `href:` (E02, C04); `.ss-actions` e o seletor de empresa
  passam a valer sozinhos ao subir a tag (E02b, V02, C02). Conferir as telas com `.ss-actions` (Configurações, Novo pedido,
  Novo produto) em 390 e 1440.
- **meu-gestor (web):** Configurações (Regras, Precificação) com uma área por formulário (`form:`) ou em páginas (B07);
  o Pergunte à IA, a busca rápida e a troca de empresa melhoram só com a tag (B05, B06, B10, U14); alvos de 44 no celular
  e a validação sem balão também (U07, B13). Quem usava `form_with` cru continua com o balão: troque por `ss_form_with`.
- **meu-gestor-app:** trocar o `AiThinking` local da Sugestão de compra e da Revisão de preços pelo `SsAiInsightCard(thinking:,
  onCancel:)` e o `explainWithAiButton` (Semantics à mão) por `SsButton`; tirar os `leave(...)`/`unfocus()` do `more_screen.dart`
  e os `Listener(onPointerDown: unfocus)` do `dynamic_form.dart`/`new_card_screen.dart` (o pacote faz); listas com FAB com
  `safeListPadding(context, fab: true)` (U12).
- **Outros produtos:** recebem o `.ss-actions` novo, o seletor de empresa, o alvo de toque, o Esc da paleta, o chat e a
  validação do `ss_form_with` ao subir a tag; `mobile: :compact` e `SsAiInsightCard` quando quiserem.

**Padrões que mudaram.**

- **`.ss-actions`**: de pílula translúcida do tamanho dos botões (`width: fit-content`, `backdrop-filter`) para faixa opaca
  (`--surface`) de largura inteira, `grid-column: 1 / -1`, presa a `0,75 rem` do fim. Quem punha `md:col-span-*` na barra
  continua igual (a faixa já ocupa a linha).
- **`ss_form_with`** liga o `ss-validate` (o form fica `novalidate` pelo JS): sem o balão nativo no envio nem a dica ao passar o
  mouse; a mensagem aparece embaixo do campo. `validate: :native` volta ao de antes.
- **`AppShellComponent`** com uma empresa: o nome parado no lugar do `<details>` com um item só.
- **`AiInsightCardComponent(thinking: true)`** ganha a linha "Pode continuar usando a tela." (`thinking_hint: ""` tira).
- **No celular (`pointer: coarse`)**, `.ss-btn-sm`, abas (`.ss-tab`, `.ss-subnav a`, `.ss-settings-nav a`) e a paginação da
  tabela ficam com 44 px de altura (eram 32–36). No computador, nada.
- **Paleta de comandos**: o 1º Esc fecha (antes limpava o texto).
- **Flutter**: `SsButton` vira nó próprio no leitor de tela (teste de produto que procurava o rótulo do botão junto com o texto
  do cartão precisa olhar o botão sozinho); `SsChoiceField`/`SsChoiceField`/`SsTimeField` e o `SsMenuView` soltam o foco do
  campo de texto ao abrir a folha ou o item.

## v0.23.5: área segura do celular (`viewport-fit=cover`)

Com `<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">` (PWA instalada no
iPhone/Android, tela cheia), a página vai até as bordas e o `env(safe-area-inset-*)` passa a valer. A moldura
(`.ss-shell-top`, `.ss-shell-content`, a gaveta `.ss-shell-side`), os toasts, a barra de seleção, a barra fixa e as
gavetas (`.ss-drawer`, `dialog.ss-drawer-panel`) agora respeitam o entalhe, a ilha e a barra de gestos
(`safe_area_web.css`). Sem `viewport-fit=cover` ou fora do celular o `env()` é 0 e nada muda. O `.ss-fab`,
o `.ss-speed-dial` e a `.ss-sheet` já respeitavam. No Flutter é o `SafeArea` de sempre (nada novo).

## v0.23.4: campos que aparecem conforme a escolha (`ss-reveal`)

Achado na migração do minha-automacao web (formulário do card do painel: os campos de cada tipo e de cada ação de
gesto apareciam por um `<style>` gerado na view). Teste em `rails/sample/test/components/v23_4_web_test.rb`.

- **Stimulus `ss-reveal`**: `data-controller="ss-reveal"` no contêiner, o `<select>` com `data-ss-reveal-target="source"` e
  `data-action="change->ss-reveal#update"`, e cada item com `data-ss-reveal-for="tipo1 tipo2"`: aparece quando o valor
  escolhido está na lista, some (`hidden`, mesmo com `display` próprio) nos outros. Um `ss-reveal` dentro de outro não se
  mistura (cada um cuida só dos seus itens). No Flutter isso é estado do widget (um `if` no `build`).

**Padrões que mudaram.** Nenhum.

## v0.23.3: abas no seletor segmentado e o botão sem desenho que não atropela

Achado na migração do minha-automacao web. Testes em `rails/sample/test/components/v23_3_web_test.rb`.

- **`Ss::SegmentedComponent(role:)`** troca o `role="group"` (ex. `"tablist"`) e o `role:` do item vai nele (`"tab"`, com
  `aria: { selected: }`): abas leves com a semântica certa (andares de uma planta).
- **`.ss-btn-bare`** passa a valer só por `:where(...)` (especificidade zero): quando o botão também tem outra classe
  (`.ss-checklist-x`, uma classe do produto), ela vence. Antes o bare passava por cima (largura toda, `display: block`).

**Padrões que mudaram.** Botão `variant: :bare` com outra classe agora fica com o desenho dessa classe.

## v0.23.2: o verificador do Flutter pega chamada com tipo record
- `conferirConformidade` passa a reprovar `showDialog<({String kind, String body})>(` e `showModalBottomSheet<(int, String)?>(`
  (o tipo record escapava da regra da v0.19.1). App que tinha esse caso escondido passa a acusar. Nada mais muda.
## v0.23.1: amostra de tema no formulário, opção de rádio desligada e o `form=` do botão

Achado na migração do minha-automacao web. Nada quebra. Catálogo: `ss-swatch-radio` (de `rails/sample/script/catalogo_v0231.rb`);
testes em `rails/sample/test/components/v23_1_web_test.rb`.

- **`f.ss_swatch_radio(method, value, label:, style:, size: :lg, block:, dots: 4, bar: true, checked:)`**: o `.ss-swatch` (galeria de
  temas da v0.14) com o rádio montado pela gem; com bloco, o conteúdo entra no lugar das bolinhas (a opção "Herdar").
- **`f.ss_radio_buttons`**: um 3º item na opção vai no input dela (`["Bluetooth", "ble", { disabled: true }]`).
- **`Ss::ButtonComponent(form: "id")`** num `<button>` sem `href` vira o atributo `form=` (antes sumia); o `form: {}` (hash)
  segue indo no `<form>` do `button_to`.

**Padrões que mudaram.** Nenhum.

## v0.23.0: relógio do pacote, seletor segmentado, chips de marcar, botão sem desenho, movimento, grade por tela e papel de parede

O que o minha-automacao (web e app) pedia para ficar 100% na gem, sem CSS próprio e sem `<button>`/`<input>` à mão.
Tudo aditivo; nada quebra. Catálogo: `flutter/test/catalogo_v23.dart` (`ss-time-picker`) e `rails/catalogo/index.html`
(`ss-segmented`, `ss-btn-bare`, `ss-chip-check`, `ss-anim`, `ss-span-grid`, `ss-wall`, de `rails/sample/script/catalogo_v023.rb`);
vitrine Rails "Painel e ilustração (v0.23)"; testes em `flutter/test/v23_test.dart` e `rails/sample/test/components/v23_web_test.rb`.
CSS em `v23_web.css`.

- **Flutter:** `showSsTimePicker(context, initialTime:, helpText:, confirmText:, cancelText:, initialEntryMode:, use24h: true)`,
  par do `showSsDatePicker` e no lugar do `showTimePicker` cru (o verificador já o reprovava). Texto novo `SsStrings.pickTime`
  ("Escolher hora" / "Pick a time" / "Elegir hora"). O `SsTimeField` e o chip de hora do `SsDateTimeField` passam a usá-lo.
- **`Ss::SegmentedComponent(items:, label:, scroll:)`** ↔ `SsSegmented`: o `.ss-seg` montado pela gem. Item com `href:` vira `<a>`
  (`aria-current`), sem ele `<button>` (`aria-pressed`; `type: :submit` com `name:`/`value:`). `aria-selected` também marca.
  `scroll: true` (`.ss-seg.is-scroll`): itens do tamanho do texto numa faixa que rola, o escolhido em `--surface` (abas leves).
- **`Ss::ButtonComponent(variant: :bare)`** ↔ `SsPressable`: `.ss-btn-bare`, botão sem desenho para conteúdo livre (card, amostra).
- **`f.ss_chip_check_box` / `f.ss_chip_radio_buttons`** ↔ `SsFilterChip`: o `.ss-chip` com o input dentro (desenho da v0.10.3).
- **Movimento (só web):** `.ss-anim-spin|breathe|float|twinkle|blink|dash|draw|ping|shimmer|from|to|shuttle|path|tick|blip`, reguladas
  por `--ss-anim-dur/-delay/-ease/-iter/-dir/-fill` e pelas próprias (`--ss-anim-float`, `-dash`, `-ping`, `-from`, `-to`); paradas
  com "menos movimento". Para ilustração e arte viva do produto sem `@keyframes` próprio.
- **Grade por tela (só web):** `.ss-span-grid` + `.ss-span` (`--ss-span-m/-t/-d`, celular/tablet/computador), `data-ss-screen` num
  ancestral força a tela, `.is-full`, `.ss-hide-mobile|tablet|desktop`, `data-tone` e `.ss-span-flags`.
- **Papel de parede (só web):** `.ss-wall` no `<body>` (`--ss-wall-img`, `--ss-wall`, `--ss-wall-blur`, `.is-dim` + `--ss-wall-dim`) e
  `.ss-wall-glass` (cards de vidro pelos tokens `--ss-card-*`).

**Padrões que mudaram.** O relógio do `SsTimeField`/`SsDateTimeField` ganha os textos do `SsStrings` e fica sempre em 24 h.

## v0.22.1: a barra fixa com `always: true` não some mais

Correção achada no meu-gestor web (Revisão de preços, "Enviar os marcados"): com `Ss::StickyActionBarComponent(always: true)`,
mudar um campo e voltar ao valor original escondia a barra, e não havia como enviar sem recarregar. A causa era o
Stimulus `ss-dirty`: o setter do "sujo" fazia `toggleAttribute("data-visible", on)` sem saber do `always`, então
qualquer volta ao estado inicial (e também Cancelar e o `submit`) tirava o `data-visible` que o `always` tinha posto.
Agora o componente passa `data-ss-dirty-always-value="true"` e o controller mostra a barra com `sujo || always`; o
"sujo" (`form[data-dirty]`) continua cuidando só do aviso ao sair. Sem `always`, nada muda: a barra aparece enquanto o
form difere do inicial (o form inteiro é comparado, então voltar um campo com outro ainda alterado mantém a barra) e
some quando volta tudo. Teste em `rails/sample/test/components/v22_1_web_test.rb`; catálogo: comportamento do
`ss-sticky-bar-v20`.

Flutter: nada a corrigir. O `SsStickyActionBar(visible:)` não guarda estado; quem decide é o app (padrão `true`).

**Padrões que mudaram.** `StickyActionBarComponent(always: true)` passa a ficar visível também depois de voltar ao
original, de Cancelar e de enviar (antes sumia). Quem contornou isso no produto (re-pondo `data-visible` por JS) pode tirar.

## v0.22.0: tela de entrada "Folhinha" e a fonte de exibição

A identidade nova das telas de entrada da suíte (proposta "Folhinha", aprovada em 13/11/2026): a folhinha de parede do
comércio com a data de hoje, o formulário do produto no bloco e a faixa do patrocinador na cor do produto. Tudo aditivo;
nada quebra. Catálogo: `flutter/test/catalogo_v22.dart` (`ss-auth-folhinha`) e `rails/catalogo/index.html` (seção
`ss-auth`, de `rails/sample/script/catalogo_v022.rb`); vitrine Rails "Entrada (v0.22)"; testes em `flutter/test/v22_test.dart`
e `rails/sample/test/components/v22_web_test.rb`. CSS em `v22_web.css`.

| Peça | Flutter | Rails / CSS | No lugar de |
|---|---|---|---|
| Tela de entrada | `SsAuthLayout.folhinha(product:, title:, subtitle:, tagline:, variant: SsAuthVariant.sheet \| wall \| pad, date:, note:, brand:, footer:, children:)` | `Ss::AuthLayoutComponent(product:, title:, subtitle:, tagline:, variant: :sheet \| :wall \| :pad, date:, note:, brand:, brand_href:, links:)` + bloco | layout de login próprio do produto (card centralizado, halos) |
| Fonte de exibição | `AppTheme.display(context, size:, weight: w800 \| w900, color:)` (Big Shoulders Display empacotada, OFL) | `--ss-font-display` + `ss_display_font_tag(preconnect:)` no `<head>` | `fontFamily:`/`font-family` solto no produto |
| "Parte da MinhaSuite" | `SsStrings.authPartOf(brand)` | `componentes_ui.auth.part_of` (+ `months`, `days`, `links_label`) | texto fixo |

- **As três variações:** `sheet` é a folha pendurada (data no alto, o bloco e a faixa do produto embaixo); `wall` é a
  parede (folhinha grande à esquerda e o formulário numa coluna à direita; abaixo de 840 px, empilha); `pad` é o bloco
  de destacar (faixa colada em cima, folha picotada e a de amanhã aparecendo por baixo).
- **O bloco é do produto,** montado com as peças de sempre: `ss_form_with` / `SsTextField`, `Ss::GoogleButtonComponent` /
  `SsGoogleButton`, `Ss::CalloutComponent` / `SsCallout` (senha errada, link enviado), `Ss::TextLinkComponent` /
  `SsLinkText`, `Ss::ButtonComponent` / `SsButton`. A tela serve para entrar, criar conta, esqueci a senha e "link enviado".
- **Só tokens:** folha = `--surface`/`c.surface`, parede = `--page`/`c.page`, faixa = `--accent-solid`/`c.accentSolid`,
  domingo = `--danger`/`c.danger`. A cor do produto entra pelo `--accent`/`SsBrand` como sempre.
- **Fonte:** o web carrega a Big Shoulders Display com `ss_display_font_tag` (sem ela, cai para a fonte do texto); o
  Flutter já traz os pesos 800 e 900 em `assets/google_fonts` (com `OFL-BigShouldersDisplay.txt`). Só para título curto e
  número grande; texto corrido continua na Manrope.
- **Acessibilidade:** na `wall`, a folhinha grande fica fora do leitor de tela (`aria-hidden` / `ExcludeSemantics`); o
  título do bloco é o `h1` / cabeçalho.
- **O construtor padrão do `SsAuthLayout` (halos e ícone) é o login padrão dos apps** (v1.120.0, minhasuite/issues#428):
  a folhinha e o cartaz ficam para o web e para quem já usa.

**Padrões que mudaram.** Nenhum.

## v0.21.0: acenos de estado da casa e brilho real da lâmpada

Pedido do minha-automacao ("beleza" dos painéis: ideias 16 e 18). Tudo aditivo; nada quebra. Catálogo:
`flutter/test/catalogo_v21.dart` (`ss-cue` novo; estado `brilho` no `ss-device-tile`) e `rails/catalogo/index.html`
(seções de `rails/sample/script/catalogo_v021.rb`: `ss-device-level-v21`, `ss-cue`); vitrine Rails "Casa (v0.21)";
testes em `flutter/test/v21_test.dart` e `rails/sample/test/components/v21_web_test.rb`. CSS em `v21_web.css`;
Stimulus novo `ss-cue`.

| Peça | Flutter | Rails / CSS | No lugar de |
|---|---|---|---|
| Aceno de mudança de estado | `SsCue(kind: SsCueKind.on \| open \| arrive, active:, color:, radius:, child:)` | `.ss-cue` + `data: ss_cue_data(kind: :on \| :open \| :arrive, active:, key:)` (Stimulus `ss-cue`) | animação de "ligou/abriu/chegou" no CSS ou no widget do produto |
| Brilho real no tile | `SsDeviceTile(level: 0..1)` (`intensity` = .35 a 1) | `Ss::DeviceTileComponent(level: 0..1)` → `.ss-device.has-level` + `--ss-level` | opacidade/filtro do produto em cima do `.ss-device` |

- **Regra dos acenos:** tocam **uma vez** (620 ms) quando o estado vira ativo; nunca na primeira pintura (abrir a tela
  não acena tudo) nem ao desligar. `on`: pulo .94 → 1 pela mola (`--ss-bounce`/`SsMotion.bounce`) e halo na cor
  (`--tone`/`color:`, a cor real da lâmpada); `open`: gira ~28° pela borda esquerda (porta) e volta; `arrive`: sobe
  8 px e assenta. No web, `key:` guarda o estado entre trocas do HTML (Turbo Frame/Stream refaz o elemento); sem
  `key`, só a troca do atributo no mesmo elemento acena. "Menos movimento" (`prefers-reduced-motion` /
  `MediaQuery.disableAnimations`) desliga. Não mexe no layout.
- **Brilho:** ligado, a tinta do fundo, a borda, o degradê e o halo do ícone vão de 35% (`level` 0) a 100% (`level` 1);
  sem `level`, igual a antes.

**Padrões que mudaram.** Nenhum.

## v0.20.2: projeção tracejada no gráfico de barras

O que o fluxo do mês do meu-financeiro perdeu ao sair do Chart.js: a linha **tracejada** do saldo projetado, de hoje
até o fim do mês, por cima das barras e da linha do saldo acumulado. Tudo aditivo (sem `projection:` nada muda).
Catálogo: estado `projecao` do `ss-bar-chart` (`flutter/test/catalogo_v15.dart`) e `ss-barc-proj` em
`rails/catalogo/index.html` (seção de `rails/sample/script/catalogo_v020_projecao.rb`); testes em
`flutter/test/v15_test.dart` e `rails/sample/test/components/projecao_web_test.rb`.

| Peça | Flutter | Rails / CSS | No lugar de |
|---|---|---|---|
| Linha projetada | `SsBarChart(projection: SsSeries(...), projectionFrom: hoje)` | `Ss::BarChartComponent(projection: { name:, values:, tone:/color: }, projection_from: hoje)` · `.ss-barc-proj`, `.ss-barc-dot.is-proj`, `.ss-barc-legend li.is-dashed` | segunda linha de Chart.js/`fl_chart`, ou a projeção desenhada como série comum |

- **Desenho:** traço 6/6 (Rails) ou 6/5 (Flutter), largura igual à da linha, sem pontos, com um ponto só no fim. Cor: a
  da projeção ou, sem ela, a da `line` (o traço é o que diferencia). Aparece com um esmaecer depois das barras (nada com
  "reduzir movimento").
- **Onde começa:** `projection_from:`/`projectionFrom:` ignora os valores antes do índice (a lista pode vir inteira).
  No Rails, `nil` num valor também é "sem ponto". Para a linha real **parar** onde a projeção começa, passe `nil` depois
  de hoje (Rails) ou só os valores até hoje (Flutter: a lista da `line` mais curta).
- **Legenda, dica e leitor de tela:** entra na legenda com um traço tracejado; na dica do grupo (`<title>`) e no balão
  do Flutter quando o grupo tem ponto; na tabela para leitor de tela (coluna própria, "—" onde não há ponto) e no
  resumo do `Semantics` do Flutter ("Projeção R$ …"). A faixa do eixo inclui a projeção.

```ruby
render Ss::BarChartComponent.new(title: "Fluxo do mês", labels: dias, series: [...],
  line: { name: "Saldo acumulado", values: real_ate_hoje_e_nil_depois, tone: :accent },
  projection: { name: "Projeção", values: projetado }, projection_from: Date.current.day - 1)
```
```dart
SsBarChart(labels: dias, series: [...], line: SsSeries(realAteHoje, name: 'Saldo'),
    projection: SsSeries(projetado, name: 'Projeção'), projectionFrom: hoje)
```

**Padrões que mudaram.** Nenhum.

## v0.20.1: botão sem `expand` do tamanho do texto

Correção do Flutter achada pelo meu-gestor-app: `SsButton(expand: false)` (e os construtores que já nascem sem `expand`)
dentro de `Wrap`, `Align` ou `Row` sem limite esticava até a largura toda, porque o `Center` interno não tinha
`widthFactor`. Agora fica do tamanho do conteúdo. Quem envolveu o botão em `IntrinsicWidth` para contornar pode tirar.

**Padrões que mudaram.** Botão sem `expand` num pai sem limite de largura deixa de ocupar a linha inteira. Nada no Rails.

## v0.20.0: tabela com coluna parada, linha-link e total, máscara, rádio, rótulo escondido, barra com resumo, linhas repetíveis, ação ao lado da busca, palco de nós, termos e o que mais o minhas-vendas e o meu-gestor pediram

O que o minhas-vendas (web e app) e o meu-gestor (web e app) acharam ao migrar para 100% de componentização. Tudo
aditivo (parâmetro novo opcional; a API não quebra). Catálogo: `flutter/test/catalogo_v20.dart` (`ss-radio-group`,
`ss-sticky-action-bar`, `ss-repeater`, `ss-link-text`, `ss-terms-notice`, `ss-editable-value` novos; estados `mascara`
no `ss-text-field`, `ghost-perigo` no `ss-button`, `tons` no `ss-list-item`, `tom` no `ss-kpi-card`, `total` e
`coluna-parada` no `ss-data-table`, `acao` no `ss-picker`, `contagem` no `ss-nav-bar`) e `rails/catalogo/index.html`
(seções de `rails/sample/script/catalogo_v020.rb`: `ss-data-table-v20`, `ss-form-v20`, `ss-button-v20`, `ss-list-item`,
`ss-kpi-tone-v20`, `ss-sticky-bar-v20`, `ss-repeater`, `ss-search-action-v20`, `ss-link-v20`, `ss-editable-value`,
`ss-node-canvas`); vitrine Rails "Vendas e gestor (v0.20)" (grupo Tela); testes em `flutter/test/v20_test.dart` e
`rails/sample/test/components/v20_web_test.rb`. CSS em `v20_web.css`; Stimulus novos `ss-mask` e `ss-repeater`.

| Peça | Flutter | Rails / CSS | No lugar de |
|---|---|---|---|
| Rótulo só para o leitor de tela | `SsTextField(hideLabel: true)`, `SsRadioGroup(hideLabel:)` | `hide_label: true` em todo `f.ss_*` (texto, select, rádio, caixa) → `.ss-sr` | rótulo apagado com CSS do produto, `<label class="sr-only">` à mão |
| Máscara brasileira | `SsTextField(mask: SsMask.document \| SsMask.phone \| SsMask.cep)`; `SsMask` é um `TextInputFormatter` com `format`/`unmask`/`maxLength`/`keyboardType` | `f.ss_text_field(mask: :document \| :phone \| :cep)` (também no `ss_telephone_field`) + Stimulus `ss-mask` (`inputmode`, `autocomplete`, `maxlength`) | máscara JS do produto, `mask_controller.js`, formatador próprio no app |
| Rádio marcado sem model | `SsRadioGroup<T>(label:, value:, options: {valor: texto}, onChanged:, inline: true, validator:, helperText:)` (novo; `Radio` é reprovado no verificador) | `f.ss_radio_buttons(:tipo, opções, checked: "pj")` | `radio_button_tag` à mão, `Radio`/`RadioListTile` |
| Caixa com id próprio | — | `f.ss_check_box(:ativo, id: "ativo-3")`: o `for=` do rótulo agora usa o `id:` (antes ia no `field_id`, **correção**) | rótulo que não marcava a caixa |
| Botão discreto de perigo | `SsButton.ghost(label:, tone: SsTone.danger)` ou `SsButton(variant: SsButtonVariant.ghost, tone:)` | `Ss::ButtonComponent(variant: :ghost, tone: :danger)` (e `:outline`) → `.ss-btn-ghost.is-danger` (o `is-danger` já saía; faltava o CSS) | ghost com cor do produto |
| Lista de arrastar fora do kanban | `SsReorderableList` (já existia, v0.10.2) | `Ss::SortableListComponent` + `ss-sortable` (já existia; `.ss-sortable-item.is-dragging`) | — (já cobre; ver "O que já existia") |
| Linha apagada | `SsListItem(dimmed:)` (já existia) e `SsDataRow(dimmed: true)` (novo) | `.is-dimmed` no `.ss-item`, `tr` da `.ss-table`, `.ss-sortable-item`, `.ss-kanban-card`, `.ss-row`; `Ss::ListItemComponent(dimmed:)`; na tabela, `row_attrs: ->(r) { { class: ("is-dimmed" if r.inativo?) } }` | `opacity-50` do Tailwind solto |
| Item de lista | `SsListItem` (já existia) + `subtitleTone:`, `valueTone:` (`SsTone`) | `Ss::ListItemComponent(title:, subtitle:, subtitle_tone:, value:, value_caption:, value_tone:, icon:, tone:, href:, dimmed:, money:)` (novo; o `.ss-item` como componente) + bloco no fim · `.ss-item-sub[data-tone]`, `.ss-item-value[data-tone]` | `.ss-item` montado à mão, `text-danger` no subtítulo |
| Valor do indicador em tom | `SsKpiCard(valueTone: SsTone.danger)` | `Ss::KpiCardComponent(value_tone: :danger \| :success \| :warning \| :accent)` → `.ss-kpi-card-value[data-tone]` | `valueColor` à mão, classe de cor no valor |
| Sobrelinha no cabeçalho do card | `SsCardHeader(eyebrow:, eyebrowTone:)` | `Ss::CardHeaderComponent(eyebrow:, eyebrow_tone:)` → `.ss-card-eyebrow` | `Text(kind.toUpperCase(), style: ...)` em cima do título |
| Barra fixa com resumo | `SsStickyActionBar(summary: Widget, message:, actions: [...], visible:)` (novo; fio no topo, superfície, área segura, densidade, desce e some com `visible: false`) | `Ss::StickyActionBarComponent` + slot `with_summary { … }` (no lugar da mensagem, região viva) · `.ss-sticky-bar-summary` | barra de baixo montada com `Container`, `.ss-sticky-bar-msg` com HTML |
| Tabela: 1ª coluna parada | `SsDataTable(stickyFirstColumn: true, minColumnWidth: 120)` (rola de lado só quando as colunas não cabem) | `t.column(:cliente, "Cliente", sticky: true)` (só a 1ª coluna de dados) → `th/td.is-sticky` | `position: sticky` no CSS do produto |
| Tabela: cabeçalho com HTML | `SsDataColumn(label, header: Widget)` (o `label` segue no leitor e nos cartões) | `t.column(..., header: "<b>…</b>".html_safe)` (o `label` segue no celular e na escolha de colunas) | `<th>` à mão |
| Tabela: linha clicável | `SsDataRow(cells, onTap:)` (já existia) | `Ss::DataTableComponent(row_href: ->(row) { pedido_path(row) })` → `tr.is-link[data-href][tabindex=0]` + `ss-table#go` (clique fora de `a`, `button`, campo, `summary`, `details`, `label`, `[role=button]`, `[data-ss-table-no-link]` e sem texto selecionado; Enter com o foco na linha; Ctrl/⌘ ou o botão do meio abrem em outra aba; Turbo quando houver) | `onclick` na `<tr>`, controller `row_link` do produto |
| Tabela: total | `SsDataTable(footer: [Text('Total'), Text('R\$ 15,00'), ...])` (uma célula por coluna; no celular, bloco no fim) | `t.total(:valor, ss_amount(...))` ou `t.total(:valor) { \|rows\| ... }` (a 1ª coluna sem total recebe "Total"; `t.total(:cliente, "Geral")` troca) e `t.footer { \|rows\| ... }` (célula única) → `<tfoot>` | `<tfoot>` à mão abaixo da tabela, linha de total como linha de dado |
| Tabela sem card | `SsDataTable(flat: true)` | `Ss::DataTableComponent(flat: true)` → `.ss-dt.is-flat` (sem `.ss-card` no rolo) | card dentro de card |
| Ação ao lado da busca | `showSsPicker(actions: [SsPickerAction(icon:, tooltip:, onPressed: (ctx) => ...)])`: devolve um item para fechar com ele, ou nulo para continuar aberto | `Ss::CommandPaletteComponent` e `Ss::ComboboxComponent` com `with_action { … }` (vários) → `.ss-command-bar`/`.ss-command-actions`, `.ss-combobox-row`/`.ss-combobox-actions`; `data-action="ss-command#close"` fecha a paleta | ícone de leitor posicionado à mão sobre a busca |
| Linhas repetíveis | `SsRepeater(itemCount:, itemBuilder:, onAdd:, onRemove:, minItems:, addLabel:, removeLabel:)` | `Ss::RepeaterComponent(add_label:, remove_label:, min:, placeholder: "NEW_RECORD", label:)` com `r.row { … }` e `r.with_template { … }` + Stimulus `ss-repeater` (clona o `<template>` trocando o marcador; linha salva ganha `_destroy=1` e some; eventos `ss-repeater:add/remove`) | `nested_form_controller.js`, lista + botão montados no app |
| Valor fora do "esconder valores" | `SsPrivacyScope(hidden: false, child: ...)` (já funcionava: o escopo mais perto vale) | `data-ss-privacy="off"` num contêiner: nada lá dentro borra | `filter: none` no CSS do produto |
| Item externo no menu | — | `AppShellComponent` item `{ label:, href:, external: true }` → `target=_blank rel=noopener`, ícone de saída (`.ss-shell-ext`) e "(abre em outra aba)" para o leitor | link externo à mão fora da moldura |
| Contagem na aba de baixo | `SsNavItem(icon, label, badge: 3)` (0 some, > 99 vira "99+"; lido "Cards: 3 novas, aba 2 de 4") | `badge:` do item do `AppShellComponent` (já existia) | `Badge` do Material em volta do ícone |
| Link no meio do texto | `SsLinkText(['Li os ', SsTextLink('termos', onTap: ..., external: true), '.'])` (os reconhecedores são do widget) | `Ss::TextLinkComponent(label:, href:, external:)` → `a.ss-link` | `WidgetSpan` + `SsPressable`, `<a>` com classe de cor |
| Aviso de termos | `SsTermsNotice(termsUrl:, privacyUrl:, onOpen: (url) => ..., text:)` | `Ss::TermsNoticeComponent(terms_url:, privacy_url:, text:, align:)` → `.ss-terms-notice` | a frase "Ao criar a conta você concorda…" montada no login |
| Valor editável ao toque | `SsEditableValue(label:, value:, onEdit:, mono: true, editLabel:, alignment:)` | `Ss::EditableValueComponent(label:, value:, href:, mono:, edit_label:, align:)` (sem `href`, `<button>` com o `data-action` do app) → `.ss-editable-value` | `InkWell` com rótulo/valor/"editar" no app |
| Editor de nós (fluxograma) | — (só web; o app do gestor não edita fluxo) | `Ss::NodeCanvasComponent(label:, height:, grid: true, readonly:, node_delete: true, sketch:)` + bloco por cima · `.ss-node-canvas` (pele do Drawflow: grade, `.drawflow-node`, portas, `.is-branch`/`.is-condition` com saída 1 verde e 2 vermelha, `.connection.is-yes/.is-no`, `.ss-node-label`, `.drawflow-delete`, `.selected`, `.is-changed`, `.is-refused`/`.is-flash`, `.is-sketch`) e `.ss-node` (caixa padrão do bloco) | o CSS do Drawflow no `application.css` do meu-gestor |
| Entrar com o Google (GIS) | `SsGoogleButton` (já cobre) | `Ss::GoogleButtonComponent(mode: :gis, client_id:, login_uri: \| callback:, theme:, text:, width:, locale:, one_tap:, script:)` → `g_id_onload` + `g_id_signin` com os `data-*` do Google, pílula centrada (`.ss-google-gis`) | `<div id="g_id_onload">` à mão |

**Palco de nós no meu-gestor.** O CSS das linhas ~9–34 do `application.css` sai inteiro. No markup:
`render(Ss::NodeCanvasComponent.new(label: "Desenho do fluxo", sketch: true, node_delete: false, data: { canvas_target: "stage" }))`
(o palco já nasce com `parent-drawflow` na frente; o `canvas_controller.js` pode parar de prefixar a classe). Troque
`is-condition` por `is-branch` quando quiser (os dois valem), `[data-node]` não precisa de classe (os estados valem para o
filho do `.drawflow_content_node`), o rótulo da seta vira `<text class="ss-node-label">` no lugar das utilidades
`fill-muted stroke-surface …`, e `mg-glow`/`mg-shake` viram os `ss-node-glow`/`ss-node-shake` da gem (`.is-changed`,
`.is-refused`, `.is-flash` iguais).

**Máscara.** CPF `000.000.000-00` até 11 caracteres; com 12 ou mais, ou com letra, CNPJ `00.000.000/0000-00` (o CNPJ
alfanumérico entra: letras em maiúscula nas 12 primeiras posições, dígitos nas 2 últimas). Telefone `(00) 0000-0000`
e, com 11 dígitos, `(00) 00000-0000`. CEP `00000-000`. O valor vai formatado; tire a pontuação no servidor (ou
`SsMask.document.unmask(texto)` no app). O teclado é numérico; para digitar letra do CNPJ alfanumérico no celular passe
`keyboardType: TextInputType.text` (app) ou `inputmode: "text"` (web).

**O que já existia (use assim).**

- Lista de arrastar fora do kanban: `Ss::SortableListComponent.new(url:, label:) { |l| l.with_item(id:, title:) { … } }`
  com o Stimulus `ss-sortable` (alça, ↑/↓, `.is-dragging`, PATCH `{ ids: [...] }`) ↔ `SsReorderableList` (v0.10.2).
- Linha clicável no app: `SsDataRow(cells, onTap: () => ...)`.
- Linha apagada no app: `SsListItem(dimmed: true)`.
- Privacidade desligada num trecho do app: `SsPrivacyScope(hidden: false, child: ...)` dentro do escopo do app.
- Contagem no menu do web: `badge:` do item do `Ss::AppShellComponent`.
- Login Google no app: `SsGoogleButton`.

**O que ficou de fora.** `SsNodeCanvas` no Flutter: o app do meu-gestor não tem editor de fluxo (só o web desenha);
nasce quando um app precisar. `Ss::NavBarComponent` no web: a navegação de baixo do web é a do `AppShellComponent`
(que já tem `badge:`). Coluna parada além da 1ª (ou com `selectable:`/expansão na frente): a caixa e a seta rolam.

**Textos novos (pt, en, es):** Flutter `SsStrings.addRow`, `removeRow`, `editValue`, `termsNotice`, `termsOfUse`,
`privacyPolicy`, `opensExternal`; Rails `componentes_ui.app_shell.external`, `data_table.total`, `node_canvas.label`,
`repeater.add/remove/added/removed`, `terms_notice.text/terms/privacy`.

**Padrões que mudaram.** Nenhum desenho existente mudou. Correção: `f.ss_check_box(id:)` passa a ligar o rótulo ao
`id:` dado (antes o `for=` apontava para o id padrão e o clique no texto não marcava a caixa). O `ss-command` ganhou a
ação `close`. `Ss::GoogleButtonComponent` aceita `href:` nulo só com `mode: :gis` (sem `href:` no modo padrão, avisa).

## v0.19.2: herói com conteúdo livre, botão sobre o gradiente, faixa e contorno no card, monograma, foto escolhida, selo sólido, passos, ponto, recado, palco e indicador de página

As últimas caixas genéricas que o minhas-compras-app e o minhas-viagens-app ainda desenhavam à mão (o verificador
já dava 0 nos dois; estas eram peça genérica reinventada, a seção (c) das tabelas de classificação dos dois apps). Tudo
aditivo (parâmetro novo opcional; a API não quebra). Catálogo: `flutter/test/catalogo_v192.dart` (`ss-monogram`,
`ss-dot`, `ss-quote`, `ss-illustration-stage`, `ss-page-dots` novos; estados `livre`/`toque` no `ss-hero`,
`sobre-gradiente` no `ss-button`, `faixa`/`contorno` no `ss-card`, `solido` no `ss-badge`, `destino` no
`ss-photo-card`, `passos` no `ss-prose`, `ponto` no `ss-section`, `escuro` no `ss-glass`, `estado` no
`ss-deal-badge`) e `rails/catalogo/index.html` (`ss-card-v192`, `ss-button-v192`, `ss-badge-v192`, `ss-steps-v192`,
`ss-dot-v192`, `ss-quote-v192`, `ss-glass-v192`, `ss-photo-v192`); testes em `flutter/test/v192_test.dart`,
`rails/test/helpers_test.rb` e `rails/sample/test/components/v19_2_web_test.rb`. CSS em `v19_2_web.css`.

| Peça | Flutter | Rails / CSS | No lugar de |
|---|---|---|---|
| Herói com conteúdo livre | `SsHeroCard.custom(child:, background:, padding:, radius:, shadow: true, onTap:, semanticLabel:)`: gradiente da marca na diagonal (`brandFrom → brandTo → brandDeep`), texto e ícone já claros, `background` atrás do conteúdo (desenho com `Positioned`), recortado pelo raio | `.ss-hero` com qualquer conteúdo (já existia) | viagens `today_screen.dart:227` ("Para onde vamos?"), `auth/auth_hero.dart:17` (login, `radius: AppRadius.sheet`), `wishes/wish_detail_screen.dart:455` (faixa da rota, `shadow: false`); compras `scan/scan_sheet.dart:133` ("Foto do cupom", `onTap:`, `radius: AppRadius.cardActive`) |
| Botão sobre o gradiente | `SsButton.onGradient(label:, icon:, onPressed:, solid: false, stacked: false, small:, expand:, loading:)`: translúcido com fio claro ou, com `solid`, branco com o texto em `brandDeep`; `stacked` (também no `SsButton` comum) põe o ícone em cima e o rótulo encolhe numa linha | `ButtonComponent(variant: :on_grad, solid: true, stacked: true)` → `.ss-btn.is-on-grad.is-solid.is-stacked` | viagens `today_screen.dart:284` (os três atalhos brancos Voo/Pacote/Hospedagem: `SsButton.onGradient(label: w.title, icon: w.icon, solid: true, stacked: true, ...)` em `Expanded`) |
| Faixa na borda do card | `SsCard(stripe: Color)`: 5 px (`SsCard.stripeWidth`) por dentro do raio, o `padding` conta a partir dela | `.ss-card.has-stripe` + `--ss-card-stripe` (com `.ss-card-pad`, o respiro conta a partir da faixa) | compras `home/home_screen.dart:458`, `insights/recalls_screen.dart:75`, `wishes/advice_card.dart:58` (`SsCard(padding: zero)` + `ClipRRect` + `Positioned` de 5 px) |
| Contorno no tom | `SsCard(outline: Color)`: 2 px, sem trocar fundo nem sombra (o `active:` ganha dele) | `.ss-card.has-outline` + `--ss-card-outline` | viagens `wishes/wish_widgets.dart:387` (no alvo: `outline: AppColors.success`), `trips/trip_tabs.dart:455` (conflito: `outline: AppColors.dangerBorder`) |
| Monograma | `SsMonogram(text, color:, size: 20, circle: false, semanticLabel:)`: sigla clara que encolhe, raio `size/4` ou círculo; `color` é dado (`ssColorFromHex`), sem ela a marca do produto | `ss_monogram(text, color: "#2D3277", size: 20, circle:, label:)` → `.ss-monogram` (hex validado, inline em `--ss-mono`) | viagens `wishes/wish_widgets.dart:149` (`SiteIcon`, quadrado); compras `wishes/store_widgets.dart:57` (`StoreIcon`, `circle: true`); o mapa de cores continua no app |
| Card de foto escolhido | `SsPhotoCard(subtitle:, credit:, onCredit:, selected:, expand:)`: o título cresce com `subtitle`, crédito no canto (tocável, dica `photoSource`), contorno `accentBright` e ✓, `expand` ocupa a altura recebida (no `PageView`) | `PhotoCardComponent(subtitle:, credit:, credit_url:, selected:)` → `.has-subtitle`, `.ss-photo-credit`, `.is-selected[aria-current=true]` | viagens `wishes/destination_carousel.dart:65–91` (`DestinationCard` + `_Credit`) |
| Selo sólido e em mono | `SsBadge(solid: true, mono: true)`: fundo cheio no tom e texto claro (`accent` → `accentSolid`; success/warning/danger escurecidos até 4,5:1; `muted`/`ghost` invertidos: fundo `ink`, texto `surface`); `mono` em DM Mono | `.ss-badge.is-solid` (com `ss-badge-accent/-success/-danger/-warn`) e `.is-mono` | viagens `core/domain_ui/mv_itinerary.dart:54` ("DIA 3"/"ANTES": `SsBadge(..., variant: today ? accent : muted, solid: true, mono: true)`) |
| Passos numerados | `SsProseList(items, ordered: true, start: 1)`: número em DM Mono num círculo `accentSoft`; o leitor lê "1. texto" | `<ol class="ss-steps">` ou `.ss-prose ol.is-steps` | compras `insights/recipes_screen.dart:232`, `more/background_screen.dart:258`; viagens `more/price_network_screen.dart:271` |
| Ponto | `SsDot(color:, size: 8, ring:, semanticLabel:)` e `SsIconBubble(icon, badge: Color, badgeLabel:)` (ponto no canto com anel na cor da superfície) | `.ss-dot` (`--ss-dot`, `--ss-dot-size`, `.is-ring`; dê `role="img"` + `aria-label`) | compras `more/finance_link_card.dart:90` (`SsIconBubble(..., badge: statusColor, badgeLabel: status)`), `notifications/notifications_screen.dart:131` (`SsDot(size: 10, semanticLabel: 'não lida')`) |
| Recado de outra pessoa | `SsQuote(text, author:, quoted: true)`: balão no fundo do campo, canto de cima à esquerda reto, itálico entre aspas | `<blockquote class="ss-quote"><p>…</p><cite>…</cite></blockquote>` | compras `more/offers_screen.dart:170` (recado da doação/troca) |
| Palco da ilustração | `SsIllustrationStage(child:, height: 112, padding:)`: degradê `accentSoft → page`, raio de folha, a arte encolhe na altura | — (só app) | compras `onboarding/onboarding_screen.dart:111` |
| Indicador de página | `SsPageDots(count:, index:, size: 8, alignment:)` (o do `SsOnboarding`, agora público e usado por ele); lê "Página 2 de 3" | `.ss-dots` com `aria-current` (já existia no `.ss-onboarding`) | compras `onboarding/onboarding_screen.dart:158` (os passos têm formulário e só avançam ao salvar: `SsPageDots(count: 3, index: _page, size: 6, alignment: MainAxisAlignment.start)`) |
| Vidro escuro | `SsGlass(tone: SsGlassTone.dark)`: véu `sheetBg` a 55/63/74% por `level`, texto e ícone claros | `.ss-glass.is-dark` | compras `scan/scanner_screen.dart:115` (dica sobre a câmera) |
| Chip de loja com estado | `SsSourceChip(name, favicon:, trailing: Widget, semanticLabel:)`: `trailing` depois do nome (ícone 14 no `muted` se não tiver cor própria) | — (só app; o `.ss-source` do web é outra peça) | compras `wishes/wish_search.dart:151` (`_StoreStateChip`: `SsSourceChip(s.name, favicon: StoreIcon(...), trailing: Icon(look.icon, color: look.color))` dentro do `SsTooltip`) |

**O que não virou peça.**

- **`SsChatBubble(author:)`**: o recado da oferta (compras `offers_screen.dart:170`) não é conversa. O `SsChatBubble` é a
  conversa com a IA (entra com mola, se alinha pelo remetente, ✦ da IA, largura de 78% da tela) e o assistente do compras
  já o usa (`assistant_screen.dart:294`). O recado parado dentro de um card virou o `SsQuote`.
- **`SsCard(unread:)`**: o ponto solto resolve com o `SsDot`; o card da notificação do compras é uma linha do tempo com
  selo de oferta, que não cabe no `SsNoticeCard` (o viagens já usa o `SsNoticeCard(unread:)`).
- **`SsOnboarding(showNext: false, controller:)`**: o indicador saiu como `SsPageDots` e o palco como `SsIllustrationStage`;
  a tela do onboarding com formulário continua do app, montada com eles.
- **`SsBadge(variant: SsBadgeVariant.solid / inverse)`**: virou `solid: true` sobre a variante (sem valor novo no enum,
  que quebraria um `switch` exaustivo).
- **`SsCard(outline: SsTone)`**: `outline` e `stripe` recebem `Color` (o compras pinta a faixa com cores dele, `freshUrgent`,
  `aquecText`); para um tom, `SsTone.success.colors(context).solid`.

**Textos novos (pt, en, es):** `SsStrings.photoSource` ↔ `componentes_ui.photo_card.source` ("Abrir a página da foto").

**Padrões que mudaram.** Nenhum desenho de peça existente mudou. O `SsOnboarding` passa a desenhar os pontos com o
`SsPageDots` (mesmos tamanhos e cores). O `SsPhotoCard` passa a ser um nó só para o leitor de tela (título, subtítulo e
selo no rótulo; antes o título era lido duas vezes).

## v0.19.1: conteúdo das abas, dica ao segurar, fio em pé, menu com logo, tela cheia, cor de dado e card à mão no verificador

O que o minhas-compras-app e o minhas-viagens-app ainda montavam com peça crua do Material, cor literal ou número solto
no estilo de texto, para os dois passarem no `conferirConformidade` sem exceção. Tudo aditivo (parâmetro novo opcional;
a API não quebra). Catálogo: `flutter/test/catalogo_v191.dart` (`ss-tabs-view`, `ss-tooltip`, `ss-fullscreen` novos;
estados `empilhada` no `ss-tabs-underline`, `vertical` no `ss-divider`, `ancora` no `ss-overflow-menu`) e
`rails/catalogo/index.html` (`ss-divider-vertical`); testes em `flutter/test/v191_test.dart`,
`flutter/test/conformidade_test.dart` e `rails/sample/test/conformidade_test.rb`.

| Peça | Flutter | Rails / CSS | No lugar de |
|---|---|---|---|
| Conteúdo das abas | `SsTabsView(controller:, children:, swipe: true)` (sem `controller`, o `DefaultTabController`) | `Ss::TabsComponent` com painéis (já existia) | `TabBarView` |
| Aba com ícone em cima | `SsTabsUnderline(stacked: true, icons: [...])`: ícone em cima do nome, divide a largura e nunca rola (o nome encolhe; 5 abas cabem em 360 px); altura em `SsTabsUnderline.stackedHeight(context)` (60/66/70) | — (só app) | `TabBar(tabs: [Tab(icon:, child:)])` dentro do `SsSliverHeader(bottom:)` |
| Dica ao segurar / passar o mouse | `SsTooltip(message:, child:, below: false)` | `Ss::TooltipComponent` (já existia; mesmo nome) | `Tooltip` |
| Fio em pé | `SsDivider.vertical(width: 1, indent: 0)` ou `SsDivider(vertical: true, height:)` | `<hr class="ss-divider is-vertical" aria-orientation="vertical">` | `VerticalDivider` |
| Item de menu com logo | `SsMenuAction(icon, label, onTap, leading: Widget)` + `SsOverflowMenu(items:, tooltip:, child: Widget)` (âncora própria) | `PopoverComponent` + `ButtonComponent(variant: :item)` com o bloco (já cobre) | `PopupMenuButton` + `PopupMenuItem(child: Row(logo, texto))` |
| Tela cheia | `showSsFullscreen<T>(context, title:, child:, actions:, dismissOnTap: false, useRootNavigator: true)`; a tela `SsFullscreenPage` é pública | — (só app) | `showDialog(builder: (_) => Dialog.fullscreen(...))` |
| Transparente | `AppColors.transparent` | `transparent` do CSS | `Colors.transparent` |
| Entrelinha e espaço entre letras | `AppType.solid` (1), `AppType.tight` (1,2), `AppType.snug` (1,3), `AppType.trackingTight` (0,5), `AppType.trackingTitle` (−0,3), além dos da v0.19 (`leading` 1,4, `trackingCaps` 0,8, `trackingWide` 1,4) | — (só app) | `height: 1.2`, `letterSpacing: 1` soltos |
| Cor que é dado | `ssColorFromHex('#E43225')` (`#RGB`, `#RRGGBB`, `#RRGGBBAA`; lança `FormatException`), `ssTryColorFromHex(String?)` (nulo se não for cor), `ssColorFromRgb(0x3A6EA5)` | variável inline com o hex validado (como o `WalletCardComponent(colors:)`) | `Color(0xFF000000 \| v)`, `Color(0xFFE43225)` num mapa |
| Glifo de ícone no canvas | `ssIconTextStyle(icon, size:, color:)` e `ssPaintIcon(canvas, icon, center, size:, color:, angle:)` | — (só app) | `TextStyle(fontFamily: icon.fontFamily, package: icon.fontPackage, fontSize: 20)` |

**Cor que é dado.** `ssColorFromHex`/`ssColorFromRgb` são **o** jeito de pintar uma cor que não é estilo, é dado: a que
vem da API (cor média da foto do destino, `color` do JSON) ou a cor de marca de um terceiro guardada no app como dado
(monograma das lojas e dos sites de viagem: o mapa vira `'amazon': ('a', '#232F3E')` e a tela chama
`ssColorFromHex(hex)`; decisão do usuário em 10/11/2026: a cor de marca das lojas fica no app, sem API). O verificador
não reprova essas chamadas. Cor de **estilo** (fundo, texto, borda) continua só por token (`SsColors.of(context)`,
`AppColors`, o `SsBrand`): usar o helper para escrever a cor da tela é burlar a régua.

**SsTabsView.** Mesmo `TabController` do `SsTabsUnderline` (`index: _tabs.index, onChanged: _tabs.animateTo`, com o
`setState`/`ListenableBuilder` no controlador): o toque na aba desliza a página e arrastar troca a aba. `swipe: false`
desliga o arrastar (aba com mapa). Uma `PageStorageKey` por filho guarda a rolagem de cada aba.

**SsTabsUnderline(stacked:).** Para as 5 abas do detalhe da viagem dentro do `SsSliverHeader`:
`bottom: SsTabsUnderline(stacked: true, tabs:, icons:, index:, onChanged:)` e
`bottomHeight: SsTabsUnderline.stackedHeight(context)`. Ícone 20 em cima, nome 12 (800 na escolhida) que encolhe
(sem reticências); o traço que viaja é o mesmo.

**SsTooltip.** Aparece ao segurar (toque) ou com o mouse/foco por 250 ms, em cima do filho (`below: true`, embaixo);
claro: fundo de tinta e texto branco; escuro: o fundo do campo com borda; 12/600, raio 8, sombra do card. O leitor
de tela lê a mensagem junto do filho. Não é o `SsTip` (a dica dispensável com ×). Botão de ícone continua com o
`SsIconButton(tooltip:)`.

**SsMenuAction(leading:) e SsOverflowMenu(child:).** `leading` vai numa caixa do tamanho do ícone da densidade (o
`icon` fica para o atalho de uma ação só). Com `child` (ex. "↗ No app" em texto), o menu abre mesmo com uma ação e
o `tooltip` é o nome da âncora. "Buscar no app da loja":
`SsOverflowMenu(tooltip: 'Buscar no app da loja', child: ..., items: [SsMenuAction(Icons.storefront, 'Buscar no app da Shopee', () => ..., leading: StoreIcon(store: 'shopee', name: 'Shopee', size: 18))])`.

**showSsFullscreen.** Rota por cima de tudo, sobe com fade (sem animação com "reduzir movimento"); barra com × (`SsStrings.close`),
`title` e `actions`; `dismissOnTap: true` fecha com um toque em qualquer lugar e o leitor diz "Toque para fechar".

**Entrelinha e espaço entre letras: o mapa dos valores dos apps** (arredonde para o token mais próximo; a diferença
não aparece no desenho):

| Valor solto | Token |
|---|---|
| `height: 1` | `AppType.solid` |
| `height: 1.1`, `1.2` | `AppType.tight` (1,2) |
| `height: 1.3` | `AppType.snug` (1,3) |
| `height: 1.35`, `1.4` | `AppType.leading` (1,4) |
| `letterSpacing: .3`, `.5`, `.6` | `AppType.trackingTight` (0,5) |
| `letterSpacing: .8`, `1` | `AppType.trackingCaps` (0,8) |
| `letterSpacing: 1.2`, `1.5`, `1.6` | `AppType.trackingWide` (1,4) |
| `letterSpacing: -0.4` (título grande) | `AppType.trackingTitle` (−0,3) |
| `fontSize: 10` / `11` / `14` / `20` / `34` | `AppType.micro` / `label` / `set` / `headerTitle` / `statNum` (já existiam) |

**Verificador: card à mão (regra nova, ligada para todos).** `conferirConformidade` reprova `card-à-mão:SsCard`: um
`BoxDecoration` com a cor `surface` pura (`c.surface`, `SsColors.of(context).surface`) e a sombra de card
(`AppShadows.card`, ou qualquer `boxShadow:` com o raio `AppRadius.card`/`cardActive`), que é o `SsCard` (ou
`SsCard(soft:)`, `SsCard(active:)`, `SsCard(tint:)`). Para não pegar desenho de domínio fica de fora: decoração com
`gradient:`, `image:` ou `shape:`, cor que não é a `surface` pura (papel do cupom, `surface.withValues(...)`,
ternário), `ShapeDecoration` e sombra sem raio de card (barra de baixo). No web, `ComponentesUi::Conformidade` reprova
`card-a-mao:ss-card`: no mesmo `class`, `bg-surface`/`bg-[var(--surface)]` + `shadow*` + `rounded*` (é o `.ss-card`).
Achados ao ligar (10/11/2026): meu-financeiro-app (o `main` 100%) **0**, minhas-compras-app 8, minhas-viagens-app 2,
minha-automacao-app 0, meu-gestor-app 0, meu-personal-app 0, meu-cultivo-app 0, minhas-vendas-app 0; no web, 0
em todos (meu-financeiro 100%, compras, viagens, automação, gestor, personal, vendas). Como ninguém que já estava verde quebra, a regra não tem parâmetro para desligar.

**Verificador: chamada com tipo.** `showDialog<void>(`, `PopupMenuButton<String>(`, `SegmentedButton<int>(` passavam
pelo verificador (o tipo entre o nome e o parêntese); agora reprovam como sem o tipo. No meu-financeiro-app: 0 achados.

**Textos novos (pt, en, es):** `SsStrings.tapToClose` ("Toque para fechar").

**Padrões que mudaram.** Nenhum desenho mudou; o verificador ficou mais rígido (card à mão e chamada com tipo).

## v0.19.0: botão como componente, entrar com o Google, cartão físico, arquivo e cor no formulário (web 100% do meu-financeiro)

O que o Meu Financeiro (web) ainda escrevia à mão (`<button>`, `button_to` com classe, `<input type=file|color>`, o "G" do
Google com hex, o cartão de crédito em CSS próprio) para chegar a 100% no componentes-ui, com um teste de conformidade que
não aceita exceção. Só o lado Rails; tudo aditivo (a API não quebra). Vitrine "Financeiro (v0.19)" (grupo Tela); catálogo
em `rails/catalogo/index.html` (seções de `rails/sample/script/catalogo_v019.rb`); testes `v19_web_test.rb`.

| Peça | Flutter | Rails / CSS | No lugar de |
|---|---|---|---|
| Botão | `SsButton` (já cobre) | `Ss::ButtonComponent(label:, icon:, trailing_icon:, href:, method:, variant: :primary/:outline/:ghost/:danger/:on_grad/:chip/:item, size: :sm, block:, type: :submit, confirm:, confirm_tone:, confirm_button:, params:, form:, submitting:, tone: :danger)` (+ bloco) · `.ss-btn.is-block`, `.ss-item.is-danger` | `<button class="ss-btn">` à mão, `button_to … class: "ss-btn …"`, `button_tag`, `submit_tag`, `<button class="ss-chip">` |
| Entrar com o Google | `SsGoogleButton` (já existia) | `Ss::GoogleButtonComponent(href:, label:, method: :post)` · `.ss-google-btn` | `devise/shared/_google_button` com o SVG de quatro cores no produto |
| Cartão físico | `SsWalletCard` (já existia) | `Ss::WalletCardComponent(amount:, label:, holder:, holder_label:, number:, network:, expiry:, colors:, href:, tilt:)` (bloco = logo da bandeira) · Stimulus `ss-tilt` · `.ss-wallet-card*` | `.mf-cc` + `tilt_controller.js` do produto |
| Arquivo e cor | `SsImageSourcePicker`, `SsColorPicker` | `f.ss_file_field`, `f.ss_color_field` (o campo inteiro, como os outros `f.ss_*`) | `f.file_field`/`f.color_field` com `class: "ss-input"` |
| Seleção da tabela | — | `DataTableComponent(select_name: "pedido_ids[]", bulk_method: :patch)` | caixas `<input type=checkbox>` à mão com o nome do controller do app |
| Rodapé só com a ação | — | `FormActionsComponent(submit: false)` (a ação vem no bloco, ex. um `ButtonComponent(method: :post)`) | `.ss-dialog-panel-foot` à mão |
| Botão de ícone que envia | — | `IconButtonComponent(type: :submit, form:, name:, value:)` | `<button type="submit" class="…">` com ícone |
| Cor da barra do navegador | — | `ss_theme_color_tag(color = nil, dark: false)` | `<meta name="theme-color" content="#5A45E8">` |
| Ícone da aba do navegador | — (o app tem o ícone do lançador) | `ss_favicon_tag(href = nil, type: nil)`: `/icon.svg` por padrão, `type` pela extensão ou explícito | `<link rel="icon" href="/icon.svg" type="image/svg+xml">` em cada layout |
| Ícones do produto no head (aba, `.ico`, iPhone, PWA) | — (o app tem o ícone do lançador, gerado pelo `marca/icones/gerar`) | `ss_app_icons_tag(icon:, ico:, apple_touch:, manifest:)`: os 4 links com os caminhos do `marca/icones/gerar`; `nil` tira a linha | `<link rel="icon">`, `<link rel="apple-touch-icon">` e `<link rel="manifest">` à mão em cada layout |
| Barras num card largo | `SsBarChart` (já mede a largura) | `BarChartComponent(width: 1100, label_every:)`: largura do desenho (viewBox) e rótulos do eixo X de N em N quando não cabem (automático) | gráfico de 30 dias com texto gigante no computador e rótulos encostados |

**Ss::ButtonComponent.** Um botão só para os três jeitos de agir: `href:` (link), sem `href:` (`<button type="button">` do JS,
ou `type: :submit` com `name:`/`value:`/`form:`/`formaction:`) e `href:` + `method: :post/:patch/:put/:delete` (o `button_to`,
com o `confirm:` no `<form>`, onde o Turbo lê, `params:` como campos escondidos e `form: {}` no form). `variant: :chip` é a
ficha (`.ss-chip`, "Hoje", "+R$ 10"), `:item` a linha de menu (no popover ⋯; `tone: :danger` pinta de perigo), `:on_grad` o
botão sobre o gradiente. O resto dos atributos (`data:`, `aria:`, `title:`, `id:`, `disabled:`) vai no elemento.

**Ss::WalletCardComponent.** `number:` são só os 4 dígitos finais (sai `•••• •••• •••• 4086`); o valor (`amount:`, já
formatado) é borrado no modo privacidade. `colors:` aceita dois `#rrggbb` (a cor do cartão é dado, vai como variável
inline); o que não for hex é ignorado e fica o gradiente da marca. A inclinação (`ss-tilt`) só liga com mouse de verdade
e sem "reduzir movimento".

**Barras no card largo.** O SVG do `BarChartComponent` ocupa a largura do card e escala junto: com o padrão (560), num
card de 1100 px o texto dobrava. Passe `width:` com a largura de verdade no computador e renderize outro com o padrão no
celular (ex. `css: "hidden md:block"` e `css: "md:hidden"`).

**Padrões que mudaram.** `FormActionsComponent(submit: false)` antes mostrava "Salvar" (o `false` caía no padrão).
`BarChartComponent` com muitos grupos (mais de ~20 no padrão) mostra os rótulos do eixo X de N em N (o ativo sempre
aparece); `label_every: 1` volta a todos. Correções: o rodapé preso do formulário (`.ss-form-actions.is-sticky`) encosta
no fim do diálogo (antes o conteúdo aparecia por baixo dele, no padding do corpo) e a tabela para leitor de tela do
`BarChart`/`AreaChart` fica num `.ss-sr-wrap` recortado (uma `<table>` não encolhe a 1px e empurrava a página para o lado no
celular; o seletor `table.ss-sr` continua valendo).

**Textos novos:** `google.sign_in`, `wallet_card.balance`, `wallet_card.card` (pt-BR, en, es).

### v0.19.0: conformidade (o teste "100% componentes-ui" dos produtos)

Um verificador nos dois lados para o produto rodar num teste próprio: a CI reprova qualquer coisa que tenha peça no
componentes-ui e não use a peça. **Não há lista de exceções**: faltou peça, ela nasce aqui.

- **Rails** (`require "componentes_ui/conformidade"`): `ComponentesUi::Conformidade.verificar(Rails.root)` devolve as
  violações (`regra`, `arquivo`, `linha`, `trecho`) em `app/views`, `app/components`, `app/helpers`, `app/javascript` e
  `app/assets`. Reprova: gem fora de `tag:` (ou por path no lock); `minha_suite_ui`/`Ui::`; classe do DaisyUI; cor da
  paleta do Tailwind e cor literal; `<button>`/`<input>`/`<select>`/`<textarea>`/`<table>`/`<dialog>` crus (até em
  comentário), os helpers que os geram e campo do FormBuilder fora do `ss_*` (`hidden_field` é livre); Chart.js; hover
  do Tailwind 3; CSS além de `@import`/`@source`; JS com classe que não é `ss-*`/`is-*` ou estilo inline.
  ```ruby
  it "o web é 100% componentes_ui" do
    problemas = ComponentesUi::Conformidade.verificar(Rails.root)
    expect(problemas).to be_empty, problemas.join("\n")
  end
  ```
- **Flutter** (`package:componentes_ui/conformidade.dart`): `conferirConformidade(Directory.current)` confere a `lib/`.
  Reprova: o pacote fora de git + `ref:` de tag; widget do Material/Cupertino com par `Ss*` (`AppBar`, botões,
  `AlertDialog`/`showDialog`, `SnackBar`/`ScaffoldMessenger`, `Card`, `ListTile`, `Chip`, `Switch`, `TextField`,
  indicadores de progresso…); cor literal (`Colors.*`, `Color(0x…)`); tipografia literal (`fontSize`/`letterSpacing`
  com número, `fontFamily`, `height`/`wordSpacing` em `TextStyle`); `fl_chart`.
  ```dart
  test('100% componentes_ui', () {
    final problemas = conferirConformidade(Directory.current);
    expect(problemas, isEmpty, reason: problemas.join('\n'));
  });
  ```

### v0.19.0, lado Flutter: imagem em tela cheia, grupo recolhível com subtítulo e espaçamento de texto em token

O que o meu-financeiro-app ainda montava com peça crua do Material ou com número solto no estilo de texto; com isto o
app fica 100% no pacote (zero `AppBar`/`Dialog`/`ExpansionTile`/`Colors.*`/tamanho literal em `lib/`). Tudo aditivo;
a API não quebra. Catálogo: `flutter/test/catalogo_v19.dart` (`ss-image-viewer` novo, estado `subtitulo` no
`ss-collapsible`); testes em `flutter/test/v19_test.dart`.

| Peça | Flutter | No lugar de |
|---|---|---|
| Imagem em tela cheia com zoom | `showSsImageViewer(context, image:, title:, semanticLabel:, actions:, maxScale: 4, useRootNavigator: true)`; a tela `SsImageViewer` é pública | `showDialog(builder: (_) => Dialog(child: InteractiveViewer(child: Image.memory(...))))` (comprovante do lançamento) |
| Grupo recolhível com subtítulo | `SsCollapsible(subtitle:)`: linha apagada embaixo do título, à vista fechado (até 2 linhas) | `Theme(dividerColor: transparent) + ExpansionTile(subtitle:, maintainState: true)` ("Mais opções" do lançamento) |
| Espaçamento de texto | `AppType.leading` (1,4: entrelinha de texto corrido), `AppType.trackingCaps` (0,8: rótulo pequeno em caixa alta), `AppType.trackingWide` (1,4: sobrelinha e dígitos agrupados) | `height: 1.4`, `letterSpacing: .8`/`1.5` soltos no `TextStyle` do produto |

**showSsImageViewer.** Rota por cima de tudo (fade; sem animação com "reduzir movimento"), fundo escuro e a
`SsTopBar(style: dark)` com o × (`SsStrings.close`), o `title` e as `actions` (passe `SsIconButton(color:
AppColors.onDark)`). A imagem fica inteira (`BoxFit.contain`); pinça amplia até `maxScale`, arrastar move, toque duplo
amplia 2,5× no ponto tocado e volta a 1×. O leitor diz o `semanticLabel` (ou o `title`, ou "Imagem") e a dica de zoom;
imagem que não decodifica vira o ícone de imagem quebrada. Bytes da API: `image: MemoryImage(bytes)`.

**SsCollapsible(subtitle:).** Com subtítulo, o título e ele ocupam a linha (a pílula de contagem e o selo vão à
direita). O corpo continua montado fechado (como o `ExpansionTile(maintainState: true)`): campo de formulário lá dentro
guarda o estado e valida.

**Textos novos (pt, en, es):** `SsStrings.image` ("Imagem") e `SsStrings.zoomHint`.

**Padrões que mudaram.** Nenhum.

## v0.18.0: speed dial, diálogo com formulário em frame, ações de linha, rodapé e erros de formulário, combobox com ícone, botão que alterna e o que faltava no app (fase final do meu-financeiro)

O que o Meu Financeiro (web Rails e app Flutter) ainda tinha de genérico por falta de peça aqui; com esta versão os
dois produtos podem ficar 100% no componentes-ui. Tudo aditivo (parâmetro novo sempre opcional); a API não quebra.
Vitrine Rails: "Financeiro (v0.18): speed dial, diálogo, ações de linha" (grupo Tela); catálogo nos dois lados
(`flutter/test/catalogo_v18.dart`; `rails/catalogo/index.html`, seções de `rails/sample/script/catalogo_v018.rb`).

| Peça | Flutter | Rails / CSS | No lugar de |
|---|---|---|---|
| Botão flutuante com várias ações | `SsSpeedDial(actions: [SsSpeedDialAction(label, icon, onPressed, tooltip:)], icon:, openIcon:, label:, tooltip:, extended:, extendedFrom:, onOpenChanged:, useRootNavigator: true)`; `SsFab(iconTurns:)` | `Ss::SpeedDialComponent(items: [{ label:, icon:, href:, turbo_frame:, method:, action:, data:, id: }], label: "Ações rápidas", icon: "plus", position:, lift:, static:, permanent:, id: "ss-speed-dial")` · Stimulus `ss-speed-dial` · `.ss-speed-dial`, `-menu`, `-item`, `-ico`, `-toggle` | `shared/_speed_dial` + `speed_dial_controller.js` + `.mf-speed-dial` (web), `NewTransactionFab` (app) |
| Diálogo com formulário em frame | `showSsSheet` (já cobre) | `Ss::DialogComponent(…, global: true, header: false, clear_on_close:, refresh_on_close:, follow_missing: true)`; `data-ss-dialog-keep-open` no form/botão; `[data-ss-dialog-refresh]` (ou `[data-modal-refresh-on-close]`) na resposta; `[data-ss-dialog-dismiss]` fecha | `modal_controller.js` + `dialog#modal-dialog` do layout |
| Ações de linha (hover no computador, à vista no toque) | — (o app usa deslizar/menu) | `Ss::RowActionsComponent(edit:, destroy:, confirm:, edit_frame: "modal", icons:, reveal: true, method: :delete)` (+ bloco) · `t.actions { \|row\| … }` no DataTable · `.ss-row-actions.is-reveal` | `md:opacity-0 md:group-hover:opacity-100` + `@custom-variant hover`, `mf_row_actions` |
| Tabela | `SsDataTable` (já cobre) | `DataTableComponent(row_attrs: Hash \| ->(row) { { id:, data:, class: } }, empty_art: false)` | `<tr>` à mão com `data-*`, vazio ilustrado numa tabela pequena |
| Resumo de erros | — (o app mostra o erro no campo e no toast) | `Ss::FormErrorsComponent(record:, errors:, title: "Confira os campos", base_only:)` · `.ss-form-errors` | `mf_form_errors` |
| Rodapé do formulário | `SsButtonPair` / `SsButton` (já cobrem) | `Ss::FormActionsComponent(form:, submit: "Salvar", submitting: "Salvando…", cancel: true, cancel_label:, cancel_href:, dialog: true, sticky:, align: :end/:start/:between)` (+ bloco para "Salvar e criar outro") · `.ss-form-actions.is-sticky` | `mf_modal_footer` |
| Combobox com ícone/imagem | `showSsPicker` (já cobre ícone por item) | `ComboboxComponent(options: [{ id:, label:, hint:, icon: "nome", color:, image: url }], input: { title:, data:, aria: })`; a escolhida aparece no campo (`.ss-combobox-lead`) | logo do banco e ícone do perfil que se perderam na migração |
| Popover com atributos no botão | — | `PopoverComponent(trigger_attrs: { title:, data:, aria:, class: })`; com `trigger:`, o `label:` vira também o `title` | `<button popovertarget>` à mão no menu ⋯ da linha |
| Tons | — | `ss_status` aceita `:warn` e `:warning` (sai `data-tone="warning"`; CSS também lê `warn`); Callout, Note, CardHeader, NoticeCard, Collapsible e Block aceitam `:warning` (= `:warn`); `ComponentesUi.tone(t)` normaliza (`warning`→`warn`, `error`→`danger`, `ok`→`success`) | `:warn` virando cinza no `ss_status` e `:warning` virando "info" no Callout |
| Botão de ícone e de alternar | `SsIconButton` (já cobre) | `Ss::IconButtonComponent(icon:, label:, href:, pressed:, pressed_icon:, variant: :ghost/:tonal/:outline/:danger, size:, title:)` · `.ss-icon-btn.is-toggle` + `[aria-pressed]` | `<button class="ss-icon-btn">` à mão |
| Esconder valores (olho) | `SsPrivacyToggle` (já existia) | `Ss::PrivacyToggleComponent(label:, hint:, text:, size:)` (controller `ss-privacy` num ancestral) | `shared/_privacy_button` com `<button>` cru |
| Moldura | — | `AppShellComponent`: a barra de cima sem busca, `top` e `user` some no computador (`.ss-shell-top.is-bare`); `with_top_mobile { … }` só no celular; grupo com `icon:` | faixa vazia no topo do desktop |
| Cores sobre a marca | `SsColors` (já cobre) | Tailwind: `text-on-accent` (e `/80`, `/60`), `bg-on-accent/15`, `ring-on-accent/25`, `bg-accent-solid`, `bg-accent-hover`, `text-info`/`bg-info-soft`, `bg-head`; `bg-grad` (gradiente + texto claro) e `bg-grad-soft`; variável `--on-accent` | `text-white`, `text-white/80`, `bg-white/15`, `.bg-brand-gradient` |
| Campo de dinheiro com controller de fora | `SsMoneyField(controller:, focusNode:, autofocus:, required:, errorText:, calculator: true, onKeypad:, textInputAction:, onSubmitted:)` (`cents`/`onChanged` passam a ser opcionais); `SsMoneyField.parse(texto, formats:)` → centavos | `MoneyInputComponent` (já cobre) | `MoneyField` de `lib/core/ui` (app) |
| Barra de topo de detalhe/formulário | `SsTopBar` (já cobria: `title`, `subtitle` em duas linhas, `titleWidget`, `actions`, `leading`, voltar automático, `onBack`, `bottom`, `centerTitle`, `style:`, `PreferredSizeWidget`) | `Ss::PageComponent` / `TopBarComponent` | `AppBar` cru |
| Aviso sem `BuildContext` (push em segundo plano) | `SsToastHost.navigatorKey = rootKey` + `showSsToastGlobal(msg, icon:, tone:, actionLabel:, onAction:, duration:)` → `bool`, `showSsUndoGlobal(...)` → `Future<bool>` | `Ss::ToastComponent` (já cobre) | `SnackBar` + `appMessengerKey` |
| Botão de texto e carregando | `SsButton.text(label:, icon:, tone:, onPressed:)`, `SsSpinner`, `SsSplash` (já cobriam) | `.ss-btn-ghost`, `.ss-spinner`, `Ss::SplashComponent` | `TextButton`, `CircularProgressIndicator` |

**SsMoneyField com controller.** O controller guarda o texto em reais, sem o símbolo ("1.234,56"): o que o app escreve
(IA, boleto, histórico) aparece no campo, e o que a pessoa digita ou confirma no teclado vai para o controller. Com
`expression: true` a conta ("45+12,5") vira o valor ao sair do campo; sem ela, texto escrito de fora é posto no formato
("81000,00" → "81.000,00"). Do `MoneyField` do app: `label:` igual (passe "Valor" onde ele era o padrão), `isRequired:` →
`required:`, `currency:` → `formats:`, `errorText`, `signed`, `autofocus`, `focusNode`, `onKeypad` iguais; quem não tinha
o botão da calculadora passa `calculator: false`. Leia o valor com `SsMoneyField.parse(c.text)` (aceita "1.234,56",
"1234.56", "45+12,50", "-10").

**SsSpeedDial.** Fechado é um `SsFab` (sem `label`, o círculo com "Ações rápidas" na dica e no leitor, com o estado no
Semantics). Abre numa rota com véu: voltar, toque no véu e o × fecham; a 1ª ação fica mais perto do botão, as ações sobem
com a mola em escada e o + gira até ×; escolher fecha e depois roda a ação; linha da ação com 48 de alvo. Com uma ação
vira o `SsFab` dela; sem ações não desenha. Reduzir movimento abre e fecha sem animação.

**Speed dial no web.** Renderize uma vez, no layout, fora do `<main>` (o `id` estável evita duplicar no morph). A ação
de um item sem `href` (`action: "assistant#toggle"`) só alcança controllers ancestrais: envolva o componente no
elemento do controller do app. Com uma ação só vira o `Ss::FabComponent` dela. O botão tem `aria-expanded`,
`aria-haspopup="menu"` e `aria-controls`; abrir põe o foco na 1ª ação, ↑ ↓ Home End movem, Esc fecha e devolve o foco,
clique fora/Tab para fora/escolher fecham; antes do cache do Turbo ele fecha.

**Diálogo global (o modal do layout).** No layout, um só:
`render Ss::DialogComponent.new(id: "modal-dialog", title: "Formulário", global: true, header: false, size: :lg)`; qualquer
link com `data-turbo-frame="modal"` abre e carrega. Abre também quando o frame enche por turbo-stream, fecha quando
esvazia, limpa o frame ao fechar e fecha antes do cache do Turbo. "Salvar e criar outro": o botão leva
`data-ss-dialog-keep-open` (o redirect para o formulário limpo carrega no frame) e fechar depois disso recarrega a página
de trás (`Turbo.visit(location.href, { action: "replace" })`), a menos que uma visita já esteja em curso (o envio
normal que redireciona a página inteira). Resposta sem o frame (`turbo:frame-missing`) fecha e segue a URL. Cancelar
e o X de um cabeçalho vindo na resposta usam `data-ss-dialog-dismiss` (no lugar do `data-action="modal#close"`); o
`[data-ss-dialog-close]` continua significando "fechar ao carregar esta resposta". Com `header: false` o nome lido vem
de `title:` ou do 1º `h1/h2` da resposta. Esc, X e clique no fundo, como antes.

**Ações de linha.** CSS puro do Tailwind 4: `@media (hover: hover) and (pointer: fine)` esconde as ações
(`opacity: 0`) enquanto a linha (`tr`, `li`, `.ss-item`, `.ss-row`, `.ss-card` ou `[data-ss-row]`) não está com o mouse
nem com o foco, e nunca esconde com um popover/`details` aberto dentro; no toque ficam sempre à vista. O produto pode
tirar o `@custom-variant hover (&:hover)` quando trocar o `md:opacity-0 md:group-hover:opacity-100`.

**Padrões que mudaram.** `Ss::DialogComponent` com `frame_id:` passa a seguir a URL quando a resposta não tem o frame
(antes, o Turbo mostrava "Content missing"; `follow_missing: false` volta). `PopoverComponent` com `trigger:` ganha
`title` igual ao `label:` (a dica do botão de ícone). `ss_status(…, :warn)` passa de cinza para âmbar. O vazio da
`DataTableComponent` e o resto ficam iguais por padrão. No app, nada muda para quem já usa o `SsMoneyField` sem controller. Quem trocar o `MoneyField` do app por `SsMoneyField(expression: true)`: vazio obrigatório diz "Informe um valor", conta que não fecha diz "Conta ou valor inválido", negativo sem `signed: true` é recusado, aparece a dica "0,00" (`hint: ''` tira) e a linha "= R$ 57,50" durante a conta.

**Textos novos:** Rails `speed_dial.label`, `form_errors.title`, `privacy.hide`, `privacy.hint`, `common.edit`,
`common.remove`, `common.saving`, `data_table.actions` (pt-BR, en, es); Flutter `quickActions` (pt, en, es).

## v0.17.1: o botão flutuante na área segura de verdade e o selo do topo fora do herói

Correção da v0.17.0, achada nas capturas do minha-automacao. O `.ss-fab` antigo do `engine.css` vem depois na cascata e
fixava `bottom/right: 1.25rem`, então a área segura e o `lift:` do `Ss::FabComponent` não valiam; agora as regras de posição
usam `.ss-fab:not(.is-static)`. E o `.ss-hero-chip` (selo do topo do painel) fora do `.ss-hero`/`.ss-aurora`/`.is-grad`
passa a ser a pílula em fundo de campo com a tinta normal (antes, branco a 20% sobre a página clara, quase invisível); sobre o
degradê continua igual. Nada quebra.

## v0.17.0: botão flutuante como componente e cabeçalho compacto

O que o minha-automacao pediu ao tirar o "Falar" do topo do painel: o botão flutuante vira componente no web
(antes era só a classe `.ss-fab`) e o cabeçalho ganha a linha de cima e o modo compacto. Tudo aditivo; a API não
quebra. Vitrine Rails: "Botão flutuante e cabeçalho compacto" (grupo Tela); catálogo nos dois lados
(`flutter/test/catalogo_v102.dart`, estados novos do `ss-fab` e do `ss-top-bar`; `rails/catalogo/index.html`,
seções de `rails/sample/script/catalogo_v017.rb`).

| Peça | Flutter | Rails / CSS | No lugar de |
|---|---|---|---|
| Botão flutuante | `SsFab(icon:, label:, tooltip:, onPressed:, extended: true, extendedFrom: 640)`: `extended: false` com `label` = círculo, e o `label` vira a dica e o nome lido; `extendedFrom:` mostra o texto só na tela a partir dessa largura | `Ss::FabComponent(icon:, label:, href: nil, extended: false \| true \| :wide, position: :end \| :start, lift: "4.5rem", pulse: false, static: false, permanent: false, id: "ss-fab")` · `.ss-fab` + `.is-wide`, `.is-start`, `.is-still`, `--ss-fab-lift` | botão "Falar" no topo do painel, `<button class="ss-fab">` à mão |
| Cabeçalho compacto | `SsTopBar(eyebrow: 'Casa · 10 de novembro')`: linha pequena em caixa alta, apagada, acima do título | `Ss::PageComponent(eyebrow:, compact: true)` · `.ss-page.is-compact`, `.ss-page-eyebrow` | herói em degradê no topo do painel |

**Botão flutuante no web.** `label:` é obrigatório: é o `aria-label` e o `title` (no círculo, a dica); na pílula
aparece também ao lado do ícone. `href:` vira `<a>`; sem ele, `<button type="button">`, e a ação vem do `data:` do
app (`data: { action: "assist#open" }`). Fica fixo embaixo, acima da área segura (`env(safe-area-inset-*)`); no
celular sobe sozinho acima da `.ss-sticky-bar`; `lift:` sobe acima de uma barra do app (quiosque, player). A
`.ss-shell-main` ganha espaço embaixo para o fim da página não ficar por baixo do botão. Foco visível, some na
impressão e, por padrão, sem o anel que pulsa (`pulse: true` liga). **Turbo:** renderize uma vez, no layout, fora do
`<main>`; o `id` estável (padrão `ss-fab`) faz o morph casar o mesmo nó em vez de criar outro, e `permanent: true` põe
`data-turbo-permanent` quando o botão guarda estado.

**Padrões que mudaram.** Nenhum no app. No web, `.ss-fab` passa a ler `--ss-fab-lift` no `bottom` (0 sem a
variável: o mesmo lugar de antes) e ganha o anel de foco.

## v0.16.0: legenda, oferta completa, chip removível, alto contraste, capa no cabeçalho, escolha livre, barras divergentes, estrelas e comparação

Etapa 5 da migração do minhas-compras-app e do minhas-viagens-app (`../docs/MIGRACAO-minhas-compras-viagens.md`):
as lacunas médias e os pedidos das etapas 2–4. Tudo aditivo (parâmetro novo sempre opcional); a API não quebra.
Vitrine Rails: grupo "Compras e viagens (v0.16)"; catálogo nos dois lados (`flutter/test/catalogo_v16.dart`,
`rails/catalogo/index.html`, seções de `rails/sample/script/catalogo_v016.rb`).

| Peça | Flutter | Rails / CSS | No lugar de |
|---|---|---|---|
| Legenda de gráfico | `SsChartLegend(items: [SsLegendItem(label, color, value:, line:, dashed:)], alignment:)`: bolinha (ou traço, tracejado) + rótulo com "…" + valor em DM Mono; repetidos uma vez | `Ss::ChartLegendComponent(items: [{ label:, value:, tone: :success/:muted/:s1..:s6 \| color:, line:, dashed: }])` · `.ss-legend` | `ChartLegend` (compras), `_Legend` (viagens) |
| Oferta completa | `SsOfferCard(…, badges: [Widget], meta: String, actions: [Widget], menu: Widget, hit: bool, kind: String, kindIcon:, unit: String, estimate: bool, savings: String, savingsGood: bool, stacked: bool, fill: bool)` | `.ss-offer` + `.is-hit`, `.is-estimate`, `.ss-offer-kind`, `-unit`, `-savings` (`.is-bad`), `-badges`, `-meta`, `-actions` | `McOfferCard`, `MvOfferCard` |
| Chip removível | `SsInputChip(label, icon:, onPressed:, onDeleted:, deleteTooltip:, tooltip:)`: fundo suave da marca, ✕ com alvo 48 ("Remover Lisboa"), rótulo com "…" | `.ss-tag` (já havia) com ícone (`<svg>` antes) e texto num `<span>` com "…" | `InputChip` |
| Série em variante de texto | `SsColors.seriesInk` (mesma ordem de `series`) e `SsColors.inkFor(cor)`: a cor puxada para o `ink` até 4,5:1 (7:1 no alto contraste) sobre superfície, página e campo; `ssContrast(a, b)`, `ssUntilContrast(cor, alvo, fundos, min)` | `--series-ink-1..6` (`color-mix` com `--ink` a 45%) | tons do `MvTone`, tintas do carimbo |
| Alto contraste | `AppTheme.build(b, brand:, highContrast: true)`: `SsBrand.highContrast()` (accent a 7:1 gerado da marca, sólido a 7:1 com branco), `muted` no tom do `ink2`, `line` mais forte; `SsColors.isHighContrast` | `data-ss-contrast="high"` no `<html>` ou num contêiner (todas as paletas, claro e escuro, gerado pelo `paletas/gerar.py`) | `_brandHc` + `HighContrast` (viagens) |
| Cabeçalho com capa | `SsSliverHeader(…, background: Widget, backgroundHeight: 180)`: capa no lugar do título grande, título sempre na barra, capa sobe por baixo da barra e o `bottom` (abas) fica preso | — (só app) | `SliverAppBar` + `FlexibleSpaceBar` (detalhe da viagem) |
| Escolher ou digitar | `showSsPicker(…, allowCustom: true, customOf: (texto) => T, customLabel: (texto) => String, noneLabel: 'Sem loja')` (e `SsPickerSheet` com os mesmos) | `Ss::ComboboxComponent(create: true)` (já havia) | `askStoreName` (`AlertDialog` + `Autocomplete`) |
| Calendário | `showSsDatePicker(context, initialDate:, firstDate:, lastDate:, helpText:, confirmText:, cancelText:, initialEntryMode:, selectableDayPredicate:)` → `Future<DateTime?>` | — (só app; o web usa `<input type="date">`) | `showDatePicker` cru |
| Barras divergentes | `SsDivergingBars(items: [SsDivergingBar(label, value, detail:)], unit: 'p.p.', format:, upIsGood: false)`; `SsDivergingBars.signed(v, f)` | `Ss::DivergingBarsComponent(items: [{ label:, value:, detail: }], unit:, format: ->(v) {}, up_is_good:, label:)` · `.ss-diverging` | `McImpactBars` |
| Validadores de texto | `SsValidators.qty(texto, required: true, allowZero: true, strings:)` e `SsValidators.moneyText(texto, required: false, strings:, formats:)` | — (só app; o web valida no modelo) | `qtyError`, `moneyError` |
| Foto com cor | `SsNetImage(…, placeholderColor: Color)`: degradê da cor (até 35% mais escura) com ícone/iniciais claros no vazio | — (só app) | `NetImage(color:)` / `ImageFallback` (viagens) |
| Linha do tempo | `SsTimelineItem(…, endTime: '11:00', alert: true)`: "09:30 – 11:00"; alerta pinta o horário de vermelho com ⚠ ("Atenção") | `.ss-timeline` com `<time>` e `li.is-alert` | `MvItineraryStop(endTime:, alert:)` |
| Estrelas | `SsRating(value, max: 5, size: 18, onChanged: (int) {}, label:)`: leitura com meia; editável com uma estrela por toque (alvo 48) e ajuste do leitor de tela | `Ss::RatingComponent(value:, max: 5, name:, label:, size: :sm/:md/:lg, id:)`: sem `name:` é o `.ss-stars` (agora com `--max`/`--star-size`); com `name:`, `.ss-rating` com um rádio por estrela (sem JS) | `Stars` (viagens) |
| Comparação | `SsCompareTable(caption:, plans: [SsComparePlan(name, price:, recommended:)], features: [SsCompareFeature(label, values, best:, mono:)], columnWidth: 132, labelWidth: 132)` | `Ss::CompareTableComponent` (já havia) + `best:` (índice da célula em verde) e `mono: false` por linha | `CompareTable` (viagens) |
| Ajustes | `SsFilterChip` com "…" (estourava 35 px a 1,3×); `SsSparkline(target:, markMin:)`; `SsButton(trailingIcon:)` e `SsButton.text(trailingIcon:, tone: SsTone.warning, onDark: true)`; `SsDelta.neutral('0%')`; `SsCountdownRing(warnAt: 2)`; `SsProportionBar(onDark: true, legendValue: SsLegendValue.count)`; `SsReorderableList(primary: false)` | `.ss-chip > span` com "…"; `ss_sparkline(target:, mark_min:)`; `.ss-delta` sem classe já era o neutro; `ss_countdown(warn_at:)` (`data-tone="warn"/"over"`); `.ss-proportion.is-on-dark` | `ActionChip` do assistente, `McSparkline`, "Usar inteira" sobre a câmera, `McSpectrum` |

**Só app (Flutter):** `SsSliverHeader(background:)`, `showSsDatePicker`, `SsValidators.qty`/`moneyText`,
`SsNetImage(placeholderColor:)`, `SsReorderableList(primary:)` e `SsButton.text(tone:, onDark:, trailingIcon:)` (no web o
`.ss-btn` já aceita o `<svg>` antes ou depois do texto). Os demais têm o par no web (tabela).

**Alto contraste.** A conta é a mesma nos dois lados: o accent claro vai para o preto e o escuro para o branco, em passos
de 5%, até 7:1 sobre superfície, página, campo e o suave da marca; o sólido (texto branco) também a 7:1. Gradiente e suaves
ficam. No app, um trecho com alto contraste é um `Theme(data: AppTheme.build(b, brand:, highContrast: true))` em `static
final`. No web, `[data-ss-contrast="high"]` também troca `--muted` por `--ink-2` e engrossa `--line`; o `paletas.css` traz
as regras das 30 paletas (`python3 paletas/gerar.py`).

**Escolha livre.** Com `allowCustom`, a 1ª linha vira "Usar “texto”" quando o texto não é igual (sem acento) a um item, e o
Enter usa o item igual ou o texto. `customOf` é obrigatório quando `T` não é `String`. `noneLabel` aparece com a busca
vazia e devolve `customOf('')` (no `String`, `''`).

**Padrões que mudaram.** O calendário do `SsDateField` passa pelo `showSsDatePicker`: título "Escolher data" e botões
"Cancelar"/"Confirmar" do `SsStrings` (antes, os do Material: "Selecionar data"/"OK"). `SsFilterChip` com rótulo maior que
a largura que sobra termina em "…" em vez de estourar. No `SsOfferCard`, selos, ações e menu ficam acessíveis ao leitor de
tela (o rótulo do cartão é o mesmo de antes, mais tipo, unidade, economia e a linha pequena quando houver). No web,
`.ss-chip` e `.ss-tag` ganham `max-width: 100%` e o texto num `<span>` termina em "…".

**Textos novos:** Flutter `estimateLabel`, `removeItem`, `useCustom`, `enterQuantity`, `invalidNumber`, `notNegative`,
`mustBePositive`, `invalidValue`, `ratingOf`, `starCount`, `recommended`, `included`, `notIncluded`, `attention` (pt, en,
es); Rails `rating.field`, `rating.label`, `rating.star_one`, `rating.star_other` (pt-BR, en, es).

## v0.15.2: badge sem estouro, dinheiro com espaço não separável, moeda por código, litro, espera longa e paletas Azul e Petróleo

Etapa 1 da migração do minhas-compras-app e do minhas-viagens-app (`../docs/MIGRACAO-minhas-compras-viagens.md`).
Parâmetros novos opcionais; a API não quebra. Muda o texto do dinheiro (ver "Padrões que mudaram").

| Peça | Flutter | Rails / CSS |
|---|---|---|
| Selo com rótulo longo (num `Wrap`, coluna estreita) | `SsBadge` termina em "…" em vez de estourar (o leitor de tela lê o rótulo inteiro) | `.ss-badge` com `max-width: 100%` e reticências; com ícone ou ponto, o texto num `<span>` (`<span class="ss-badge ss-badge-dot"><span>Ligada</span></span>`) |
| Dinheiro com espaço não separável ("R$" nunca sozinho no fim da linha) | `SsFormats.prefix`/`suffix` com `SsFormats.nbsp` (U+00A0): `money(123456)` → `R$ 1.234,56` | `ss_money` (e quem formata com ele: CountUp, DataTable, MoneyInput, SplitAllocator); `ComponentesUi::Helpers::NBSP`. O JS da gem (`Intl`) já saía assim |
| Moeda por código ISO | `SsFormats.forCurrency('EUR', {base: SsFormats.brl, symbol:})` → `money(4500, f)` = `€ 45,00`; `SsFormats.symbolFor(iso)`, `SsFormats.currencySymbols`, `SsFormats.currencyCode` | `ss_money(45, currency: "EUR")` (já havia) · mesmo mapa `CURRENCY_SYMBOLS` (US$, €, £, CA$, ¥…; fora dele, o código: `CHF 10,00`) |
| Quantidade com unidade | `SsFormats.qty(1.5, 'l')` → `1,5 L` (litro em maiúscula); `qtyUnit(q, unit)` passa a usar o mesmo | `ss_qty(1.5, "l")` → `1,5 L`, `ss_qty(0.25, "kg")`, `locale:` |
| Espera longa (leitura por IA) | `ssRunBlocking(context, task, label:, art:, showElapsedAfter:, cancelAfter:, onCancel:, elapsedLabel:)`; `SsBlockingIndicator(art:, showElapsedAfter:, cancelAfter:, elapsed:)`; sem `onCancel:`, o Cancelar fecha e o `Future` termina com `SsBlockingCancelled` | — (espera bloqueante é do app) |
| Paletas Azul e Petróleo (30 agora) | `SsBrand.azul`, `SsBrand.petroleo` | `data-palette="azul"`, `data-palette="petroleo"` |

**Paletas.** Azul (Minhas Compras) e Petróleo (Minhas Viagens), família Frias, com os tons do `kBrand` de cada app.
Um ajuste para passar o WCAG: o accent claro do Petróleo é `#0E7983` (o `#0E7C86` dá 4,34:1 sobre a página clara
do Flutter `#EEF0F6`; 2,5% mais escuro dá 4,52:1). O gradiente (`brandTo`) segue `#0E7C86`. O `accentSolid*` sai do
gerador (Azul `#2563EB`/`#326DF0`, Petróleo `#0E7983`/`#12828C`).

**Espera longa.** `showElapsedAfter: Duration(seconds: 8)` mostra "12 s · ainda trabalhando, não feche o app" embaixo do
texto; `cancelAfter: Duration(seconds: 15)` só mostra o Cancelar depois disso. Com `onCancel:` (o app cancela o
`CancelToken`), o cartão diz "Cancelando…" e fecha quando a tarefa termina; sem `onCancel:`, fecha na hora e a tarefa
segue, com o resultado descartado. Tradução do erro da API continua no produto.

**Padrões que mudaram.** O dinheiro do `SsFormats` (`money`, `SsAmount`, `SsMoneyField`, teclado, "= R$ 57,50") e do
`ss_money` sai com **espaço não separável** (U+00A0) entre o símbolo e o número, também no euro (`1.234,56 €`) e no
espanhol do web (`1.234,50 R$`). Quem compara texto em teste ou golden com `'R$ 1.234,56'` (espaço comum) troca por
`'R\$\u00A01.234,56'` (Dart) / `"R$\u00A01.234,56"` (Ruby), ou monta o esperado com `money(...)`/`ss_money(...)`. No web,
o `.ss-badge` só de texto passa a `inline-block` com `vertical-align: middle` (para as reticências).

**Textos novos:** Flutter `waitingElapsed` (pt, en, es); Rails `palettes.azul`, `palettes.petroleo` (pt-BR, en, es).

## v0.15: ícones, diálogo, mês, barras, dinheiro com conta, progresso, chat e confete (fase 0 do meu-financeiro)

O que faltava para o meu-financeiro (web e app) migrar sem peça genérica própria. Tudo aditivo; nada quebra da
v0.14.1 (o `SsAmount` só muda dentro de um `SsPrivacyScope(hidden: true)`). Vitrine Rails: grupo "Financeiro
(v0.15)"; vitrine Flutter: seção "Financeiro (v0.15)"; catálogo nos dois lados.

| Peça | Flutter | Rails / CSS |
|---|---|---|
| Ícone por nome (o nome salvo na API desenha o mesmo nos dois lados) | `Icon(SsIcons.named('credit-card'))`, `SsIcons.named(n, solid: true)`, `SsIcons.has`/`resolve`/`names` | `ss_icon("credit-card", size: :xs/:sm/:md/:lg/nil, variant: :solid, title:, css:)`, `Ss::IconComponent`, `ss_icon?`, `ss_icon_names` · `.ss-icon` |
| Diálogo genérico com formulário num turbo-frame | `showSsSheet` (já cobre) | `Ss::DialogComponent(id:, title:, subtitle:, icon:, frame_id:, size: :sm/:md/:lg, close_on_submit:)` + slot `footer` · Stimulus `ss-dialog` · `.ss-dialog-panel` |
| Seletor de mês ‹ Outubro 2026 › | `SsMonthSwitcher` (já cobre) | `Ss::MonthSwitcherComponent(month:, url: ->(m) {…} \| param: :month, min:, max:, frame:)` · `ss-month-switcher` |
| Barras agrupadas/empilhadas com negativos e linha combinada | `SsBarChart(labels:, series: [SsSeries…], line:, stacked:, format:, active:)` | `Ss::BarChartComponent(labels:, series: [{name:, values:, tone:/color:}], line:, stacked:, format:, active:)` · `.ss-barc` |
| Dinheiro com conta ("45+12,50"), sinal e moeda | `SsMoneyField(expression:, signed:, formats:)`, `showSsAmountKeypad(expression:, signed:, formats:)`, `ssEvalAmount` | `MoneyInputComponent(expression:, signed:, currency:)`, `ComponentesUi::AmountExpression` (`.call`, `.cents`), `ss_amount_expression`, JS `ssAmountExpression` |
| Esconder valores | `SsPrivacyScope(hidden:)` (todo `SsAmount` vira "R$ •••"), `SsPrivate` (borra), `SsPrivacyToggle`, `ssPrivacyMask` | `[data-privacy="on"]` + `ss-privacy` (já havia; agora borra também barras, progresso, resultado da conta e linhas da ação) |
| Linha de progresso (orçamento, limite, meta) | `SsProgressRow(label:, value:, limit:, kind: SsProgressKind.limit/goal, format:, icon:, warnAt:, color:, onTap:)` | `Ss::ProgressRowComponent(label:, value:, limit:, kind: :limit/:goal, format:, icon:, warn_at:, color:, href:)` · `.ss-progress-row[data-tone=ok\|warn\|over\|done]` |
| Chat com o assistente | `SsChatBubble`, `SsThinking`, `SsChatInput` (já cobrem) | `Ss::ChatComponent(id:, url:, name:, placeholder:, thinking:, echo:)` + `with_message(from: :me/:ai, text:, time:)` e slot `empty` · `ss-chat` · `.ss-chat-panel`, `.ss-chat-form` |
| Cartão de ação a confirmar ("lançar R$ 45 no Nubank") | `SsChatActionCard(title:, rows:, icon:, state: SsChatActionState.*, busy:, danger:, onConfirm:, onCancel:)` | `Ss::ChatActionComponent(id:, title:, rows:, icon:, confirm_url:, cancel_url:, state: :pending/:confirmed/:cancelled/:failed, result:, danger:)` · `.ss-chat-action` |
| Seção de formulário | `SsFieldGroup` (já cobre) | `Ss::FormSectionComponent(title:, help:, icon:, divider:, columns:)` · `.ss-form-section` |
| Confete | `showSsConfetti` (já cobre) | `Ss::ConfettiComponent(key:, on: :connect/:click)`, `data-action="ss-confetti#burst"`, `window.ssConfetti()` |

**Ícones (fonte única `rails/icones/`).** Heroicons v1 contorno (MIT, `rails/icones/LICENSE-heroicons`, 230) + 9 de
casa no mesmo traço (os do minha-automacao) + 14 cheios, e `aliases.json` com os nomes da v2 (`magnifying-glass` →
`search`, `banknotes` → `cash`, `x-mark` → `x`…). `python3 rails/icones/gerar.py` (no host) escreve
`rails/lib/componentes_ui/icons.rb` e `flutter/lib/src/v15/icon_names.g.dart`; `--check` falha se atrasados. O
par Material de cada nome fica em `flutter/lib/src/v15/icons.dart` (o teste confere que todo nome da gem tem par).
Nome que não existe vira o `question-mark-circle` nos dois lados. O tamanho do `.ss-icon` tem especificidade zero:
a peça que envolve (`.ss-icon-tile svg`…) e o Tailwind (`size-4`) ganham; para passar a um componente, `size: nil`.
No lugar de: `Ui::IconComponent` + gem `heroicon` (meu-financeiro), `icon()` + `app/assets/images/icons`
(minha-automacao), `categoryIcons` (app do financeiro).

**Diálogo.** Link com `data-turbo-frame="<frame_id>"` abre e carrega; a resposta pode trocar o título
(`data-dialog-title`/`data-dialog-subtitle` no frame) e fechar (`[data-ss-dialog-close]`). Envio que deu certo (2xx/3xx)
fecha; 422 fica aberto com o erro. `elemento.ssDialog.open()/close()`.

**Conta no valor.** Mesmas regras nos três lados (Ruby, JS, Dart): vírgula decimal com 1–2 casas, ponto + 3 dígitos é
milhar ("1.500"), ponto com 1–2 casas é decimal ("12.5"), "1,500" é ambíguo (nulo); + − × ÷ * / e parênteses.

**Textos novos:** Rails `chat.*`, `money_input.invalid`, `month_switcher.*`, `progress_row.*`; Flutter `hiddenValue`,
`showValues`, `hideValues`, `invalidAmount`, `calculator`, `toggleSign`, `progressOf/Left/OverBy/ToGo`, `goalReached`,
`chatAction`, `chatConfirmed`, `chatCancelled`, `chatFailed` (pt, en, es).

**Catálogo web:** as `<section>` da v0.15 saem de `rails/sample/script/catalogo_v015.rb`
(`bin/rails runner script/catalogo_v015.rb` em `sample`), renderizando os componentes de verdade.

## v0.14.1: rótulo com ícone, painel rebaixado e o quadro de arrastar no web

Pedido do minha-automacao (recursos do tile iguais no web e no app; primeira configuração sem painel nem
quadro próprios). Tudo aditivo; nada quebra da v0.14.0. Vitrine Rails: "Painéis (v0.14)"; catálogo nos dois lados.

| Peça | Flutter | Rails / CSS |
|---|---|---|
| Rótulo com ícone (recurso do tile: brilho, modo, nível) | `SsFieldLabel(text, icon:)` | `<span class="ss-label"><svg/>Brilho</span>` (`.ss-label:has(> svg)`) |
| Linha de valor com ícone | `SsValueRow(label, value, icon:)` | `<div class="ss-value-row"><span><svg/>Umidade</span><span>9 %</span></div>` |
| Ícone no slider e no campo −/+ | `SsFieldLabel(icon:)` em cima do `SsSlider`/`SsStepper` | `RangeComponent(icon:)` também na variante padrão, `StepperInputComponent(icon:)` |
| Painel rebaixado (bloco dentro de um passo/card) | `SsCard(soft: true)` | `.ss-card.is-soft` |
| Quadro de arrastar: coluna, título e cartão | `SsKanban` (já cobre) | `.ss-kanban-col` (`.is-over`), `.ss-kanban-head`, `.ss-kanban-card` (`.is-dragging`), `.ss-kanban.is-wrap` (grade em vez de rolar) |

## v0.14: nota, tarefa com comando, tema em amostra e o que sobrava de genérico no produto

Pedido do minha-automacao (nenhuma peça genérica no CSS do produto: painéis, aparência, mapa, mídia, relatório da
migração). Tudo aditivo; nada quebra da v0.13. Vitrine Rails: grupo "Painéis (v0.14)"; vitrine Flutter: seção
"Painéis (v0.14)"; catálogo nos dois lados.

| Peça | Flutter | Rails / CSS |
|---|---|---|
| Nota no lugar do conteúdo ("nada agora", "escolha a fonte"; tom pinta o ícone, aviso pinta a frase) | `SsNote(text, icon:, tone: SsTone.neutral)` | `Ss::NoteComponent(text:, icon:, tone: :muted/:accent/:success/:warn/:danger)` (ou bloco) · `.ss-note[data-tone]` |
| Tarefa com comando (a linha marca, × remove, marcada riscada) | `SsTaskItem(label, done:, onChanged:, onDelete:, deleteTooltip:)` | `.ss-checklist li > button[role=checkbox][aria-checked]` + `.ss-checklist-x` (`aria-disabled` trava) |
| Foto no ícone tonal | `SsIconTile(icon, image:)` (o ícone fica enquanto carrega ou se falhar) | `<span class="ss-icon-tile"><img src alt=""></span>` |
| Ícone âmbar de energia/luz | `SsIconTile(tone: AppColors.aquecFg)` | `.ss-icon-tile.is-heat` (+ `.is-grad`) |
| Tema numa amostra (galeria de temas) | `SsPalettePicker` (já cobre) | `label.ss-swatch > input[type=radio]` (rádio escondido, anel na marcada), `.is-block`, `--p1..--p4`, `--ss-swatch-wall` |
| Botão sobre o gradiente (herói) | `SsIconTile(onGradient:)`/`SsTopBar` (já cobrem) | `.ss-btn.is-on-grad` |
| Item que é botão (foca algo na tela) | `SsListItem(onTap:)` (já cobre) | `button.ss-item` (sem borda, hover, `disabled`) |
| Peça dentro de outro card, sem moldura | — | `css: "is-flush"` no `MediaPlayerComponent`, `JobProgressComponent` (e `.ss-card.is-flush`) |
| Superfície do card por token (tema de vidro do produto) | `SsGlass`/tema (já cobre) | `--ss-card-bg`, `--ss-card-border`, `--ss-card-filter` no `.ss-card` e no `.ss-device` |
| Etiqueta com a cor do usuário | — | `.ss-label-chip` (`--c`) (saiu do minha-automacao) |
| Barras em pílula num card estreito | `SsPillBars(height:)` (já cobre) | `.ss-bars` com `--ss-bars-h`, barra que afina, `.ss-bar.is-empty`, rótulo vazio some |
| Câmera: ação que alterna | `SsCameraTile` (já cobre) | `.ss-cam-actions > [aria-pressed=true]` na cor da marca |

## Verificar

```bash
# Flutter (na raiz do repo)
podman run --rm --security-opt label=disable -v "$PWD":/r -w /r/flutter -v flutter_pub350:/root/.pub-cache localhost/flutter:3.50.0 \
  bash -c 'git config --global --add safe.directory "*"; flutter pub get; dart format --set-exit-if-changed lib test example bin; flutter analyze; dart run bin/conferir_espacamento.dart lib; flutter test'
# Capturas da densidade (compacta, padrão, confortável; claro e escuro): DENSIDADE_SAIDA=<pasta> flutter test test/densidade_test.dart
# Rails
podman run --rm -v "$PWD":/r -w /r/rails/sample -v cui_sample_gems:/usr/local/bundle localhost/ci-ruby:3.3-suite \
  bash -c 'bundle install --quiet; bin/rails test; bin/rails tailwindcss:build'
# Gerados (no host): python3 paletas/gerar.py --check; python3 rails/icones/gerar.py --check
# Trava de fontes (no host): python3 scripts/test_conferir_fontes.py; scripts/conferir-fontes.sh
```

## Catálogo e SVG

`flutter/test/catalogo.dart` e `rails/catalogo/index.html` descrevem cada
componente (estados e comportamentos). A skill `componentes` exporta tudo em SVG
(`/componentes --export`). Componente novo = entrada no catálogo na mesma mudança.

## Versões

Tag `vX.Y.Z` a cada mudança, e os produtos apontam para a tag. Mudança que
quebra (renomear componente, tirar token) sobe o X, e o produto atualiza quando quiser.

- `v1.143.0` (01/01/2027): seção "v1.143.0". Menor, nada muda a 100%/1,0×: com fonte grande o valor e a legenda do `SsListItem` descem para baixo do título a partir de 1,3× de escala, a cabeça e o pé do `Ss::ProgressRowComponent` quebram linha, e a busca do `FilterBar`, a tabela empilhada e a faixa de KPIs cabem em 390 px a 160% (minhasuite/issues#536).
- `v1.142.0` (01/01/2027): seção "v1.142.0". Menor, visual: os CSS `v14_*` em diante da gem (38 arquivos com achado) na escala de espaçamento e a trava do CSS bloqueante para todos os CSS da gem, sem lista de migrados, com 13 exceções do teto de 20 (minhasuite/issues#482).
- `v1.141.0` (01/01/2027): seção "v1.141.0". Menor, só CSS do web: a barra do `Ss::AppShellComponent` e a escala (`Ss::RosterGridComponent`) cabem em 390 px com a fonte a 1,6× (container query em rem: botões a 44 px, espaço menor, nome da marca fora na barra estreita, grade e faixa dos dias rolando no próprio bloco e a troca grade ↔ lista pela largura do bloco); **a barra e a escala mudam no celular em todo produto que subir a tag**, nada muda no computador a 1× (minhasuite/issues#535).
- `v1.140.0` (01/01/2027): seção "v1.140.0". Menor, visual: os CSS `v10_*` a `v13_*` e `v1100`–`v1340` da gem (31 arquivos) na escala de espaçamento e na lista `MIGRADOS` da trava do CSS, com 13 exceções no total (parte 5b de minhasuite/issues#447, card minhasuite/issues#481).
- `v1.139.0` (01/01/2027): seção "v1.139.0". Menor, acréscimo: `SsBoletoCard` ↔ `Ss::BoletoCardComponent`, o cartão da guia/boleto a pagar (valor com centavos menores, vencimento, composição com total, linha digitável em blocos com "Copiar código" e o estado em aberto, vencido, pago ou expirado), par novo no `paridade.yml` (minhasuite/meu-contador#3).
- `v1.138.0` (31/12/2026): seção "v1.138.0". Menor, acréscimo: `id:`/`data:` no item, `aria:`/`submitting:`/`confirm:` nas ações e `drawer: true` (a lista numa gaveta) no `Ss::AttentionLineComponent`; contraste do herói (`.ss-hero .ss-kicker` a 92% e o `.ss-glass` do herói como véu escuro, muda o visual em todo produto); no celular, o valor do KPI no degrau de título e a seleção do cartão sem cobrir a data (minhasuite/meu-financeiro#219).
- `v1.137.0` (31/12/2026): seção "v1.137.0". Menor, acréscimo: `Ss::HeroSlotComponent`/`ss_hero_attrs` (a marca do herói), par web do `SsHeroSlot` que sai do `so_app`, e o respiro do fim do conteúdo com o botão encaixado também de 1280 px em diante (minhasuite/minhas-vendas#199).
- `v1.136.0` (31/12/2026): seção "v1.136.0". Menor, acréscimo, nada muda para quem não usa: `Ss::AttentionLineComponent(items:, footer:, id:, title:)`, o par web do `SsAttentionLine` (a linha que resume os avisos no tom mais grave e abre a lista num `Ss::DialogComponent`), que sai do `so_app` do `paridade.yml` (minhasuite/meu-gestor#257).
- `v1.135.0` (31/12/2026): seção "v1.135.0". Menor, acréscimo: minhasuite.svg e minhasuite-favicon.svg (a marca-mãe) na família; o gerador usa o favicon próprio, a cor fixa `#1E1A38` e sai com os avatares de perfil; o `.ico` deixa de sair recortado; pacote e gem não mudam (minhasuite/issues#528).
- `v1.134.1` (31/12/2026): seção "v1.134.1". Correção, nada muda no pacote, na gem nem no desenho: os 10 SVGs de `marca/icones/` com ids únicos prefixados pelo produto (antes repetidos entre os ícones e, em 7, no próprio arquivo, e um ícone inline pegava a cor ou a sombra do outro), com as saídas do gerador iguais, e a trava `scripts/conferir-ids-svg.py` no job `gerados` da CI (minhasuite/issues#431, minhasuite/issues#522).
- `v1.134.0` (31/12/2026): seção "v1.134.0". Menor, acréscimo: meu-contador.svg na família (11 ícones); pacote e gem não mudam (minhasuite/issues#527).
- `v1.133.0` (31/12/2026): seção "v1.133.0". Menor, nada sai: `scripts/conferir-fontes.sh --produto <raiz>` confere o `lib/` de um app Flutter (tamanho de fonte literal e os nomes antigos `micro`/`label`/`meta`/`sub`/`set`/`md`/`lg`/`headerTitle` do `AppType`, com o nome novo na mensagem; sem `lib/` sai com 2) e o passo pronto para a CI do app, que acha o script da mesma tag pelo `.dart_tool/package_config.json`; o pacote e a gem não mudam (minhasuite/issues#461).
- `v1.132.0` (31/12/2026): seção "v1.132.0". Menor, acréscimo, nada muda para quem não usa: `SsAmbientLight` (a cor dominante da foto, menos saturada e misturada ao fundo, num degradê parado no topo, com texto e ícones da barra de status a 4,5:1 ou mais com qualquer foto), a opção `ambient:` do `SsSliverHeader` (pinta a faixa da barra de status e da barra) e o `SsHalo`/`SsHeroCard(halo: true)` (brilho atrás do número de destaque só no escuro) (minhasuite/issues#465).
- `v1.131.0` (31/12/2026): seção "v1.131.0". Menor, nada sai, mas **o visual muda**: a escala de fontes tem 6 degraus (caption 12, detail 14, body 16, title 20, screenTitle 28, statNum 34) no `AppType` e em `--ss-text-*`/`text-caption` … `text-stat-num` na gem; `AppType.body` vai de 15 para 16, 13 vira 14 e nada fica abaixo de 12; `micro`/`label`/`meta`/`sub`/`set`/`md`/`lg`/`headerTitle` são apelidos `@Deprecated` que **saem na versão seguinte** (o `flutter analyze` do produto acusa: troque pela tabela da seção no PR que sobe a tag); todo `font-size` da gem usa `var(--ss-text-*)` e passa a seguir a densidade; a trava `scripts/conferir-fontes.sh` reprova tamanho literal na CI.
- `v1.130.0` (30/12/2026): seção "v1.130.0". Menor, a assinatura não quebra, só a cor: o `SsButton` primário pinta com o `accentSolid` (no escuro o branco sobre o `accent` dava 3,2:1) e o texto do `SsBadge` `ghost` passa a `ink2` (minhasuite/issues#445).
- `v1.129.0` (30/12/2026): seção "v1.129.0". Menor, a assinatura não quebra, mas **o visual muda alguns px**: os respiros das peças de `flutter/lib/src/v14` em diante (`v1xxx`, `v19/*`, `v20`…`v28`) foram para a grade de 8 pelo `SsSpace` e pelos tokens da densidade; mais de 4 px em `SsAuthCartaz`, `SsSideMenu` (linhas 4 px mais altas), pílulas do `SsTreeView` e do `SsWhatsNew`, `SsJobProgress`, `SsNfeCard`, `SsCaptureHub`, `SsChatActionCard` e `SsNewsDialog`. Padrão que mudou: `SsDetentSheet`/`showSsDetentSheet` `padding` 20 → 24 dos lados. 5 exceções com motivo. O pacote inteiro está na escala e **a trava `conferir_espacamento` passa a reprovar na CI** (minhasuite/issues#450). Confira as telas ao subir.
- `v1.128.0` (30/12/2026): seção "v1.128.0". Menor, nenhuma classe muda de nome, mas **o visual de respiro do web muda alguns px**: padding, margin e gap de `engine.css`, dos `v09_*.css` e do `safe_area_web.css` foram para a escala `SsSpace` (passo mais perto; as contas com multiplicador da densidade viraram o token mais perto). Mais de 4 px só em `.ss-empty`, `.ss-choice`, `.ss-dialog-body` e `.ss-file-drop-zone`. Acréscimo: a trava do CSS (`trava_espacamento_test.rb`, exceção `/* ss-space: ok <motivo> */`), que reprova esses arquivos e só relata os demais (minhasuite/issues#451). Confira as telas ao subir.
- `v1.127.0` (30/12/2026): seção "v1.127.0". Menor, a assinatura não quebra, mas **o visual muda alguns px**: os respiros das peças de `flutter/lib/src/v09`, `v10`, `v12` e `v13` foram para a grade de 8 pelo `SsSpace` e pelos tokens da densidade (sem conta com número em cima do token); cards com 20 → 24, `SsDataTable` com a célula em 8/12/16, e caixa de altura fixa em volta de uma peça pode estourar. Nenhum valor padrão de parâmetro mudou; 7 exceções com motivo. A trava zera nas quatro pastas (`conferir_espacamento_pastas_test`) e segue em `--relatorio` na CI (minhasuite/issues#449).
- `v1.126.0` (30/12/2026): seção "v1.126.0". Menor, a assinatura não quebra, mas **o visual muda alguns px**: os respiros das peças da raiz de `flutter/lib/src` foram para a grade de 8 pelo `SsSpace` (6 → 8, 10 → 12, 14 → 16, 20 → 24); caixa de altura fixa em volta de uma peça pode estourar. Padrões que mudaram: `showSsSheet`/`SsSheet` `padding` 20 → 24 dos lados e o `contentPadding` horizontal do campo no `AppTheme` (`padX - 2` → `padX`). As subpastas ficam para as próximas partes; a trava segue em `--relatorio` na CI (minhasuite/issues#448).
- `v1.125.0` (30/12/2026): seção "v1.125.0". Menor, a assinatura não quebra: `ssEdgeToEdge()` (o helper do `main` e da volta da tela cheia) e `SsSystemBars` (no `builder:` do `MaterialApp`: ícones das barras pelo tema e a faixa da cor da superfície só sob os 3 botões). Padrão que mudou: o `SsAdaptiveScaffold` largo recua o corpo da direita (3 botões no paisagem) e tira a esquerda e a direita do `MediaQuery` do corpo. No app: chamar o helper, pôr o `SsSystemBars`, tirar o `SystemChrome` à mão e o `SafeArea` duplicado das telas do shell (minhasuite/issues#462).
- `v1.124.0` (30/12/2026): seção "v1.124.0". **Muda o visual da densidade** no web e no app (linhas, gaps e cards mudam alguns px: o card do padrão vai de 20 para 16 px no web, o do compacto de 14 para 12, o confortável vai a 24 de lateral nos dois e de card no app, e as linhas do app sobem 2 px), porque os respiros das três densidades passam a sair só da escala nova `SsSpace` (4, 8, 12, 16, 24, 32, 48) e ficam iguais no web e no app; `SsDensity.space(v)` arredonda para a escala. Acréscimo: `SsSpace` e a trava `dart run componentes_ui:conferir_espacamento` (minhasuite/issues#447). Confira as telas ao subir.
- `v1.123.0` (30/12/2026): seção "v1.123.0". Acréscimo, nada muda fora das peças novas: `SsAttentionLine` (a linha que resume os avisos e a folha da lista, com `SsAttentionItem`/`SsAttentionAction`), `SsFabScaffold`/`SsFabScope` (o respiro do botão flutuante dado pelo pacote no `SsScreenHeader` e no `safeListPadding`, que some sem o botão e não dobra), `SsHeroSlot` (a marca do herói) e o `ssHomeScreenCheck` no `testing.dart` (herói primeiro, nada sob o botão, 4 modos e PNG) (minhasuite/issues#438).
- `v1.122.0` (29/12/2026): seção "v1.122.0". Acréscimo: a família de ícones em `marca/icones/` (10 SVGs, `familia.png` e o gerador em container) e `ss_app_icons_tag` (SVG, `.ico`, apple-touch e manifest no `<head>`, cada caminho configurável); `ss_favicon_tag` igual (minhasuite/issues#431).
- `v1.121.0` (29/12/2026): seção "v1.121.0". Acréscimo, nada muda no `componentes_ui`: o pacote `meulog` (pasta `meulog/`, `path: meulog`), o cliente do meulog que saiu do `sdk/flutter` do meu-log, com DSN, sessão, `identify` e `screen` (minhasuite/issues#417).
- `v1.120.0` (29/12/2026): seção "v1.120.0". Menor, a assinatura não quebra: o `SsAuthLayout` padrão é o login dos apps e não rola (o cabeçalho desce de degrau pela altura; o formulário não encolhe; área segura em cima e embaixo; com o teclado sobe só o necessário para o campo e o Entrar), `footer:` novo nele, a peça `SsAuthLegalLinks` (Termos de uso | Política de privacidade) e o `scrambleTitle` com padrão `false` no Flutter (padrão, `.folhinha` e `.cartaz`) (minhasuite/issues#428).
- `v1.119.0` (24/12/2026): seção "v1.119.0". Acréscimo, nada quebra no toque: o D-pad da TV no `SsOpenCard` (anel, OK e `autofocus:`), no `SsSnapCarousel` (setas trocam o item, foco no centro), no `SsListItem(contextActions:)`/`SsContextMenu` (segurar o OK abre o menu, `SsContextMenu.openFromFocus()`), no `SsCameraTile` (foco e OK), no `SsStateBands` (setas entre os trechos), `SsCard(autofocus:)` (e a seta que entra no controle de dentro), o `SsSegmented` e o `SsSearchField` pelo D-pad, a seta que sai do `SsTextField` de várias linhas e o Voltar do detalhe do `SsSplitView` lado a lado, o anel do `SsNotificationTile` em volta do cartão inteiro e o `SsPressable(focusRing:)`/`SsFocusRing(ring:)` (minha-automacao-app#36).
- `v1.118.0` (24/12/2026): seção "v1.118.0". Acréscimo, nada quebra: `SsTvNotice(actions:, errorIcon:, note:)` com `SsTvNoticeAction`, a `SsTvConfirm` (foco em Cancelar, Voltar e 10 s sem tecla cancelam), os textos `SsStrings.tvConfirmTitle`/`tvConfirmHint`/`tvActionsHint`, o `confirm:`/`confirm_title:` nos botões de resposta do `Ss::NotificationCenterComponent` e o `confirm_title:` do `Ss::ButtonComponent` (minha-automacao-app#40).
- `v1.117.0` (24/12/2026): seção "v1.117.0". Acréscimo, nada quebra: `SsSwap` ↔ `Ss::SwapComponent`/`ss-swap`, a troca de conteúdo com efeito em registro (`none`, `fade`, `slide`, `zoom`; efeito novo = uma entrada, `SsSwapEffects.register` / `registerSwapEffect` + `Ss::SwapComponent.register`), tempo dos tokens e Reduzir movimento = `none` (minhasuite/issues#409).
- `v1.116.0` (24/12/2026): seção "v1.116.0". Acréscimo, nada quebra no toque: `SsKeyWake` (a primeira tecla só acorda o quiosque escurecido), o anel e o OK nas linhas do menu (`SsMenuSwitch`, `SsMenuRow`, `SsMenuCard(focusRing:)`) `SsIconButton(onFocusChange:, focusNode:)` e `SsFocusEdge` (a seta sai da rota da aba para a peça da casca) (minha-automacao-app#34).
- `v1.115.0` (24/12/2026): seção "v1.115.0". Acréscimo, nada quebra: `SsTvNotice`/`SsTvNoticeLevel`, o aviso na tela da TV, e os textos `SsStrings.tvAcknowledge`/`tvBackHint` (minha-automacao-app#30).
- `v1.114.0` (24/12/2026): seção "v1.114.0". Acréscimo, nada quebra no toque: `SsFocusRing`, `SsBackKey` e o token `SsColors.focusRing`; as peças que recebem foco ganham o anel do D-pad/teclado e o segurar o OK, o `SsPressable` com toque ganha foco e `ActivateIntent`, o `SsTextField` só abre o teclado no OK, o menu lateral recebe o foco e o diálogo de confirmar abre no Cancelar (minha-automacao-app#28).
- `v1.113.0` (23/12/2026): seção "v1.113.0". Acréscimo, nada quebra: o item com `data-ss-animated-list-enter` (filho direto de uma lista `ss-animated-list`) entra abrindo espaço ao carregar a página, no refresh por morph e no render de frame; a marca sai ao animar (o cache do Turbo não repete, a prévia não anima) e Reduzir movimento mostra na hora; `Ss::AnimatedListComponent::ENTER` (minhasuite/issues#383).
- `v1.112.2` (23/12/2026): seção "v1.112.2". Correção, nada quebra: o título que se decifra (`mono: false`) mede a camada de novo quando as linhas do texto final mudam (fonte que chega no meio, outra largura); antes, na 1ª visita, desenhava uma linha a mais por cima do subtítulo (minhasuite/issues#378).
- `v1.112.1` (23/12/2026): seção "v1.112.1". Correção, nada quebra: o fundo do `SsSideMenuHost` aberto sai da árvore do leitor de tela (era um nó da tela inteira, tocável e sem rótulo); fica o "Fechar" (minha-automacao-app#23).
- `v1.112.0` (23/12/2026): seção "v1.112.0". Acréscimo opcional, nada quebra: `SsMorphButton(confirm:)` pergunta antes de virar carregando (anel e barra, também com controller); recusar ou fechar deixa o botão parado, sem animar nem vibrar (no web, o `data-turbo-confirm` do form já vem antes); no web, a barra com `block: false` alarga no fim até caber o "Não deu certo"/"Pronto" e volta à largura medida (minhasuite/issues#391).
- `v1.111.0` (23/12/2026): seção "v1.111.0". Acréscimo, a API não quebra: o `SsPlansView` mostra os planos num `SsSnapCarousel(depth: true)` (abre no plano atual pago, senão no Max; altura do cartão mais alto; recursos que rolam dentro do cartão com o botão à vista; `SsPlanCard(fill:)`), o `SsSnapCarousel(depth: true)` só repassa o toque ao central (tocar no vizinho o traz para o centro), sem indicador/setas com um item, e o `Ss::SnapCarouselComponent(select: true)` marca o rádio do slide do meio (minhasuite/issues#379).
- `v1.110.0` (23/12/2026): seção "v1.110.0". Acréscimo opcional, nada quebra: o arrastar com ações na central de notificações, `SsNotificationCenter(swipeActions: true)` ↔ `Ss::NotificationCenterComponent(swipe: true)` (Lida, Silenciar e Arquivar; nas arquivadas, Desarquivar), desligado por padrão (minhasuite/issues#373).
- `v1.109.0` (23/12/2026): seção "v1.109.0". Correção, nada quebra: o Stimulus `ss-row-swipe` não liga o gesto na linha sem nenhum botão (ações vazias ou só com `.ss-row-swipe-hide`): ela não arrasta e o toque a abre como sem o gesto, no `tr` da tabela em cartão e na lista; o balão (`Ss::PopoverComponent`) nas ações do gesto tem a largura dos outros botões e abre dentro da tela com a linha arrastada (minhas-vendas#189). HTML e Flutter iguais.
- `v1.108.0` (23/12/2026): seção "v1.108.0". Acréscimo opcional, nada quebra: `SsMorphController` (`start`, `progress`, `succeed`, `fail`, `cancel`) e `SsMorphButton(controller:)` comandam o botão anel ou barra de fora, com o estado no controller (o botão remontado nasce no estado atual); `el.ssMorph.cancel()` no web volta à pílula sem resultado (meu-financeiro#212).
- `v1.107.0` (23/12/2026): seção "v1.107.0". Acréscimo opcional, nada quebra: `Ss::FilterInputComponent(collapsible: true, name:)` põe a busca pela lupa num `<form>` GET (o `<input>` com o `name`, sem o `ss-filter`; Enter envia; Esc com texto limpa e, se o campo nasceu com valor, envia; vazio fecha) e o "/" da moldura (`ss-shell#slash`) abre a lupa fechada com `data-ss-search` e põe o foco no campo (minhas-vendas#188). Sem `name:`, HTML igual. No Flutter, o botão "Buscar" da lupa fechada do `SsSearchField(collapsible: true)` passa a ter o alvo de 48 × 48 no leitor de tela (antes 44).
- `v1.106.0` (22/12/2026): seção "v1.106.0". Acréscimo opcional, nada quebra: `SsNotificationItem(swipeActions:)` mostra os botões do aviso ao arrastar para a esquerda (modo de botões do `SsSwipeAction`); com o `archive:` da central, o Arquivar vira o último botão; `SsNotificationCenterController.replace(item)` troca o aviso carregado sem reler (minha-eva-app#18). Só Flutter: no web os `actions:`/`mute:` do item já ficam à vista.
- `v1.105.0` (22/12/2026): seção "v1.105.0". Acréscimo opcional, nada quebra: `SsChatActionCard(successCheck: true)` põe o ✓ de sucesso ao lado da frase do confirmado (nasce do carregando ao confirmar, com a vibração uma vez e a altura animada; parado no cartão que já abre confirmado) e `SsSuccessCheck(done: true)` mostra o ✓ pronto, sem animar nem vibrar (minha-eva-app#16). Só Flutter: o `Ss::ChatActionComponent` ainda não tem o ✓.
- `v1.104.0` (22/12/2026): seção "v1.104.0". Acréscimo, sem quebra: `Ss::DataTableComponent#actions(swipe: true)` liga o arrastar com ações da v1.85.0 no `tr` da tabela em cartão (celular, toque); na tabela larga e com o mouse nada muda. `.ss-row-swipe-only`/`.ss-row-swipe-hide` escolhem o que aparece no gesto, e o menu ⋮ (`Ss::PopoverComponent`) vira botão dele. Sem `swipe:`, HTML igual. App sem mudança.
- `v1.103.0` (22/12/2026): seção "v1.103.0". Acréscimo que muda o comportamento onde já usa (como a v1.86.0): o título da tela de entrada (`Ss::AuthLayoutComponent`, 4 variantes ↔ `SsAuthLayout`, `.folhinha`, `.cartaz`) e do onboarding do app (`SsOnboarding`) se decifra uma vez ao abrir, ligado por padrão (`scramble_title: false` / `scrambleTitle: false` / `scrambleTitles: false` desligam). O texto que se decifra ganha o modo que herda a fonte, `SsScrambleText(mono: false, textAlign:)` ↔ `Ss::ScrambleTextComponent(mono: false, once:)` (`.ss-scramble--inherit`), com a reserva feita pelo próprio texto final; o onboarding do web usa esse modo com `tag: :h2` no `.ss-onboarding` (minhasuite/issues#354). Minor; API compatível.
- `v1.102.0` (22/12/2026): seção "v1.102.0". Peça nova nos dois lados, nada quebra: o botão de curtir com o coração que enche como líquido, `SsLikeButton` ↔ `Ss::LikeButtonComponent` com o Stimulus `ss-like-button` e o token novo `SsColors.heart` ↔ `--ss-heart` (onda ao encher, pulo leve no fim, esvazia sem pulo; Reduzir movimento vai direto ao estado final).
- `v1.101.0` (22/12/2026): seção "v1.101.0". Acréscimo opcional, nada quebra: a busca que abre a partir da lupa, `SsSearchField(collapsible: true, collapsedAlignment:)` ↔ `Ss::FilterInputComponent(collapsible: true, align:)` com o Stimulus `ss-search-toggle` (fechada, só a lupa; ao tocar, a caixa se alarga no campo já com o cursor; volta à lupa sem foco e vazia; Esc em dois tempos no web; Reduzir movimento sem animar). Sem `collapsible:`, igual ao de antes.
- `v1.100.0` (22/12/2026): seção "v1.100.0". Acréscimo, sem quebra: o balão de valor do slider fica igual nas duas pontas (setinha no seletor, abre também com o foco do teclado, não sai da borda no mínimo e no máximo, Reduzir movimento sem mola). No app o `SsSlider(showBubble:)` continua ligado por padrão; no web o `Ss::RangeComponent(bubble:)` continua desligado (opt-in), e com `bubble: true` o `.ss-range-bubble` passa a ficar dentro de `span.ss-range-bubble-lane`.
- `v1.99.0` (22/12/2026): seção "v1.99.0". Acréscimo, sem quebra: o menu ⋮/+ (`SsOverflowMenu` ↔ `.ss-menu`) e o balão (`SsPopover` ↔ `.ss-popover`) nascem do centro do botão e voltam para ele ao fechar (escala 0,2 com fade); Reduzir movimento abre e fecha direto. O `SsOverflowMenu` troca o `PopupMenuButton` por rota própria (mesma API, teclado e leitor de tela).
- `v1.98.0` (22/12/2026): seção "v1.98.0". O número do KPI gira do zero com desfoque ao entrar: `Ss::KpiCardComponent(roll_in: true)` e `Ss::KpiStripComponent(roll_in: true)` (no componente ou por item, valendo mais que `count:`) usam o `Ss::OdometerComponent(roll_in: true)`; na faixa, todo valor com dígito gira (inclusive "5 dias", "14h"), e "—" fica parado. Desligado por padrão, HTML igual sem o argumento. Par no Flutter: `SsKpiCard` e `SsOdometer(rollIn:)`, sem mudança em `lib/` (minhasuite/issues#355, meu-gestor#243). Minor; nada quebra.
- `v1.97.0` (22/12/2026): seção "v1.97.0". Acréscimo, sem quebra: variante barra do botão que vira carregando, `SsMorphButton(variant: SsMorphVariant.bar, doneLabel:, failedLabel:)` ↔ `Ss::MorphButtonComponent(variant: :bar, done_label:, failed_label:)`: a pílula vira uma barra fina que enche e termina em botão verde "Pronto ✓" ou vermelho com ✗ e texto curto, com texto AA no claro, escuro e OLED. `SsStrings.failedShort` e as chaves `morph_button.done_short`/`failed_short`. Sem `variant:`, o anel de antes.
- `v1.96.0` (22/12/2026): seção "v1.96.0". O destaque do seletor de abas desliza em todos os casos: `Ss::SegmentedComponent` liga o `ss-indicator` sozinho (soma com o `data: { controller: }` do produto), com `key:` automática nos itens com `href:` (`key:` troca, `key: false` desliga) para continuar o deslize depois da visita do Turbo, 5+ itens e `scroll: true`; a barra de baixo do `Ss::AppShellComponent(tabs:)` ganha a pílula que desliza (soma com o `ss-tab-transition`); Reduzir movimento põe o destaque direto na opção nova. A animação chega quando o produto subir a tag, sem mudar a tela; o `.ss-seg.is-scroll` muda de pintura (o fundo sai do item e vai para a pílula, com o mesmo desenho). App sem mudança em `lib/`, só teste e catálogo (minhasuite/issues#347). Minor; nada quebra.
- `v1.95.0` (22/12/2026): seção "v1.95.0". Saindo do esqueleto, o conteúdo se revela com uma varredura (`SsSkeletonSwitch(skeletonKey:, reveal:)`, `SsAsyncBody(reveal:)`, `SsSweepReveal` ↔ `ss-skeleton` com `data-ss-skeleton-reveal-value` e a classe `.ss-skel-reveal`), o padrão do `SsAsyncBody`/`SsSkeletonSwitch` e do frame do `Ss::SkeletonComponent`; `SsSkeletonReveal.fade`/`"fade"` volta ao crossfade; o `SsAsyncSliver`, o `SsInlineAsync` e o `.ss-skel-in` não mudam (minhasuite/issues#348). Muda a animação padrão; a API não quebra.
- `v1.94.0` (22/12/2026): seção "v1.94.0". `SsAnimatedItem(animateIn:, onRemoved:)` ↔ `Ss::AnimatedListComponent` + Stimulus `ss-animated-list`: o item que entra abre o espaço e o que sai (sem desfazer, ou por `turbo_stream.remove`) fecha, em `li`, `div` e `tr`, com Reduzir movimento (inclusive `.ss-reduce-motion`) e o foco indo ao vizinho; o encolher do `ss-undoable` vira o `ss_collapse.js` comum e passa a fechar a linha de tabela (minhasuite/issues#343). Acréscimo.
- `v1.93.0` (22/12/2026): seção "v1.93.0". Botão ímã: `SsMagnetic(child:, enabled:, maxOffset:)` e `SsButton(magnetic: true)` ↔ Stimulus `ss-magnet` (+ `v1930_ima_web.css`, `--ss-magnet-x/-y`) e `Ss::ButtonComponent(magnet: true)`: com o mouse sobre o botão, ele é puxado até 6 px para o cursor e volta ao sair; parado no toque, com Reduzir movimento, desabilitado ou carregando. Para o site e o botão principal da tela de entrada; nunca em tela de trabalho, lista, formulário ou botão de largura toda (minhasuite/issues#346). Acréscimo; nada quebra.
- `v1.92.0` (22/12/2026): seção "v1.92.0". Carregando que vira check: `SsSuccessCheck(loading:, progress:, loadingColor:)` ↔ `Ss::SuccessCheckComponent(loading:, progress:)` (ação `ss-success-check#done`/`#start`, eventos `ss-success-check:done`/`:start`/`:drawn`, `componentes_ui.interface.loading`): o arco gira, fecha de onde parou e o ✓ se desenha; Reduzir movimento sem animar. O `SsMorphButton` ↔ `Ss::MorphButtonComponent` passa do anel ao ✓ sem corte (minhasuite/issues#341). Minor; API compatível; o fim do Morph muda onde já usa.
- `v1.91.0` (22/12/2026): seção "v1.91.0". `SsSnapCarousel(depth:)` ↔ `Ss::SnapCarouselComponent(depth:)` (`.ss-carousel--depth`, `--dx` no `ss-carousel`): carrossel com profundidade, o central à frente e os vizinhos (até 2 de cada lado) menores, desfocados e por trás; toque no central na área sobreposta; Reduzir movimento com o estado final direto (minhasuite/issues#342). Acréscimo.
- `v1.90.0` (22/12/2026): seção "v1.90.0". `SsAvatarStack(fan:, open:)` ↔ `.ss-avatars--fan` + Stimulus `ss-avatar-fan`: a pilha de avatares que abre em leque com o mouse, o toque e o foco do Tab, o avatar sob o cursor que sobe 4 e passa à frente, Reduzir movimento sem animação, e o "+N" lido como "mais N pessoas" (`SsStrings.morePeople`) (minhasuite/issues#338). Acréscimo.
- `v1.89.1` (22/12/2026): seção "v1.89.1". Levantar e assentar da lista de arrastar iguais nos dois lados: `SsReorderableList` ↔ `Ss::SortableListComponent` com escala 1,02, sombra maior na cor da marca, item que acompanha o ponteiro sem atraso e assenta com a mola ao soltar; Reduzir movimento sem escala nem deslize (no app, o deslizar dos vizinhos do `ReorderableListView` fica; ver a seção). API igual; o movimento muda onde já usa (minhasuite/issues#337).
- `v1.89.0` (22/12/2026): seção "v1.89.0". `SsScrambleText`/`SsScrambleText.cycle` ↔ `Ss::ScrambleTextComponent` (`.ss-scramble`, Stimulus `ss-scramble-text`): texto que se decifra, uma frase ou várias em ciclo, com Reduzir movimento e sem anúncio ao leitor de tela (minhasuite/issues#336). Acréscimo.
- `v1.88.0` (22/12/2026): seção "v1.88.0". `showSsConfirm(hold:)`/`SsConfirmDialog(hold:)` ↔ `data-turbo-confirm-hold` do `Ss::ConfirmDialogComponent` (+ `confirm_hold:` no `ButtonComponent`, `SwitchComponent` e `DeviceTileComponent`, que aceita o rótulo no lugar do true, e `confirm_tone:` nos dois últimos), `SsStrings.holdConfirmLabel` e `confirm_dialog.hold`: o segurar no lugar do OK (minhasuite/issues#364). Acréscimo.
- `v1.87.0` (22/12/2026): seção "v1.87.0". `SsWeeklyHours` (+ `SsTimeRange`) ↔ `Ss::WeeklyHoursComponent` (+ `parse`, `summary`, helper `ss_weekly_hours_summary`): horário por dia da semana com faixas, abrir que copia o dia anterior e erro por dia (minhasuite/issues#324). Acréscimo.
- `v1.86.0` (22/12/2026): seção "v1.86.0". Desfoque de movimento só na vertical enquanto o dígito gira no `SsOdometer` ↔ `Ss::OdometerComponent` (e no `SsKpiCard`/`SsStatCard`/`SsAmount` animados, `Ss::KpiCardComponent` e `ss_amount(animate:)`), nítido parado e desligado com Reduzir movimento (minhasuite/issues#335). API igual; o comportamento muda onde já usa.
- `v1.85.0` (22/12/2026): seção "v1.85.0". Arrastar a linha para a esquerda e mostrar as ações: `SsSwipeAction(endActions:)`/`SsListItem(swipeEndActions:)` ↔ `Ss::RowActionsComponent(swipe: true)` + `ss-row-swipe` (só no toque), linha que para aberta com os botões (Arquivar, Apagar), metade abre, uma aberta por tela, Reduzir movimento sem animação (minhasuite/issues#340). Acréscimo; sem o parâmetro novo, nada muda.
- `v1.84.0` (22/12/2026): seção "v1.84.0". Troca de tema claro ↔ escuro em círculo a partir do botão: `SsThemeReveal` (novo; envolva o app no `builder` do `MaterialApp`, e o `SsAppearancePanel` e o seletor do `SsMenuView` revelam sozinhos) ↔ `ss-theme` da gem (nada a mudar no web; vem ao subir a tag). Menos movimento troca direto (minhasuite/issues#334). Acréscimo.
- `v1.83.0` (22/12/2026): seção "v1.83.0". Avisos empilhados: `showSsToast`/`showSsUndo` empilham em vez de trocar e a `.ss-toasts` da gem empilha com os antigos acima, menores e mais apagados, no máximo 3, repetido que renova e lista ao tocar/passar o mouse (`SsToastStack`, `SsToastStackSpec` ↔ `--ss-toast-stack-*`; minhasuite/issues#339). API igual; o comportamento muda onde já usa.
- `v1.82.0` (21/12/2026): seção "v1.82.0". `Ss::ChatComponent::Message(text:)` entende `**negrito**` (par do `ssBoldSpans`), com escape, e `Ss::ChatActionComponent` pendente sem botões fica só de leitura (minhasuite/minha-eva#26). Só web; API igual.
- `v1.81.0` (19/12/2026): seção "v1.81.0". `SsSoilMoisture` ↔ helper `ss_soil_moisture`: umidade do solo com planta (vaso, terra, água até o valor, planta viçosa/meio caída/murcha, "—" sem leitura, esmaecida com dado velho), transição curta sem loop (minhasuite/issues#310). Acréscimo.
- `v1.80.0` (19/12/2026): seção "v1.80.0". `Ss::AssistantComponent` numa caixa de altura limitada (painel lateral) rola a conversa por dentro e deixa o campo à vista (`.ss-assistant`/`.ss-assistant-main` com trilha de altura). Só web; correção de CSS; API igual.
- `v1.79.0` (18/12/2026): seção "v1.79.0". `SsNotificationItem(footer:)` ↔ `footer:` do item do `Ss::NotificationCenterComponent`: o que vai embaixo do aviso da central, alinhado ao texto, fora do link e do toque (o voto Útil / Não útil da Minha Eva, minha-eva#9). Acréscimo.
- `v1.78.0` (17/12/2026): seção "v1.78.0". `SsChatActionCard(onEdit:, source:, expiresLabel:)` ↔ `Ss::ChatActionComponent(edit_url:, source:, expires_label:)` e os estados `expired`/`replaced` (o cartão de aprovação da Minha Eva), com `SsChatApprovalStrings` ↔ `componentes_ui.chat_approval.*`. Acréscimo.
- `v1.77.0` (15/12/2026): seção "v1.77.0". `Ss::HelpMenuComponent`: `learn_href:` opcional (nil esconde "Aprenda"; sem nenhuma linha não renderiza). Só web; compatível.
- `v1.76.0` (15/12/2026): seção "v1.76.0". `Ss::SignupFormComponent`: criar conta do web igual nos produtos (nome, e-mail, senha com ajuda e mostrar senha, empresa e convite como opção, termos por último) e `f.ss_password_field(reveal: true)`. Só web; peça e opção novas; API igual.
- `v1.75.1` (15/12/2026): seção "v1.75.1". Ctrl+K/Cmd+K da moldura (`ss-shell#search`) ignora `keydown` sem tecla (a escolha de sugestão de `<datalist>` no Chrome não abre mais a busca) e o `:prevent` saiu da ação para dentro do `search`, só na tecla de verdade. Só web; correção; API igual.
- `v1.75.0` (15/12/2026): seção "v1.75.0". `SsLockGate` (bloqueio por biometria/PIN na área logada do app: abertura a frio, volta depois do tempo de graça, capa nos recentes, sem recriar o app), `SsLockResult`, `ssConfirmLockToggle` (ligar a chave só com autenticação) e `SsLockStrings`. Sem plugin nativo: o app autentica por callback. Só app; peça nova; nada quebra.
- `v1.74.0` (15/12/2026): seção "v1.74.0". `Ss::LegalLayoutComponent` (miolo das páginas legais: marca, card com título, data e texto, rodapé com os links e o contato) e o CSS `.ss-legal*`. Só web; peça nova; nada quebra.
- `v1.73.0` (15/12/2026): seção "v1.73.0". "/" na moldura (`ss-shell#slash`: a busca da tela `[data-ss-search]` ou a paleta), `data-ss-single-keys="off"`, `ss-shortcuts` quieto com qualquer diálogo aberto, "Ctrl K de qualquer tela" na paleta ligada à moldura (`anywhere:`), "Ctrl K" como uma tecla só na lista do "?". O `ss-filter-bar` não trata mais o "/". Só web; API igual.
- `v1.72.1` (15/12/2026): seção "v1.72.1". `privacy.hide` pt-BR "Esconder valores" e a dica padrão do `Ss::PrivacyToggleComponent` sempre o `privacy.hide` com a tecla (P), mesmo com `label:` próprio. Só web; só texto; API igual.
- `v1.72.0` (15/12/2026): seção "v1.72.0". `SsAiInboxItem(footer:)` ↔ `footer:` do item do `Ss::AiInboxComponent`: o que vai embaixo da linha da caixa da IA, fora do link e do toque (o voto Útil / Não útil da olhada da Eva, meu-financeiro#172). Acréscimo.
- `v1.71.0` (14/12/2026): seção "v1.71.0". `Ss::PeriodPickerComponent`: De/Até no campo de data pt-BR da gem (dd/mm/aaaa no visível, ISO no hidden com os mesmos `from_name`/`to_name`, calendário da gem); o `min` do Até segue o De no navegador (também no `Ss::DateRangeComponent`). Só web; params e API iguais.
- `v1.70.0` (14/12/2026): seção "v1.70.0". `SsFeedbackVote` ↔ `Ss::FeedbackVoteComponent` (o voto "Útil / Não útil" num aviso da IA: polegar e rótulo em texto, marcado, enviando e erro com "Tentar de novo"), com os textos `SsFeedbackStrings` ↔ `componentes_ui.feedback_vote.*`. Acréscimo.
- `v1.69.0` (14/12/2026): seção "v1.69.0". `ss_trust_clock` pelo `Kernel.format`: hora com minutos não quebra mais o `Ss::ApprovalCardComponent` (e todo componente que usa o helper). Só web; correção; API igual.
- `v1.68.0` (14/12/2026): seção "v1.68.0". `Ss::ConfirmDangerComponent(param:)`: o texto digitado vai no envio (`name` + `form=` no campo, `id` no form do rodapé) para o servidor conferir. Só web; acréscimo; API igual.
- `v1.67.0` (14/12/2026): seção "v1.67.0". `Ss::PaginationComponent(pagy:)`: contador "21–40 de 230 registros" à esquerda dos botões (uma página: só "N registros"; zero: nada), empilhado e centrado no celular, e `inset: true` para o rodapé dentro de card. Só web; acréscimo; API igual.
- `v1.66.0` (14/12/2026): seção "v1.66.0". `ss_favicon_tag(href = nil, type: nil)`: o `<link rel="icon">` único, com `/icon.svg` por padrão e o `type` pela extensão (sem a query) ou explícito; extensão desconhecida sai sem `type`. Só web; helper novo; API igual.
- `v1.65.0` (14/12/2026): seção "v1.65.0". `required:` no `Ss::ComboboxComponent` (o `*` da gem no rótulo e `aria-required` no input; também no modo múltiplo). Só web; acréscimo; API igual.
- `v1.64.0` (14/12/2026): seção "v1.64.0". `error:` no `Ss::ComboboxComponent` (erro do servidor embaixo do campo, `.is-invalid`, `aria-invalid` e `aria-describedby`; também no modo múltiplo). Só web; acréscimo; API igual.
- `v1.63.0` (14/12/2026): seção "v1.63.0". `grid: true` no `Ss::PageComponent` (corpo em grade de uma coluna com 1 rem entre os blocos, `.ss-page-body.is-grid`), no lugar da classe de contorno que os produtos repetiam. Só web; acréscimo; API igual.
- `v1.62.0` (14/12/2026): seção "v1.62.0". `SsApprovalCard` ↔ `Ss::ApprovalCardComponent` ganham o estado falhou (com a mensagem, sem Aprovar) e o aviso de mudança (`notice:`), com os textos `agent.state_failed`, `failed_result` e `notice_title`. Acréscimo.
- `v1.61.0` (13/12/2026): seção "v1.61.0". `SsAiInbox` ↔ `Ss::AiInboxComponent` (a caixa da IA: sugestões, ações preparadas e relatórios, filtro por tipo com contagem, novo marcado, vazios; no app, carregando e erro) e `SsApprovalCard` ↔ `Ss::ApprovalCardComponent` (o cartão de aprovação da IA ou humana: o que muda, o porquê, a validade, Aprovar/Editar/Recusar e os estados pendente, enviando, expirado, executado e recusado), com os textos `SsAgentStrings` ↔ `componentes_ui.agent.*`. Acréscimo.
- `v1.60.0` (13/12/2026): seção "v1.60.0". `Ss::CrudFormComponent` (formulário de cadastro em dois modos: modal global pelo turbo-frame ou página pela URL, com o "Salvar e criar outro" só no modal e só ao criar), `Ss::DialogComponent(mobile: :full)`, esqueleto no frame vazio carregando, foco que volta ao botão que abriu e vai ao 1º campo com erro. Só web; acréscimo.
- `v1.59.0` (12/12/2026): seção "v1.59.0". `SsPagedList.fetch` (busca as páginas, `SsScreenHeader`, estados, grupos com total, `reloadKey` com descarte da resposta antiga), `SsPage`, `SsPagedListState` público (`refresh`, remoção local do "Desfazer") e `SsLoadMore(error:)`. Só Flutter; acréscimo; API igual.
- `v1.58.0` (12/12/2026): seção "v1.58.0". `SsAsyncSliver(hasMore:, onLoadMore:, endLabel:)`: a lista paginada debaixo do `SsScreenHeader`, com o comportamento do `SsPagedList` (pede perto do fim, `SsLoadMore` no rodapé, falha para de pedir sozinha e deixa o "Carregar mais"); `SsStickyActionBar` com o resumo em cima dos botões com a fonte do sistema em 1,3× ou mais. Só Flutter; parâmetros opcionais; API igual.
- `v1.57.0` (12/12/2026): seção "v1.57.0". `SsTextScaleClamp` e `ssMaxTextScale` (teto de 1,6× na fonte do sistema, no `builder:` de todo `MaterialApp`); `ssA11yLargeText` e o padrão da `ssA11yAudit` vêm da mesma constante. Só Flutter; acréscimo; API igual.
- `v1.56.0` (12/12/2026): seção "v1.56.0". `SsAmount.signed` (centavos com o sinal escrito e a cor do sentido; oculto sem sinal nem cor) com os estáticos `signedText`/`signedColor`, e `SsMoneyText` (texto corrido com cada valor em DM Mono, pelo formato do `SsFormats.of`). Só Flutter; acréscimo; API igual.
- `v1.55.0` (12/12/2026): seção "v1.55.0". `Ss::PricingTableComponent` com a página de plano do produto: `price_mode: :both`, `current:`, `badge:`, recurso riscado/negrito, `note:`, preço zero com nota e `with_action(key:)`. Só web; opções novas, opt-in; API igual.
- `v1.54.0` (11/12/2026): seção "v1.54.0". `Ss::ChatComponent(attach:, transport: :event)`: o clipe com `files[]` dentro do `.ss-chat-form` e a linha do anexo escolhido; o envio feito pelo produto pelo evento `ss-chat:submit` (cancelável também no Turbo), para quem responde por SSE; `.ss-thinking[data-label]`; só o vazio no log fica no topo. `Ss::AssistantComponent` repassa os dois e aceita `quota: { exhausted: }`; travado só por `disabled:`, o campo fica com o `placeholder:`. Só web; opt-in; API igual.
- `v1.53.0` (10/12/2026): seção "v1.53.0". `Ss::FabComponent(dock: true)` (`.is-docked`, o botão de todas as telas, como a Eva): abaixo de 1280 px o botão fica no canto, `.ss-actions`/`.ss-sticky-bar`/`.ss-selection-bar` sobem para acima dele, o `<html>` ganha o `--ss-bar-room` maior e o `.ss-shell-main` o respiro com a área segura; só com o botão na tela, sem classe no `<body>`. `f.ss_file_field(icon:)`: botão de ícone no lugar da área de arrastar, para a linha de um chat. Só web; opt-in; API igual (sem `dock:` e sem `icon:` nada muda). Ao subir: `lift: "0px"` → `dock: true` e saem as classes das barras no `<body>`.
- `v1.52.0` (10/12/2026): seção "v1.52.0". FormBuilder: `required: true`/`false` decide o `*` (também sem model); `ss-validate`: foco no 1º campo com erro do servidor (422) ao conectar. Só web; API igual; opt-in.
- `v1.51.0` (10/12/2026): seção "v1.51.0". Tela de Sessões: `SsSession` e `SsSessionsView` (corpo comum ou `.sliver`; aparelho atual destacado e sem botão, encerrar um ou as outras com confirmação de perigo, carregando/erro/sem conexão/vazio e puxar para atualizar; dados e ações do app por callback). Só Flutter; peças e textos novos; API igual.
- `v1.50.0` (10/12/2026): seção "v1.50.0". "Esqueci a senha" (`showSsForgotPassword`, `SsForgotPasswordScreen`, `SsResetPasswordScreen`, `ssResetToken`; validade do link opcional) e escolher/entrar em empresa (`SsCompanyChooseScreen`, `showSsJoinCompanyCode`, `showSsCreateCompany`, modelo `SsCompanyOption`/`SsCompanyInvite`), com as ações por callback no contrato de erro da v1.48. Só Flutter; peças e textos novos; API igual.
- `v1.49.0` (10/12/2026): seção "v1.49.0". `f.ss_date_br_field` e `f.ss_time_br_field` (data dd/mm/aaaa e hora 24h em qualquer idioma do navegador: texto com máscara, hidden com o ISO, calendário da gem em pt-BR; Stimulus `ss-date-field`/`ss-time-field`) e o `Ss::DateRangeComponent` no campo novo (mesmos `from_name`/`to_name`, agora nos hidden). O `f.ss_date_field`/`f.ss_time_field` nativos continuam iguais. Só web; acréscimo; API igual.
- `v1.48.0` (10/12/2026): seção "v1.48.0". Peças de conta: `showSsChangePasswordSheet`/`SsChangePasswordForm` (trocar ou criar senha, mínimo 8, confirmação, erro do servidor no campo por callback), `ssConfirmLogout` (sai direto sem pendências; confirma só com itens sem enviar) e `showSsDeleteAccount` (sempre pede `deleteAccountWord`: EXCLUIR/DELETE/ELIMINAR). Só Flutter; peças e textos novos; API igual.
- `v1.47.0` (10/12/2026): seção "v1.47.0". `SsFirstRun.run` (primeira abertura única dos apps: modal de novidades do portal → folha "O que mudou" → passeio, uma etapa de cada vez, `canShow:` antes de cada uma, marca-visto uma vez só) e `SsFirstRunFeed`. Só Flutter; acréscimo; API igual.
- `v1.46.0` (10/12/2026): seção "v1.46.0". `Ss::PeriodPickerComponent` (mês com setas, atalhos e De/Até, sem JS por links GET, atalho marcado no servidor, modo só atalhos `days_param:`) e o `ss-period-picker` (atalho com um só `change`).
- `v1.45.0` (10/12/2026): seção "v1.45.0". `.ss-page-actions` no canto direito do `.ss-page-head` mesmo com subtítulo longo (título encolhe a partir de 24rem; abaixo de ~640px as ações descem alinhadas à direita) e `single_label:` no item do `Ss::MenuButtonComponent` (com um item só, o botão mostra "Novo cliente"). Só web; API igual (opt-in); muda o cabeçalho com subtítulo longo.
- `v1.44.0` (10/12/2026): seção "v1.44.0". `Ss::ComboboxComponent(multiple: true)`: vários escolhidos como chips com × e hidden `name[]` (mais um hidden vazio, como o `include_hidden`), a escolhida some da lista, Backspace no campo vazio tira o último; só `options:` locais. A lista do combobox não é mais cortada dentro do `Ss::CollapsibleComponent` (só CSS). Só web; parâmetro novo, opt-in; API igual.
- `v1.43.0` (10/12/2026): seção "v1.43.0". `SsAdaptiveScaffold(sideMenu:)` também no modo largo: o pacote monta o `SsSideMenuHost` e o topo do trilho é o botão "Abrir o menu" (`menuBadge:`, `menuButtonKey:`) com a ação principal opcional logo abaixo (`railAction:`); pé vazio. `railHeader`/`railFooter` `@Deprecated` (seguem funcionando sem `sideMenu`; com ele, vale o `sideMenu`). Só Flutter; parâmetros novos, opt-in; API igual.
- `v1.42.0` (10/12/2026): seção "v1.42.0". Card apagado por token, sem opacidade: `.ss-card.is-dimmed` (fora o `.ss-photo`) e o par `SsCard(dimmed:)`. Acréscimo; API igual; linhas apagadas não mudam.
- `v1.41.0` (09/12/2026): seção "v1.41.0". `Ss::SkeletonComponent(frame:)` com `target:`/`class:`/`data:`/`loading: nil`, falha do frame com a nota e "Tentar de novo" no `ss-skeleton`, esqueletos `:chart` e `:kpis` e o carregando `.ss-frame-busy`. Só web; acréscimo.
- `v1.40.0` (09/12/2026): seção "v1.40.0". Texto de espera pelo verbo do botão (`ss_submitting_text`, tabela `submitting_verbs` em pt/en/es) no `f.ss_submit`, `Ss::FormActionsComponent` e `Ss::ButtonComponent(submitting: true / busy: true)`; aviso de erro de rede no Turbo (`ss_net_controller.js`, "Sem conexão" com "Tentar de novo", ligado sozinho), `Ss::ToastComponent(action_label:)`, `ssToast` por JS e o `confirm:` do `Ss::ButtonComponent` em form fora do Turbo (`ss-submit-confirm`). Só web; **muda o texto padrão de espera** ("Salvando…" passa a seguir o verbo) e o erro de rede deixa de ser mudo.
- `v1.39.0` (09/12/2026): seção "v1.39.0". `ss_form_with(dirty: true)` (aviso de alteração não salva no form, sem a barra; sujo calculado na hora, inicial depois dos scripts, 422 nasce sujo), Cancelar do `Ss::FormActionsComponent` descarta sem perguntar e `Ss::DialogComponent` pergunta "Descartar alterações?" antes de fechar com o form sujo. Só web; opt-in; API igual.
- `v1.38.0` (09/12/2026): seção "v1.38.0". `f.ss_file_field` vira a área de arrastar do `Ss::FileDropComponent` dentro do `.ss-field` (rótulo, ajuda, erro e aria como nos outros), `compact: true` para listas, tipo fora do `accept:` recusado com aviso (também no componente) e tipos em texto de gente. Só web; API igual; **muda o desenho** (todo produto que subir a tag recebe a área de arrastar no lugar do input nativo).
- `v1.37.0` (09/12/2026): seção "v1.37.0". `f.ss_money_field` (dinheiro no `FormBuilder`, par do `SsMoneyField`: R$ e centavos menores no campo, à direita, rótulo com `*`, erro do model; coluna decimal por padrão ou `cents: true`; `signed:`, `min:`/`max:` em reais) e o `ss-money` com `unit`/`zero`/`min`/`max` opt-in. Só web; acréscimo; **muda o visual padrão**: o `f.ss_number_field` com `step` decimal ou `"any"` passa a alinhar à direita (API igual; `align: :start` desliga).
- `v1.36.0` (09/12/2026): seção "v1.36.0". `ss_percent` (porcentagem pelo idioma, sem espaço antes do %, `sign:` e `minus:` como no `ss_money`, `nil` → "—"), ao lado do `ss_number`; catálogo `ss-formats`. Só web; só acréscimo; API igual.
- `v1.35.0` (09/12/2026): seção "v1.35.0". `Ss::AppShellComponent`: grupo do menu fechado por padrão, abre sozinho só com o item atual; `open: true` força aberto. Só web; API igual; **muda o padrão** (os web que não passam `open:` veem os grupos fechados ao subir a tag).
- `v1.34.0` (09/12/2026): seção "v1.34.0". `Ss::ErrorPageComponent` (página de erro 404/500 com a marca do produto, sobre o `Ss::EmptyStateComponent`) e o layout `componentes_ui/error` (tema, densidade e a CSS do produto, sem menu logado). Só web; só acréscimo.
- `v1.33.0` (09/12/2026): seção "v1.33.0". `Ss::FilterBarComponent` com `period:` (o `Ss::DateRangeComponent` no "+ Filtro" e um chip só "Período" cujo × tira as duas datas) e `view_param:` (visão marcada por um parâmetro só, com a busca e os filtros mantidos no link); regra de abas e filtros de lista. Só web; opt-in; API igual.
- `v1.32.0` (09/12/2026): seção "v1.32.0". `Ss::SettingsLayoutComponent(tab_title: true)` grava o título da aba "Configurações › <área>" (`content_for :title`, `flush: true`) e `Ss::SettingsLayoutComponent.tab_title(title, área)` expõe a regra. Só web; opt-in; API igual.
- `v1.31.0` (09/12/2026): seção "v1.31.0". Stimulus `ss-reveal` com várias fontes (`data-ss-reveal-name` + `data-ss-reveal-when`, E entre condições, `|` = OU, `!=`) e `data-ss-reveal-disable-value` (desliga os campos dos itens escondidos e religa ao mostrar). Só web; opt-in; API igual.
- `v1.30.0` (09/12/2026): seção "v1.30.0". `SsSortChips`/`SsSortArrow` (fichas de ordenação para lista que não é tabela; o `SsDataTable` usa as mesmas). Só Flutter; nada muda no Rails.
- `v1.29.0` (09/12/2026): seção "v1.29.0". `Ss::DataTableComponent` sem a caixa de 70vh por padrão: a tabela rola com a página; `max_height: "70vh"` (ou outro valor) volta a caixa com cabeçalho fixo. Meta vazia some na linha compacta; barra de seleção quebra linha no celular. Só CSS; API igual; muda o padrão.
- `v1.28.1` (07/12/2026): seção "v1.28.1". Central de avisos no celular: o Silenciar (botão ou menu) e as respostas ficam dentro do cartão e o menu aberto dentro da tela. Só CSS; API igual.
- `v1.28.0` (06/12/2026): seção "v1.28.0". `Ss::ButtonComponent(busy:)` (Stimulus `ss-busy`, par do `SsButton(loading:)`): botão de enviar ocupado e form travado também fora do Turbo. Só web; parâmetro novo, opt-in; API igual.
- `v1.27.1` (06/12/2026): seção "v1.27.1". `SsAuthError` como região viva (o leitor de tela lê o erro de entrar) e `SsSwitch(semanticLabel:)` (chave solta com nome). Parâmetro novo, opt-in; API igual.
- `v1.27.0` (06/12/2026): seção "v1.27.0". Botões no item da lista do sino: `Ss::NotificationListComponent(items: [{ actions: [{ label:, href:, method:, params:, variant: }] }])`, até 3 botões pequenos embaixo do aviso, fora do form/link da linha (ex. "Correto" / "Falso alarme"). Só web; parâmetro novo, opt-in; API igual.
- `v1.26.0` (05/12/2026): seção "v1.26.0". Grade de escala com a pessoa: `SsRosterGrid(onPersonTap:, onPersonAction:)` e `SsRosterPerson(note:, actionLabel:)` ↔ `people: [{ href:, note:, action: }]` do `Ss::RosterGridComponent` (nome que abre a pessoa, "Ver <nome>" na lista do dia e a linha da situação com a ação). Parâmetros novos, opt-in; API igual.
- `v1.25.0` (05/12/2026): seção "v1.25.0". Efeitos de painel, ligados por padrão: sparkline do web com gradiente (id próprio) e ponto no último valor (`area: false` tira o gradiente); transição da sparkline ao trocar os dados (Flutter pelo `SsChartTransition`, web pelo `d`); hover com sombra (`AppShadows.hover`, novo) e subida de 2 px no `SsStatCard`/`SsKpiCard` com `onTap` e no `.ss-kpi-card.is-link`; entrada em cascata no `Ss::KpiCardComponent` (`index:`, `enter: false`), `Ss::MasonryComponent` e `SsMasonry` (`stagger: false`). API igual.
- `v1.24.0` (05/12/2026): seção "v1.24.0". `Ss::FilterBarComponent`: filtros livres (sem `options:`, faixa com `param:` em lista) como chip com ×, `with_fields` (datas e valor no painel do "+ Filtro" com "Aplicar"), `search_form:`/`fields_form:` (`frame:`, `turbo_action:`, `autosubmit:`) e `shortcut: "/"`. Só web; parâmetros novos, API igual.
- `v1.23.0` (05/12/2026): seção "v1.23.0". `Ss::AppShellComponent(tenant_menu: :always)` abre o menu da empresa também com uma só (item atual marcado e o `tenant_footer:` no pé, Esc fecha); o padrão `:auto` mantém o card parado. Só web; parâmetro novo, API igual.
- `v1.22.0` (05/12/2026): seção "v1.22.0". Grade de escala `Ss::RosterGridComponent` ↔ `SsRosterGrid` (pessoa × dia, 1ª coluna parada, legenda acima, célula com sigla e cor lida por extenso) e, abaixo de 600 px, a lista do dia com a faixa de dias; `SsRosterCode` ↔ `.ss-roster-code`. Peça nova; API das outras igual.
- `v1.21.1` (05/12/2026): seção "v1.21.1". Nome do ícone no `Ss::NoteComponent`: `icon: "search"` desenha o ícone do `ss_icon` (aliases da v2, nome desconhecido vira `question-mark-circle`) em vez de imprimir a palavra; SVG já seguro sai igual. String não segura passa a ser nome. Só web; API igual (amplia o que `icon:` aceita).
- `v1.21.0` (05/12/2026): seção "v1.21.0". Vazio da tabela com título e ação: `Ss::DataTableComponent(empty:)` aceita um Hash (`title:`, `text:`, `variant: :nada | :busca`, `primary:`, `secondary:`) que desenha o `Ss::EmptyStateComponent` na célula, e o slot `t.empty { … }` para ação própria; `variant: :busca` traz "Nada encontrado" e "Limpar filtros" (o path mantendo só `sort` e `dir`). A frase continua igual. Só web: o `SsDataTable` do Flutter já tem `emptyTitle`/`emptySubtitle`, e o botão no vazio dele não entra nesta versão.
- `v1.20.0` (04/12/2026): seção "v1.20.0". Formulário de entrar igual nos produtos: `Ss::LoginFormComponent` (slot do Google com o divisor, e-mail, senha, "Lembrar-me" | "Esqueci minha senha", "Entrar" que trava com "Entrando…" e "Criar conta grátis"; textos `componentes_ui.login.*`) e `Ss::GoogleButtonComponent(mode: :gis, width: :fill)` (Stimulus `ss-google-gis`, que também desenha o botão GIS na página que chega pelo Turbo: o produto tira o `turbo-visit-control=reload`). Só web; peça nova e parâmetro novo, nada muda na API.
- `v1.19.2` (04/12/2026): seção "v1.19.2". Nome e CNPJ inteiros no card da empresa da moldura: o nome quebra em até 2 linhas e só depois ganha reticências; o detalhe "CNPJ · papel" quebra nos espaços em até 2 linhas, sem partir o CNPJ. Vale no resumo, na lista de troca e na empresa única. Só web; API igual.
- `v1.19.1` (04/12/2026): seção "v1.19.1". Botões do rodapé do diálogo com a mesma altura visível: aberto sozinho ao carregar (`open: true`, ex. `Ss::NewsDialogComponent`), o foco inicial fica sem o anel até a primeira tecla (`data-ss-quiet-focus`), e o "Fechar" deixa de parecer 8 px mais alto que o "Ver todas as novidades". Causa: o anel do `:focus-visible` no `autofocus`; as caixas já mediam igual. Só web; API igual.
- `v1.19.0` (04/12/2026): seção "v1.19.0". Busca compacta na moldura: o `Ss::AppShellComponent` mostra a busca como botão (lupa + "Ctrl K"; só a lupa abaixo de 1024 px), com o rótulo no `aria-label`, `title=` "Buscar (Ctrl+K)" (I18n `app_shell.search_title`) e `aria-keyshortcuts`. API igual: muda o visual padrão da busca; `search_style: :field` volta ao formato antigo. O produto que passava `search_label:` com o atalho escrito deve tirá-lo ao subir a tag.
- `v1.18.0` (03/12/2026): seção "v1.18.0". Campo desabilitado e somente leitura no web (`.ss-input:disabled`/`[readonly]`, `.ss-affix`, `.ss-money-input`) e no app (`SsTextField(enabled: false)`, `readOnly` sem `onTap`, `SsColors.fieldOff`; `enabled:`/`readOnly:` novos no `SsDateField`/`SsDateTimeField`, `readOnly:` no `SsMoneyField` e no `SsChoiceField`). API igual: muda o visual dos campos desabilitados e somente leitura; o produto com esmaecimento feito à mão deve tirá-lo ao subir a tag.
- `v1.17.0` (02/12/2026): seção "v1.17.0". `Ss::MenuButtonComponent` (um botão que abre a lista de ações, sobre o `.ss-menu`; com um item vira o botão comum, sem itens não mostra nada) e o controller `ss-menu` (Esc, clique fora, escolher, cache do Turbo e a lista dentro da tela). Só web; API igual.
- `v1.16.3` (02/12/2026): seção "v1.16.3". O rótulo escondido de um campo dentro da `DataTableComponent` não estica mais a página (`.ss-dt-scroll` com `position: relative`); `max_height: "none"` documentado (a tabela cresce com a página). API igual.
- `v1.16.2` (01/12/2026): seção "v1.16.2". `f.ss_check_box` dentro do `RepeaterComponent(header:)` não some mais (a regra dos rótulos escondidos pula o `label.ss-check`). API igual.
- `v1.16.1` (01/12/2026): seção "v1.16.1". Novidades: capa de 7rem ao lado do texto no celular (web), capa em cima com letra acima de 1,3x (app) e o "Ver vídeo" alinhado ao texto. API igual.
- `v1.16.0` (01/12/2026): seção "v1.16.0". Novidades depois de entrar: `Ss::NewsDialogComponent` ↔ `showSsNewsDialog`/`SsNewsDialog` (até 3 itens com capa, "Ver vídeo", "Ver todas as novidades" e "Fechar"). Peça nova; nada muda no que existe.
- `v1.15.0` (01/12/2026): seção "v1.15.0". Troca de empresa da moldura web: `detail:` por empresa, `tenant_search:` (busca no menu, automática com mais de 8) e `tenant_footer:` (links no pé). Só parâmetros novos; sem eles o HTML é o de antes.
- `v1.14.8` (01/12/2026): seção "v1.14.8". Logo da empresa: `tenants: [{ logo: }]` no `Ss::AppShellComponent` e `SsIconTile(onGradient: true, image:)`. API igual.
- `v1.14.7` (28/11/2026): seção "v1.14.7". Tudo zero é vazio nos gráficos (`treatZeroAsEmpty`/`treat_zero_as_empty`, `SsStrings.chartEmpty`) e a escala redonda `SsChartScale` ↔ `ComponentesUi::ChartScale`, sem rótulo repetido nas guias. Muda o topo da escala (redondo); API igual.
- `v1.14.5` (28/11/2026): seção "v1.14.5". Só Flutter: `SsGauge`, `SsBigRing` e `SsThermostat` sem estourar com o texto em 1,6x num cartão estreito; as outras peças de medida e cartões de dado conferidos no `ssA11yAudit`. Desenho igual no tamanho normal, catálogo sem mudança.
- `v1.14.4` (28/11/2026): seção "v1.14.4". Só Flutter: `SsPressable(excludeFromSemantics:)` e o `SsDeviceTile` limpo no `ssA11yAudit` (sem tocável sem rótulo por fora; o nó de detalhes cobre o cartão). Desenho igual, catálogo sem mudança.
- `v1.14.3` (28/11/2026): seção "v1.14.3". Só Flutter: `showSsSheet`/`showSsFilterSheet`/`showSsPopover(useRootNavigator: true)` (e as folhas que passam por eles, como o `showSsExplain`) abrem pelo `Navigator` raiz, por cima da barra de abas do `SsNavScaffold`; a chave do `SsDeviceTile` com nó de 48 (`SsTapTarget(semantics: true)`). Desenho igual, catálogo sem mudança.
- `v1.14.2` (27/11/2026): seção "v1.14.2". `SsNotificationCenter(unarchive:, loadArchived:, initialView:)` ↔ `Ss::NotificationCenterComponent(archive_undo:, archived_url:, inbox_url:, archived:)` e `unarchive_href:` por aviso (desfazer do arquivar e a aba Arquivadas), o job do iOS na CI (`ios.yml`) e a origem do logo da Apple escrita (o oficial não entra por licença). Migração: tirar o `showSsUndo` dos apps.
- `v1.14.1` (27/11/2026): seção "v1.14.1". `SsCommand(subtitle:)` (paleta e busca do `SsSideMenu`) ↔ `aria-label` no item com `subtitle:` do `Ss::CommandPaletteComponent`, `SsTextField(textAlign:)`/`SsMoneyField(textAlign:)` ↔ `f.ss_*(align: :end)`, `SsAdaptiveScaffold(tabTransition:)` e `find.ssValue` no `testing.dart`. Muda o padrão do `SsMoneyField` (valor à direita).
- `v1.14.0` (27/11/2026): seção "v1.14.0" (interface e animação). Scrub nos gráficos (`SsScrubDetector` ↔ `ss-scrub`), `SsPeriodCompare` ↔ `Ss::PeriodCompareComponent`, `SsExpandableRow` ↔ `Ss::ExpandableRowComponent`, `Ss::SelectionBarComponent` + `ss-selection`, `showSsSheet(detents:)` ↔ `DrawerComponent(detents:)`, ícone animado na barra, `SsMeshBackground` ↔ `Ss::MeshBackgroundComponent`, odômetro padrão no KPI, `collapseTint`/`collapse_tint`, `SsSuccessCheck` ↔ `Ss::SuccessCheckComponent` (+ `SsSounds`/`ss:sound`), `SsTiltCard` ↔ `Ss::TiltCardComponent`, `SsSharedAxisTransition`/`SsTabHero` ↔ View Transitions + `ss_tab_hero`, `SsSkeleton.of` ↔ `ss_skeleton_for`. Nada quebra na API; muda o padrão do KPI (odômetro) e da troca de aba do `SsNavScaffold`.
- `v1.13.0` (27/11/2026): seção "v1.13.0" (confiança na IA e suíte).
- `v1.12.0` (27/11/2026): seção "v1.12.0" (Kit Brasil). `SsPixCard` ↔ `Ss::PixCardComponent`, `SsNfeCard` ↔ `Ss::NfeCardComponent`, `SsSmartPaste` ↔ `Ss::SmartPasteComponent` (detector igual em Dart, Ruby e JS), `SsPixKeyField`/`SsBoletoField`/`SsCepField`/`SsDocumentField` ↔ `f.ss_pix_key`/`ss_boleto`/`ss_cep`/`ss_document`, QR puro (`SsQrCode`/`SsQrImage` ↔ `ComponentesUi::Qr`/`ss_qr_svg`), `SsBr` ↔ `ComponentesUi::Br` e os formatadores `SsFormats.cpf/cnpj/cep/phoneBr/boleto/nfeKey` ↔ `ss_*`. Nenhuma dependência nova. Nada quebra na API.
- `v1.11.0` (27/11/2026): seção "v1.11.0" (adaptativa). `SsPlatform`/`SsPlatformScope` e `adaptive:` nas peças: no iOS, `CupertinoSwitch`, roda de data e hora, folha de ação (`showSsPicker` curto, `SsOverflowMenu`, `SsContextMenu`), `CupertinoAlertDialog` no `showSsConfirm`, `CupertinoSliverRefreshControl`, haptics do iOS, × na `SsSheet`, transição do iOS no tema e a alça do menu que cede ao voltar do sistema em rota empilhada. `SsAppleButton` ↔ `Ss::AppleButtonComponent`, `SsAuthLayout(providers:)` ↔ `with_provider`, `ss_platform`. Dependência nova: `cupertino_ui`. Nada quebra na API; no Android o desenho não muda.
- `v1.10.0` (27/11/2026): seção "v1.10.0". Dívida de paridade zerada: 21 pares Rails das peças do Flutter e `SsProductCard`, `SsFilterBar`/`SsFilterSheet`, `SsJobProgress`, `SsTreeView` e `SsPopover` no app. Nada quebra na API.
- `v1.8.3` (24/11/2026): seção "v1.8.3". Chat sem `required` no campo (só `aria-required`): some o balão nativo ao parar o mouse. Nada quebra na API.
- `v1.8.2` (23/11/2026): seção "v1.8.2". Tempo relativo com U+00A0 entre número e unidade (Flutter e Rails) e nome do ranking em até 2 linhas. Nada quebra na API; teste que compara o texto com espaço comum precisa do U+00A0.
- `v1.7.1` (19/11/2026): seção "v1.7.1". Botão do Google (GIS) sem a caixa branca do iframe no tema escuro. Só web, só CSS. Nada quebra.
- `v1.7.0` (19/11/2026): seção "v1.7.0". Tela de entrada "Cartaz + papel": `Ss::AuthLayoutComponent(variant: :cartaz, layout: :split, word:, facts:, icon:)` ↔ `SsAuthLayout.cartaz(...)` (`SsAuthCartaz`, `SsCartazLayout`, `SsCartazColors`); `--brand-deep/--brand-from/--brand-to` no `paletas.css` e no `brand_css`; o `gerar.py` confere o contraste do cartaz. Nada quebra na API.
- `v1.6.0` (18/11/2026): seção "v1.6.0". Ajuda na moldura: `Ss::HelpMenuComponent` (Stimulus `ss-help`) no slot `help` do `Ss::AppShellComponent` ↔ `SsHelpMenu.section`; `SsSideMenuItem(external:, badgeLabel:)`; textos novos obrigatórios no `SsStrings` (`help*`, `opensOutside`). Nada quebra na API.
- `v1.5.1` (17/11/2026): seção "v1.5.1". Entrada mais calma: faixa do produto em tom suave, botão principal sólido na entrada e carimbo na cor do produto. Só web, só CSS. Nada quebra na API.
- `v1.5.0` (17/11/2026): `SsChatInput(attachments: [SsChatAttachment(nome, icon:, onRemove:)])`: anexos pendentes como chips com × acima do campo; com anexo, enviar vale com o campo vazio (`onSend('')`) e o anexo só vai no toque do enviar. Corrige `ssComponentesUiVersion` (a v1.4.2 saiu com 1.4.1). Só Flutter. Nada quebra na API.
- `v1.4.2` (17/11/2026): `SsNavScaffold` com o teclado aberto não reserva mais a faixa da barra: o corpo vai até o teclado (antes ficava um vão vazio entre o campo e o teclado, ex. o chat). Só Flutter. Nada quebra na API.
- `v1.4.1` (17/11/2026): seção "v1.4.1". `ChatComponent` com `novalidate`, `ss-scrollspy` pela linha de leitura e `ss-reveal` com rádios. Nada quebra na API.
- `v1.2.2` (17/11/2026): seção "v1.2.2". O rótulo dos campos (`SsTextField`, `SsMoneyField`) é o nome do campo no leitor de tela, dentro e fora de lista, sem leitura dupla; `SsChoiceField`/`SsTimeField` sem o rótulo repetido. Só Flutter. Nada quebra na API.
- `v1.2.1` (17/11/2026): seção "v1.2.1". `TimelineHorizontalComponent` sem rolagem (marcos dividem a largura; em pé abaixo de 36rem) e `StepperInputComponent(decimals:)` com vírgula pelo idioma da página e o ponto num hidden. Nada quebra na API.
- `v1.2.0` (17/11/2026): seção "v1.2.0" (auditoria de UX e videoaulas do minhas-vendas). `RepeaterComponent(mobile: :compact, details_label:)` + `r.cell(:primary/:inline/:detail)` ↔ `SsRepeater(mobile: SsRepeaterMobile.compact, compactBelow:)` + `SsRepeaterCell(role:)` + `SsRepeater.compactOf`/`cells(detailsOpen:)` e o texto `repeaterDetails`; `scroll-padding-top` com a barra do topo da moldura (`--ss-top-room`); rótulos do eixo X pela largura do maior rótulo e a partir do ativo (`BarChart`, `LineChart`, `SsBarChart`, `ssAxisLabelStep`); `DataTableComponent(select_label:)` e a caixa da linha com o título, nunca o id. Nada quebra na API; ver "Padrões que mudaram".
- `v0.1.0` (30/10/2026): primeira versão (base: minhas-vendas e meu-gestor).
- `v0.2.0` (30/10/2026): `SsNavBar`, a barra de abas com o item atual num círculo encaixado num recorte que desliza.
- `v0.3.0` (30/10/2026): `.ss-kanban` na gem (vinha do minhas-vendas e do meu-gestor); `SsNavBar` sem exigir `extendBody`.
- `v0.4.0` (31/10/2026): componentes "únicos" nos dois lados — aurora (`SsAuroraCard`, `SsAuroraBackground`, `.ss-aurora`), indicador (`SsStatCard`, `SsAmount`, `SsDelta`), gráficos (`SsSparkline`, `SsRings`, `SsPillBars`), `SsSegmented`, `SsFilterChip`/`SsChipBar`, `SsSearchField`, `SsListItem`/`SsGroupHeader`, `SsAvatar`/`SsAvatarStack`, `showSsToast`, `SsSeal`, `SsPressable`, `SsCountUp`; helpers Rails (`ss_amount`, `ss_sparkline`, `ss_rings`, `ss_avatar`). `SsNavBar`: a bolinha **pula** em arco (achata, estica, pousa). `SsButton` encolhe ao toque e tem brilho no topo. Botões do menu e dos planos voltam a usar a Manrope.
- `v0.20.4` (11/11/2026): seção "v0.20.4". `RepeaterComponent(header:, hide_labels:, columns:)` + `r.row(columns:, data:, class:, **attrs)` ↔ `SsRepeater(header:, flex:)` + `SsRepeater.cells`; `DataTableComponent(stack: false)` ↔ `SsDataTable(stack: false)`; `.ss-figure` e o card do `.ss-stat` só com `.is-card`/`.ss-stat-body` (o `.ss-stat` solto deixa de ganhar fundo de card). A API não quebra.
- `v1.5.2` (18/11/2026): seção "v1.5.2" (era a v0.25.0 do branch `onda7`). `Ss::NotificationBellComponent` + `Ss::NotificationListComponent` (Stimulus `ss-bell`) ↔ `SsNotificationBell`; slot `bell` no `Ss::AppShellComponent`; `Ss::BadgeComponent` (par do `SsBadge`) e `a.ss-badge` com contorno ao passar; `Ss::DeviceTileComponent`/`SsDeviceTile` bem estreitos empilham. Nada quebra.
- `v0.28.2` (16/11/2026): `SsSearchField` (e a busca do `showSsPicker`) e o número do `SsStepper` sem borda nenhuma: o `InputDecoration.collapsed` herdava o `focusedBorder` do tema e desenhava um contorno dentro da caixa ao focar. Nada quebra.
- `v0.28.1` (16/11/2026): seção "v0.28.1". Etiqueta do `CollapsibleComponent` com o fundo suave opaco do tom (AA independente do fundo atrás). Nada quebra.
- `v0.28.0` (16/11/2026): seção "v0.28.0" (a segunda rodada do meulog). `--muted` claro do web a `#615e78` (AA sobre superfície tingida; conferido no `gerar.py`); `Ss::DayStripComponent` ↔ `SsDayStrip` (novo); `Ss::FilterInputComponent` (novo); `max:` no BarChart/LineChart ↔ `SsBarChart`/`SsLineChart(max:)`; `QrCardComponent(qr_label:)` ↔ `SsQrCard(qrLabel:)`; `CardHeaderComponent(wrap:)`; `ListItemComponent(subtitle_wrap:)` ↔ `SsListItem(subtitleMaxLines:)`; ordenar com rótulo de ação; `SubnavComponent(count_label:)` e sem item atual; `ss_display_font_tag(self_hosted:)` + `ss_page_head`; `ss_select(include_hidden:)`; correções do Masonry, AsideLayout, `.ss-value-row` e `f.ss_fieldset` no SettingsLayout. Novos textos obrigatórios no `SsStrings`.
- `v0.27.0` (16/11/2026), parte do meulog: seção "v0.27.0 (meulog)". `Ss::LineChartComponent` (novo) ↔ `SsLineChart(curved:, markers:, empty:)` + `SsSeries(dashed:, colors:)`; `BarChartComponent(horizontal:, markers:, empty:)` + `tones:`/`colors:` por valor ↔ `SsBarChart(horizontal:, markers:, empty:)`; `SsChartMarker`/`SsChartEmpty`; 16 ícones (Lucide) e apelidos do Phosphor; `ss_font_tags(self_hosted:, display:)` com Manrope e DM Mono servidas pela gem. Nada quebra.
- `v0.26.0` (15/11/2026): seção "v0.26.0" (conversa entre pessoas). `Ss::ChatComponent::Message(from: :them, author:, status:)` ↔ `SsChatBubble(aiMark: false, author:)` e `SsChatStatus.delivered`/`read`; `Ss::ChatDividerComponent` ↔ `SsChatDivider`; `.ss-bubble-media`/`.ss-bubble-file`; o bloco do `ChatComponent` entra dentro do log. Nada quebra.
- `v0.25.2` (15/11/2026): seção "v0.25.2". O `SsHeaderAction` com selo tem o `tooltip` como nome no leitor de tela (antes lia só o número). Nada quebra.
- `v0.25.1` (14/11/2026): seção "v0.25.1". O rótulo das abas da `SsNavBar` volta a usar a Manrope do tema (na v0.25.0 caía na fonte do sistema). Nada quebra.
- `v0.25.0` (14/11/2026): seção "v0.25.0" (rodada 5 da auditoria de UX). `CollapsibleComponent`/`SsCollapsible` com título em até 2 linhas que não alarga a página; `SsNavBar` com o rótulo da aba ativa, anel `SsNavBar.ringColor`/`ringWidth` (3:1 em claro, escuro e OLED), miolo `field` no escuro, ação de tocar no nó de cada aba e o ícone com contagem centrado. Nada quebra na API.
- `v0.24.0` (14/11/2026): seção "v0.24.0" (auditoria de UX de novembro). `DataTableComponent(mobile: :compact)` + `t.column(mobile:)` ↔ `SsDataTable(mobile: SsDataTableMobile.compact)` + `SsDataColumn(mobile: SsDataSlot.*)`; `AppShellComponent` com troca de empresa só com 2+ empresas e nome com reticências (`single_tenant:`); `SettingsLayoutComponent` com `form:`/`save_label:`/`save_always:` e `href:`/`current:` por seção; `.ss-actions` em faixa de largura inteira e folga de foco das barras fixas e do botão flutuante; paleta de comandos fecha com um Esc; chat que não transborda; alvo de toque de 44 px no celular; `ss_form_with(validate:)` + Stimulus `ss-validate`; `AiInsightCardComponent(cancel:, thinking_hint:)` ↔ `SsAiInsightCard` (novo); `SsFab.clearance`/`safeListPadding(fab:)`; `SsButton` como nó próprio de acessibilidade; `SsMenuView`, `SsChoiceField`, `SsDateField` e `SsTimeField` não devolvem o foco ao campo de texto. A API não quebra; ver "Padrões que mudaram".
- `v0.23.6` (14/11/2026): tela de entrada na parede (`Ss::AuthLayoutComponent(variant: :wall)`) no celular: a folha volta a ter a margem de cima (o `margin: auto` virava 0) e o furo do prego não sobe na marca. Só CSS; nada quebra.
- `v0.23.5` (14/11/2026): área segura do celular (`viewport-fit=cover`) na moldura, toasts, barras e gavetas. Nada quebra.
- `v0.23.4` (14/11/2026): seção "v0.23.4". Stimulus `ss-reveal` (campos conforme a escolha de um select). Nada quebra.
- `v0.23.3` (14/11/2026): seção "v0.23.3". `SegmentedComponent(role:)` e item com `role:`; `.ss-btn-bare` em `:where`. Nada quebra.
- `v0.23.2` (14/11/2026): seção "v0.23.2". Verificador do Flutter pega chamada com tipo record. Nada quebra na API.
- `v0.23.1` (14/11/2026): seção "v0.23.1". `f.ss_swatch_radio`, opção de rádio desligada e `ButtonComponent(form: "id")`. Nada quebra.
- `v0.23.0` (14/11/2026): seção "v0.23.0". `showSsTimePicker`, `Ss::SegmentedComponent`, `ButtonComponent(variant: :bare)`, `f.ss_chip_check_box`/`ss_chip_radio_buttons`, `.ss-anim-*`, `.ss-span-grid` e `.ss-wall`. Nada quebra.
- `v0.22.1` (14/11/2026): seção "v0.22.1". `StickyActionBarComponent(always: true)` não some ao voltar o campo ao original, em Cancelar nem ao enviar (`ss-dirty` com `always`). Nada quebra.
- `v0.22.0` (não lançada): seção "v0.22.0". Tela de entrada "Folhinha": `SsAuthLayout.folhinha(variant:)` ↔ `Ss::AuthLayoutComponent(variant: :sheet | :wall | :pad)`, fonte de exibição (`AppTheme.display` ↔ `--ss-font-display` + `ss_display_font_tag`) e `SsStrings.authPartOf` ↔ `componentes_ui.auth.*`. Nada quebra.
- `v0.21.0` (não lançada, branch `beleza`): seção "v0.21.0". `SsCue` ↔ `.ss-cue` + `ss-cue` + `ss_cue_data` (ligou, abriu, chegou; menos movimento desliga) e `SsDeviceTile(level:)` ↔ `DeviceTileComponent(level:)` (brilho real da lâmpada). Nada quebra.
- `v0.20.2` (11/11/2026): seção "v0.20.2". Projeção tracejada no gráfico de barras: `SsBarChart(projection:, projectionFrom:)` ↔ `Ss::BarChartComponent(projection:, projection_from:)` (legenda tracejada, dica/balão, tabela e `Semantics` para leitor de tela, claro/escuro). Nada quebra.
- `v0.20.1` (11/11/2026): `SsButton(expand: false)` fica do tamanho do texto dentro de `Wrap`/`Align` (antes esticava).
- `v0.20.0` (10/11/2026): seção "v0.20.0" (o que o minhas-vendas e o meu-gestor pediram para chegar a 100%). `f.ss_*(hide_label:)` ↔ `SsTextField(hideLabel:)`, `f.ss_text_field(mask: :document/:phone/:cep)` + `ss-mask` ↔ `SsMask`, `f.ss_radio_buttons(checked:)` ↔ `SsRadioGroup` (novo), `ButtonComponent(variant: :ghost, tone: :danger)` ↔ `SsButton.ghost(tone:)`, `.is-dimmed` ↔ `SsDataRow(dimmed:)`, `Ss::ListItemComponent(subtitle_tone:, value_tone:)` (novo) ↔ `SsListItem(subtitleTone:, valueTone:)`, `KpiCardComponent(value_tone:)` ↔ `SsKpiCard(valueTone:)`, `CardHeaderComponent(eyebrow:)` ↔ `SsCardHeader(eyebrow:)`, `StickyActionBarComponent#with_summary` ↔ `SsStickyActionBar` (novo), `DataTableComponent(row_href:, flat:)` + `t.column(sticky:, header:)` + `t.total`/`t.footer` ↔ `SsDataTable(stickyFirstColumn:, footer:, flat:)` + `SsDataColumn(header:)`, `with_action` na paleta e no combobox ↔ `showSsPicker(actions:)`/`SsPickerAction`, `Ss::RepeaterComponent` + `ss-repeater` ↔ `SsRepeater`, `data-ss-privacy="off"`, item `external:` no `AppShellComponent`, `SsNavItem(badge:)`, `Ss::TextLinkComponent` ↔ `SsLinkText`/`SsTextLink`, `Ss::TermsNoticeComponent` ↔ `SsTermsNotice`, `Ss::EditableValueComponent` ↔ `SsEditableValue`, `Ss::NodeCanvasComponent` + `.ss-node-canvas` (pele do Drawflow, só web) e `GoogleButtonComponent(mode: :gis)`. Correção do `for=` do `f.ss_check_box(id:)`. Nada quebra.
- `v0.19.2` (10/11/2026): seção "v0.19.2" (as últimas caixas genéricas do minhas-compras-app e do minhas-viagens-app). `SsHeroCard.custom`, `SsButton.onGradient(solid:, stacked:)` + `SsButton(stacked:)` ↔ `ButtonComponent(solid:, stacked:)`, `SsCard(stripe:, outline:)` ↔ `.ss-card.has-stripe/.has-outline`, `SsMonogram` ↔ `ss_monogram`, `SsPhotoCard(subtitle:, credit:, onCredit:, selected:, expand:)` ↔ `PhotoCardComponent(subtitle:, credit:, credit_url:, selected:)`, `SsBadge(solid:, mono:)` ↔ `.ss-badge.is-solid/.is-mono`, `SsProseList(ordered:, start:)` ↔ `ol.ss-steps`, `SsDot` ↔ `.ss-dot`, `SsIconBubble(badge:, badgeLabel:)`, `SsQuote` ↔ `.ss-quote`, `SsIllustrationStage`, `SsPageDots`, `SsGlass(tone: SsGlassTone.dark)` ↔ `.ss-glass.is-dark`, `SsSourceChip(trailing:, semanticLabel:)`, texto `photoSource`. Nada quebra.
- `v0.19.1` (10/11/2026): seção "v0.19.1" (o que destrava o minhas-compras-app e o minhas-viagens-app no `conferirConformidade`). `SsTabsView` (conteúdo das abas), `SsTabsUnderline(stacked:)` + `stackedHeight`, `SsTooltip`, `SsDivider.vertical`/`SsDivider(vertical:)` ↔ `.ss-divider.is-vertical`, `SsMenuAction(leading:)`, `SsOverflowMenu(child:)`, `showSsFullscreen`/`SsFullscreenPage`, `AppColors.transparent`, `AppType.solid`/`tight`/`snug`/`trackingTight`/`trackingTitle`, `ssColorFromHex`/`ssTryColorFromHex`/`ssColorFromRgb` (cor que é dado), `ssIconTextStyle`/`ssPaintIcon`, texto `tapToClose`. Verificador: card à mão (Flutter e Rails) e chamada com tipo (`showDialog<void>(`). Nada quebra.
- `v0.19.0` (10/11/2026): seção "v0.19.0" (web 100% do meu-financeiro; só Rails). `Ss::ButtonComponent` (link, botão do JS, envio e `button_to` com `confirm:`; variantes `chip`/`item`/`on_grad`), `Ss::GoogleButtonComponent`, `Ss::WalletCardComponent` + `ss-tilt` (par do `SsWalletCard`), `f.ss_file_field`/`f.ss_color_field`, `DataTableComponent(select_name:, bulk_method:)`, `FormActionsComponent(submit: false)`, `IconButtonComponent(type: :submit)`, `ss_theme_color_tag` e `BarChartComponent(width:, label_every:)`; correções do rodapé preso no diálogo e da tabela para leitor de tela que estourava no celular. Nada quebra. Conformidade: `ComponentesUi::Conformidade.verificar` e `conferirConformidade` (teste "100% componentes-ui" dos produtos, sem exceções). Lado Flutter: `showSsImageViewer`/`SsImageViewer`, `SsCollapsible(subtitle:)`, `AppType.leading`/`trackingCaps`/`trackingWide`, textos `image`/`zoomHint`. Nada quebra.
- `v0.18.0` (10/11/2026): seção "v0.18.0" (fase final do meu-financeiro, web e app). `Ss::SpeedDialComponent` ↔ `SsSpeedDial`, `Ss::DialogComponent(global:, header:, clear_on_close:, refresh_on_close:, follow_missing:)` + `data-ss-dialog-keep-open`/`-refresh`/`-dismiss`, `Ss::RowActionsComponent` e `t.actions` (hover só com mouse, à vista no toque), `DataTableComponent(row_attrs:, empty_art:)`, `Ss::FormErrorsComponent`, `Ss::FormActionsComponent`, `ComboboxComponent` com ícone/imagem por opção e `input:`, `PopoverComponent(trigger_attrs:)`, `ss_status` com `:warn`/`:warning` (e `ComponentesUi.tone`), `Ss::IconButtonComponent`, `Ss::PrivacyToggleComponent`, AppShell sem a barra vazia no computador (`with_top_mobile`, ícone no grupo), utilitários `text-on-accent`/`bg-grad`/`text-info`…; no app `SsMoneyField(controller:, focusNode:, autofocus:, …)` + `SsMoneyField.parse`, `showSsToastGlobal`/`SsToastHost.navigatorKey`, `SsFab(iconTurns:)`. Nada quebra; o diálogo com frame passa a seguir a URL quando a resposta não tem o frame.
- `v0.17.1` (10/11/2026): seção "v0.17.1". `.ss-fab` respeita a área segura e o `lift:` (o do `engine.css` vencia na cascata) e `.ss-hero-chip` fora do herói em fundo de campo. Nada quebra.
- `v0.17.0` (10/11/2026): seção "v0.17.0". `Ss::FabComponent` (o `.ss-fab` como componente: círculo, pílula ou `:wide`, área segura, acima da `.ss-sticky-bar`, `lift:`, id estável para o morph do Turbo) ↔ `SsFab(extended:, extendedFrom:)`, e o cabeçalho compacto `Ss::PageComponent(eyebrow:, compact:)` ↔ `SsTopBar(eyebrow:)`. Nada quebra.
- `v0.16.0` (10/11/2026): seção "v0.16.0" (etapa 5 da migração do minhas-compras e do minhas-viagens). `SsChartLegend` ↔ `Ss::ChartLegendComponent`, `SsOfferCard(badges:, meta:, actions:, menu:, hit:, kind:, unit:, estimate:, savings:, stacked:, fill:)` ↔ `.ss-offer` completa, `SsInputChip` ↔ `.ss-tag`, `SsColors.seriesInk`/`inkFor` ↔ `--series-ink-1..6`, `AppTheme.build(highContrast:)`/`SsBrand.highContrast()` ↔ `data-ss-contrast="high"` (gerado das paletas), `SsSliverHeader(background:)`, `showSsPicker(allowCustom:, noneLabel:)`, `showSsDatePicker`, `SsDivergingBars` ↔ `Ss::DivergingBarsComponent`, `SsValidators.qty`/`moneyText`, `SsNetImage(placeholderColor:)`, `SsTimelineItem(endTime:, alert:)`, `SsRating` ↔ `Ss::RatingComponent`, `SsCompareTable` ↔ `CompareTableComponent(best:, mono:)` e os ajustes (`SsFilterChip` com reticências, `SsSparkline(target:, markMin:)`, `SsButton.text(trailingIcon:, tone:, onDark:)`, `SsDelta.neutral`, `SsCountdownRing(warnAt:)`, `SsProportionBar(onDark:, legendValue:)`, `SsReorderableList(primary:)`). Nada quebra; o calendário do `SsDateField` passa a usar os textos do `SsStrings`.
- `v0.15.2` (10/11/2026): seção "v0.15.2" (etapa 1 da migração do minhas-compras e do minhas-viagens). `SsBadge`/`.ss-badge` com reticências em vez de estourar, dinheiro com espaço não separável nos dois lados, `SsFormats.forCurrency(iso)` ↔ `ss_money(currency:)`, `SsFormats.qty(q, unit)`/`ss_qty` com litro em maiúscula, `ssRunBlocking(art:, showElapsedAfter:, cancelAfter:)` + `SsBlockingCancelled` e as paletas Azul e Petróleo (30). A API não quebra; muda o texto do dinheiro (U+00A0 no lugar do espaço).
- `v0.15.1` (10/11/2026): correção. `ss_number`/`ss_money` e os componentes que formatam com `format(...)` (CountUp, Donut, DataTable com `format: :money`, ProgressRow, BarChart, AreaChart, MoneyInput, relógio, QR, mídia…) quebravam no ViewComponent 3.x, que tem um `format` próprio sem argumentos; agora chamam `Kernel.format`. Nada quebra.
- `v0.15.0` (09/11/2026): seção "v0.15" (fase 0 do meu-financeiro). `ss_icon`/`Ss::IconComponent` ↔ `SsIcons.named` (Heroicons v1 + apelidos da v2, fonte `rails/icones/`), `Ss::DialogComponent` (turbo-frame), `Ss::MonthSwitcherComponent`, `SsBarChart`/`Ss::BarChartComponent` (agrupado, empilhado, negativos, linha), conta e sinal no dinheiro (`SsMoneyField(expression:, signed:, formats:)` ↔ `MoneyInputComponent(expression:, signed:)`, `ComponentesUi::AmountExpression`, `ssEvalAmount`), `SsPrivacyScope`/`SsPrivate`/`SsPrivacyToggle`, `SsProgressRow`/`Ss::ProgressRowComponent`, `Ss::ChatComponent` + `SsChatActionCard`/`Ss::ChatActionComponent`, `Ss::FormSectionComponent` e `Ss::ConfettiComponent`. Nada quebra.
- `v0.14.1` (09/11/2026): seção "v0.14.1". `SsFieldLabel(icon:)`/`SsValueRow(icon:)` ↔ svg no `.ss-label`/`.ss-value-row`, `SsCard(soft:)` ↔ `.ss-card.is-soft`, e no web a coluna, o título e o cartão do quadro de arrastar (`.ss-kanban-col/-head/-card`, `.ss-kanban.is-wrap`). Nada quebra.
- `v0.14.0` (09/11/2026): seção "v0.14". `SsNote`/`Ss::NoteComponent`, `SsTaskItem`/`.ss-checklist [role=checkbox]` + `.ss-checklist-x`, `SsIconTile(image:)`/img no `.ss-icon-tile`, `.ss-icon-tile.is-heat`, tema em `label.ss-swatch > input`, `.ss-btn.is-on-grad`, `button.ss-item`, `is-flush`, tokens `--ss-card-bg/-border/-filter`, `.ss-label-chip`, `.ss-bars` em card estreito e `.ss-cam-actions [aria-pressed]`. Nada quebra.
- `v0.13.0` (09/11/2026): seção "v0.13". `SsSection(icon:)`/`Ss::SectionComponent`, `SsSectionHeader(icon:)`/`Ss::SectionHeaderComponent`, `SsMasonry`/`Ss::MasonryComponent`, `SsAsideLayout`/`Ss::AsideLayoutComponent`, `SsMosaicTile(facts:)`/`Ss::MosaicTileComponent`, `SsPhotoCard`/`Ss::PhotoCardComponent`, chip com `aria-pressed`/`.is-icon`/`.ss-chip-swatch`, `ss_avatar(ring:)` marca a partir de duas cores (`SsBrand.fromColors`, `ssMix` / `ss_brand_style`), texto longo e abertura (`SsProse`/`SsIntro` ↔ `ProseComponent`/`IntroComponent`), grupo de campos com ajuda (`SsFieldGroup` ↔ `ss_fieldset`), `wrapper_class:`/`selected:`/`ss_submit(variant:)` no form builder e `TreeViewComponent(wrap:)`. Nada quebra.
- `v0.12.0` (09/11/2026): seção "v0.12". `SsDeviceTile`/`Ss::DeviceTileComponent` numa linha com o ícone como chave (switch acessível nos dois lados), agenda que não estoura o card (dia inteiro numa linha; `SsDayAgenda(allDay:)` no Flutter), `SsCardHeader`/`Ss::CardHeaderComponent`, `SsKpiCard`/`Ss::KpiCardComponent` e `SsRankList`/`Ss::RankListComponent`. A API não quebra; muda o desenho do tile (a chave saiu da direita).
- `v0.11.0` (05/11/2026): densidade nos dois lados (seção "v0.11"): `SsDensity` (compacta, padrão, confortável) por `AppTheme.build(density:)` e `SsDensityScope`, `SsTapTarget`, `SsDensityPicker`; no web, tokens `--ss-*` trocados por `data-ss-density` no `<html>` ou num contêiner, `ComponentesUi.config.density`, `ss_density_attrs`, `ss_density_head`, `Ss::DensityPickerComponent` + `ss-density`. Os componentes leem tamanho dos tokens. Alguns padrões grandes demais encolheram (tabela na seção). Nada quebra na API; parâmetros de tamanho com padrão literal viraram anuláveis (nulo = da densidade). Roteiro de migração em `docs/MIGRACAO.md`.
- `v0.10.3` (05/11/2026): correções e lacunas da migração do minha-automacao para a v0.10.2 (seção "v0.10.3"): `SsTopBar` na fonte do tema e com o véu do overlay visível, toque longo/duplo no `SsDeviceTile` (⋯ e menu de contexto no web), segurar para falar (`SsMicButton(holdToTalk:)`, `SsChatInput(onMicHoldStart:)`, `MicButtonComponent(hold:, compact:)`), `SsHaptics.light`, `SsIconTile(onGradient:)`/`.is-on-grad`, `SsChipBar(currentIndex:)`/`ss-scroll-current`; no web, `FilterBarComponent` com arrays e query do `url:`, `ss-live` com `display: contents`, `OptionCardComponent(id:, input:, dense:, vertical:)`, chip de caixa de marcar, checklist de linha inteira, `.ss-tag > a`, `SubnavComponent(layout: :tabs)` e `.ss-base`/`.ss-reduce-motion`. Nada quebra.
- `v0.10.2` (05/11/2026): o que faltava para o minha-automacao ficar 100% no pacote e na gem (seção "v0.10.2"): barra de topo, botão de ícone, botão flutuante, carregando/abertura, linhas em card, arrastar para ordenar, zona de perigo, aviso em linha, bloco de código, grupo de comandos, passo numerado, divisor, pergunta de um campo no web, atalhos de seção com menu, chips sólidos e faixa que esmaece, coluna da hora da agenda que cresce, controllers genéricos. Nada quebra; no web o `.ss-subnav` passa a marcar a seção atual (`aria-current=page`) e a esmaecer a borda no celular.
- `v0.10.1` (04/11/2026): o que a migração do minha-automacao pediu (seção "v0.10.1"). Nada quebra; no web, a marca passa a aparecer na barra do celular do `AppShell` (`mobile_brand: false` desliga) e as regras de `.ss-shell[data-collapsed]` ganharam o seletor do `<html>`.
- `v0.10.0` (04/11/2026): peças de casa e automação (tabela da seção "v0.10"), idioma pt/en/es nos dois lados, `--accent-solid`, sucesso/perigo AA. Nada quebra: parâmetros de texto que tinham padrão em português ficaram opcionais (passar String continua valendo); no web, o checkbox e o switch ligado usam `--accent-solid`.
- `v0.9.0` (04/11/2026): paletas, OLED, 58 peças Flutter e 60 componentes Rails (`Ss::*Component` + Stimulus + `ss_form_with`), vitrines Flutter e Rails (seção "v0.9"), movimento com a mola do menu do app em tudo e 28 paletas geradas de `paletas/paletas.json` para os dois lados. A gem passa a depender do `view_component`. Nada quebra da v0.8; no web o `.ss-check` passa a ser desenhado pelo CSS e quatro paletas antigas mudam um pouco de cor (alinhadas ao Flutter).
- `v0.8.0` (02/11/2026): parâmetros que as migrações pediram. `SsListItem(trailing:, dimmed:, onLongPress:, maxLines:)`, `SsTextField(helperText:, minLines:)`, `showSsPrompt(allowEmpty:, maxLines:, maxLength:, message:)`, `SsSearchField(debounce:, suffix:)`, `SsDateField(initialDate:, validator:, showShortcuts:)`, `ssRunBlocking(onCancel:)`, `SsUnsavedGuard(isDirty:)`, `SsSegmented(icons:, disabled:)`, `SsFilterChip(icon:)`, `SsSwitchRow(icon:)`, `SsBadge(icon:)`, `SsCard(tint:)`, `SsMenuAction(checked:, subtitle:)`, `SsOverflowMenu(icon:)`, `SsEmptyState(art:)`, `SsProgress(null)` (indeterminado), `SsChatInput(enabled:, leading:)`, `SsOnboardingPage(action:)`, `showSsPlanLimit(secondaryLabel:, onSecondary:)`, `showSsPicker(initialQuery:)`, `SsCountdownRing(format:, onDark:)` e `SsCountdownRing.mmss`, `SsColors.series` (a 1ª cor é a marca do produto; `AppColors.series[0]` segue violeta). Só Flutter. Nada quebra da v0.7.
- `v0.7.0` (02/11/2026): o que a migração de gestor, compras, viagens, cultivo e financeiro pediu. Novos `SsAsyncSliver` (o `SsAsyncBody` como sliver, para o `SsScreenHeader`), `SsFit`/`SsFitTitle`/`SsButtonPair` (valor e título que encolhem; dois botões que empilham com fonte grande), `SsSectionHeader` (título de bloco com explicação e ação) e `SsValueTile` (linha com nome em 2 linhas e valor que encolhe ou desce). `SsNetImage(provider:)` aceita o provider do app (cache em disco). Correções: o título grande do `SsScreenHeader` cresce com a fonte (estourava em 1,6×) e `SkeletonList`/`SkeletonBox` param com "reduzir movimento". Só Flutter. Nada quebra da v0.6.
- `v0.6.0` (01/11/2026): o que a migração do meu-personal pediu. Novos `SsIconTile` (ícone tonal, `filled`/`circle`), `SsTimeField` e `SsCheckRow`; parâmetros novos, todos opcionais: `SsStepper(label:)`, `SsStatCard(tone:)` (e o número encolhe em vez de estourar a coluna), `SsTextField(suffixText:, textCapitalization:, maxLength:, autofillHints:, focusNode:)`, `SsSearchField(onSubmitted:)`, `SsScreenHeader`/`SsSliverHeader(leading:)` com voltar automático quando a tela pode voltar, `SsScreenHeader(onRefresh:)`, `SsAsyncBody(showRefreshing:)`, `SsEmptyState(compact:)`, `SsShareable(background:)`. Só Flutter (a web já tinha os equivalentes). Nada quebra da v0.5.
- `v0.5.0` (31/10/2026): o que os apps tinham repetido vira pacote (tabela "Peças da v0.5": estados assíncronos, diálogos, folha, desfazer com contagem, faixa offline, campos com validação na hora, dinheiro com teclado próprio, data com atalhos, escolha e busca em folha, contador, deslizar com ação, gráfico de linha com dedo que corre, calendários, linha do tempo, medidor, anel de prazo, progresso com marcador, proporção, status, oferta, imagem de rede, cabeçalho que encolhe, apresentação, primeiros passos, dica, limite de plano, chat com IA, compartilhar como imagem, sincronização, menu ⋮, movimento e vibração por contexto) e extras (odômetro, botão com estados, paleta de comandos, menu de toque longo, seleção múltipla, card que vira tela, antes/depois, kanban com arrasto, valor que voa). O pacote passa a depender de `flutter_riverpod`. Web: classes e helpers equivalentes (`ss_odometer`, `ss_gauge`, `ss_countdown`, `ss_heat`, `ss_status`). Nada quebra da v0.4.
