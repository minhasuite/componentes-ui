require "test_helper"

# v1.21.0 · Vazio da tabela com título e ação (minhasuite/issues#97): Ss::DataTableComponent(empty:) aceita um Hash
# (title:, text:, variant: :nada | :busca, primary:, secondary:) ou o slot t.empty { … } e desenha o
# Ss::EmptyStateComponent na célula. A frase (String) continua igual, byte a byte.
class V1210WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS_DIR = REPO.join("rails/app/assets/tailwind/componentes_ui")

  def tabela(**opts, &block)
    render_inline(Ss::DataTableComponent.new(rows: [], id: "t", caption: "Clientes", tools: false, **opts)) do |t|
      t.column :nome, "Nome"
      t.column :total, "Total", format: :money
      block&.call(t)
    end
  end

  test "versão 1.21.0, seção no README, CSS da versão no engine e exemplo na vitrine e no catálogo" do
    assert_equal "1.118.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.21.0: vazio da tabela com título e ação"
    assert_includes readme, "- `v1.21.0` ("
    assert_includes readme, "o botão no vazio do Flutter não entra nesta versão"
    assert_includes CSS_DIR.join("engine.css").read, '@import "./v1210_vazio_web.css";'
    assert_includes REPO.join("rails/app/components/ss/data_table_component.rb").read, "# v1.21 (vazio com título e ação"
    assert_includes REPO.join("rails/sample/app/views/vitrine/dados_tabela.html.erb").read, "variant: :busca"
    assert_includes REPO.join("rails/catalogo/index.html").read, 'data-comp="ss-data-table-empty"'
  end

  test "1) a String antiga: .ss-empty com a frase, sem h3, e o mesmo HTML de antes" do
    tabela(empty: "Nenhum título vencido.")
    assert_selector "tr.ss-dt-empty:not(.is-state) > td[colspan='2'] > div.ss-empty", text: "Nenhum título vencido."
    refute_selector "h3"
    refute_selector ".ss-empty-state"
    html = page.native.to_html
    assert_includes html, '<tr class="ss-dt-empty"><td colspan="2"><div class="ss-empty">Nenhum título vencido.</div></td></tr>'
  end

  test "String com empty_art: false e o padrão sem empty: continuam iguais" do
    tabela(empty: "Nada.", empty_art: false)
    assert_includes page.native.to_html, '<div class="ss-empty ss-empty-plain is-compact">Nada.</div>'
    tabela
    assert_selector "tr.ss-dt-empty > td > div.ss-empty", text: "Nada por aqui ainda."
  end

  test "2) o Hash com ação: h3, p e o botão primário com o href" do
    tabela(empty: { title: "Nenhum cliente ainda", text: "Cadastre o primeiro.", primary: { label: "Novo cliente", url: "/clientes/novo" },
                    secondary: { label: "Importar", url: "/importar" } })
    assert_selector "tr.ss-dt-empty.is-state > td[colspan='2'] > .ss-empty-state[data-variant='nada']"
    assert_selector ".ss-empty-state h3", text: "Nenhum cliente ainda"
    assert_selector ".ss-empty-state p", text: "Cadastre o primeiro."
    assert_selector ".ss-empty-actions a.ss-btn.ss-btn-primary[href='/clientes/novo']", text: "Novo cliente"
    assert_selector ".ss-empty-actions a.ss-btn.ss-btn-ghost[href='/importar']", text: "Importar"
    assert_selector ".ss-empty-art svg"
  end

  test "Hash sem primary (quem não pode criar): sem botão; chaves em texto também valem" do
    tabela(empty: { "title" => "Nenhum produto ainda", "primary" => nil })
    assert_selector ".ss-empty-state h3", text: "Nenhum produto ainda"
    refute_selector ".ss-empty-actions"
    refute_selector ".ss-empty-state p"
  end

  test "3) variant: :busca sem primary: lupa, Nada encontrado e Limpar filtros sem q nem page, mantendo sort e dir" do
    with_request_url "/vitrine/clientes?q=zzz&page=3&role=cliente&sort=nome&dir=desc" do
      tabela(empty: { variant: :busca })
    end
    assert_selector ".ss-empty-state[data-variant='busca'] .ss-empty-art .ss-ill-lens"
    assert_selector ".ss-empty-state h3", text: "Nada encontrado"
    assert_selector ".ss-empty-state p", text: "Confira a busca ou tire os filtros."
    link = page.find(".ss-empty-actions a.ss-btn-primary", text: "Limpar filtros")
    assert_equal "/vitrine/clientes?dir=desc&sort=nome", link[:href]
  end

  test "busca sem ordenação vai para o path puro; o app troca título, texto e URL; primary: false tira o botão" do
    with_request_url "/vitrine/clientes?q=zzz" do
      tabela(empty: { variant: :busca })
    end
    assert_selector ".ss-empty-actions a[href='/vitrine/clientes']", text: "Limpar filtros"

    with_request_url "/vitrine/fila?q=zzz" do
      tabela(empty: { variant: "busca", title: "Nada na fila", text: "Tire a busca.", primary: { url: "/clientes-a-aprovar" } })
    end
    assert_selector ".ss-empty-state h3", text: "Nada na fila"
    assert_selector ".ss-empty-state p", text: "Tire a busca."
    assert_selector ".ss-empty-actions a[href='/clientes-a-aprovar']", text: "Limpar filtros"

    tabela(empty: { variant: :busca, primary: false })
    refute_selector ".ss-empty-actions"
  end

  test "4) o slot: o bloco entra em .ss-empty-actions; título e texto pelos parâmetros" do
    tabela do |t|
      t.empty(title: "Nenhuma tarefa", text: "Anote a primeira.") { '<button type="button" class="ss-btn x-meu">Anotar</button>'.html_safe }
    end
    assert_selector "tr.ss-dt-empty.is-state .ss-empty-state h3", text: "Nenhuma tarefa"
    assert_selector ".ss-empty-state p", text: "Anote a primeira."
    assert_selector ".ss-empty-actions > button.x-meu", text: "Anotar"
  end

  test "slot com o título vindo do Hash e variant: :busca no slot: o bloco vence o Limpar filtros" do
    tabela(empty: { title: "Do Hash" }) { |t| t.empty { "<a class='y' href='/z'>Z</a>".html_safe } }
    assert_selector ".ss-empty-state h3", text: "Do Hash"
    assert_selector ".ss-empty-actions > a.y"
    tabela { |t| t.empty(variant: :busca) { "<a class='y' href='/z'>Z</a>".html_safe } }
    assert_selector ".ss-empty-state[data-variant='busca'] h3", text: "Nada encontrado"
    refute_selector ".ss-empty-actions a", text: "Limpar filtros"
  end

  test "5) Hash com empty_art: false: sem .ss-empty-art, vazio compacto" do
    tabela(empty: { title: "Nenhum produto", primary: { label: "Novo produto", url: "/p/novo" } }, empty_art: false)
    assert_selector ".ss-empty-state.is-compact h3", text: "Nenhum produto"
    refute_selector ".ss-empty-art"
    assert_selector "a.ss-btn-primary[href='/p/novo']"
  end

  test "6) com Hash nada fica dentro de .ss-empty (a arte não sai dobrada)" do
    tabela(empty: { title: "X", text: "Y" })
    refute_selector ".ss-empty"
    refute_selector ".ss-empty .ss-empty-state"
    assert_selector "tr.ss-dt-empty.is-state"
  end

  test "colspan conta seleção e expansão; com linhas, nada de vazio" do
    render_inline(Ss::DataTableComponent.new(rows: [], id: "t", caption: "C", selectable: true, empty: { title: "X" })) do |t|
      t.column :nome, "Nome"
      t.expansion { "d" }
    end
    assert_selector "tr.ss-dt-empty > td[colspan='3'] .ss-empty-state"
    render_inline(Ss::DataTableComponent.new(rows: [{ nome: "Ana" }], id: "t", caption: "C", empty: { title: "X" })) { |t| t.column :nome, "Nome" }
    refute_selector ".ss-dt-empty"
  end

  test "textos novos em pt-BR, en e es" do
    { "pt-BR" => ["Nada encontrado", "Confira a busca ou tire os filtros.", "Limpar filtros"],
      en: ["Nothing found", "Check your search or clear the filters.", "Clear filters"],
      es: ["No se encontró nada", "Revisa la búsqueda o quita los filtros.", "Quitar filtros"] }.each do |loc, (titulo, texto, limpar)|
      I18n.with_locale(loc) do
        assert_equal titulo, I18n.t("componentes_ui.data_table.empty_search_title")
        assert_equal texto, I18n.t("componentes_ui.data_table.empty_search_text")
        assert_equal limpar, I18n.t("componentes_ui.data_table.clear_filters")
        with_request_url("/vitrine/x?q=1") { tabela(empty: { variant: :busca }) }
        assert_selector "h3", text: titulo
        assert_selector "a", text: limpar
      end
    end
  end

  test "CSS: no celular o vazio não vira cartão de linha nem linha compacta; no stack: false fica na área visível; só tokens" do
    css = CSS_DIR.join("v1210_vazio_web.css").read
    assert_includes css, ".ss-dt:where(:not(.is-scroll)) .ss-table tbody tr.ss-dt-empty.is-state { padding: 0; border: 0; border-radius: 0; background: none; box-shadow: none; }"
    assert_includes css, ".ss-dt.is-scroll .ss-dt-empty.is-state .ss-empty-state { position: sticky; left: 0; right: 0;"
    refute_match(/#[0-9a-fA-F]{3,8}\b/, css.gsub(%r{/\*.*?\*/}m, ""))
    # a linha compacta (v0.24) segue excluindo a linha do vazio
    assert_includes CSS_DIR.join("v24_web.css").read, "tr:not(.ss-dt-detail, .ss-dt-empty, .ss-dt-foot)"
  end
end
