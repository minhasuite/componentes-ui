require "test_helper"

# v1.19.2 · Card da empresa na moldura sem cortar o essencial: o nome quebra em até 2 linhas e só depois ganha
# reticências; o detalhe ("CNPJ … · papel") quebra nos espaços em até 2 linhas, sem partir o CNPJ. API igual.
class V1192WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS_DIR = REPO.join("rails/app/assets/tailwind/componentes_ui")
  NOME = "Comercial Atacadista Distribuidora de Alimentos Nordeste Ltda".freeze
  DETALHE = "CNPJ 12.345.678/0001-95 · Gestor".freeze

  # Corpo das regras cujo seletor é exatamente o dado (no arquivo inteiro, dentro ou fora de @media).
  def regras(arquivo, seletor)
    CSS_DIR.join(arquivo).read.gsub(%r{/\*.*?\*/}m, "").scan(/([^{}]+)\{([^{}]*)\}/).select { |sel, _| sel.strip == seletor }.map(&:last)
  end

  test "a seção da versão está no README e a versão é 1.27.0" do
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.19.2: nome e CNPJ inteiros no card da empresa da moldura"
    assert_includes readme, "- `v1.19.2` ("
    assert_includes readme, "ref: v1.118.0"
    assert_equal "1.118.0", ComponentesUi::VERSION
  end

  test "nome em até 2 linhas, quebrando por palavra e só depois com reticências" do
    corpo = regras("v24_web.css", ".ss-shell-tenant-name").join
    assert_includes corpo, "-webkit-line-clamp: 2"
    assert_includes corpo, "-webkit-box-orient: vertical"
    assert_includes corpo, "display: -webkit-box"
    assert_includes corpo, "overflow: hidden"
    assert_includes corpo, "white-space: normal"
    assert_includes corpo, "overflow-wrap: anywhere"
    refute_includes corpo, "nowrap"
  end

  test "detalhe quebra nos espaços, sem partir o CNPJ, em até 2 linhas e com números tabulares" do
    corpo = regras("v24_web.css", ".ss-shell-tenant-detail").join
    assert_includes corpo, "white-space: normal"
    assert_includes corpo, "overflow-wrap: normal"
    assert_includes corpo, "word-break: normal"
    assert_includes corpo, "-webkit-line-clamp: 2"
    assert_includes corpo, "font-variant-numeric: tabular-nums"
    refute_includes corpo, "nowrap"
    refute_includes corpo, "ellipsis"
  end

  test "o rótulo do resumo deixa de forçar uma linha só" do
    corpo = regras("v09_layout.css", ".ss-shell-tenant > summary .ss-shell-label").join
    refute_includes corpo, "nowrap"
    refute_includes corpo, "ellipsis"
  end

  test "a seta do resumo não divide a largura com o nome" do
    assert_includes regras("v09_layout.css", ".ss-shell-tenant > summary svg.ss-shell-label").join, "flex: none"
  end

  test "menu recolhido continua escondendo o texto (só a marca)" do
    corpo = regras("v09_layout.css", ":is(.ss-shell[data-collapsed], html[data-ss-shell-collapsed] .ss-shell) .ss-shell-label").join
    assert_includes corpo, "display: none"
    lista = regras("v09_layout.css", ":is(.ss-shell[data-collapsed], html[data-ss-shell-collapsed] .ss-shell) .ss-shell-tenant-menu").join
    assert_includes lista, "width: 16rem"
  end

  test "markup igual: nome e detalhe nos mesmos spans, title e aria-label com o nome inteiro" do
    render_inline(Ss::AppShellComponent.new(brand: "Minhas Vendas", nav: [],
      tenants: [ { name: NOME, detail: DETALHE, href: "/t/1", current: true }, { name: "Padaria da Esquina", detail: "Dono", href: "/t/2" } ])) { "c" }
    assert_selector ".ss-shell-tenant > summary[title='#{NOME} · #{DETALHE}'][aria-label='Empresa: #{NOME} · #{DETALHE}']"
    assert_selector "summary .ss-shell-label > .ss-shell-tenant-name", text: NOME
    assert_selector "summary .ss-shell-label > .ss-shell-tenant-detail", text: DETALHE
    assert_selector ".ss-shell-tenant-item .ss-shell-tenant-text > .ss-shell-tenant-name", text: NOME, visible: :all
    assert_selector ".ss-shell-tenant-item .ss-shell-tenant-text > .ss-shell-tenant-detail", text: "Dono", visible: :all
  end

  test "o número do documento vai num span que não quebra; o texto do detalhe fica igual" do
    render_inline(Ss::AppShellComponent.new(brand: "Minhas Vendas", nav: [], tenants: [ { name: NOME, detail: DETALHE, current: true } ])) { "c" }
    assert_selector ".ss-shell-tenant-detail > .ss-shell-tenant-doc", text: "12.345.678/0001-95", count: 1
    assert_equal DETALHE, page.find(".ss-shell-tenant-detail").text
    assert_includes regras("v24_web.css", ".ss-shell-tenant-doc").join, "white-space: nowrap"
    render_inline(Ss::AppShellComponent.new(brand: "Minhas Vendas", nav: [], tenants: [ { name: "Padaria", detail: "Dono", current: true } ])) { "c" }
    refute_selector ".ss-shell-tenant-doc"
    render_inline(Ss::AppShellComponent.new(brand: "Minhas Vendas", nav: [], tenants: [ { name: "Ana", detail: "CPF 123.456.789-09 · Dono <b>", current: true } ])) { "c" }
    assert_selector ".ss-shell-tenant-doc", text: "123.456.789-09"
    refute_selector ".ss-shell-tenant-detail b"
  end

  test "empresa única com e sem CNPJ" do
    render_inline(Ss::AppShellComponent.new(brand: "Minhas Vendas", nav: [], tenants: [ { name: NOME, detail: DETALHE, current: true } ])) { "c" }
    assert_selector ".ss-shell-tenant.is-single[title='#{NOME} · #{DETALHE}'] .ss-shell-tenant-detail", text: DETALHE
    render_inline(Ss::AppShellComponent.new(brand: "Minhas Vendas", nav: [], tenants: [ { name: "Padaria da Esquina", detail: "Dono", current: true } ])) { "c" }
    assert_selector ".ss-shell-tenant.is-single .ss-shell-tenant-detail", text: "Dono"
  end

  test "o catálogo mostra nome longo com CNPJ e empresa sem CNPJ" do
    catalogo = REPO.join("rails/catalogo/index.html").read
    assert_includes catalogo, %(data-estado="nome-longo")
    assert_includes catalogo, %(data-estado="sem-cnpj")
    assert_includes catalogo, NOME
  end
end
