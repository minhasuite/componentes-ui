require "test_helper"

# v1.112.0 (minhasuite/issues#391): no web, a confirmação do botão-barra continua o data-turbo-confirm do formulário
# (roda antes do turbo:submit-start), e a barra com block: false alarga no fim até caber o texto curto ("Não deu
# certo" num botão "Fazer backup" saía cortado) e volta à largura medida. O comportamento roda no navegador pelo
# rails/sample/test/js/ss_morph_fit_check.mjs, que este teste chama quando acha o node com o playwright.
class V11120WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers/ss_morph_controller.js").read

  test "versão 1.112.0; seção no README, linha em Versões e paridade" do
    assert_equal "1.112.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.112.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.112.0: confirmação antes do SsMorphButton"
    assert_includes readme, "- `v1.112.0` ("
    assert_operator readme.index("## v1.112.0"), :<, readme.index("## v1.111.0")
    assert_includes REPO.join("paridade.yml").read, "v1.112.0: sem par novo"
  end

  test "o fim da barra inline cabe: fitEnd no end e a largura medida volta no idle e no cancel" do
    assert_includes JS, "this.fitEnd(ok)"
    assert_includes JS, "this.idleWidth = this.element.offsetWidth"
    assert_equal 2, JS.scan('el.style.setProperty("--ss-morph-w", `${this.idleWidth}px`)').size
  end

  test "o markup do botão-barra não muda" do
    render_inline(Ss::MorphButtonComponent.new(label: "Fazer backup", variant: :bar, block: false))
    assert_selector ".ss-morph-wrap.is-bar.is-inline button.ss-morph.is-bar[type=submit][data-state=idle]"
    assert_selector ".ss-morph-fail .ss-morph-fail-text[data-ss-morph-target=failedText]", text: "Não deu certo", visible: :all
  end

  test "comportamento no navegador (Playwright) quando há o pacote" do
    node = ENV.fetch("PATH", "").split(":").map { File.join(_1, "node") }.find { File.executable?(_1) }
    skip "sem node no PATH: rode rails/sample/test/js/ss_morph_fit_check.mjs à mão (comando no arquivo)" unless node
    found = system(node, "-e", "require.resolve('playwright')", out: File::NULL, err: File::NULL)
    skip "sem playwright: rode rails/sample/test/js/ss_morph_fit_check.mjs à mão (comando no arquivo)" unless found

    out = IO.popen([node, Rails.root.join("test/js/ss_morph_fit_check.mjs").to_s], err: %i[child out], &:read)
    assert $?.success?, out
  end
end
