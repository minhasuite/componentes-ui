require "test_helper"

# v1.26.0 · Ss::RosterGridComponent com a pessoa (par do SsRosterGrid(onPersonTap:, onPersonAction:)): a linha da
# situação (note: + action:) em largura inteira embaixo da linha da pessoa e o "Ver <nome>" na lista do dia.
# Origem: minhasuite/meu-gestor#133.
class V1260WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  DIAS = (Date.new(2026, 12, 7)..Date.new(2026, 12, 13)).map { |d| { date: d } }
  T = { code: "T", tone: :accent, label: "Trabalha", detail: "08:00–16:20", working: true, href: "/dia" }.freeze

  def grade(people)
    render_inline(Ss::RosterGridComponent.new(caption: "Escala", days: DIAS, people: people, today: Date.new(2026, 12, 8), frame: "escala-dia"))
  end

  test "versão 1.116.0; seção v1.26.0 no README e catálogo" do
    assert_equal "1.118.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.26.0: grade de escala com a pessoa"
    assert_includes readme, "- `v1.26.0` ("
    assert_includes REPO.join("rails/catalogo/index.html").read, 'data-estado="pessoa"'
  end

  test "a linha da situação vem embaixo da linha da pessoa, em largura inteira, com a ação no frame" do
    grade([{ name: "Ana Souza", href: "/pessoa/1", cells: DIAS.map { T } },
           { name: "Diego Alves", href: "/pessoa/2", note: "sem padrão: conta como trabalhando todo dia",
             action: { label: "Pôr num padrão", href: "/pessoa/2?por=1" }, cells: DIAS.map { T } }])
    assert_selector "tbody tr", count: 3
    assert_selector "tbody tr.has-flag th .ss-roster-name", text: "Diego Alves"
    flag = page.find("tbody tr.ss-roster-flag-row td[colspan='8'] .ss-roster-flag")
    assert_equal "sem padrão: conta como trabalhando todo dia", flag.find(".ss-roster-flag-note").text
    link = flag.find("a.ss-btn", text: "Pôr num padrão")
    assert_equal "Pôr num padrão: Diego Alves", link["aria-label"]
    assert_equal "escala-dia", link["data-turbo-frame"]
    assert_equal "escala-dia", page.find("a.ss-roster-name", text: "Ana Souza")["data-turbo-frame"]
  end

  test "lista do dia: Ver <nome> ao lado do item (que continua abrindo o dia) e a linha da situação embaixo" do
    grade([{ name: "Diego Alves", href: "/pessoa/2", note: "sem padrão", action: { label: "Pôr num padrão", href: "/p" }, cells: DIAS.map { T } }])
    painel = page.find(".ss-roster-panel[data-day='2026-12-08']", visible: :all)
    li = painel.find("li.has-person", visible: :all)
    assert_equal "/dia", li.find("a.ss-roster-item", visible: :all)[:href]
    ver = li.find("a.ss-roster-item-person[aria-label='Ver Diego Alves']", visible: :all)
    assert_equal "/pessoa/2", ver[:href]
    assert li.has_css?(".ss-roster-flag a", text: "Pôr num padrão", visible: :all)
  end

  test "sem note/action/href o HTML é o da v1.22 (sem linha extra nem botão)" do
    grade([{ name: "Ana Souza", cells: DIAS.map { T } }])
    assert_selector "tbody tr", count: 1
    assert_no_selector ".ss-roster-flag", visible: :all
    assert_no_selector ".ss-roster-item-person", visible: :all
    assert_no_selector "li.has-person", visible: :all
  end
end
