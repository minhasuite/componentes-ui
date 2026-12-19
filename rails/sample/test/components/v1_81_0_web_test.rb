require "test_helper"

# v1.81.0 · ss_soil_moisture (par do SsSoilMoisture): a umidade do solo com planta do Minha Automação, nas quatro
# faixas, com dado velho, CSS só de token, transição curta sem loop, menos movimento e o ss-in-view. Origem:
# minhasuite/issues#310.
class V1810WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")

  def view = vc_test_controller.view_context

  test "versão 1.80.0; seção no README, linha em Versões, catálogo, paridade, CSS e ss-in-view" do
    assert_equal "1.81.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.81.0: umidade do solo com planta"
    assert_includes readme, "- `v1.81.0` ("
    assert_includes REPO.join("paridade.yml").read, 'SsSoilMoisture: "helper:ss_soil_moisture"'
    cat = REPO.join("rails/catalogo/index.html").read
    assert_includes cat, 'data-comp="ss-soil-moisture"'
    %w[ok atencao seco sem-leitura dado-velho].each { |e| assert_includes cat, %(data-estado="#{e}") }
    assert_includes CSS.join("engine.css").read, '@import "./v1800_soil_web.css";'
    assert_includes JS.join("ss_in_view_controller.js").read, ".ss-soil"
  end

  test "CSS: transição curta pelos tokens, sem animação em loop, menos movimento desliga" do
    css = CSS.join("v1800_soil_web.css").read
    assert_includes css, "var(--ss-dur-long)"
    refute_match(/animation\s*:/, css)
    refute_match(/infinite/, css)
    assert_match(/prefers-reduced-motion: reduce\)\s*\{\s*\.ss-soil \* \{ transition: none !important; \}/, css)
    # Cor só de token: o único hex é a definição do --ss-aquec (AppColors.aquecFg) e a tinta clara (AppColors.inkLight).
    assert_equal %w[#1e2233 #e0952a], css.gsub(%r{/\*.*?\*/}m, "").scan(/#[0-9a-f]{3,8}\b/i).sort
  end

  test "as quatro faixas e o dado velho, traduzidos" do
    { dry: "Seco", warn: "Atenção", ok: "Ok" }.each do |band, faixa|
      html = view.ss_soil_moisture(0.3, label: "Horta", band: band)
      doc = Nokogiri::HTML.fragment(html)
      assert doc.at_css(%(.ss-soil[data-band="#{band}"][role="img"][aria-label="Horta: 30%, #{faixa}"]))
      assert_equal faixa, doc.at_css(".ss-soil-band").text
      assert doc.at_css(".ss-soil-art svg g[clip-path] > .ss-soil-water")
      assert doc.at_css(".ss-soil-art svg .ss-soil-s1 .ss-soil-s2 .ss-soil-tr")
    end
    sem = Nokogiri::HTML.fragment(view.ss_soil_moisture(nil, label: "Orquídea", band: :unknown))
    assert_equal "—", sem.at_css(".ss-soil-art b").text
    assert_equal "Orquídea: —", sem.at_css(".ss-soil")["aria-label"]
    velho = Nokogiri::HTML.fragment(view.ss_soil_moisture(0.35, label: "Vaso", band: :ok, stale: true))
    assert velho.at_css(".ss-soil[data-stale]")
    assert_equal "Vaso: 35%, Ok, dado antigo", velho.at_css(".ss-soil")["aria-label"]
    I18n.with_locale(:en) do
      assert_includes view.ss_soil_moisture(0.1, label: "x", band: :dry), ">Dry<"
    end
    I18n.with_locale(:es) do
      assert_includes view.ss_soil_moisture(0.5, label: "x", band: :ok), ">Bien<"
    end
  end
end
