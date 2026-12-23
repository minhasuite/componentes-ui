require "test_helper"

# v1.64.0 · erro do servidor embaixo do combobox: Ss::ComboboxComponent(error:). Origem: minhasuite/minhas-vendas#138.
class V1640WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  GEM = Pathname(ComponentesUi::Engine.root)

  test "versão 1.113.0; seção no README, linha em Versões, catálogo, CSS e paridade" do
    assert_equal "1.113.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.64.0: erro do servidor embaixo do combobox (Ss::ComboboxComponent(error:))"
    assert_includes readme, "- `v1.64.0` ("
    assert_includes REPO.join("paridade.yml").read, "v1.64.0: sem par novo, só o error: do Ss::ComboboxComponent"
    catalogo = REPO.join("rails/catalogo/index.html").read
    assert_equal 2, catalogo.scan('data-titulo="com erro (v1.64.0)"').size
    assert_includes GEM.join("app/assets/tailwind/componentes_ui/engine.css").read, '@import "./v1640_combobox_erro_web.css";'
    assert_includes GEM.join("app/assets/tailwind/componentes_ui/v1640_combobox_erro_web.css").read, ".ss-field.is-invalid.ss-combobox .ss-tags-box"
  end

  test "error: marca o campo, mostra o erro depois do help e liga o aria do input" do
    render_inline(Ss::ComboboxComponent.new(name: "visit[person_id]", label: "Cliente", id: "visit_person", url: "/p.json",
                                            help: "Busque pelo nome", text: "Mercad", error: ["escolha o cliente na busca."]))
    assert_selector ".ss-field.ss-combobox.is-invalid", count: 1
    assert_selector "small.ss-field-error#visit_person_error", text: "Escolha o cliente na busca."
    assert_selector "small.ss-field-help#visit_person-help + small.ss-field-error"
    input = page.find("input#visit_person")
    assert_equal "true", input["aria-invalid"]
    assert_equal "visit_person-help visit_person_error", input["aria-describedby"]
    assert_equal "Mercad", input["value"]
  end

  test "error: em texto, repetido junta e lista vazia não marca" do
    render_inline(Ss::ComboboxComponent.new(name: "p", label: "Produto", id: "pp", options: [], error: "Produto não existe"))
    assert_selector "#pp_error", text: "Produto não existe"
    render_inline(Ss::ComboboxComponent.new(name: "p", label: "Produto", id: "pp", options: [], error: ["É obrigatório", "é obrigatório"]))
    assert_selector "#pp_error", exact_text: "É obrigatório"
    render_inline(Ss::ComboboxComponent.new(name: "p", label: "Produto", id: "pp", options: [], error: []))
    assert_no_selector ".is-invalid"
    assert_no_selector ".ss-field-error"
  end

  test "sem error: o HTML é o de antes" do
    html = render_inline(Ss::ComboboxComponent.new(name: "c", label: "Cliente", id: "cc", url: "/c.json", help: "Ajuda")).to_html
    assert_no_selector ".is-invalid"
    assert_no_selector ".ss-field-error"
    refute_includes html, "aria-invalid"
    assert_equal "cc-help", page.find("input#cc")["aria-describedby"]
    html2 = render_inline(Ss::ComboboxComponent.new(name: "c", label: "Cliente", id: "cc", url: "/c.json")).to_html
    refute_includes html2, "aria-describedby"
  end

  test "error: também no modo múltiplo" do
    render_inline(Ss::ComboboxComponent.new(name: "t[ids]", label: "Pessoas", id: "pessoas", multiple: true,
                                            options: [{ id: 1, label: "Ana" }], value: [1], error: "Escolha pelo menos uma pessoa."))
    assert_selector ".ss-field.ss-combobox.is-multiple.is-invalid"
    assert_selector ".ss-tags-box + small.ss-field-error#pessoas_error", text: "Escolha pelo menos uma pessoa."
    assert_equal "true", page.find("input#pessoas")["aria-invalid"]
    assert_equal "pessoas_error", page.find("input#pessoas")["aria-describedby"]
  end
end
