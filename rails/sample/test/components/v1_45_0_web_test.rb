require "test_helper"

# v1.45.0 · Ações do cabeçalho da página no canto direito mesmo com subtítulo longo e single_label: no item do
# Ss::MenuButtonComponent (com um item só, o rótulo de criar). Origem: minhasuite/issues#177.
class V1450WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = REPO.join("rails/app/assets/tailwind/componentes_ui/v09_layout.css")
  CLIENTE = { label: "Cliente", single_label: "Novo cliente", href: "/pessoas/nova", icon: "user" }.freeze
  FORNECEDOR = { label: "Fornecedor", single_label: "Novo fornecedor", href: "/pessoas/nova?role=supplier", icon: "truck" }.freeze

  test "versão 1.108.0; seção no README, linha em Versões e catálogo" do
    assert_equal "1.108.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.45.0: ações do cabeçalho no canto direito e `single_label` no botão com menu"
    assert_includes readme, "- `v1.45.0` ("
    catalogo = REPO.join("rails/catalogo/index.html").read
    assert_includes catalogo, 'data-estado="subtitulo-longo"'
    assert_match(/data-estado="um-item"[^>]*>.*?<span>Novo cliente<\/span>/, catalogo)
    assert_includes REPO.join("paridade.yml").read, "v1.45.0: sem par novo, só o cabeçalho da página"
  end

  test "1 item com single_label: botão comum com o rótulo de criar" do
    render_inline(Ss::MenuButtonComponent.new(label: "Novo", icon: "plus", align: :end, items: [nil, CLIENTE]))
    assert_selector "a.ss-btn.ss-btn-primary[href='/pessoas/nova']", text: "Novo cliente"
    refute_text(/\ACliente\z/)
    refute_selector "details"
  end

  test "1 item sem single_label: o rótulo do item, como antes" do
    render_inline(Ss::MenuButtonComponent.new(label: "Mais", variant: :secondary, items: [{ label: "Exportar CSV", href: "/x.csv" }]))
    assert_selector "a.ss-btn.ss-btn-outline", text: "Exportar CSV"
    render_inline(Ss::MenuButtonComponent.new(label: "Novo", items: [CLIENTE.merge(single_label: "")]))
    assert_selector "a.ss-btn", text: "Cliente"
  end

  test "2 itens: gatilho com o label e os itens com o rótulo curto, sem single_label na tela" do
    render_inline(Ss::MenuButtonComponent.new(label: "Novo", icon: "plus", align: :end, items: [CLIENTE, FORNECEDOR]))
    assert_selector "details.ss-menu-button.is-end > summary", text: "Novo"
    assert_equal %w[Cliente Fornecedor], page.all("details > div > a", visible: :all).map { _1.text(:all) }
    refute_includes rendered_content, "Novo cliente"
    refute_includes rendered_content, "single_label"
    refute_selector ".ss-btn"
  end

  test "CSS do cabeçalho: ações no canto direito e título que encolhe; só tokens" do
    css = CSS.read
    actions = css[/\.ss-page-actions \{[^}]*\}/]
    assert_includes actions, "margin-inline-start: auto"
    assert_includes actions, "justify-content: flex-end"
    assert_includes css[/\.ss-page-titles \{[^}]*\}/], "flex: 1 1 min(100%, 24rem)"
    head = css[/\.ss-page-head \{[^}]*\}/]
    assert_includes head, "align-items: flex-end"
    refute_match(/#[0-9a-f]{3,8}\b/i, actions + head)
  end
end
