require "test_helper"

# v1.107.0 · a busca pela lupa que vai ao servidor (minhasuite/minhas-vendas#188): Ss::FilterInputComponent(collapsible:
# true, name:) põe o <input> com o name num <form> GET do produto, sem o ss-filter, e o Esc em dois tempos fica com o
# ss-search-toggle (limpa; se nasceu com valor, envia). O "/" da moldura (ss-shell#slash) abre a lupa fechada. Sem name:,
# o HTML de antes, byte a byte. O comportamento roda no navegador pelo rails/sample/test/js/ss_search_toggle_check.mjs.
class V11070WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CTRL = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")

  def html(component) = render_inline(component).to_html

  # O HTML da v1.101.0 (collapsible sem name:), para provar que sem a opção nada muda.
  ANTES = %(<div class="ss-search ss-filter-input is-collapsible" role="search" data-controller="ss-search-toggle" ) +
          %(data-action="focusout-&gt;ss-search-toggle#blur" data-state="closed" data-align="end"><button type="button" class="ss-search-lupa" ) +
          %(aria-label="Buscar conversa" aria-controls="busca" aria-expanded="false" ) +
          %(data-ss-search-toggle-target="button" data-action="ss-search-toggle#open"><svg viewBox="0 0 24 24" fill="none" ) +
          %(stroke="currentColor" stroke-width="2.2" aria-hidden="true"><circle cx="11" cy="11" r="7"></circle><path ) +
          %(stroke-linecap="round" d="m20 20-3.5-3.5"></path></svg></button><label for="busca" class="ss-sr">Buscar conversa</label>) +
          %(<input type="search" id="busca" placeholder="Nome ou telefone" autocomplete="off" data-ss-filter-target="input" ) +
          %(data-ss-search-toggle-target="input" data-action="input-&gt;ss-filter#apply keydown.esc-&gt;ss-search-toggle#esc ) +
          %(keydown.esc-&gt;ss-filter#clear"></div>)

  test "versão 1.107.0; seção no README, linha em Versões e na paridade" do
    assert_equal "1.107.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.107.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.107.0: a busca pela lupa vai ao servidor"
    assert_includes readme, "- `v1.107.0` ("
    assert_includes readme, "ref: v1.107.0"
    assert_operator readme.index("## v1.107.0"), :<, readme.index("## v1.106.0")
    assert_includes REPO.join("paridade.yml").read, "v1.107.0: sem par novo"
  end

  test "sem name: o HTML da v1.101.0, byte a byte (e name: vazio igual)" do
    opts = { label: "Buscar conversa", placeholder: "Nome ou telefone", id: "busca", collapsible: true }
    assert_equal ANTES, html(Ss::FilterInputComponent.new(**opts)).strip
    assert_equal ANTES, html(Ss::FilterInputComponent.new(**opts, name: "")).strip
    assert_equal ANTES, html(Ss::FilterInputComponent.new(**opts, name: nil)).strip
  end

  test "name: o input leva o name, sem o ss-filter, e o Esc é só do ss-search-toggle" do
    render_inline(Ss::FilterInputComponent.new(label: "Buscar conversa", id: "busca", collapsible: true, name: :q))
    assert_selector ".ss-search.is-collapsible[data-controller='ss-search-toggle'][data-ss-search-toggle-submit-value=true]" \
                    "[data-state=closed]"
    assert_selector "button.ss-search-lupa[aria-label='Buscar conversa'][aria-controls=busca][aria-expanded=false]"
    input = page.find("input#busca", visible: :all)
    assert_equal "q", input["name"]
    assert_nil input["data-ss-filter-target"]
    assert_equal "input", input["data-ss-search-toggle-target"]
    assert_equal "keydown.esc->ss-search-toggle#esc", input["data-action"]
    assert_not_includes page.native.to_html, "ss-filter#"
  end

  test "name: com value: nasce aberta com o texto; data-ss-search vai na raiz" do
    render_inline(Ss::FilterInputComponent.new(label: "Buscar conversa", id: "b2", collapsible: true, name: "q", value: "ana",
                                               data: { ss_search: true }))
    assert_selector ".ss-search.is-collapsible[data-state=open][data-ss-search=true]"
    assert_selector "button.ss-search-lupa[aria-expanded=true][tabindex='-1']"
    assert_selector "input#b2[name=q][value=ana]", visible: :all
  end

  test "name: sem collapsible: não muda o campo do ss-filter" do
    a = html(Ss::FilterInputComponent.new(label: "Buscar", id: "c"))
    assert_equal a, html(Ss::FilterInputComponent.new(label: "Buscar", id: "c", name: :q))
  end

  test "controllers: o toggle limpa e envia só se nasceu com valor; o slash abre a lupa fechada" do
    js = CTRL.join("ss_search_toggle_controller.js").read
    assert_includes js, "static values = { submit: Boolean }"
    assert_includes js, "input.form.requestSubmit()"
    assert_includes js, 'input.defaultValue !== ""'
    shell = CTRL.join("ss_shell_controller.js").read
    assert_includes shell, %(field.closest('.is-collapsible[data-state="closed"]'))
    assert_includes shell, "lupa.click()"
  end

  test "comportamento no navegador (Playwright e Stimulus) quando há os pacotes" do
    node = ENV.fetch("PATH", "").split(":").map { File.join(_1, "node") }.find { File.executable?(_1) }
    skip "sem node no PATH: rode rails/sample/test/js/ss_search_toggle_check.mjs à mão (comando no arquivo)" unless node
    probe = "for (const m of ['playwright', '@hotwired/stimulus/package.json']) require.resolve(m)"
    found = system(node, "-e", probe, out: File::NULL, err: File::NULL)
    skip "sem playwright/@hotwired: rode rails/sample/test/js/ss_search_toggle_check.mjs à mão (comando no arquivo)" unless found

    out = IO.popen([node, Rails.root.join("test/js/ss_search_toggle_check.mjs").to_s], err: %i[child out], &:read)
    assert $?.success?, out
  end
end
