require "test_helper"

# v1.25.0 · efeitos dos componentes de painel (minhasuite/issues#87): sparkline com gradiente, ponto no fim e transição;
# hover do card de indicador com link; entrada em cascata do KpiCardComponent e do MasonryComponent.
class V1250WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = REPO.join("rails/app/assets/tailwind/componentes_ui")

  test "versão 1.114.0; seção v1.25.0 no README e catálogo" do
    assert_equal "1.114.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.25.0: efeitos dos componentes de painel"
    assert_includes readme, "- `v1.25.0` ("
    catalogo = REPO.join("rails/catalogo/index.html").read
    assert_includes catalogo, "v1.25"
    assert_includes REPO.join("rails/app/assets/tailwind/componentes_ui/engine.css").read, '@import "./v1250_painel_web.css";'
  end

  test "KpiCard entra em cascata: index: escreve o --i; enter: false não anima" do
    render_inline(Ss::KpiCardComponent.new(label: "Receitas", value: "R$ 10,00", index: 2))
    assert_selector ".ss-kpi-card.is-enter[style='--i:2']"

    render_inline(Ss::KpiCardComponent.new(label: "Receitas", value: "R$ 10,00", index: 1, style: "color:red"))
    assert_selector ".ss-kpi-card.is-enter[style='color:red;--i:1']"

    render_inline(Ss::KpiCardComponent.new(label: "Receitas", value: "R$ 10,00"))
    assert_selector ".ss-kpi-card.is-enter:not([style])"

    render_inline(Ss::KpiCardComponent.new(label: "Receitas", value: "R$ 10,00", enter: false, index: 3))
    assert_selector ".ss-kpi-card:not(.is-enter):not([style])"
  end

  test "KpiCard com spark: gradiente com id próprio e ponto no último valor" do
    render_inline(Ss::KpiCardComponent.new(label: "Saldo", value: "R$ 1,00", spark: [1, 2, 3], url: "/x"))
    assert_selector ".ss-kpi-card.is-link .ss-kpi-card-spark svg.ss-spark path.end", visible: :all
    assert_includes rendered_content, "<linearGradient" # o Nokogiri (HTML) põe o nome da tag em minúsculas
  end

  test "MasonryComponent: filhos em cascata pelo ss-in-view com stagger; stagger: false sem entrada" do
    render_inline(Ss::MasonryComponent.new(max: 3, data: { controller: "outro" })) { "<div>a</div><div>b</div>".html_safe }
    m = page.find(".ss-masonry.is-stagger.is-max-3")
    assert_equal "outro ss-in-view", m["data-controller"]
    assert_equal "true", m["data-ss-in-view-stagger-value"]

    render_inline(Ss::MasonryComponent.new(stagger: false)) { "<div>a</div>".html_safe }
    assert_selector ".ss-masonry:not(.is-stagger):not([data-controller])"
  end

  test "CSS: entrada pelo ss-iv-rise com --i, armado no acabamento, hover sobe 2 px e transição da sparkline" do
    css = CSS.join("v1250_painel_web.css").read
    assert_match(/\.ss-kpi-card\.is-enter, \.ss-masonry\.is-stagger > :not\(\.contents\) \{\s*animation: ss-iv-rise/, css)
    assert_includes css, "var(--i, 0)"
    assert_includes css, ".ss-kpi-card.is-link:hover { translate: 0 -2px; }"
    assert_match(/prefers-reduced-motion: reduce\) \{\s*\.ss-kpi-card\.is-link:hover \{ translate: none; \}/, css)
    assert_includes css, ".ss-spark :is(.line, .area, .end, .end-halo) { transition: d .52s"
    armado = CSS.join("v09_acabamento.css").read
    assert_includes armado, ".ss-kpi-card.is-enter)"
    assert_includes armado, ".ss-iv:not([data-in-view]).ss-masonry.is-stagger > :not(.contents)"
  end
end
