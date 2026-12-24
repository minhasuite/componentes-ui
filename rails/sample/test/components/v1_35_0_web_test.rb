require "test_helper"

# v1.35.0 · grupo do menu fechado por padrão: o Ss::AppShellComponent só abre sozinho o grupo do item atual;
# open: true força aberto. Origem: minhasuite/issues#189 (padrão único do menu lateral do web).
class V1350WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")

  test "versão 1.114.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.114.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.35.0: grupo do menu fechado por padrão"
    assert_includes readme, "- `v1.35.0` ("
    assert_includes REPO.join("paridade.yml").read, "v1.35.0"
    assert_includes REPO.join("rails/catalogo/index.html").read, "v1.35.0: grupo do menu fechado por padrão"
  end

  def nav
    [{ items: [{ label: "Painel", href: "/" }] },
     { title: "Vender", items: [{ label: "Pedidos", href: "/pedidos", current: true }] },
     { title: "Estoque", items: [{ label: "Produtos", href: "/produtos" }] },
     { title: "Compras", open: true, items: [{ label: "Entradas", href: "/entradas" }] },
     { title: "Caixa", open: false, items: [{ label: "Abrir", href: "/caixa", current: true }] }]
  end

  test "sem open: o grupo sem item atual vem fechado; com item atual, aberto; open: true força aberto" do
    render_inline(Ss::AppShellComponent.new(brand: "Minhas Vendas", nav: nav)) { "conteúdo" }
    assert_selector "nav.ss-shell-nav details[open] summary", text: "Vender"
    assert_selector "nav.ss-shell-nav details:not([open]) summary", text: "Estoque"
    assert_selector "nav.ss-shell-nav details[open] summary", text: "Compras"
    assert_selector "nav.ss-shell-nav details[open] summary", text: "Caixa" # open: false não fecha o do item atual
    assert_selector "nav.ss-shell-nav details[open]", count: 3
    assert_selector "nav.ss-shell-nav details[open] a[aria-current='page'][href='/pedidos']", visible: :all
  end

  test "no Painel (nenhum item atual em grupo) nenhum grupo abre" do
    render_inline(Ss::AppShellComponent.new(brand: "X", nav: [{ items: [{ label: "Painel", href: "/", current: true }] },
                                                              { title: "Vender", items: [{ label: "Pedidos", href: "/p" }] }])) { "c" }
    assert_no_selector "nav.ss-shell-nav details[open]"
    assert_selector "nav.ss-shell-nav > a[aria-current='page'][href='/']"
  end
end
