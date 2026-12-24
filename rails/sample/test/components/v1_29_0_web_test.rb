require "test_helper"

# v1.29.0 · Ss::DataTableComponent sem a caixa de 70vh por padrão: a tabela rola com a página (uma rolagem só).
# max_height: "70vh" (ou outro valor) volta a caixa com rolagem própria e cabeçalho fixo. Origem: meu-financeiro#106.
class V1290WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = REPO.glob("rails/app/assets/tailwind/componentes_ui/*.css").map(&:read).join("\n")

  def tabela(**opts)
    render_inline(Ss::DataTableComponent.new(rows: [{ id: 1, nome: "A" }], id: "t", caption: "T", **opts)) { |t| t.column :nome, "Nome" }
  end

  test "versão 1.115.0; seção e linha em Versões no README" do
    assert_equal "1.115.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.29.0: tabela sem a caixa de 70vh por padrão"
    assert_includes readme, "- `v1.29.0` ("
    assert_includes readme, 'max_height: "70vh"'
    assert_operator readme.index("## v1.29.0"), :<, readme.index("## v1.28.1")
  end

  test "nenhuma regra dá altura máxima à .ss-dt-scroll fora do celular" do
    regras = CSS.scan(/\.ss-dt-scroll\s*\{([^}]*)\}/).flatten
    refute regras.any? { _1.match?(/max-height:(?!\s*none)/) }, "a .ss-dt-scroll não pode ter max-height por padrão: #{regras.inspect}"
    refute_includes CSS, "max-height: 70vh; }"
  end

  test "sem max_height a caixa não tem style; com max_height a caixa ganha a altura" do
    tabela
    assert_selector ".ss-dt > .ss-dt-scroll:not([style])"
    tabela(max_height: "70vh")
    assert_selector ".ss-dt > .ss-dt-scroll[style='max-height:70vh']"
    tabela(max_height: "28rem")
    assert_selector ".ss-dt > .ss-dt-scroll[style='max-height:28rem']"
  end

  test "o cabeçalho continua fixo dentro da caixa quando há max_height" do
    assert_match(/\.ss-dt-scroll > \.ss-table thead th \{ position: sticky; top: 0;/, CSS)
  end

  test "linha compacta: a meta vazia some (sem · sobrando)" do
    assert_includes CSS, '.ss-dt.is-compact .ss-table td[data-mobile="meta"]:empty { display: none; }'
    render_inline(Ss::DataTableComponent.new(rows: [{ id: 1, nome: "A", pessoa: nil }], id: "t", caption: "T", mobile: :compact)) do |t|
      t.column :nome, "Nome", mobile: :title
      t.column :pessoa, "Pessoa", mobile: :meta
    end
    assert_selector "td[data-mobile='meta'][data-col='pessoa']", text: "", exact_text: true
    assert_equal "", page.find("td[data-col='pessoa']", visible: :all).native.inner_html
  end

  test "barra de seleção no celular quebra linha em vez de passar da tela" do
    bloco = CSS[CSS.index("@media (max-width: 30rem)", CSS.index(".ss-selection-bar .ss-selection-count"))..]
    bloco = bloco[0...bloco.index("\n  }")]
    assert_includes bloco, ".ss-selection-bar:not([hidden]) { left: .75rem; right: .75rem; translate: none;"
    assert_includes bloco, "flex-wrap: wrap;"
  end

  test "o comentário do componente e o catálogo dizem o padrão novo" do
    rb = REPO.join("rails/app/components/ss/data_table_component.rb").read
    assert_includes rb, "padrão desde a\n  # v1.29.0"
    assert_includes REPO.join("rails/catalogo/index.html").read, 'data-estado="pagina" data-titulo="padrão (v1.29.0)'
  end
end
