require "test_helper"

# v1.67.0 · rodapé padrão das listas paginadas: Ss::PaginationComponent(pagy:) com o contador
# ("21–40 de 230 registros"), uma página só com "N registros" e a variante inset: (dentro de card).
# Origem: minhasuite/issues#180 (paginação com o mesmo texto e estilo no Financeiro, no Vendas e no Gestor).
class V1670WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = REPO.join("rails/app/assets/tailwind/componentes_ui")

  # Duck typing: o componente só lê page, pages, from, to e count (não depende da gem pagy).
  Pagy = Struct.new(:page, :pages, :from, :to, :count, keyword_init: true)

  def pagy(page:, per: 20, count:)
    pages = [(count.to_f / per).ceil, 1].max
    from = count.zero? ? 0 : ((page - 1) * per) + 1
    Pagy.new(page:, pages:, from:, to: [page * per, count].min, count:)
  end

  test "versão 1.103.0; seção no README, linha em Versões, catálogo, vitrine, paridade e CSS importado" do
    assert_equal "1.103.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.67.0: contador no rodapé da paginação (pagy:)"
    assert_includes readme, "- `v1.67.0` ("
    assert_includes REPO.join("paridade.yml").read, "v1.67.0"
    catalogo = REPO.join("rails/catalogo/index.html").read
    assert_includes catalogo, %(data-estado="v1670-contador")
    assert_includes catalogo, %(data-estado="v1670-uma-pagina")
    assert_includes catalogo, %(data-estado="v1670-inset")
    assert_includes REPO.join("rails/sample/app/views/vitrine/casa_estrutura_web.html.erb").read, "pagy:"
    assert_includes CSS.join("engine.css").read, %(@import "./v1670_paginacao_web.css";)
    css = CSS.join("v1670_paginacao_web.css").read
    assert_includes css, ".ss-pagination.is-inset"
    assert_includes css, "max-width: 639.98px"
  end

  test "várias páginas: contador com o intervalo e os botões" do
    render_inline Ss::PaginationComponent.new(pagy: pagy(page: 2, count: 230), url: ->(p) { "/l?page=#{p}" })
    assert_selector "nav.ss-dt-pager.ss-pagination.is-counted[data-controller='ss-indicator']"
    assert_selector "nav > span.ss-dt-total.num:first-child", text: "21–40 de 230 registros"
    assert_selector "a[aria-current='page']", text: "2"
    assert_selector "a[rel='prev'][href='/l?page=1']"
    assert_selector "a[rel='next'][href='/l?page=3']"
    assert_selector "a.num", text: "12"
    assert_no_selector "nav.is-inset"
  end

  test "última página parcial" do
    render_inline Ss::PaginationComponent.new(pagy: pagy(page: 12, count: 230), params: { "q" => "luz" })
    assert_selector ".ss-dt-total", text: "221–230 de 230 registros"
    assert_selector "span[aria-disabled][aria-label='Próxima página']"
    assert_selector "a[rel='prev'][href='?page=11&q=luz']"
  end

  test "número com o separador de milhar do idioma" do
    render_inline Ss::PaginationComponent.new(pagy: pagy(page: 1, count: 1230), params: {})
    assert_selector ".ss-dt-total", text: "1–20 de 1.230 registros"
    I18n.with_locale(:en) { render_inline Ss::PaginationComponent.new(pagy: pagy(page: 1, count: 1230), params: {}) }
    assert_selector ".ss-dt-total", text: "1–20 of 1,230 records"
  end

  test "uma página: só o contador, sem botões nem indicador" do
    render_inline Ss::PaginationComponent.new(pagy: pagy(page: 1, count: 7), params: {})
    assert_selector "nav.ss-pagination.is-counted.is-single"
    assert_selector ".ss-dt-total", text: /\A7 registros\z/
    assert_no_selector "a"
    assert_no_selector "[aria-disabled]"
    assert_no_selector "nav[data-controller]"
  end

  test "um registro: singular" do
    render_inline Ss::PaginationComponent.new(pagy: pagy(page: 1, count: 1), params: {})
    assert_selector ".ss-dt-total", text: /\A1 registro\z/
  end

  test "zero registros: não renderiza nada" do
    render_inline Ss::PaginationComponent.new(pagy: pagy(page: 1, count: 0), params: {})
    assert_no_selector "nav"
    assert_equal "", rendered_content.strip
  end

  test "en e es" do
    I18n.with_locale(:en) { render_inline Ss::PaginationComponent.new(pagy: pagy(page: 2, count: 230), params: {}) }
    assert_selector ".ss-dt-total", text: "21–40 of 230 records"
    I18n.with_locale(:en) { render_inline Ss::PaginationComponent.new(pagy: pagy(page: 1, count: 1), params: {}) }
    assert_selector ".ss-dt-total", text: /\A1 record\z/
    I18n.with_locale(:es) { render_inline Ss::PaginationComponent.new(pagy: pagy(page: 2, count: 230), params: {}) }
    assert_selector ".ss-dt-total", text: "21–40 de 230 registros"
    I18n.with_locale(:es) { render_inline Ss::PaginationComponent.new(pagy: pagy(page: 1, count: 5), params: {}) }
    assert_selector ".ss-dt-total", text: /\A5 registros\z/
  end

  test "inset: e atributos do app no elemento raiz" do
    render_inline Ss::PaginationComponent.new(pagy: pagy(page: 1, count: 45), params: {}, inset: true, data: { pagination: true })
    assert_selector "nav.ss-pagination.is-counted.is-inset[data-pagination][data-controller='ss-indicator']"
  end

  test "sem pagy: o total: antigo continua igual (N itens, some com 1 página)" do
    render_inline Ss::PaginationComponent.new(page: 5, pages: 12, params: {}, total: 230)
    assert_selector "nav.ss-dt-pager.ss-pagination:not(.is-counted)"
    assert_selector ".ss-dt-total", text: "230 itens"
    render_inline Ss::PaginationComponent.new(page: 1, pages: 1, params: {}, total: 7)
    assert_no_selector "nav"
  end
end
