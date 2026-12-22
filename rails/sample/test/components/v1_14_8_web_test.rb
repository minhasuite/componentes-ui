require "test_helper"

# v1.14.8 · logo da empresa na moldura (tenants: [{ logo: }]); sem logo, a inicial como antes.
class V1148WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  LOGO = "/rails/active_storage/blobs/x/logo.webp".freeze

  test "versão 1.101.0" do
    assert_equal "1.101.0", ComponentesUi::VERSION
    assert_includes REPO.join("README.md").read, "## v1.14.8"
  end

  test "uma empresa com logo: o quadrado mostra a imagem decorativa no lugar da inicial" do
    render_inline(Ss::AppShellComponent.new(brand: "Minhas Vendas", tenants: [ { name: "Supermercado Leandro", logo: LOGO, current: true } ]))
    assert_selector ".ss-shell-tenant.is-single .ss-shell-tenant-mark.has-logo img[src='#{LOGO}'][alt='']"
    refute_selector ".ss-shell-tenant-mark", text: "S"
    assert_selector ".ss-shell-tenant-name", text: "Supermercado Leandro"
  end

  test "sem logo: a inicial, sem .has-logo" do
    render_inline(Ss::AppShellComponent.new(brand: "Minhas Vendas", tenants: [ { name: "Loja Centro", logo: "", current: true } ]))
    assert_selector ".ss-shell-tenant-mark:not(.has-logo)", text: "L"
    refute_selector ".ss-shell-tenant-mark img"
  end

  test "troca de empresa: logo no resumo e em cada linha que tem" do
    render_inline(Ss::AppShellComponent.new(brand: "Meu Gestor", tenants: [ { name: "Loja Centro", href: "/a", logo: LOGO, current: true },
                                                                            { name: "Loja Sul", href: "/b" } ]))
    assert_selector "summary .ss-shell-tenant-mark.has-logo img[src='#{LOGO}']"
    assert_selector ".ss-shell-tenant-item .ss-shell-tenant-mark.has-logo img", count: 1, visible: :all
    assert_selector ".ss-shell-tenant-item .ss-shell-tenant-mark", text: "L", count: 1, visible: :all
  end

  test "CSS: a logo contida num fundo claro" do
    css = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui/v24_web.css").read
    assert_includes css, ".ss-shell-tenant-mark.has-logo > img"
    assert_includes css, "object-fit: contain"
  end
end
