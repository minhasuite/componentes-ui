require "test_helper"

# v1.98.0 · o número do KPI gira do zero com desfoque ao entrar (minhasuite/issues#355, meu-gestor#243):
# Ss::KpiCardComponent(roll_in:) e Ss::KpiStripComponent(roll_in:) (no componente e por item, valendo mais que count:)
# usam o Ss::OdometerComponent(roll_in: true). Desligado por padrão: sem o argumento, o HTML é o de antes.
class V1980WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  ROLL = "[data-ss-odometer-roll-in-value='true']".freeze

  def html(component) = render_inline(component).to_html

  test "versão 1.109.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.109.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.109.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.98.0: o número do KPI gira do zero com desfoque ao entrar"
    assert_includes readme, "- `v1.98.0` ("
    assert_includes readme, "ref: v1.109.0"
    assert_includes readme, "O par no Flutter é o `SsKpiCard`"
    assert_includes REPO.join("paridade.yml").read, "v1.98.0: sem par novo"
    cat = REPO.join("rails/catalogo/index.html").read
    assert_includes cat, "v1.98.0: roll_in: true gira do zero"
    assert_includes cat, "v1.98.0: roll_in: true (no componente ou no item"
  end

  test "KpiCard com roll_in: odômetro que gira do zero, com o valor final para o leitor de tela" do
    render_inline(Ss::KpiCardComponent.new(label: "Meus pedidos", value: "12", roll_in: true))
    assert_selector ".ss-kpi-card-value .ss-odo.ss-kpi-odo#{ROLL}[data-ss-odometer-text-value='12']"
    assert_selector ".ss-odo .ss-sr", text: "12", visible: :all
    assert_selector ".ss-odo-n[aria-hidden=true]", visible: :all

    render_inline(Ss::KpiCardComponent.new(label: "Checklists", value: "3/5", roll_in: true))
    assert_selector ".ss-odo#{ROLL} .ss-odo-col", count: 2, visible: :all
    assert_selector ".ss-odo .ss-odo-ch", text: "/", visible: :all
  end

  test "KpiCard sem roll_in: HTML igual ao de antes (odômetro sem roll-in)" do
    antes = html(Ss::KpiCardComponent.new(label: "Saldo", value: "R$ 1.240,00", money: true))
    assert_equal antes, html(Ss::KpiCardComponent.new(label: "Saldo", value: "R$ 1.240,00", money: true, roll_in: false))
    render_inline(Ss::KpiCardComponent.new(label: "Saldo", value: "R$ 1.240,00", money: true))
    assert_selector ".ss-odo"
    assert_no_selector "[data-ss-odometer-roll-in-value]"
  end

  test "KpiCard: '—' fica parado e animate: false vence o roll_in" do
    render_inline(Ss::KpiCardComponent.new(label: "Conversão", value: "—", roll_in: true))
    assert_no_selector ".ss-odo"
    assert_selector ".ss-kpi-card-value span.num", text: "—"

    render_inline(Ss::KpiCardComponent.new(label: "Pedidos", value: "12", roll_in: true, animate: false))
    assert_no_selector ".ss-odo"
    assert_selector ".ss-kpi-card-value span.num", text: "12"
  end

  test "KpiStrip com roll_in: odômetro no lugar do CountUp, dinheiro com centavos e roll_in vale mais que count" do
    render_inline(Ss::KpiStripComponent.new(roll_in: true, count: false, items: [
      { label: "Esta semana", value: "120" },
      { label: "Vendido", value: "R$ 48.320,00", money: true }
    ]))
    assert_no_selector ".ss-count-up"
    assert_selector ".ss-kpi-value > .ss-odo.ss-kpi-odo#{ROLL}", count: 2
    assert_selector ".ss-odo[style='--ss-odo-size:1em']", count: 2
    assert_selector ".ss-odo[data-ss-odometer-text-value='R$ 48.320,00'] .ss-odo-cents", visible: :all
    assert_selector ".ss-odo .ss-sr", text: "120", visible: :all
  end

  test "KpiStrip: '5 dias' e '14h' giram só os dígitos; '—' parado" do
    render_inline(Ss::KpiStripComponent.new(roll_in: true, items: [
      { label: "Sequência", value: "5 dias" }, { label: "Pico", value: "14h" }, { label: "Conversão", value: "—" }
    ]))
    assert_selector ".ss-odo#{ROLL}[data-ss-odometer-text-value='5 dias'] .ss-odo-col", count: 1, visible: :all
    assert_selector ".ss-odo#{ROLL}[data-ss-odometer-text-value='14h'] .ss-odo-col", count: 2, visible: :all
    assert_selector ".ss-kpi-value > span.num", text: "—"
    assert_selector ".ss-odo", count: 2
  end

  test "KpiStrip: roll_in por item vale mais que o do componente" do
    render_inline(Ss::KpiStripComponent.new(items: [{ label: "A", value: "10", roll_in: true }, { label: "B", value: "20" }]))
    assert_selector ".ss-odo#{ROLL}", count: 1
    assert_selector ".ss-count-up", count: 1

    render_inline(Ss::KpiStripComponent.new(roll_in: true, items: [{ label: "A", value: "10", roll_in: false }, { label: "B", value: "20" }]))
    assert_selector ".ss-odo#{ROLL}", count: 1
    assert_selector ".ss-count-up", count: 1
  end

  test "KpiStrip sem roll_in: o padrão de antes (CountUp, count: false parado, '5 dias' parado)" do
    itens = [{ label: "Total", value: "214" }, { label: "Sequência", value: "5 dias" }, { label: "Mês", value: "40", count: false }]
    antes = html(Ss::KpiStripComponent.new(items: itens))
    assert_equal antes, html(Ss::KpiStripComponent.new(items: itens, roll_in: false))
    render_inline(Ss::KpiStripComponent.new(items: itens))
    assert_no_selector ".ss-odo"
    assert_selector ".ss-count-up", count: 1
    assert_selector ".ss-kpi-value > span.num", text: "5 dias"
    assert_selector ".ss-kpi-value > span.num", text: "40"

    render_inline(Ss::KpiStripComponent.new(count: false, items: [{ label: "Total", value: "214" }]))
    assert_no_selector ".ss-odo"
    assert_no_selector ".ss-count-up"
  end
end
