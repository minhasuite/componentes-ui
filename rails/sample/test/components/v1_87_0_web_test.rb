require "test_helper"

# v1.87.0 · Ss::WeeklyHoursComponent (par do SsWeeklyHours): horário por dia da semana. Render na ordem da tela, os
# nomes dos campos do POST, o dia fechado sem campos, o erro por dia, o parse do POST e o resumo (summary e o helper
# ss_weekly_hours_summary), nos três idiomas. Origem: minhasuite/issues#324.
class V1870WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")
  WH = Ss::WeeklyHoursComponent

  def r(a, b) = { "start" => a, "end" => b }
  def comercial = { "0" => [], "1" => [r("07:00", "12:00"), r("14:00", "18:00")], "2" => [r("07:00", "12:00"), r("14:00", "18:00")],
                    "3" => [r("07:00", "12:00"), r("14:00", "18:00")], "4" => [r("07:00", "12:00"), r("14:00", "18:00")],
                    "5" => [r("07:00", "12:00"), r("14:00", "18:00")], "6" => [r("08:00", "12:00")] }
  def view = vc_test_controller.view_context

  test "versão 1.116.0; seção no README, linha em Versões, catálogo, paridade, CSS e controller" do
    assert_equal "1.119.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.87.0: horário por dia da semana"
    assert_includes readme, "- `v1.87.0` ("
    assert_includes readme, "ref: v1.119.0"
    assert_includes REPO.join("paridade.yml").read, 'SsWeeklyHours: "Ss::WeeklyHoursComponent"'
    cat = REPO.join("rails/catalogo/index.html").read
    assert_includes cat, 'data-comp="ss-weekly-hours"'
    %w[comercial fechado-domingo com-erro nao-cadastrado].each { |e| assert_includes cat, %(data-estado="#{e}") }
    assert_includes CSS.join("engine.css").read, '@import "./v1870_horario_web.css";'
    assert JS.join("ss_weekly_hours_controller.js").exist?
  end

  test "CSS: só tokens (sem cor literal), alvo de toque pelo --ss-target e empilha em largura pequena" do
    css = CSS.join("v1870_horario_web.css").read.gsub(%r{/\*.*?\*/}m, "")
    assert_empty css.scan(/#[0-9a-f]{3,8}\b|rgba?\(|hsla?\(/i)
    assert_includes css, "var(--ss-target)"
    assert_match(/@container ss-weekly-hours \(max-width: 32rem\)/, css)
  end

  test "uma linha por dia na ordem da tela (segunda primeiro), nomes do POST, chave e faixas" do
    render_inline(WH.new(name: "loja[horario]", value: comercial, id: "h"))
    assert_selector "fieldset.ss-weekly-hours#h[data-controller=ss-weekly-hours] > legend.ss-label", text: "Horário de funcionamento"
    assert_selector ".ss-weekly-hours-day", count: 7
    assert_equal %w[1 2 3 4 5 6 0], page.all(".ss-weekly-hours-day").map { _1["data-wday"] }
    assert_selector ".ss-weekly-hours-day:first-child .ss-weekly-hours-name", text: "Segunda-feira"
    assert_selector ".ss-weekly-hours-day:last-child .ss-weekly-hours-name", text: "Domingo"
    # Segunda: duas faixas, com os nomes do POST e o rótulo do leitor de tela.
    seg = ".ss-weekly-hours-day[data-wday='1']"
    assert_selector "#{seg} input[type=time][name='loja[horario][1][ranges][][start]']", count: 2
    assert_selector "#{seg} input[type=time][name='loja[horario][1][ranges][][end]'][value='18:00'][aria-label='Fecha, Segunda-feira']"
    assert_selector "#{seg} input[type=time].ss-input[name='loja[horario][1][ranges][][start]'][value='07:00'][aria-label='Abre, Segunda-feira']"
    assert_selector "#{seg} input[type=hidden][name='loja[horario][1][closed]'][value='1']", visible: :all
    assert_selector "#{seg} input[type=checkbox][role=switch][name='loja[horario][1][closed]'][value='0'][checked]"
    assert_selector "#{seg} .ss-switch-row span.ss-sr", text: "Segunda-feira: aberto", visible: :all
    assert_selector "#{seg} button.ss-weekly-hours-remove[aria-label='Tirar faixa']", count: 2, visible: :all
    assert_selector "#{seg} button.ss-weekly-hours-add[hidden]", text: "Adicionar faixa", visible: :all
    assert_selector "#{seg} .ss-weekly-hours-closed[hidden]", visible: :all
    # Template da faixa nova (o JS põe name e aria-label do dia).
    assert_selector "template[data-ss-weekly-hours-target=template]", visible: :all
    assert_selector "[role=status][data-ss-weekly-hours-target=live]", visible: :all
  end

  test "dia fechado: sem campos de hora (nada no POST), chave desligada e o texto Fechado" do
    render_inline(WH.new(name: "h", value: comercial))
    dom = ".ss-weekly-hours-day[data-wday='0']"
    assert_selector "#{dom}.is-closed"
    assert_no_selector "#{dom} input[type=time]", visible: :all
    assert_selector "#{dom} input[role=switch]:not([checked])"
    assert_selector "#{dom} input[type=hidden][name='h[0][closed]'][value='1']", visible: :all
    assert_selector "#{dom} .ss-weekly-hours-closed", text: "Fechado"
    assert_selector "#{dom} .ss-weekly-hours-ranges[hidden]", visible: :all
  end

  test "nil (não cadastrado) mostra tudo fechado; first_day: 0 começa no domingo; disabled no fieldset" do
    render_inline(WH.new(name: "h", value: nil, first_day: 0, disabled: true, legend: "Atendimento", hide_legend: true))
    assert_selector ".ss-weekly-hours-day.is-closed", count: 7
    assert_equal %w[0 1 2 3 4 5 6], page.all(".ss-weekly-hours-day").map { _1["data-wday"] }
    assert_selector "fieldset.ss-weekly-hours[disabled] > legend.ss-sr", text: "Atendimento", visible: :all
    assert_selector "input[role=switch][disabled]", count: 7
    render_inline(WH.new(name: "h", value: nil, first_day: 7))
    assert_equal "0", page.first(".ss-weekly-hours-day")["data-wday"]
  end

  test "erro por dia: aviso embaixo do dia, linha inválida e aria nos campos só daquele dia" do
    render_inline(WH.new(name: "h", value: comercial, errors: { 6 => "Fecha antes de abrir", "2" => "" }, id: "h"))
    sab = ".ss-weekly-hours-day[data-wday='6']"
    assert_selector "#{sab}.is-invalid small.ss-field-error#h-6-error", text: "Fecha antes de abrir"
    assert_selector "#{sab} input[type=time][aria-invalid=true][aria-describedby=h-6-error]", count: 2
    assert_selector ".ss-weekly-hours-day.is-invalid", count: 1
    assert_no_selector ".ss-weekly-hours-day[data-wday='1'] input[aria-invalid]"
  end

  test "labels: troca os textos" do
    render_inline(WH.new(name: "h", value: comercial, labels: { closed: "Sem expediente", add: "Mais um horário", opens: "De" }))
    assert_selector ".ss-weekly-hours-closed", text: "Sem expediente"
    assert_selector ".ss-weekly-hours-add", text: "Mais um horário", visible: :all
    assert_selector "input[aria-label='De, Terça-feira']", count: 2
  end

  test "en e es: dias e textos do idioma" do
    I18n.with_locale(:en) do
      render_inline(WH.new(name: "h", value: comercial))
      assert_selector "legend", text: "Opening hours"
      assert_selector ".ss-weekly-hours-day:first-child .ss-weekly-hours-name", text: "Monday"
      assert_selector "input[aria-label='Opens, Monday']", count: 2
      assert_selector ".ss-weekly-hours-closed", text: "Closed"
    end
    I18n.with_locale(:es) do
      render_inline(WH.new(name: "h", value: comercial))
      assert_selector ".ss-weekly-hours-day:first-child .ss-weekly-hours-name", text: "Lunes"
      assert_selector ".ss-weekly-hours-add", text: "Agregar horario", visible: :all
    end
  end

  test "parse: POST com closed e ranges → 7 chaves; closed 1 = []; faixa vazia sai; um lado só fica" do
    post = ActionController::Parameters.new(
      "1" => { "closed" => "0", "ranges" => [{ "start" => "07:00", "end" => "12:00" }, { "start" => "", "end" => "" }, { "start" => "14:00", "end" => "" }] },
      "2" => { "closed" => "1", "ranges" => [{ "start" => "07:00", "end" => "12:00" }] },
      "6" => { "closed" => "0", "ranges" => [{ "start" => "18:00:00", "end" => "2:00" }] },
      "0" => { "closed" => "1" }
    )
    out = WH.parse(post)
    assert_equal %w[0 1 2 3 4 5 6], out.keys.sort
    assert_equal [r("07:00", "12:00"), r("14:00", "")], out["1"]
    assert_equal [], out["2"]
    assert_equal [r("18:00", "02:00")], out["6"] # passa da meia-noite: vale (quem valida é o produto)
    assert_equal [], out["0"]
    assert_equal [], out["3"] # dia ausente = fechado
    # Já no formato final (Hash, chave inteira, JSON) volta normalizado.
    assert_equal comercial, WH.parse(comercial)
    assert_equal comercial, WH.parse(comercial.transform_keys(&:to_i))
    assert_equal comercial, WH.parse(comercial.to_json)
    # ranges indexado (fields_for) também.
    assert_equal [r("07:00", "12:00")], WH.parse("1" => { "ranges" => { "0" => { "start" => "07:00", "end" => "12:00" } } })["1"]
    [nil, "", {}, ActionController::Parameters.new({}), "não é json", [1, 2]].each { |x| assert_nil WH.parse(x), x.inspect }
  end

  test "summary: grupos de dias seguidos com as mesmas faixas, fechado fora, tudo fechado e nil" do
    seg_sab = WH::DAYS.to_h { |w| [w.to_s, w.zero? ? [] : [r("07:00", "20:00")]] }
    assert_equal "Seg–Sáb 07:00–20:00", WH.summary(seg_sab)
    assert_equal "Seg–Sex 07:00–12:00, 14:00–18:00 · Sáb 08:00–12:00", WH.summary(comercial)
    alternado = { "1" => [r("08:00", "12:00")], "3" => [r("08:00", "12:00")], "5" => [r("08:00", "12:00")] }
    assert_equal "Seg 08:00–12:00 · Qua 08:00–12:00 · Sex 08:00–12:00", WH.summary(alternado)
    todos = WH::DAYS.to_h { |w| [w.to_s, [r("00:00", "23:59")]] }
    assert_equal "Seg–Dom 00:00–23:59", WH.summary(todos)
    assert_equal "Dom–Sáb 00:00–23:59", WH.summary(todos, first_day: 0)
    assert_equal "Fechado todos os dias", WH.summary(WH::DAYS.to_h { |w| [w.to_s, []] })
    assert_nil WH.summary(nil)
    assert_equal "Sex 18:00–02:00", WH.summary({ "5" => [r("18:00", "02:00")] })
    assert_equal "Shut", WH.summary({ "1" => [] }, labels: { all_closed: "Shut" })
    assert_equal "Seg–Sáb 07:00–20:00", view.ss_weekly_hours_summary(seg_sab)
    I18n.with_locale(:en) do
      assert_equal "Mon–Fri 07:00–12:00, 14:00–18:00 · Sat 08:00–12:00", view.ss_weekly_hours_summary(comercial)
      assert_equal "Closed every day", WH.summary({ "0" => [] })
    end
    I18n.with_locale(:es) do
      assert_equal "Lun–Sáb 07:00–20:00", WH.summary(seg_sab)
      assert_equal "Cerrado todos los días", WH.summary({ "0" => [] })
    end
  end
end
