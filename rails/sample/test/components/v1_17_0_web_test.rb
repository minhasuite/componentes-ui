require "test_helper"

# v1.17.0 · Botão com menu (Ss::MenuButtonComponent, sobre o .ss-menu) e o controller ss-menu.
class V1170WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  ITEMS = [{ label: "Cliente", href: "/pessoas/nova", icon: "user" }, { label: "Fornecedor", href: "/pessoas/nova?role=supplier", icon: "truck" }].freeze

  test "versão 1.115.0" do
    assert_equal "1.115.0", ComponentesUi::VERSION
    assert_includes REPO.join("README.md").read, "## v1.17.0"
    assert_includes REPO.join("README.md").read, "- `v1.17.0`"
  end

  test "com 2 itens: gatilho primário com ícone, rótulo e seta, e os links na ordem" do
    render_inline(Ss::MenuButtonComponent.new(label: "Novo", icon: "plus", items: ITEMS))
    assert_selector "details.ss-menu.ss-menu-button:not(.is-end):not([open])[data-controller='ss-menu']", count: 1
    assert_selector "summary.ss-menu-btn.is-primary[data-ss-menu-target='trigger']", text: "Novo"
    assert_selector "summary > svg", count: 2
    assert_equal [%w[Cliente /pessoas/nova], %w[Fornecedor /pessoas/nova?role=supplier]],
                 page.all("details > div[data-ss-menu-target='panel'] > a", visible: :all).map { |a| [a.text(:all), a[:href]] }
    assert_selector "details > div > a > svg", count: 2, visible: :all
    refute_selector ".ss-btn"
  end

  test "variante secundária, alinhamento e atributos do produto" do
    render_inline(Ss::MenuButtonComponent.new(label: "Ações", variant: :secondary, align: :end, items: ITEMS, id: "acoes", css: "x", data: { teste: "1" }))
    assert_selector "details#acoes.ss-menu.is-end.x[data-teste='1'][data-controller='ss-menu'] > summary.ss-menu-btn:not(.is-primary)"
    assert_selector "summary > svg", count: 1
  end

  test "com 1 item (nil sai da conta): botão comum com o rótulo do item e sem menu" do
    render_inline(Ss::MenuButtonComponent.new(label: "Novo", icon: "plus", items: [nil, { label: "Compra", href: "/compras/nova", icon: "truck" }]))
    assert_selector "a.ss-btn.ss-btn-primary[href='/compras/nova']", text: "Compra"
    assert_selector "a.ss-btn > svg", count: 1
    refute_selector "details"
    render_inline(Ss::MenuButtonComponent.new(label: "Ações", variant: :secondary, items: ITEMS.first(1)))
    assert_selector "a.ss-btn.ss-btn-outline", text: "Cliente"
  end

  test "sem itens não mostra nada" do
    [[], nil, [nil]].each do |items|
      render_inline(Ss::MenuButtonComponent.new(label: "Novo", items:))
      assert_empty rendered_content.strip
    end
  end

  test "o controller da gem fecha com Esc, clique fora, escolha e antes do cache do Turbo" do
    js = REPO.join("rails/app/javascript/componentes_ui/controllers/ss_menu_controller.js").read
    ["Escape", "triggerTarget.focus()", "turbo:before-cache", "chosen(", "this.element.contains(e.target)", "--ss-menu-dx"].each { assert_includes js, _1 }
  end

  test "CSS só com tokens e catálogo com os estados" do
    css = REPO.join("rails/app/assets/tailwind/componentes_ui/v1170_menu_botao_web.css").read
    refute_match(/#\h{3,8}\b|rgba?\(|hsla?\(/, css)
    assert_includes css, ".ss-page-head:has(.ss-menu-button[open])"
    assert_includes REPO.join("rails/app/assets/tailwind/componentes_ui/engine.css").read, "v1170_menu_botao_web.css"
    catalogo = REPO.join("rails/catalogo/index.html").read[/<section data-comp="ss-menu-button".*?<\/section>/m]
    %w[fechado aberto primario um-item].each { assert_includes catalogo, %(data-estado="#{_1}") }
    assert_includes catalogo, "data-comportamentos"
  end
end

# A vitrine mostra o gatilho, o botão de um item e nada no vazio.
class V1170VitrineTest < ActionDispatch::IntegrationTest
  test "vitrine da página" do
    get vitrine_path("layout_pagina")
    assert_response :success
    assert_select "#menu-botao details.ss-menu-button", 3
    assert_select "#menu-botao > a.ss-btn", text: "Produto", count: 1
  end
end
