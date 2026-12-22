require "test_helper"

# v1.46.0 · Ss::PeriodPickerComponent: mês com setas, atalhos e De/Até, sem JS (minhasuite/issues#209).
class V1460WebTest < ComponentTest
  HOJE = Date.new(2026, 12, 10)

  def picker(**opts) = Ss::PeriodPickerComponent.new(today: HOJE, id: "p", **opts)

  def query_of(href) = Rack::Utils.parse_query(URI(href).query)

  test "mês inteiro: título do mês e setas com from/to do mês vizinho, mantendo os outros params e tirando page" do
    with_request_url "/vitrine/abc?from=2026-10-01&to=2026-10-31&by=value&seller_id=7&page=3" do
      render_inline picker(from: "2026-10-01", to: "2026-10-31")
    end
    assert_selector "fieldset.ss-period-picker[data-controller='ss-period-picker'] legend", text: "Período"
    assert_selector "nav.ss-month-switcher[data-controller='ss-month-switcher'][aria-label='Mês'] .ss-month-switcher-title:not(.is-neutral)", text: "Outubro 2026"
    prev = page.find("a[rel=prev]")["href"]
    nxt = page.find("a[rel=next]")["href"]
    assert prev.start_with?("/vitrine/abc?")
    assert_equal({ "from" => "2026-09-01", "to" => "2026-09-30", "by" => "value", "seller_id" => "7" }, query_of(prev))
    assert_equal({ "from" => "2026-11-01", "to" => "2026-11-30", "by" => "value", "seller_id" => "7" }, query_of(nxt))
    assert_selector "a[rel=prev][data-ss-month-switcher-target=prev][aria-label='Mês anterior: Setembro 2026']"
    assert_selector "a[rel=next][data-ss-month-switcher-target=next][aria-label='Próximo mês: Novembro 2026']"
    assert_no_selector ".ss-period-picker-shortcuts a[aria-current]"
  end

  test "atalhos são links GET com from/to do servidor e o que bate sai marcado" do
    with_request_url "/vitrine/r?from=2026-11-11&to=2026-12-10&group=month" do
      render_inline picker(from: Date.new(2026, 11, 11), to: HOJE, shortcuts: %w[today 7d 30d 90d month last_month])
    end
    assert_selector ".ss-period-picker-shortcuts[role=group][aria-label='Atalhos de período'] a", count: 6
    assert_selector "a[aria-current=true]", count: 1, text: "30 dias"
    sete = page.find("a", text: "7 dias")
    assert_equal({ "from" => "2026-12-04", "to" => "2026-12-10", "group" => "month" }, query_of(sete["href"]))
    assert_equal "2026-12-04", sete["data-from"]
    assert_equal({ "from" => "2026-11-01", "to" => "2026-11-30", "group" => "month" }, query_of(page.find("a", text: "Mês passado")["href"]))
    assert_equal({ "from" => "2026-12-01", "to" => "2026-12-31", "group" => "month" }, query_of(page.find("a", text: "Este mês")["href"]))
    assert_equal "2026-12-10", page.find("a", text: "Hoje")["data-to"]
    # 30 dias não é mês inteiro: título neutro, setas a partir do mês do from (novembro).
    assert_selector ".ss-month-switcher-title.is-neutral", text: "Período personalizado"
    assert_equal "2026-10-01", query_of(page.find("a[rel=prev]")["href"])["from"]
    assert_equal "2026-12-01", query_of(page.find("a[rel=next]")["href"])["from"]
  end

  test "mês corrente até hoje conta como o mês e marca Este mês" do
    render_inline picker(from: "2026-12-01", to: "2026-12-10", shortcuts: %w[month last_month])
    assert_selector ".ss-month-switcher-title:not(.is-neutral)", text: "Dezembro 2026"
    assert_selector "a[aria-current=true]", text: "Este mês"
    render_inline picker(from: "2026-11-01", to: "2026-11-30", shortcuts: %w[month last_month])
    assert_selector "a[aria-current=true]", text: "Mês passado"
    render_inline picker(from: "2026-11-01", to: "2026-11-20")
    assert_selector ".ss-month-switcher-title.is-neutral", text: "Período personalizado"
  end

  test "campos De/Até com os nomes e as datas" do
    render_inline picker(from: "2026-12-01", to: "2026-12-10", from_name: :de, to_name: :ate)
    assert_selector "label[for=p-de]", text: "De"
    # v1.71.0: o campo de data pt-BR (dd/mm/aaaa no visível com o id; o name e o ISO no hidden; min no data-*).
    assert_selector "input#p-de[type=text][value='01/12/2026']"
    assert_selector "input[type=hidden][name=de][value='2026-12-01'][data-ss-period-picker-target=from]", visible: :all
    assert_selector "input[type=hidden][name=ate][value='2026-12-10']", visible: :all
    assert_selector ".ss-field[data-ss-date-field-min-value='2026-12-01'] input#p-ate[value='10/12/2026']"
    assert_no_selector ".ss-field.is-invalid"
    assert_no_selector "input[aria-invalid]"
  end

  test "De depois de Até: aviso no Até, sem quebrar" do
    render_inline picker(from: "2026-12-10", to: "2026-12-01")
    assert_selector ".ss-field.is-invalid[data-ss-date-field-min-value='2026-12-10'] input#p-ate[aria-invalid=true][aria-describedby=p-erro]"
    assert_selector ".ss-field.is-invalid small#p-erro.ss-field-error", text: "A data final precisa ser igual ou depois da inicial."
    assert_selector ".ss-month-switcher-title.is-neutral"
  end

  test "modo days_param: só atalhos ?days=N, sem mês nem campos" do
    with_request_url "/vitrine/forecasts?days=90&q=x" do
      render_inline picker(days_param: :days, days: 90, shortcuts: %w[30d 90d 180d], show_month: false, show_range: false)
    end
    assert_no_selector ".ss-month-switcher"
    assert_no_selector "input[type=date]"
    assert_no_selector "input", visible: :all
    assert_selector "fieldset.ss-period-picker.is-days a", count: 3
    assert_selector "a[aria-current=true]", count: 1, text: "90 dias"
    assert_equal({ "days" => "180", "q" => "x" }, query_of(page.find("a", text: "180 dias")["href"]))
    assert_no_selector "a[data-action]"
    render_inline picker(days_param: :days, days: 45, shortcuts: %w[30d 90d 180d], show_month: false, show_range: false)
    assert_no_selector "a[aria-current]"
  end

  test "show_month: false e show_range: false separados, chave desconhecida some" do
    render_inline picker(from: "2026-12-01", to: "2026-12-31", show_month: false, shortcuts: %w[today xyz])
    assert_no_selector ".ss-month-switcher"
    assert_selector "input.ss-datetime-input", count: 2
    assert_selector ".ss-period-picker-shortcuts a", count: 1
    render_inline picker(from: "2026-12-01", to: "2026-12-31", show_range: false)
    assert_selector ".ss-month-switcher"
    assert_no_selector "input", visible: :all
  end

  test "idiomas: en e es" do
    I18n.with_locale(:en) { render_inline picker(from: "2026-11-12", to: "2026-12-10", shortcuts: %w[today 30d last_month]) }
    assert_selector "legend", text: "Period"
    assert_selector ".is-neutral", text: "Custom period"
    assert_selector "a", text: "30 days"
    assert_selector "a", text: "Last month"
    assert_selector "label", text: "To"
    I18n.with_locale(:es) { render_inline picker(from: "2026-10-01", to: "2026-10-31", shortcuts: %w[today 90d]) }
    assert_selector "a", text: "Hoy"
    assert_selector "a", text: "90 días"
    assert_selector "label", text: "Hasta"
    assert_selector ".ss-month-switcher-title", text: "Octubre 2026"
  end

  test "catálogo, paridade e versão" do
    repo = Pathname(ComponentesUi::Engine.root).join("..")
    sec = repo.join("rails/catalogo/index.html").read[/<section data-comp="ss-period-picker".*?<\/section>/m]
    assert sec, "falta o ss-period-picker no catálogo"
    %w[mes mes-corrente atalho invertido celular so-atalhos].each { assert_includes sec, %(data-estado="#{_1}") }
    assert_includes repo.join("paridade.yml").read, "Ss::PeriodPickerComponent:"
    assert_equal "1.102.0", ComponentesUi::VERSION
  end
end
