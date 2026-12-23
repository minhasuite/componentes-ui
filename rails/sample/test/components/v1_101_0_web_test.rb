require "test_helper"

# v1.101.0 · a busca que abre a partir da lupa (minhasuite/issues#351): Ss::FilterInputComponent(collapsible: true,
# align:), par do SsSearchField(collapsible: true). Fechada, a lupa é um <button> com aria-label, aria-controls e
# aria-expanded; o Stimulus ss-search-toggle abre e fecha (o ss-filter não muda), o CSS da versão alarga a caixa e
# tira a transição com Reduzir movimento. Sem collapsible:, o HTML de antes, byte a byte.
class V11010WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  TW = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  CTRL = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")

  def html(component) = render_inline(component).to_html

  # O HTML da v1.98.0, para provar que sem a opção nada muda.
  ANTES = %(<div class="ss-search ss-filter-input" role="search"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" ) +
          %(stroke-width="2.2" aria-hidden="true"><circle cx="11" cy="11" r="7"></circle><path stroke-linecap="round" d="m20 20-3.5-3.5">) +
          %(</path></svg><label for="busca" class="ss-sr">Buscar produtos</label><input type="search" id="busca" ) +
          %(placeholder="Buscar produtos…" autocomplete="off" data-ss-filter-target="input" ) +
          %(data-action="input-&gt;ss-filter#apply keydown.esc-&gt;ss-filter#clear"></div>)

  test "versão 1.105.0; seção no README, linha em Versões e na paridade, catálogo e CSS importado" do
    assert_equal "1.105.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.105.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.101.0: busca que abre a partir da lupa"
    assert_includes readme, "- `v1.101.0` ("
    assert_includes readme, "ref: v1.105.0"
    assert_operator readme.index("## v1.101.0"), :<, readme.index("## v1.98.0")
    assert_includes readme, "`Ss::FilterInputComponent(collapsible: true"
    paridade = REPO.join("paridade.yml").read
    assert_includes paridade, %(SsSearchField: ["css:.ss-search", "Ss::FilterInputComponent", "js:ss-search-toggle"])
    assert_includes paridade, "v1.101.0:"
    cat = REPO.join("rails/catalogo/index.html").read
    assert_includes cat, %(data-comp="ss-filter-input-lupa")
    %w[fechada aberta-foco com-texto].each { |e| assert_includes cat, %(data-estado="#{e}") }
    assert_includes TW.join("engine.css").read, %(@import "./v11010_busca_lupa_web.css";)
    assert CTRL.join("ss_search_toggle_controller.js").exist?
  end

  test "sem collapsible: o HTML de antes, byte a byte (e collapsible: false igual)" do
    a = html(Ss::FilterInputComponent.new(label: "Buscar produtos", placeholder: "Buscar produtos…", id: "busca"))
    assert_equal ANTES, a.strip
    assert_equal a, html(Ss::FilterInputComponent.new(label: "Buscar produtos", placeholder: "Buscar produtos…", id: "busca", collapsible: false))
    assert_equal a, html(Ss::FilterInputComponent.new(label: "Buscar produtos", placeholder: "Buscar produtos…", id: "busca", align: :start))
  end

  test "collapsible: fechada, a lupa é botão com rótulo, aria-controls e aria-expanded=false" do
    render_inline(Ss::FilterInputComponent.new(label: "Buscar produtos", id: "busca", collapsible: true))
    assert_selector ".ss-search.ss-filter-input.is-collapsible[role=search][data-controller='ss-search-toggle']" \
                    "[data-state=closed][data-align=end][data-action='focusout->ss-search-toggle#blur']"
    assert_selector "button.ss-search-lupa[type=button][aria-label='Buscar produtos'][aria-controls=busca][aria-expanded=false]" \
                    "[data-ss-search-toggle-target=button][data-action='ss-search-toggle#open']"
    assert_no_selector "button.ss-search-lupa[tabindex]"
    assert_selector "button.ss-search-lupa > svg[aria-hidden=true]"
    # o rótulo do campo continua no input (.ss-sr), e o ss-filter filtra como antes.
    assert_selector "label.ss-sr[for=busca]", text: "Buscar produtos", visible: :all
    assert_selector "input#busca[type=search][data-ss-filter-target=input][data-ss-search-toggle-target=input]", visible: :all
    action = page.find("input#busca", visible: :all)["data-action"]
    assert_equal "input->ss-filter#apply keydown.esc->ss-search-toggle#esc keydown.esc->ss-filter#clear", action
    # o Esc do toggle vem antes do clear: ele lê o valor antes de o clear esvaziar.
    assert_operator action.index("ss-search-toggle#esc"), :<, action.index("ss-filter#clear")
    assert_no_selector ".ss-search > svg"
  end

  test "collapsible com value: nasce aberta, aria-expanded=true e a lupa fora do Tab" do
    render_inline(Ss::FilterInputComponent.new(label: "Buscar", id: "b2", value: "arroz", collapsible: true))
    assert_selector ".ss-search.is-collapsible[data-state=open]"
    assert_selector "button.ss-search-lupa[aria-expanded=true][tabindex='-1']"
    assert_selector "input#b2[value=arroz]", visible: :all
  end

  test "align: :start, rótulo padrão do I18n e data:/css: do produto somam" do
    render_inline(Ss::FilterInputComponent.new(collapsible: true, align: :start, css: "x",
                                               data: { controller: "outro", action: "click->outro#y", teste: "1" }))
    assert_selector ".ss-search.is-collapsible.x[data-align=start][data-teste='1']"
    assert_selector "[data-controller='outro ss-search-toggle'][data-action='click->outro#y focusout->ss-search-toggle#blur']"
    assert_selector "button.ss-search-lupa[aria-label='Buscar na lista']"
    render_inline(Ss::FilterInputComponent.new(collapsible: true, align: :xpto))
    assert_selector "[data-align=end]"
  end

  test "controller: abre e foca, Esc em dois tempos e fecha ao sair do foco só vazio" do
    js = CTRL.join("ss_search_toggle_controller.js").read
    assert_includes js, %(static targets = ["button", "input"])
    assert_includes js, "this.inputTarget.focus()"
    assert_includes js, "event.stopImmediatePropagation()"
    assert_includes js, "this.buttonTarget.focus()"
    assert_includes js, "this.element.contains(event.relatedTarget)"
    assert_includes js, 'setAttribute("aria-expanded"'
    # o ss-filter não muda
    assert_not_includes CTRL.join("ss_filter_controller.js").read, "search-toggle"
  end

  test "CSS: só .is-collapsible, alarga por inline-size, propriedades lógicas, sem cor nova e sem transição com Reduzir movimento" do
    css = TW.join("v11010_busca_lupa_web.css").read
    regras = css.gsub(%r{/\*.*?\*/}m, "")
    regras.scan(/^\s*([^@{}\n][^{}]*)\{/).flatten.each do |sel|
      next if sel.strip.start_with?("@")

      assert_match(/is-collapsible/, sel, "seletor fora do modo: #{sel}")
    end
    assert_includes regras, "transition: inline-size var(--ss-dur-medium) var(--ss-ease-standard)"
    assert_includes regras, %([data-state="closed"] { inline-size: var(--ss-control-h))
    assert_includes regras, "margin-inline-start: auto"
    assert_includes regras, "margin-inline-end: auto"
    assert_no_match(/#[0-9a-f]{3,6}\b|rgb\(|hsl\(/i, regras)
    assert_match(/@media \(prefers-reduced-motion: reduce\)\s*\{[^}]*is-collapsible[^}]*\{ transition: none; \}/m, regras)
    assert_includes regras, ":where(.ss-reduce-motion) .ss-search.ss-filter-input.is-collapsible"
    # o engine.css não ganhou regra do modo
    assert_not_includes TW.join("engine.css").read.gsub(%r{/\*.*?\*/}m, ""), "is-collapsible"
  end
end
