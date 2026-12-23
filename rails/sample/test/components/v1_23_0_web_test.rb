require "test_helper"

# v1.23.0 · Ss::AppShellComponent(tenant_menu: :always): o card da empresa abre o menu mesmo com uma empresa só (item atual
# marcado e o tenant_footer: no pé). O padrão (:auto) segue com o card parado. Origem: minhasuite/meu-financeiro#86.
class V1230WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  UMA = [ { name: "Casa Souza", detail: "Admin", href: "/perfil", current: true } ].freeze
  PE = [ { label: "Meu perfil", href: "/perfil", icon: "user-circle" }, { label: "Pessoas do espaço", href: "/usuarios", icon: "users" } ].freeze

  def shell(**opts) = render_inline(Ss::AppShellComponent.new(brand: "Meu Financeiro", tenant_label: "Espaço", **opts))

  test "versão 1.112.0; seção v1.23.0 no README, catálogo e vitrine" do
    assert_equal "1.112.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.23.0: menu da empresa com uma só"
    assert_includes readme, "- `v1.23.0` ("
    assert_includes REPO.join("rails/catalogo/index.html").read, 'data-estado="uma-menu"'
    assert_includes REPO.join("rails/sample/app/views/vitrine/layout_app.html.erb").read, "tenant_menu: :always"
  end

  test "uma empresa sem a opção: o card parado de sempre" do
    shell(tenants: UMA, tenant_footer: PE)
    assert_selector "div.ss-shell-tenant.is-single", text: "Casa Souza"
    refute_selector "details.ss-shell-tenant", visible: :all
    refute_selector ".ss-shell-tenant-foot", visible: :all
  end

  test "uma empresa com tenant_menu: :always: o <details> com o item atual, o pé e o Esc" do
    shell(tenants: UMA, tenant_footer: PE, tenant_menu: :always)
    refute_selector ".ss-shell-tenant.is-single", visible: :all
    assert_selector "details.ss-shell-tenant[data-action='keydown.esc->ss-shell#closeTenants toggle->ss-shell#tenantToggle']"
    assert_selector "summary[aria-label='Espaço: Casa Souza · Admin'] .ss-shell-tenant-detail", text: "Admin"
    assert_selector ".ss-shell-tenant-item[aria-current=true][href='/perfil']", count: 1, visible: :all
    assert_selector ".ss-shell-tenant-foot a.is-action[href='/perfil']", text: "Meu perfil", visible: :all
    assert_selector ".ss-shell-tenant-foot a.is-action[href='/usuarios']", text: "Pessoas do espaço", visible: :all
  end

  test ":always sem pé ainda fecha com Esc; aceita string e cai no :auto com valor desconhecido" do
    shell(tenants: UMA, tenant_menu: "always")
    assert_selector "details.ss-shell-tenant[data-action*='keydown.esc->ss-shell#closeTenants']"
    shell(tenants: UMA, tenant_menu: :nunca)
    assert_selector ".ss-shell-tenant.is-single"
  end

  test ":always sem empresa não desenha nada" do
    shell(tenants: [], tenant_menu: :always)
    refute_selector ".ss-shell-tenant", visible: :all
  end

  test "2+ empresas: o HTML igual com e sem a opção" do
    duas = UMA + [ { name: "Outra", href: "/t/2" } ]
    html = ->(**o) { render_inline(Ss::AppShellComponent.new(brand: "X", tenants: duas, **o)).to_html }
    assert_equal html.call, html.call(tenant_menu: :auto)
    render_inline(Ss::AppShellComponent.new(brand: "X", tenants: duas))
    refute_selector "details.ss-shell-tenant[data-action]", visible: :all
  end
end
