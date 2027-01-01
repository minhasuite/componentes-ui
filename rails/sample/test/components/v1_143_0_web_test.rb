require "test_helper"
require_relative "../support/trava_espacamento"

# v1.143.0 · fonte grande (minhasuite/issues#536, achado de meu-financeiro#216): com html { font-size: 160% } em
# 390 px a cabeça e o pé do Ss::ProgressRowComponent quebram linha e a busca do FilterBar, a tabela empilhada e a faixa
# de KPIs não alargam a página; a barra do topo do AppShell cabe pelas regras da v1.141.0 (minhasuite/issues#535), que
# este teste confere continuarem lá. A 100% nada muda: nenhuma classe nem markup novo.
class V11430WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  TAILWIND = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  ARQ = "v11430_fonte_grande_web.css".freeze

  def css = TAILWIND.join(ARQ).read.gsub(%r{/\*.*?\*/}m, "").sub(/@layer\s+\w+\s*\{/, "")

  # Declarações de todas as regras cujo seletor é exatamente `seletor`.
  def regra(seletor)
    css.scan(/([^{}]+)\{([^}]*)\}/).select { |sel, _| sel.split(",").map(&:strip).include?(seletor) }.map(&:last).join(";")
  end

  test "versão 1.143.0; seção no README acima da v1.142.0, linha em Versões, catálogo e CSS no engine" do
    assert_equal "1.143.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.143.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.143.0: fonte grande"
    assert_includes readme, "- `v1.143.0` ("
    assert_includes readme, "ref: v1.143.0"
    refute_includes readme, "ref: v1.142.0"
    assert_operator readme.index("## v1.143.0"), :<, readme.index("## v1.142.0")
    secao = readme[/## v1\.143\.0.*?(?=\n## v1\.142\.0)/m]
    ["minhasuite/issues#536", "nada muda a 100%", "SsListItem.bigTextScale", "minhasuite/issues#535", ".ss-progress-row-foot", ".ss-kpis"]
      .each { |t| assert_includes secao, t }
    cat = REPO.join("rails/catalogo/index.html").read[/<section data-comp="ss-fonte-grande".*?\n<\/section>/m]
    assert cat, "seção ss-fonte-grande no catálogo"
    %w[shell-160 shell-100 progress-160 progress-100].each { |e| assert_includes cat, %(data-estado="#{e}") }
    assert_includes cat, "font-size:160%"
    engine = TAILWIND.join("engine.css").read
    assert_includes engine, %(@import "./#{ARQ}";)
    assert_operator engine.index(%(@import "./#{ARQ}";)), :>, engine.index('@import "./v15_web.css";')
    assert_operator engine.index(%(@import "./#{ARQ}";)), :>, engine.index('@import "./v11410_estreito_web.css";')
  end

  test "barra do topo: as regras da v1.141.0 continuam (min-width 0, botão até 44 px, nada escondido além do rótulo)" do
    est = TAILWIND.join("v11410_estreito_web.css").read
    assert_match(/\.ss-shell-main \{ container: ss-shell \/ inline-size; \}/, est)
    assert_match(/@container ss-shell \(max-width: 36rem\)/, est)
    assert_match(/\.ss-shell-top-end \{ gap: var\(--ss-shell-gap\); min-width: 0; \}/, est)
    assert_match(/--ss-shell-btn: max\(min\(var\(--ss-control-h\), 44px\), var\(--ss-control-px\)\)/, est)
    # Esta versão não mexe na barra nem no safe-area.
    refute_match(/ss-shell/, css)
    assert_match(/\.ss-shell-top \{ padding-top: calc\(var\(--ss-pad-y\) \+ env\(safe-area-inset-top/,
                 TAILWIND.join("safe_area_web.css").read)
  end

  test "linha de progresso: cabeça e pé quebram linha, filhos com min-width 0, rótulo sem reticência" do
    %w[.ss-progress-row-head .ss-progress-row-foot].each do |s|
      assert_match(/flex-wrap: wrap/, regra(s), s)
      assert_match(/min-width: 0/, regra("#{s} > *"), s)
      assert_match(/overflow-wrap: anywhere/, regra("#{s} > *"), s)
    end
    assert_match(/white-space: normal/, regra(".ss-progress-row-label > span:last-child"))
    assert_match(/flex: none/, regra(".ss-progress-row-pct"))
    # Os tons e o blur da privacidade continuam nas regras de antes.
    v15 = TAILWIND.join("v15_web.css").read
    assert_includes v15, %(.ss-progress-row[data-tone="over"] :is(.ss-progress-row-pct, .ss-progress-row-foot > :last-child))
    assert_includes v15, %(.ss-progress-row[data-tone="done"] :is(.ss-progress-row-pct, .ss-progress-row-foot > :last-child))
    assert_includes TAILWIND.join("v20_web.css").read, ".ss-progress-row-foot, .ss-progress-row-pct"
  end

  test "filtros, tabela empilhada e KPIs: filhos sem crescer pelo conteúdo e KPI na linha inteira abaixo de 21rem" do
    assert_match(/min-width: 0/, regra(".ss-filterbar > *"))
    assert_match(/min-width: 0/, regra(".ss-dt > *"))
    assert_match(/\.ss-table tbody \{ grid-template-columns: minmax\(0, 1fr\); \}/, css)
    assert_match(/\.ss-table td > \* \{ min-width: 0; \}/, css)
    assert_match(/\.ss-kpis \{ container: ss-kpis \/ inline-size; \}/, css)
    assert_match(/@container ss-kpis \(max-width: 21rem\) \{\s*\.ss-kpis > \.ss-kpi \{ grid-column: 1 \/ -1; border-left: 0; \}/, css)
    # Tudo do celular fica dentro do @media de 639px (no desktop nada muda).
    assert_operator css.index("@media (max-width: 639px)"), :<, css.index(".ss-kpis { container")
  end

  test "só tokens e a escala de espaço; o markup do ProgressRow e da moldura não muda" do
    refute_match(/#[0-9a-f]{3,8}\b|rgba?\(/i, css)
    assert_empty TravaEspacamento.conferir_texto(TAILWIND.join(ARQ).read, ARQ).map(&:to_s)
    render_inline(Ss::ProgressRowComponent.new(label: "Mercado e padaria do bairro", value: 520, limit: 1000))
    assert_selector ".ss-progress-row .ss-progress-row-head .ss-progress-row-label"
    assert_selector ".ss-progress-row .ss-progress-row-foot"
  end
end
