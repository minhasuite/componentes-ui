require "test_helper"

# v1.49.0 · data e hora em pt-BR: f.ss_date_br_field, f.ss_time_br_field e o Ss::DateRangeComponent no campo novo
# (dd/mm/aaaa e 24h em qualquer idioma do navegador; o hidden manda ISO). Origem: minhasuite/issues#235.
class V1490WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  GEM = Pathname(ComponentesUi::Engine.root)

  class Turno
    include ActiveModel::Model
    include ActiveModel::Attributes
    include ActiveModel::Validations
    def self.model_name = ActiveModel::Name.new(self, nil, "Turno")
    def self.human_attribute_name(attr, *) = { "dia" => "Dia", "entrada" => "Entrada", "saida" => "Saída", "inicio" => "Início" }.fetch(attr.to_s, attr.to_s)
    attribute :dia, :date
    attribute :inicio, :date
    attribute :entrada, :string
    attribute :saida
    validates :dia, :entrada, presence: true
  end

  def form(model, &block)
    view = vc_test_controller.view_context
    Capybara.string(view.ss_form_with(model:, url: "/turnos", &block))
  end

  test "versão 1.115.0; seção no README, linha em Versões, catálogo, vitrine, CSS e paridade" do
    assert_equal "1.115.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.49.0: data e hora em pt-BR (f.ss_date_br_field, f.ss_time_br_field)"
    assert_includes readme, "- `v1.49.0` ("
    assert_includes readme, "SsDateField"
    assert_includes REPO.join("paridade.yml").read, "form:ss_date_br_field"
    assert_includes REPO.join("paridade.yml").read, "form:ss_time_br_field"
    catalogo = REPO.join("rails/catalogo/index.html").read
    assert_includes catalogo, 'data-comp="ss-date-br-field"'
    assert_includes catalogo, 'data-comp="ss-time-br-field"'
    assert_includes catalogo, "Período: De e Até no campo de data pt-BR da gem"
    assert_includes REPO.join("rails/sample/app/views/vitrine/formularios_campos.html.erb").read, "f.ss_date_br_field"
    assert_includes GEM.join("app/assets/tailwind/componentes_ui/engine.css").read, '@import "./v1490_data_hora_web.css";'
    assert_includes GEM.join("lib/componentes_ui/form_builder.rb").read, "# - v1.49.0: f.ss_date_br_field e f.ss_time_br_field"
  end

  test "data: valor ISO do model mostra dd/mm/aaaa no visível (sem name) e o hidden leva o ISO com o name" do
    f = form(Turno.new(dia: Date.new(2026, 3, 5))) { |b| b.ss_date_br_field(:dia) }
    box = f.find(".ss-field.ss-date-br.is-sized[data-controller='ss-date-field']")
    texts = JSON.parse(box["data-ss-date-field-texts-value"])
    assert_equal "março", texts["months"][2]
    assert_equal %w[dom seg ter qua qui sex sáb], texts["weekdays_short"]
    assert_equal "A data mínima é %{date}", texts["min"]
    input = f.find("input#turno_dia.ss-input.num[type=text]")
    assert_nil input["name"]
    assert_equal "05/03/2026", input.value
    assert_equal "numeric", input["inputmode"]
    assert_equal "off", input["autocomplete"]
    assert_equal "10", input["maxlength"]
    assert_equal "dd/mm/aaaa", input["placeholder"]
    assert_equal "input", input["data-ss-date-field-target"]
    assert_includes input["data-action"], "input->ss-date-field#format"
    hidden = f.find("input[type=hidden][name='turno[dia]']", visible: :all)
    assert_equal "2026-03-05", hidden.value
    assert_equal "hidden", hidden["data-ss-date-field-target"]
    assert f.has_css?("label[for='turno_dia']", text: "Dia")
    btn = f.find("button.ss-date-btn[type=button][aria-label='Abrir calendário'][aria-haspopup=dialog][aria-expanded=false]")
    assert_equal "ss-date-field#toggle", btn["data-action"]
    assert btn.has_css?("svg[data-icon]", visible: :all)
  end

  test "data: value: aceita Date, Time e string ISO e sobrepõe o model; vazio manda vazio" do
    [Date.new(2026, 12, 25), Time.zone.local(2026, 12, 25, 23, 30), "2026-12-25"].each do |v|
      f = form(Turno.new(dia: Date.new(2026, 1, 1))) { |b| b.ss_date_br_field(:dia, value: v) }
      assert_equal "25/12/2026", f.find("input#turno_dia").value, v.inspect
      assert_equal "2026-12-25", f.find("input[type=hidden][name='turno[dia]']", visible: :all).value
    end
    f = form(Turno.new) { |b| b.ss_date_br_field(:inicio) }
    assert_equal "", f.find("input#turno_inicio").value.to_s
    assert_equal "", f.find("input[type=hidden][name='turno[inicio]']", visible: :all).value.to_s
    f = form(Turno.new) { |b| b.ss_date_br_field(:inicio, value: "não é data") }
    assert_equal "", f.find("input[type=hidden][name='turno[inicio]']", visible: :all).value.to_s
  end

  test "data: required com * pelo validates presence; min/max nos data-* (Date ou ISO); id:, help:, data: e wrapper_class:" do
    f = form(Turno.new) do |b|
      b.ss_date_br_field(:dia, min: Date.new(2026, 12, 1), max: "2026-12-31", id: "t-dia", help: "Até o fim do mês.",
                               wrapper_class: "col-span-2", data: { action: "change->x#y" })
    end
    box = f.find(".ss-field.ss-date-br.col-span-2")
    assert_equal "2026-12-01", box["data-ss-date-field-min-value"]
    assert_equal "2026-12-31", box["data-ss-date-field-max-value"]
    assert f.has_css?("label[for='t-dia'] abbr.ss-req", text: "*")
    input = f.find("input#t-dia[required]")
    assert_includes input["data-action"], "change->x#y"
    assert_includes input["aria-describedby"], "turno_dia_help"
    assert_includes input["aria-describedby"], "turno_dia_error"
    assert f.has_css?("small.ss-field-help#turno_dia_help", text: "Até o fim do mês.")
  end

  test "data: erro do model embaixo com .is-invalid, aria-invalid e aria-describedby; disabled desliga o botão e o hidden" do
    t = Turno.new.tap(&:valid?)
    f = form(t) { |b| b.ss_date_br_field(:dia) }
    assert f.has_css?(".ss-field.ss-date-br.is-invalid")
    input = f.find("input#turno_dia[aria-invalid=true]")
    assert_includes input["aria-describedby"], "turno_dia_error"
    assert f.has_css?("small.ss-field-error#turno_dia_error")
    f = form(Turno.new) { |b| b.ss_date_br_field(:inicio, value: "2026-12-25", disabled: true) }
    assert f.has_css?("input#turno_inicio[disabled]")
    assert f.has_css?("button.ss-date-btn[disabled]")
    assert f.has_css?("input[type=hidden][name='turno[inicio]'][disabled]", visible: :all)
    f = form(Turno.new) { |b| b.ss_date_br_field(:inicio, hide_label: true) }
    assert f.has_css?("label.ss-sr[for='turno_inicio']")
  end

  test "hora: 08:00:00 mostra 08:00; Time mostra %H:%M; hidden HH:MM; sem calendário" do
    f = form(Turno.new(entrada: "08:00:00")) { |b| b.ss_time_br_field(:entrada) }
    box = f.find(".ss-field.ss-time-br.is-sized[data-controller='ss-time-field']")
    input = box.find("input#turno_entrada.ss-input.num[type=text][inputmode=numeric][maxlength='5'][placeholder='hh:mm'][required]")
    assert_nil input["name"]
    assert_equal "08:00", input.value
    assert_includes input["data-action"], "input->ss-time-field#format"
    assert_equal "08:00", f.find("input[type=hidden][name='turno[entrada]']", visible: :all).value
    assert f.has_css?("label[for='turno_entrada'] abbr.ss-req")
    refute f.has_css?("button.ss-date-btn")
    texts = JSON.parse(box["data-ss-time-field-texts-value"])
    assert_equal "Hora inválida: use de 00:00 a 23:59", texts["time_invalid"]
    f = form(Turno.new(saida: Time.utc(2000, 1, 1, 16, 20))) { |b| b.ss_time_br_field(:saida) }
    assert_equal "16:20", f.find("input#turno_saida").value
    f = form(Turno.new) { |b| b.ss_time_br_field(:saida, value: "8:05") }
    assert_equal "08:05", f.find("input[type=hidden][name='turno[saida]']", visible: :all).value
    f = form(Turno.new) { |b| b.ss_time_br_field(:saida, value: "24:00") }
    assert_equal "", f.find("input[type=hidden][name='turno[saida]']", visible: :all).value.to_s
    f = form(Turno.new) { |b| b.ss_time_br_field(:saida) }
    assert_equal "", f.find("input#turno_saida").value.to_s
  end

  test "o f.ss_date_field e o f.ss_time_field nativos continuam iguais (type=date/time com o name)" do
    f = form(Turno.new(dia: Date.new(2026, 3, 5))) { |b| b.ss_date_field(:dia) + b.ss_time_field(:entrada, value: "08:00") }
    assert f.has_css?("input#turno_dia[type=date][name='turno[dia]'][value='2026-03-05']")
    assert f.has_css?("input#turno_entrada[type=time][name='turno[entrada]']")
    refute f.has_css?(".ss-date-br")
  end

  test "DateRange: from/to ISO renderizam dd/mm/aaaa, os names nos hidden, Até com o mínimo e o aviso de ordem" do
    render_inline Ss::DateRangeComponent.new(from_name: "from", to_name: "to", from: "2026-12-01", to: Date.new(2026, 12, 7), id: "p")
    assert_selector "fieldset.ss-date-range[data-controller='ss-date-range'][data-action='change->ss-date-range#sync']"
    assert_selector "label[for='p-de']", text: "De"
    assert_selector "input#p-de[type=text][inputmode=numeric][value='01/12/2026']:not([name])"
    assert_selector "input#p-ate[type=text][value='07/12/2026']:not([name])"
    assert_selector "input[type=hidden][name=from][value='2026-12-01'][data-ss-date-range-target=from][data-ss-date-field-target=hidden]", visible: :all
    assert_selector "input[type=hidden][name=to][value='2026-12-07'][data-ss-date-range-target=to]", visible: :all
    assert_selector ".ss-field.ss-date-br[data-controller='ss-date-field']", count: 2
    ate = page.find("input#p-ate").ancestor(".ss-field")
    assert_equal "2026-12-01", ate["data-ss-date-field-min-value"]
    assert_equal "A data final precisa ser igual ou depois da inicial.", ate["data-ss-date-field-min-text-value"]
    assert_selector "button.ss-date-btn[aria-label='Abrir calendário']", count: 2
    assert_selector ".ss-date-chips button[data-ss-date-range-range-param]", count: 4
    render_inline Ss::DateRangeComponent.new(from_name: "de", to_name: "ate")
    assert_selector "input[type=hidden][name=de][value='']", visible: :all
    refute_selector "[data-ss-date-field-min-value]"
  end

  test "FilterBar(period:) igual por fora: os mesmos params nos hidden e o resumo do chip" do
    render_inline Ss::FilterBarComponent.new(url: "/pedidos", params: { "from" => "2026-12-01", "to" => "2026-12-07" }, period: { from: :from, to: :to })
    assert_selector ".ss-fb-chip", text: "Período: 01/12/2026–07/12/2026"
    assert_selector "form.ss-fb-fields input[type=hidden][name=from][value='2026-12-01']", visible: :all
    assert_selector "form.ss-fb-fields input[type=text][value='07/12/2026']", visible: :all
  end

  test "JS: máscara, dia e mês, ano bissexto e fuso (node em America/Sao_Paulo e UTC)" do
    node = ENV.fetch("PATH", "").split(File::PATH_SEPARATOR).map { |d| File.join(d, "node") }.find { |p| File.executable?(p) }
    skip "sem node no PATH: rode rails/sample/test/js/ss_datetime_check.mjs à mão" unless node
    out = IO.popen([node, Rails.root.join("test/js/ss_datetime_check.mjs").to_s], err: %i[child out], &:read)
    assert $?.success?, out
    assert_includes out, "ss-datetime: 0 erros nos fusos America/Sao_Paulo, UTC"
  end

  test "JS: o controller não usa new Date(\"aaaa-mm-dd\") nem o seletor nativo" do
    %w[ss_datetime_br.js ss_date_field_controller.js ss_date_range_controller.js].each do |js|
      src = GEM.join("app/javascript/componentes_ui/controllers", js).read.lines.reject { _1.strip.start_with?("//") }.join
      refute_match(/new Date\(\s*["'`]?\d{4}-/, src, js)
      refute_match(/new Date\(\s*(iso|value|this\.\w+Target\.value)\s*\)/, src, js)
      refute_includes src, "showPicker", js
    end
  end
end
