require "test_helper"

# v1.96.0 · o destaque do seletor de abas desliza em todos os casos (minhasuite/issues#347): o Ss::SegmentedComponent
# liga o ss-indicator sozinho (com a key automática nos links, key: e key: false), soma com o data-controller do
# produto, desliza com 5+ itens e no scroll: true, e a barra de baixo do Ss::AppShellComponent ganha a pílula que
# desliza junto com o ss-tab-transition. Reduzir movimento: o destaque aparece direto na opção nova.
class V1960WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  TW = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")
  SELECTOR = ":scope > a, :scope > button".freeze

  def sem_comentarios(css) = css.gsub(%r{/\*.*?\*/}m, "")

  def seg(**kw)
    render_inline(Ss::SegmentedComponent.new(**kw))
    page.find(".ss-seg")
  end

  def links(atual = "Semana") = %w[Dia Semana Mês Ano].map { |p| { label: p, href: "?p=#{p}", current: p == atual } }
  def botoes = [{ label: "Lista", pressed: true }, { label: "Quadro" }]

  test "versão 1.100.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.100.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.100.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.96.0: o destaque do seletor de abas desliza em todos os casos"
    assert_includes readme, "- `v1.96.0` ("
    assert_includes readme, "ref: v1.100.0"
    assert_includes readme, "minhasuite/issues#347"
    assert_includes readme, "sem mudar a tela"
    assert_includes readme, "`.ss-seg.is-scroll` mudou de pintura"
    assert_includes REPO.join("paridade.yml").read, "v1.96.0: sem par novo"
    cat = REPO.join("rails/catalogo/index.html").read
    assert_includes cat, %(data-comp="ss-seg-desliza")
    %w[dia-semana-mes-ano deslizando cinco-itens scroll tabbar tabbar-deslizando].each { |e| assert_includes cat, %(data-estado="#{e}") }
    refute_includes cat, "Só CSS (:has)"
  end

  test "Segmented: ss-indicator sempre, kind pill e só os filhos diretos" do
    el = seg(label: "Modo", items: botoes)
    assert_equal "ss-indicator", el["data-controller"]
    assert_equal "pill", el["data-ss-indicator-kind-value"]
    assert_equal SELECTOR, el["data-ss-indicator-selector-value"]
    assert_nil el["data-ss-indicator-key-value"], "sem href não há key: a pílula segue o aria-pressed"
  end

  test "Segmented com href: key automática do label do grupo e dos itens (sem números); key: troca; key: false desliga" do
    assert_equal "seg|Período|Dia|Semana|Mês|Ano", seg(label: "Período", items: links)["data-ss-indicator-key-value"]
    # Trocar o atual não muda a chave (é o que deixa a página nova continuar o deslize).
    assert_equal "seg|Período|Dia|Semana|Mês|Ano", seg(label: "Período", items: links("Ano"))["data-ss-indicator-key-value"]
    # Outro seletor (outros itens) não continua o deslize deste.
    refute_equal seg(label: "Período", items: links)["data-ss-indicator-key-value"],
                 seg(label: "Período", items: links.first(3))["data-ss-indicator-key-value"]
    # html: com a contagem (filtro do AiInbox): números fora da chave.
    html = ->(n) { [{ html: ActionController::Base.helpers.safe_join(["Todos ", n.to_s]), href: "/c", current: true }, { label: "Ações", href: "/c?t=a" }] }
    assert_equal seg(items: html.call(3))["data-ss-indicator-key-value"], seg(items: html.call(7))["data-ss-indicator-key-value"]
    assert_equal "periodo", seg(label: "Período", items: links, key: "periodo")["data-ss-indicator-key-value"]
    el = seg(label: "Período", items: links, key: false)
    assert_nil el["data-ss-indicator-key-value"]
    assert_equal "ss-indicator", el["data-controller"]
  end

  test "Segmented: data: { controller: } do produto soma, sem sumir nem repetir; valor do produto vence" do
    assert_equal "ss-indicator planta", seg(items: botoes, data: { controller: "planta" })["data-controller"]
    assert_equal "ss-indicator planta", seg(items: botoes, data: { "controller" => "planta ss-indicator" })["data-controller"]
    assert_equal "ss-indicator a b", seg(items: botoes, data: { controller: "a b", andar: 2 })["data-controller"]
    assert_equal "2", page.find(".ss-seg")["data-andar"]
    assert_equal "line", seg(items: botoes, data: { ss_indicator_kind_value: "line" })["data-ss-indicator-kind-value"]
    assert_selector ".ss-seg[data-ss-indicator-kind-value]", count: 1
    dados = { controller: "planta" }.freeze
    assert_equal "ss-indicator planta", seg(items: botoes, data: dados)["data-controller"]
    assert_equal({ controller: "planta" }, dados, "não mexe no hash de quem chama")
  end

  test "Segmented scroll: true e 5+ itens: ss-indicator + ss-scroll-current; disabled vira <button disabled>" do
    el = seg(label: "Andar", scroll: true, items: %w[T 1 2 3 4 5].map { |a| { label: "Andar #{a}", pressed: a == "3" } })
    assert_equal "ss-indicator ss-scroll-current", el["data-controller"]
    assert_includes el[:class], "is-scroll"
    assert_selector ".ss-seg > button", count: 6
    el = seg(label: "Mês", items: %w[Jan Fev Mar Abr Mai].map { |m| { label: m, pressed: m == "Mar", disabled: m == "Mai" } })
    assert_equal "ss-indicator", el["data-controller"]
    assert_selector ".ss-seg > button[disabled]", text: "Mai"
  end

  test "Segmented: o PeriodCompare (links) e o filtro do AiInbox (scroll) ligam o indicador" do
    render_inline(Ss::PeriodCompareComponent.new(title: "Gastos", labels: %w[a b], current: [1, 2], previous: [1, 1],
                                                 periods: [{ label: "Semana", href: "?p=s" }, { label: "Mês", href: "?p=m", current: true }]))
    assert_selector ".ss-seg[data-controller=ss-indicator][data-ss-indicator-key-value]"
    render_inline(Ss::AiInboxComponent.new(items: [{ id: 1, kind: :action, title: "X", summary: "y" }], filter: :all, filter_href: ->(s) { "/c?t=#{s}" }))
    assert_selector ".ss-seg.is-scroll[data-controller='ss-indicator ss-scroll-current'][data-ss-indicator-key-value]"
  end

  test "ThemeSwitcher e DensityPicker continuam com um ss-indicator cada, como antes" do
    render_inline(Ss::DensityPickerComponent.new)
    assert_selector ".ss-seg[data-controller='ss-density ss-indicator'][data-ss-indicator-selector-value=button]"
    render_inline(Ss::ThemeSwitcherComponent.new)
    assert_selector ".ss-seg.ss-theme-seg[data-controller=ss-indicator][data-ss-indicator-selector-value=button]"
  end

  test "AppShell(tabs:): ss-indicator na barra de baixo, junto com o ss-tab-transition, key própria" do
    tabs = [{ label: "Início", icon: "home", href: "/", current: true }, { label: "Pedidos", icon: "shopping-bag", href: "/p" }]
    render_inline(Ss::AppShellComponent.new(brand: "X", tabs:)) { "c" }
    bar = page.find("nav.ss-shell-tabbar")
    assert_equal %w[ss-tab-transition ss-indicator], bar["data-controller"].split
    assert_equal "click->ss-tab-transition#mark", bar["data-action"]
    assert_equal "pill", bar["data-ss-indicator-kind-value"]
    assert_equal ".ss-tab-ico", bar["data-ss-indicator-selector-value"]
    assert_equal "[aria-current=page] .ss-tab-ico", bar["data-ss-indicator-active-value"]
    assert_equal "shell-tabs", bar["data-ss-indicator-key-value"]
    assert_selector "nav.ss-shell-nav[data-ss-indicator-key-value=shell]" # o menu lateral segue com a dele
    render_inline(Ss::AppShellComponent.new(brand: "X", tabs:, tab_transition: false)) { "c" }
    bar = page.find("nav.ss-shell-tabbar")
    assert_equal "ss-indicator", bar["data-controller"]
    assert_nil bar["data-action"]
  end

  test "CSS: .is-scroll pinta pela pílula (surface + shadow-card, também no escuro) e a tabbar pela .ss-ind accent-soft" do
    engine = TW.join("engine.css").read
    assert_includes engine, %(@import "./v1960_indicador_web.css";)
    assert_includes engine, ".ss-seg[data-ss-ind]::before { content: none; }"
    css = sem_comentarios(TW.join("v1960_indicador_web.css").read)
    assert_match(/\.ss-seg\.is-scroll\[data-ss-ind\] > :is\(\[aria-pressed="true"\], \[aria-current="true"\], \[aria-selected="true"\]\) \{ background: none; box-shadow: none; \}/, css)
    assert_match(/\.ss-seg\.is-scroll \{ min-width: 0; \}/, css, "a faixa rola dentro do card, sem alargar o pai")
    assert_match(/\.ss-seg\.is-scroll > \.ss-ind \{ background: var\(--surface\); box-shadow: var\(--shadow-card\); \}/, css)
    assert_match(/\[data-theme="dark"\] \.ss-seg\.is-scroll > \.ss-ind \{ background: var\(--surface\); \}/, css)
    assert_match(/\.ss-shell-tabbar\[data-ss-ind\] > \.ss-shell-tab\[aria-current="page"\] \.ss-tab-ico \{ background: none; \}/, css)
    assert_match(/\.ss-shell-tabbar > \.ss-ind \{ --ind-r: 999px; background: var\(--accent-soft\); \}/, css)
    refute_match(/#[0-9a-fA-F]{3,6}\b/, css, "nada de cor fixa nova")
  end

  test "JS: reduzir movimento não continua o deslize; preview do Turbo não usa a lembrança; clique pelo item" do
    js = JS.join("ss_indicator_controller.js").read
    assert_includes js, %(document.documentElement.classList.contains("ss-reduce-motion"))
    assert_match(/removeItem\(this\.storeKey\).*\n\s*if \(this\.reduced\) return false/, js)
    assert_includes js, %(hasAttribute("data-turbo-preview") ? null : this.computeKey())
    assert_includes js, "itemAt(target)"
    refute_includes js, "e.target.closest?.(this.selectorValue)"
    assert_includes JS.join("ss_scroll_current_controller.js").read, %([aria-pressed="true"])
  end
end
