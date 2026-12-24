require "test_helper"

# v1.112.2 (minhasuite/issues#378): no título que se decifra com a fonte do pai (Ss::ScrambleTextComponent(mono: false),
# o h1 da entrada), a camada das letras era medida só no 1º quadro; na 1ª visita a fonte web chegava depois e a camada
# ficava com a quebra da fonte de reserva (uma linha a mais por cima do subtítulo). Agora mede de novo quando as linhas do
# texto final mudam. O comportamento roda no navegador pelo rails/sample/test/js/ss_scramble_reflow_check.mjs, que este
# teste chama quando acha o node com o playwright.
class V11122WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers/ss_scramble_text_controller.js").read

  test "versão 1.116.0; seção no README, linha em Versões e paridade" do
    assert_equal "1.118.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.118.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.112.2: o título que se decifra não quebra linha a mais quando a fonte chega no meio"
    assert_includes readme, "- `v1.112.2` ("
    assert_includes readme, "ref: v1.118.0"
    assert_operator readme.index("## v1.112.2"), :<, readme.index("## v1.112.1")
    assert_includes REPO.join("paridade.yml").read, "v1.112.2: sem par novo"
  end

  test "a camada mede de novo quando as linhas do texto final mudam" do
    assert_includes JS, "this.outTarget.getClientRects()"
    assert_includes JS, "if (lines !== this.lines) {"
    assert_equal 2, JS.scan("this.layer = this.boxes = this.lines = null").size
  end

  test "o markup do título da entrada não muda" do
    html = render_inline(Ss::AuthLayoutComponent.new(product: "Meu Gestor", tagline: "A loja em dia.", title: "Crie a sua senha",
                                                     variant: :cartaz)) { "<form></form>".html_safe }
    raiz = html.at_css("h1.ss-auth-title .ss-scramble.ss-scramble--inherit[data-controller='ss-scramble-text']")
    assert raiz
    assert_equal "false", raiz["data-ss-scramble-text-mono-value"]
    assert_equal "Crie a sua senha", raiz.at_css(".ss-scramble-out").text
    assert_nil html.at_css(".ss-scramble-layer"), "a camada só existe enquanto anima, no navegador"
  end

  test "comportamento no navegador (Playwright) quando há o pacote" do
    node = ENV.fetch("PATH", "").split(":").map { File.join(_1, "node") }.find { File.executable?(_1) }
    skip "sem node no PATH: rode rails/sample/test/js/ss_scramble_reflow_check.mjs à mão (comando no arquivo)" unless node
    found = system(node, "-e", "require.resolve('playwright')", out: File::NULL, err: File::NULL)
    skip "sem playwright: rode rails/sample/test/js/ss_scramble_reflow_check.mjs à mão (comando no arquivo)" unless found

    out = IO.popen([node, Rails.root.join("test/js/ss_scramble_reflow_check.mjs").to_s], err: %i[child out], &:read)
    assert $?.success?, out
  end
end
