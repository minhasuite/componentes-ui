require "test_helper"

# v1.134.0 · o ícone do Meu Contador na família (marca/icones), escolhido pelo usuário em 31/12/2026
# (minhasuite/issues#527). A lista exata dos 11 SVGs fica no v1_122_0_web_test.rb.
class V11340WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  ICONES = REPO.join("marca/icones")

  test "versão 1.134.0; seção no README acima da v1.133.0 e linha em Versões" do
    assert_equal "1.137.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.137.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.134.0: o ícone do Meu Contador na família (marca/icones)"
    assert_includes readme, "- `v1.134.0` (31/12/2026): "
    assert_includes readme, "ref: v1.137.0"
    refute_includes readme, "ref: v1.133.0"
    assert_operator readme.index("## v1.134.0"), :<, readme.index("## v1.133.0")
  end

  test "meu-contador.svg no padrão da família, com ids próprios, e no README dos ícones" do
    svg = ICONES.join("meu-contador.svg").read
    assert_includes svg, 'viewBox="0 0 100 100"'
    assert_includes svg, "feDropShadow"
    assert_includes svg, '<circle cx="82" cy="18" r="3.2" fill="#F3D3A3"/>'
    ids = svg.scan(/id="([^"]+)"/).flatten
    assert_equal %w[meucontador-b meucontador-s], ids.uniq.sort
    outros = (Dir[ICONES.join("*.svg")] - [ ICONES.join("meu-contador.svg").to_s ])
      .flat_map { |f| File.read(f).scan(/id="([^"]+)"/).flatten }
    assert_empty ids & outros, "id do meu-contador repete o de outro ícone"
    assert_includes ICONES.join("README.md").read, "| `meu-contador.svg` | guia com selo"
  end

  test "celular: valor do KPI no degrau de título e a primeira linha do cartão abre espaço para a seleção" do
    dados = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui/v09_dados.css").read
    celular = dados[/@media \(max-width: 639px\) \{\n    \.ss-kpis \{.*?\n  \}/m]
    assert celular, "bloco de celular da faixa de KPIs"
    assert_includes celular, ".ss-kpi-value, .ss-kpi-value .ss-amount { font-size: var(--ss-text-title); }"
    assert_includes dados, ".ss-dt:where(:not(.is-scroll)) .ss-table td.ss-dt-check + td { padding-right: 3rem; }"
  end
end
