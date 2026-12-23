require "test_helper"

# v1.63.0 · corpo da página em grade: Ss::PageComponent(grid: true) no lugar da classe de contorno
# "[&>.ss-page-body]:grid grid-cols-[minmax(0,1fr)] gap-4". Origem: minhasuite/meu-financeiro#105.
class V1630WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  GEM = Pathname(ComponentesUi::Engine.root)

  test "versão 1.63.0; seção no README, linha em Versões, catálogo, vitrine, CSS e paridade" do
    assert_equal "1.112.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.63.0: corpo da página em grade (Ss::PageComponent(grid: true))"
    assert_includes readme, "- `v1.63.0` ("
    assert_includes REPO.join("paridade.yml").read, "v1.63.0: sem par novo, só o grid: do Ss::PageComponent"
    assert_includes REPO.join("rails/catalogo/index.html").read, 'data-estado="grade"'
    assert_includes REPO.join("rails/sample/app/views/vitrine/layout_pagina.html.erb").read, "grid: true"
    css = GEM.join("app/assets/tailwind/componentes_ui/v1630_page_grid_web.css").read
    assert_includes css, ".ss-page-body.is-grid { display: grid; grid-template-columns: minmax(0, 1fr); gap: 1rem; }"
    assert_includes GEM.join("app/assets/tailwind/componentes_ui/engine.css").read, '@import "./v1630_page_grid_web.css";'
    assert_includes GEM.join("app/components/ss/page_component.rb").read, "# v1.63.0: grid: true"
  end

  test "grid: true põe a classe de grade no corpo" do
    render_inline(Ss::PageComponent.new(title: "Contas", grid: true)) { "<p>Conta corrente</p>".html_safe }
    assert_selector ".ss-page > .ss-page-body.is-grid", count: 1
    assert_selector ".ss-page-body.is-grid > p", text: "Conta corrente"
  end

  test "sem a opção o corpo sai como antes, sem a classe de grade" do
    html = render_inline(Ss::PageComponent.new(title: "Contas")) { "<p>Conta corrente</p>".html_safe }.to_html
    assert_selector ".ss-page > .ss-page-body", count: 1
    assert_no_selector ".is-grid"
    assert_includes html, '<div class="ss-page-body"><p>Conta corrente</p></div>'
  end

  test "grid: true só com cabeçalho continua sem .ss-page-body" do
    render_inline(Ss::PageComponent.new(title: "Relatórios", grid: true))
    assert_selector ".ss-page-title", text: "Relatórios"
    assert_no_selector ".ss-page-body"
    render_inline(Ss::PageComponent.new(title: "Relatórios", grid: true)) { "  " }
    assert_no_selector ".ss-page-body"
  end
end
