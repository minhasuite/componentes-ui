require "test_helper"

# v1.24.0 · Ss::FilterBarComponent: filtros livres (sem options:) como chip legível com ×, campos livres no painel do
# "+ Filtro" (with_fields), atributos dos dois forms (frame:, turbo_action:, autosubmit:) e o atalho "/".
# Sem os parâmetros novos, o HTML é o de antes. Origem: minhasuite/meu-financeiro#90.
class V1240WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  SITUACAO = { param: :settled, label: "Situação", options: [["Pago/Recebido", "yes"], ["Em aberto", "no"]] }.freeze
  DE = { param: :from, label: "De", value_label: ->(v) { Date.iso8601(v).strftime("%d/%m/%Y") } }.freeze
  VALOR = { param: %i[min_amount max_amount], label: "Valor",
            value_label: ->(min, max) { [min || "0,00", max || "…"].join("–") } }.freeze

  def bar(params:, **opts, &block)
    render_inline(Ss::FilterBarComponent.new(search: :search, url: "/lancamentos?month=2026-12", params: { "month" => "2026-12" }.merge(params), **opts), &block)
  end

  test "versão 1.27.0, seção no README, catálogo, vitrine e paridade" do
    assert_equal "1.105.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.24.0: campos livres e busca ao vivo no \"+ Filtro\""
    assert_includes readme, "- `v1.24.0` ("
    assert_includes REPO.join("rails/catalogo/index.html").read, 'data-estado="v1240-campos-livres"'
    assert_includes REPO.join("rails/sample/app/views/vitrine/dados_tabela.html.erb").read, "fb.with_fields"
    assert_includes REPO.join("paridade.yml").read, "v1.24.0"
  end

  test "sem os parâmetros novos: o HTML de sempre (sem controller, sem atributos no form, sem painel de campos)" do
    render_inline(Ss::FilterBarComponent.new(params: { "status" => "vencido", "q" => "pad" }, placeholder: "Buscar cliente",
                                             filters: [{ param: :status, label: "Situação", options: [["Vencido", "vencido"]] }]))
    assert_selector "div.ss-filterbar"
    refute_selector "[data-controller~='ss-filter-bar']"
    form = page.find("form.ss-fb-search")
    assert_equal %w[action class method role], form.native.attributes.keys.sort
    refute_selector "input[aria-keyshortcuts]"
    refute_selector "input[data-ss-filter-bar-target]"
    refute_selector "noscript", visible: :all
    refute_selector "form.ss-fb-fields", visible: :all
    assert_selector ".ss-fb-chip a[href='?q=pad']", text: "×"
    assert_selector ".ss-fb-add a", text: "Vencido", visible: :all
  end

  test "filtro livre vira chip legível com × e não entra nas opções; a faixa é um chip só e o × tira os dois" do
    bar(params: { "settled" => "no", "from" => "2026-12-01", "min_amount" => "10,00", "max_amount" => "50,00" },
        filters: [SITUACAO, DE, VALOR])
    assert_selector ".ss-fb-chip", text: "Situação: Em aberto"
    assert_selector ".ss-fb-chip", text: "De: 01/12/2026"
    assert_selector ".ss-fb-chip", text: "Valor: 10,00–50,00", count: 1
    de = page.find(".ss-fb-chip", text: "De:").find("a")[:href]
    assert_equal({ "month" => "2026-12", "settled" => "no", "min_amount" => "10,00", "max_amount" => "50,00" }, Rack::Utils.parse_query(de.split("?", 2).last))
    valor = page.find(".ss-fb-chip", text: "Valor:").find("a")[:href]
    assert_equal({ "month" => "2026-12", "settled" => "no", "from" => "2026-12-01" }, Rack::Utils.parse_query(valor.split("?", 2).last))
    # Só os filtros de opção na lista do "+ Filtro".
    assert_equal ["Situação"], page.all(".ss-fb-add .ss-fb-group", visible: :all).map { _1.text(:all).strip }
    # Limpar filtros mantém o month (vem do url:).
    assert_selector "a.ss-fb-clear[href='/lancamentos?month=2026-12']"
  end

  test "faixa com só um lado e filtro livre sem value_label:" do
    bar(params: { "max_amount" => "50,00", "to" => "2026-12-31" }, filters: [VALOR, { param: :to, label: "Até" }])
    assert_selector ".ss-fb-chip", text: "Valor: 0,00–50,00"
    assert_selector ".ss-fb-chip", text: "Até: 2026-12-31"
    refute_selector ".ss-fb-add", visible: :all # só filtros livres e sem campos: sem "+ Filtro"
  end

  test "with_fields: form GET no painel com os demais filtros escondidos e Aplicar; fields_form: vira atributo" do
    bar(params: { "settled" => "no", "search" => "mercado", "from" => "2026-12-01", "page" => "2" },
        filters: [SITUACAO, DE], fields_label: "Período", fields_form: { turbo_action: "advance", data: { testid: "campos" } }) do |fb|
      fb.with_fields { '<input name="from" value="2026-12-01"><input name="to">'.html_safe }
    end
    form = page.find("details.ss-fb-add form.ss-fb-fields[method=get][action='/lancamentos']", visible: :all)
    assert_equal "advance", form[:"data-turbo-action"]
    assert_equal "campos", form[:"data-testid"]
    assert_nil form[:"data-controller"]
    assert_equal "Período", form.find(".ss-fb-group", visible: :all).text(:all).strip
    hidden = form.all("input[type=hidden]", visible: :all).to_h { [_1[:name], _1[:value]] }
    assert_equal({ "month" => "2026-12", "settled" => "no", "search" => "mercado" }, hidden)
    assert form.has_css?("input[name=from][value='2026-12-01']", visible: :all)
    assert form.has_css?("button[type=submit]", text: "Aplicar", visible: :all)
    # O painel tem os campos e, depois, os grupos de opção.
    assert_selector ".ss-fb-add a", text: "Em aberto", visible: :all
  end

  test "search_form: frame, turbo_action e autosubmit com delay; noscript Filtrar; ss-filter-bar e o atalho /" do
    bar(params: { "settled" => "no" }, filters: [SITUACAO], shortcut: "/", placeholder: "Buscar pela descrição  ( / )",
        search_form: { frame: "trx-list", turbo_action: "advance", autosubmit: 350 }, data: { testid: "barra" })
    root = page.find("div.ss-filterbar")
    assert_equal "ss-filter-bar", root[:"data-controller"]
    assert_includes root[:"data-action"], "click->ss-filter-bar#follow"
    assert_includes root[:"data-action"], "submit->ss-filter-bar#sync"
    # v1.73.0: o "/" é da moldura (ss-shell#slash); a barra só marca a busca com data-ss-search.
    refute_includes root[:"data-action"], "keydown@window->ss-filter-bar#key"
    assert_equal "barra", root[:"data-testid"]
    form = page.find("form.ss-fb-search")
    assert_equal "trx-list", form[:"data-turbo-frame"]
    assert_equal "advance", form[:"data-turbo-action"]
    assert_equal "ss-autosubmit", form[:"data-controller"]
    assert_equal "350", form[:"data-ss-autosubmit-delay-value"]
    assert_equal "input->ss-autosubmit#queue", form[:"data-action"]
    input = form.find("input[type=search][name=search]")
    assert_equal "/", input[:"aria-keyshortcuts"]
    assert_equal "search", input[:"data-ss-filter-bar-target"]
    assert input.native.has_attribute?("data-ss-search")
    assert_equal "Buscar pela descrição  ( / )", input[:placeholder]
    assert_selector "form.ss-fb-search noscript", visible: :all
    assert_includes rendered_content, "Filtrar"
    # A busca leva os demais filtros (como antes).
    assert_selector "form.ss-fb-search input[type=hidden][name=settled][value=no]", visible: :all
  end

  test "autosubmit: true usa o delay padrão; controller do app soma ao ss-filter-bar" do
    bar(params: {}, search_form: { autosubmit: true, data: { controller: "x" } }, shortcut: "/", data: { controller: "y" })
    form = page.find("form.ss-fb-search")
    assert_equal "x ss-autosubmit", form[:"data-controller"]
    assert_nil form[:"data-ss-autosubmit-delay-value"]
    assert_equal "y ss-filter-bar", page.find("div.ss-filterbar")[:"data-controller"]
  end

  test "o controller ss-filter-bar existe, com follow e sync (o key saiu na v1.73.0)" do
    js = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers/ss_filter_bar_controller.js").read
    %w[follow(event) sync(event)].each { assert_includes js, _1 }
    refute_includes js, "key(event)"
    assert_includes Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui/engine.css").read, "v1240_filtros_web.css"
  end
end
