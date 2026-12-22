require "test_helper"

# v1.33.0 · Ss::FilterBarComponent: period: (o Ss::DateRangeComponent no "+ Filtro" e um chip só "Período") e
# view_param: (visão marcada por um parâmetro só, com a busca e os filtros mantidos no link). Tudo opcional.
# Origem: minhasuite/issues#178 (filtros e abas das listas no Financeiro, Vendas e Gestor).
class V1330WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  SITUACAO = { param: :status, label: "Situação", options: [["Aberto", "open"], ["Faturado", "invoiced"]] }.freeze
  PERIODO = { from: :from, to: :to }.freeze
  ORIGEM = [{ label: "Pedidos", params: {} }, { label: "Vendas do caixa", params: { origem: "caixa" } },
            { label: "Todos", params: { origem: "todos" } }].freeze

  def bar(params:, **opts, &block)
    render_inline(Ss::FilterBarComponent.new(url: "/pedidos", params: params, filters: [SITUACAO], **opts), &block)
  end

  def query_of(href) = Rack::Utils.parse_nested_query(href.split("?", 2)[1].to_s)

  test "versão 1.100.0; seção no README com a regra das abas, linha em Versões, catálogo, vitrine e paridade" do
    assert_equal "1.100.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.33.0: período e visões por um parâmetro na barra de filtros"
    assert_includes readme, "- `v1.33.0` ("
    assert_includes readme, "### Abas e filtros de lista: qual peça usar"
    catalogo = REPO.join("rails/catalogo/index.html").read
    assert_includes catalogo, 'data-estado="v1330-periodo-visoes"'
    assert_includes REPO.join("rails/sample/app/views/vitrine/dados_tabela.html.erb").read, "view_param: :origem"
    assert_includes REPO.join("paridade.yml").read, "v1.33.0"
    assert_includes Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui/engine.css").read, "v1330_filtros_web.css"
  end

  test "sem period: nem view_param: o HTML é o de antes" do
    opts = { params: { "status" => "open", "q" => "ana" }, views: ORIGEM }
    antes = render_inline(Ss::FilterBarComponent.new(url: "/pedidos", filters: [SITUACAO], **opts)).to_html
    refute_includes antes, "ss-date-range"
    refute_includes antes, "ss-fb-fields"
    # Regra antiga: com Situação ativa, nenhuma visão bate e o link da visão descarta o filtro.
    refute_selector ".ss-fb-view[aria-current]"
    assert_selector ".ss-fb-view[href='/pedidos?origem=caixa&q=ana']", text: "Vendas do caixa"
    assert_equal antes, render_inline(Ss::FilterBarComponent.new(url: "/pedidos", filters: [SITUACAO], period: nil, view_param: nil, **opts)).to_html
  end

  test "period: chip com as duas datas, o × tira as duas e o form não leva from/to escondidos" do
    bar(params: { "status" => "open", "q" => "ana", "from" => "2026-12-01", "to" => "2026-12-07", "page" => "3" }, period: PERIODO)
    assert_selector ".ss-fb-chip", text: "Período: 01/12/2026–07/12/2026", count: 1
    refute_selector ".ss-fb-chip", text: "De:"
    x = page.find(".ss-fb-chip", text: "Período:").find("a")
    assert_equal({ "status" => "open", "q" => "ana" }, query_of(x[:href]))
    assert_equal "Tirar o filtro Período: 01/12/2026–07/12/2026", x[:"aria-label"]

    form = page.find("details.ss-fb-add form.ss-fb-fields[method=get][action='/pedidos']", visible: :all)
    # v1.49.0: from/to só nos hidden do campo de data do DateRange (o ISO), não nos escondidos do form.
    hidden = form.all("input[type=hidden]", visible: :all).reject { _1[:"data-ss-date-field-target"] }.to_h { [_1[:name], _1[:value]] }
    assert_equal({ "q" => "ana", "status" => "open" }, hidden)
    range = form.find("fieldset.ss-date-range.ss-fb-period[data-controller='ss-date-range']", visible: :all)
    assert range.has_css?("input[type=hidden][name=from][value='2026-12-01']", visible: :all)
    assert range.has_css?("input[type=hidden][name=to][value='2026-12-07']", visible: :all)
    assert range.has_css?("input[type=text][value='01/12/2026']", visible: :all)
    assert_equal ["Hoje", "7 dias", "Este mês", "Mês passado"], range.all(".ss-date-chips button", visible: :all).map { _1.text(:all).strip }
    assert form.has_css?("button[type=submit]", text: "Aplicar", visible: :all)
    # Só o período: a legenda do DateRange é o título (sem o "Período e valor").
    refute form.has_css?("p.ss-fb-group", visible: :all)
    assert_equal "Período", range.find("legend", visible: :all).text(:all).strip
    # As datas não entram na lista de opções.
    assert_equal ["Situação"], page.all(".ss-fb-add > div > p.ss-fb-group", visible: :all).map { _1.text(:all).strip }
  end

  test "period: chip com uma data só ('a partir de' / 'até') e rótulo próprio" do
    bar(params: { "from" => "2026-12-01" }, period: PERIODO)
    assert_selector ".ss-fb-chip", text: "Período: a partir de 01/12/2026"
    assert_equal({}, query_of(page.find(".ss-fb-chip a")[:href]))

    bar(params: { "to" => "2026-12-07", "status" => "open" }, period: PERIODO.merge(label: "Emissão"))
    assert_selector ".ss-fb-chip", text: "Emissão: até 07/12/2026"
    assert_equal({ "status" => "open" }, query_of(page.find(".ss-fb-chip", text: "Emissão").find("a")[:href]))
    assert_selector "a.ss-fb-clear[href='/pedidos']"
  end

  test "period: sem data não tem chip, mas o '+ Filtro' existe mesmo sem filtro de opção" do
    render_inline(Ss::FilterBarComponent.new(url: "/fluxos", params: {}, period: PERIODO))
    refute_selector ".ss-fb-chip"
    assert_selector "details.ss-fb-add form.ss-fb-fields fieldset.ss-fb-period", visible: :all
  end

  test "period: junto com with_fields fica no topo do form, com o título do grupo" do
    bar(params: { "min_amount" => "10" }, period: PERIODO, fields_label: "Período e valor",
        filters: [SITUACAO, { param: %i[min_amount max_amount], label: "Valor" }]) do |fb|
      fb.with_fields { '<div class="ss-field"><input name="min_amount"></div>'.html_safe }
    end
    form = page.find("form.ss-fb-fields", visible: :all)
    assert_equal "Período e valor", form.find("p.ss-fb-group", visible: :all).text(:all).strip
    html = form.native.to_html
    assert_operator html.index("ss-date-range"), :<, html.index('name="min_amount"')
    assert_selector ".ss-fb-chip", text: "Valor: 10"
  end

  test "view_param: a visão atual bate só no parâmetro (params: {} = ausente) e o link mantém busca e filtros" do
    bar(params: { "status" => "open", "q" => "ana", "from" => "2026-12-01", "page" => "2", "view" => "kanban" },
        views: ORIGEM, view_param: :origem, period: PERIODO)
    assert_selector ".ss-fb-view[aria-current=page]", text: "Pedidos", count: 1
    caixa = page.find(".ss-fb-view", text: "Vendas do caixa")[:href]
    assert_equal({ "status" => "open", "q" => "ana", "from" => "2026-12-01", "view" => "kanban", "origem" => "caixa" }, query_of(caixa))
    assert caixa.start_with?("/pedidos?")
    pedidos = page.find(".ss-fb-view", text: "Pedidos")[:href]
    assert_equal({ "status" => "open", "q" => "ana", "from" => "2026-12-01", "view" => "kanban" }, query_of(pedidos))

    bar(params: { "status" => "open", "origem" => "caixa" }, views: ORIGEM, view_param: :origem)
    assert_selector ".ss-fb-view[aria-current=page]", text: "Vendas do caixa", count: 1
    assert_equal({ "status" => "open" }, query_of(page.find(".ss-fb-view", text: "Pedidos")[:href]))
    assert_equal({ "status" => "open", "origem" => "todos" }, query_of(page.find(".ss-fb-view", text: "Todos")[:href]))
  end

  test "view_param: mantém os parâmetros fixos do url:" do
    render_inline(Ss::FilterBarComponent.new(url: "/fluxos?site_id=3", params: { "site_id" => "3", "q" => "x" },
                                             views: [{ label: "Todos", params: {} }, { label: "Com atrasados", params: { late: "1" } }],
                                             view_param: "late"))
    assert_equal({ "site_id" => "3", "q" => "x", "late" => "1" }, query_of(page.find(".ss-fb-view", text: "Com atrasados")[:href]))
    assert_selector ".ss-fb-view[aria-current=page]", text: "Todos"
  end
end
