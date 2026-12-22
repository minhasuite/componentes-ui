require "test_helper"

# v1.22.0 · Ss::RosterGridComponent (par do SsRosterGrid): grade de escala pessoa × dia com a 1ª coluna parada, legenda
# acima, célula com sigla e cor lida por extenso e a lista do dia no celular. Origem: minhasuite/meu-gestor#132.
class V1220WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  DIAS = (Date.new(2026, 12, 7)..Date.new(2026, 12, 13)).map { |d| { date: d, note: (d.day == 12 ? "Natal" : nil), alert: (d.day == 8 ? "1 furo" : nil) } }
  T = { code: "T", tone: :accent, label: "Trabalha", detail: "08:00–16:20", working: true }.freeze
  F = { code: "F", tone: :muted, label: "Folga" }.freeze

  def pessoas(href: true)
    [{ name: "Ana Souza", sub: "6x1", cells: DIAS.map { |d| T.merge(href: (href ? "/dia?d=#{d[:date]}" : nil)) } },
     { name: "Bruno Lima", cells: DIAS.map { |d| (d[:date].day == 8 ? F.merge(alert: "7º dia seguido") : T).merge(href: (href ? "/dia?d=#{d[:date]}&p=b" : nil)) } }]
  end

  def grade(**opts)
    render_inline(Ss::RosterGridComponent.new(caption: "Escala da semana", days: DIAS, people: pessoas, today: Date.new(2026, 12, 8),
                                              legend: [T, F], frame: "escala-dia", **opts))
  end

  test "versão 1.27.0, seção no README, catálogo e paridade" do
    assert_equal "1.101.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.22.0: grade de escala"
    assert_includes readme, "- `v1.22.0` ("
    assert_includes REPO.join("rails/catalogo/index.html").read, 'data-comp="ss-roster-grid"'
    assert_includes REPO.join("paridade.yml").read, 'SsRosterGrid: "Ss::RosterGridComponent"'
  end

  test "legenda acima, 1ª coluna com a pessoa e célula lida por extenso, com o link no frame" do
    grade
    assert_selector ".ss-roster > ul.ss-roster-legend li", count: 2
    assert_selector "table.ss-roster-grid caption.ss-sr", text: "Escala da semana"
    assert_selector "tbody th.ss-roster-who[scope=row] .ss-roster-name", text: "Ana Souza"
    cell = page.find("a.ss-roster-cell[aria-label='Bruno Lima, terça 08/12: Folga. 7º dia seguido']")
    assert_equal "escala-dia", cell["data-turbo-frame"]
    assert_equal "muted", cell["data-tone"]
    assert_equal "F", cell.find("span[aria-hidden=true]", visible: :all).text(:all)
    assert cell.has_css?("i.ss-roster-dot", visible: :all)
  end

  test "cabeçalho do dia: hoje marcado, feriado com o nome e o furo por extenso" do
    grade
    assert_selector "th.ss-roster-day[aria-current=date][aria-label='terça 08/12, 1 furo, hoje']"
    assert_selector "th.ss-roster-day .ss-roster-note", text: "Natal"
    assert_selector "th.ss-roster-day i.ss-roster-mark[data-tone=danger]", count: 1, visible: :all
  end

  test "lista do dia: faixa com os dias, hoje aberto e quem trabalha antes" do
    grade
    assert_selector ".ss-roster-strip button.ss-roster-pill", count: 7, visible: :all
    assert_selector ".ss-roster-pill[aria-pressed=true][data-day='2026-12-08']", visible: :all
    aberto = page.find(".ss-roster-panel[data-day='2026-12-08']", visible: :all)
    refute aberto[:hidden]
    nomes = aberto.all(".ss-roster-item-name", visible: :all).map { _1.text(:all) }
    assert_equal ["Ana Souza", "Bruno Lima"], nomes
    assert page.find(".ss-roster-panel[data-day='2026-12-09']", visible: :all)[:hidden]
  end

  test "sem href é só leitura (role=img), compact põe a classe e sem pessoas mostra o vazio" do
    render_inline(Ss::RosterGridComponent.new(caption: "x", days: DIAS, people: pessoas(href: false), compact: true))
    assert_selector ".ss-roster.is-compact"
    assert_no_selector "a.ss-roster-cell"
    assert_selector "span.ss-roster-cell[role=img]", count: 14
    render_inline(Ss::RosterGridComponent.new(caption: "x", days: DIAS, people: [], empty: { title: "Sua equipe ainda está vazia.", primary: { label: "Convidar", url: "/pessoas" } }))
    assert_selector ".ss-empty-state h3", text: "Sua equipe ainda está vazia."
    assert_selector ".ss-empty-state a[href='/pessoas']", text: "Convidar"
    assert_no_selector "table"
  end

  test "esqueleto e erro com Tentar de novo vêm prontos (o ss-roster liga no frame)" do
    grade
    assert_selector ".ss-roster[data-controller=ss-roster] > .ss-roster-skel .ss-skel.is-table", visible: :all
    assert_selector ".ss-roster-error[hidden] button[data-action='ss-roster#retry']", text: "Tentar de novo", visible: :all
  end
end
