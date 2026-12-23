require "test_helper"

# v1.15.0 · troca de empresa da moldura para quem tem várias (multiempresa do minhas-vendas): detail: embaixo do nome,
# busca no menu (padrão: mais de 8 empresas) e links no pé do menu (tenant_footer:). Sem os parâmetros, o HTML de antes.
class V1150WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")

  def tenants(n, detail: true)
    Array.new(n) { |i| { name: "Loja #{i + 1}", href: "/empresas/#{i + 1}", method: :post, current: i.zero?,
                         detail: ("CNPJ 35.437.276/000#{i}-16 · Gestor" if detail) } }
  end

  test "versão 1.107.0" do
    assert_equal "1.107.0", ComponentesUi::VERSION
    assert_includes REPO.join("README.md").read, "## v1.16.3"
  end

  test "detail: no nome parado, no title e no aria" do
    render_inline(Ss::AppShellComponent.new(brand: "Minhas Vendas", tenants: [ { name: "Supermercado Leandro", detail: "CNPJ 35.437.276/0001-16 · Gestor", current: true } ]))
    assert_selector ".ss-shell-tenant.is-single .ss-shell-tenant-detail", text: "CNPJ 35.437.276/0001-16 · Gestor"
    assert_selector ".ss-shell-tenant.is-single[title='Supermercado Leandro · CNPJ 35.437.276/0001-16 · Gestor']"
  end

  test "detail: no resumo e em cada linha; sem busca com até 8" do
    render_inline(Ss::AppShellComponent.new(brand: "Minhas Vendas", tenants: tenants(3)))
    assert_selector "summary .ss-shell-tenant-detail", text: "CNPJ 35.437.276/0000-16 · Gestor"
    assert_selector "summary[aria-label='Empresa: Loja 1 · CNPJ 35.437.276/0000-16 · Gestor']"
    assert_selector ".ss-shell-tenant-item .ss-shell-tenant-text .ss-shell-tenant-detail", count: 3, visible: :all
    refute_selector ".ss-shell-tenant-search", visible: :all
    refute_selector "details.ss-shell-tenant[data-action]", visible: :all
  end

  test "mais de 8: busca no topo do menu, vazio escondido e Esc que fecha" do
    render_inline(Ss::AppShellComponent.new(brand: "Minhas Vendas", tenants: tenants(9)))
    assert_selector ".ss-shell-tenant-menu > input.ss-shell-tenant-search[type=search][aria-label='Buscar empresa'][data-action='input->ss-shell#filterTenants']", visible: :all
    assert_selector ".ss-shell-tenant-empty[hidden]", text: "Nenhuma empresa", visible: :all
    assert_selector "details.ss-shell-tenant[data-action*='keydown.esc->ss-shell#closeTenants']"
  end

  test "tenant_search: força ligar ou desligar" do
    render_inline(Ss::AppShellComponent.new(brand: "X", tenants: tenants(2), tenant_search: true))
    assert_selector ".ss-shell-tenant-search", visible: :all
    render_inline(Ss::AppShellComponent.new(brand: "X", tenants: tenants(12), tenant_search: false))
    refute_selector ".ss-shell-tenant-search", visible: :all
  end

  test "tenant_footer: links no pé do menu" do
    render_inline(Ss::AppShellComponent.new(brand: "X", tenants: tenants(2),
                                            tenant_footer: [ { label: "Ver todas e criar empresa", href: "/empresas", icon: "plus" } ]))
    assert_selector ".ss-shell-tenant-foot a.ss-shell-tenant-item.is-action[href='/empresas']", text: "Ver todas e criar empresa", visible: :all
    assert_selector ".ss-shell-tenant-foot .ss-shell-tenant-mark.is-icon svg", visible: :all
  end

  test "sem os parâmetros novos: o HTML de antes" do
    render_inline(Ss::AppShellComponent.new(brand: "X", tenants: tenants(2, detail: false)))
    assert_selector ".ss-shell-tenant-item > .ss-shell-tenant-name", count: 2, visible: :all
    refute_selector ".ss-shell-tenant-detail, .ss-shell-tenant-text, .ss-shell-tenant-foot", visible: :all
  end

  test "textos em en e es" do
    I18n.with_locale(:en) { render_inline(Ss::AppShellComponent.new(brand: "X", tenants: tenants(9))) }
    assert_selector ".ss-shell-tenant-search[placeholder='Search company']", visible: :all
    I18n.with_locale(:es) { render_inline(Ss::AppShellComponent.new(brand: "X", tenants: tenants(9))) }
    assert_selector ".ss-shell-tenant-empty", text: "Ninguna empresa", visible: :all
  end

  test "JS e CSS: o filtro e as classes novas" do
    js = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers/ss_shell_controller.js").read
    assert_includes js, "filterTenants()"
    assert_includes js, "closeTenants(event)"
    css = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui/v24_web.css").read
    %w[.ss-shell-tenant-detail .ss-shell-tenant-search .ss-shell-tenant-empty .ss-shell-tenant-foot].each { assert_includes css, _1 }
  end
end
