require "test_helper"

# v1.16.3 · O rótulo escondido (.ss-sr, absoluto) de um campo na DataTable não estica mais a página: a caixa que rola
# (.ss-dt-scroll) é o bloco de contenção dele. max_height: "none" deixa a tabela crescer com a página (desde a v1.29.0
# isso é o padrão; a caixa é max_height: "70vh").
class V1163WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")

  test "a seção da versão está no README" do
    assert_includes REPO.join("README.md").read, "## v1.16.3"
  end

  test ".ss-dt-scroll contém os filhos absolutos, e nenhuma outra regra tira isso" do
    regras = REPO.glob("rails/app/assets/tailwind/componentes_ui/*.css").flat_map { _1.read.scan(/\.ss-dt-scroll\s*\{([^}]*)\}/).flatten }
    assert_includes regras.join, "position: relative; overflow: auto"
    assert_equal 1, regras.grep(/position:/).size
  end

  test "max_height: none vai para a caixa; sem ele vale o padrão do CSS" do
    render_inline(Ss::DataTableComponent.new(rows: [{ id: 1, nome: "A" }], id: "t", caption: "T", max_height: "none")) { |t| t.column :nome, "Nome" }
    assert_selector ".ss-dt > .ss-dt-scroll[style='max-height:none']"
    render_inline(Ss::DataTableComponent.new(rows: [{ id: 1, nome: "A" }], id: "t", caption: "T")) { |t| t.column :nome, "Nome" }
    assert_selector ".ss-dt > .ss-dt-scroll:not([style])"
  end
end

# A vitrine tem a tabela alta com o campo de rótulo escondido nos dois modos.
class V1163VitrineTest < ActionDispatch::IntegrationTest
  test "tabela alta com rótulo escondido, na caixa e crescendo com a página" do
    get vitrine_path("dados_tabela")
    assert_response :success
    assert_select "#contagem-caixa .ss-dt-scroll[style='max-height:70vh'] label.ss-sr", 60
    assert_select "#contagem-pagina .ss-dt-scroll:not([style]) label.ss-sr", 60
  end
end
