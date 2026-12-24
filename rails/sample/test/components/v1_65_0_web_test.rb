require "test_helper"

# v1.65.0 · asterisco do obrigatório no combobox: Ss::ComboboxComponent(required:). Origem: minhasuite/meu-financeiro#163.
class V1650WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")

  test "versão 1.65.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.119.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.65.0: asterisco do obrigatório no combobox (Ss::ComboboxComponent(required:))"
    assert_includes readme, "- `v1.65.0` ("
    assert_includes REPO.join("paridade.yml").read, "v1.65.0: sem par novo, só o required: do Ss::ComboboxComponent"
    assert_equal 1, REPO.join("rails/catalogo/index.html").read.scan('data-titulo="obrigatório (v1.65.0)"').size
  end

  test "required: true põe o * da gem no rótulo e aria-required no input" do
    render_inline(Ss::ComboboxComponent.new(name: "t[person_id]", label: "Pessoa", id: "tp", url: "/p.json", required: true))
    assert_selector "label[for=tp]", text: "Pessoa*"
    assert_selector "label[for=tp] > abbr.ss-req[title='obrigatório']", text: "*"
    assert_equal "true", page.find("input#tp")["aria-required"]
  end

  test "sem required: (ou false) o HTML é o de antes" do
    base = render_inline(Ss::ComboboxComponent.new(name: "c", label: "Cliente", id: "cc", url: "/c.json")).to_html
    refute_includes base, "ss-req"
    refute_includes base, "aria-required"
    falso = render_inline(Ss::ComboboxComponent.new(name: "c", label: "Cliente", id: "cc", url: "/c.json", required: false)).to_html
    assert_equal base, falso
  end

  test "required: também no modo múltiplo e junto do error:" do
    render_inline(Ss::ComboboxComponent.new(name: "t[ids]", label: "Pessoas", id: "pp", multiple: true,
                                            options: [{ id: 1, label: "Ana" }], required: true, error: "Escolha uma pessoa."))
    assert_selector ".ss-field.is-multiple.is-invalid label[for=pp] abbr.ss-req"
    input = page.find("input#pp")
    assert_equal "true", input["aria-required"]
    assert_equal "true", input["aria-invalid"]
  end
end
