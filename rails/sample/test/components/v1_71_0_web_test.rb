require "test_helper"

# v1.71.0 · Ss::PeriodPickerComponent com De/Até no campo de data pt-BR da gem (dd/mm/aaaa no visível, ISO no hidden
# com from_name/to_name, calendário da gem). Origem: minhasuite/issues#235 (volta 2).
class V1710WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  GEM = Pathname(ComponentesUi::Engine.root)
  HOJE = Date.new(2026, 12, 10)

  def picker(**opts) = Ss::PeriodPickerComponent.new(today: HOJE, id: "p", **opts)

  test "versão 1.108.0; seção no README, linha em Versões, CSS, catálogo, vitrine e paridade" do
    assert_equal "1.108.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.71.0: PeriodPicker com De/Até em pt-BR"
    assert_includes readme, "- `v1.71.0` ("
    assert_operator readme.index("## v1.71.0"), :<, readme.index("## v1.54.0: anexo")
    assert_includes readme, "o campo volta **vazio**"
    assert_includes REPO.join("paridade.yml").read, "v1.71.0"
    assert_includes GEM.join("app/assets/tailwind/componentes_ui/engine.css").read, '@import "./v1710_periodo_br_web.css";'
    sec = REPO.join("rails/catalogo/index.html").read[/<section data-comp="ss-period-picker".*?<\/section>/m]
    assert_includes sec, "v1.71.0"
    assert_includes sec, "ss-date-field"
    refute_includes sec, 'type="date"'
    assert_includes REPO.join("rails/sample/app/views/vitrine/formularios_campos.html.erb").read, "Ss::PeriodPickerComponent"
  end

  test "from/to ISO renderizam dd/mm/aaaa no visível; os names ficam nos hidden, em ISO" do
    render_inline picker(from: "2026-03-05", to: Date.new(2026, 12, 10))
    de = page.find("input#p-de")
    assert_equal "text", de["type"]
    assert_nil de["name"]
    assert_equal "05/03/2026", de.value
    assert_equal "numeric", de["inputmode"]
    assert_equal "dd/mm/aaaa", de["placeholder"]
    assert_equal "10/12/2026", page.find("input#p-ate").value
    assert_nil page.find("input#p-ate")["name"]
    assert_selector "label[for=p-de]", text: "De"
    assert_selector "label[for=p-ate]", text: "Até"
    assert_selector "input[type=hidden][name=from][value='2026-03-05'][data-ss-period-picker-target=from][data-ss-date-field-target=hidden]", visible: :all
    assert_selector "input[type=hidden][name=to][value='2026-12-10'][data-ss-period-picker-target=to][data-ss-date-field-target=hidden]", visible: :all
    assert_no_selector "input[type=date]"
    # Calendário da gem (botão ao lado) e os textos pt-BR do ss-date-field.
    assert_selector ".ss-field.ss-date-br[data-controller='ss-date-field'] .ss-date-box button.ss-date-btn[aria-haspopup=dialog][aria-label='Abrir calendário']", count: 2
    texts = JSON.parse(page.find(".ss-field.ss-date-br", match: :first)["data-ss-date-field-texts-value"])
    assert_equal "março", texts["months"][2]
    # O Até tem o De como mínimo, com a mensagem do período; o root ouve o change dos campos.
    ate = page.find(".ss-field[data-ss-period-picker-target=toField]")
    assert_equal "2026-03-05", ate["data-ss-date-field-min-value"]
    assert_equal "A data final precisa ser igual ou depois da inicial.", ate["data-ss-date-field-min-text-value"]
    assert_selector "fieldset.ss-period-picker[data-action='change->ss-period-picker#sync']"
  end

  test "names próprios (from_name/to_name) vão para os hidden; vazio fica vazio" do
    render_inline picker(from_name: :de, to_name: :ate)
    assert_selector "input[type=hidden][name=de][value='']", visible: :all
    assert_selector "input[type=hidden][name=ate][value='']", visible: :all
    assert_equal "", page.find("input#p-de").value
    assert_nil page.find(".ss-field[data-ss-period-picker-target=toField]")["data-ss-date-field-min-value"]
  end

  test "inverted?: o Até sai .is-invalid, com aria-invalid e o aviso no visível; o De não" do
    render_inline picker(from: "2026-12-10", to: "2026-12-01")
    assert_selector ".ss-field.is-invalid[data-ss-period-picker-target=toField] input#p-ate[aria-invalid=true][aria-describedby=p-erro]"
    assert_selector ".ss-field.is-invalid small#p-erro.ss-field-error[data-ss-period-picker-target=error]", text: "A data final precisa ser igual ou depois da inicial."
    assert_no_selector "input#p-de[aria-invalid]"
    assert_selector "input[type=hidden][name=to][value='2026-12-01']", visible: :all
    render_inline picker(from: "2026-12-01", to: "2026-12-10")
    assert_no_selector ".ss-field.is-invalid"
    assert_no_selector "input[aria-invalid]"
    assert_selector "small#p-erro.ss-field-error", visible: :all
  end

  test "atalho ativo sai com aria-current e os atalhos continuam links GET com ISO" do
    with_request_url "/vitrine/r?from=2026-11-01&to=2026-11-30&by=value" do
      render_inline picker(from: "2026-11-01", to: "2026-11-30", shortcuts: %w[today 7d month last_month])
    end
    assert_selector "a[aria-current=true]", count: 1, text: "Mês passado"
    link = page.find("a", text: "7 dias")
    assert_equal({ "from" => "2026-12-04", "to" => "2026-12-10", "by" => "value" }, Rack::Utils.parse_query(URI(link["href"]).query))
    assert_equal "2026-12-04", link["data-from"]
    assert_equal "ss-period-picker#pick", link["data-action"]
    assert_selector "a[rel=prev][href*='from=2026-10-01']"
  end

  test "DateRange: o mesmo helper do campo pt-BR (sem mudar o markup da v1.49.0)" do
    render_inline Ss::DateRangeComponent.new(from_name: "de", to_name: "ate", from: "2026-12-01", to: "2026-12-31", id: "r")
    assert_selector "input#r-de[type=text][value='01/12/2026']"
    assert_selector "input[type=hidden][name=ate][value='2026-12-31'][data-ss-date-range-target=to][data-ss-date-field-target=hidden]", visible: :all
    assert_selector ".ss-field.ss-date-br.is-sized[data-ss-date-field-min-value='2026-12-01'] input#r-ate"
    assert_no_selector ".ss-field-error"
  end

  test "JS: o PeriodPicker lê e escreve o ISO pelo ss-date-field e dispara um change só" do
    js = GEM.join("app/javascript/componentes_ui/controllers/ss_period_picker_controller.js").read
    assert_includes js, "setIso(link.dataset.from, { silent: true })"
    assert_includes js, "to.emit()"
    assert_includes js, 'box.setAttribute("data-ss-date-field-min-value", iso)'
    assert_includes GEM.join("app/javascript/componentes_ui/controllers/ss_date_field_controller.js").read, "setIso(iso, { silent = false } = {})"
  end
end
