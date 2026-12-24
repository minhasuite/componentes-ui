require "test_helper"

# v1.31.0 · ss-reveal com várias fontes (data-ss-reveal-name + data-ss-reveal-when) e campos escondidos desligados
# (data-ss-reveal-disable-value), opt-in. Origem: meu-gestor#148 (formulário de meta).
class V1310WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  JS = REPO.join("rails/app/javascript/componentes_ui/controllers/ss_reveal_controller.js")

  test "versão 1.114.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.114.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.31.0: `ss-reveal` com várias fontes e campos escondidos desligados"
    assert_includes readme, "- `v1.31.0` ("
    catalogo = REPO.join("rails/catalogo/index.html").read
    assert_includes catalogo, 'data-comp="ss-reveal"'
    assert_includes catalogo, 'data-estado="tempo-fluxo"'
    assert_includes REPO.join("paridade.yml").read, "v1.31.0"
  end

  test "controller: o de antes continua e o novo é opt-in" do
    js = JS.read
    assert_includes js, %(static targets = ["source"])
    assert_includes js, "static values = { disable: Boolean }"
    assert_includes js, "data-ss-reveal-when"
    assert_includes js, "if (this.disableValue) this.#toggleFields"
    assert_includes js, "ssRevealOff"
    # Sem nome: a fonte e a regra do data-ss-reveal-for de sempre.
    assert_includes js, "el.dataset.ssRevealFor.split(/\\s+/).includes(value)"
  end

  test "CSS: o item do data-ss-reveal-when também some com display próprio" do
    assert_includes REPO.join("rails/app/assets/tailwind/componentes_ui/v23_web.css").read,
                    "[data-ss-reveal-when][hidden] { display: none !important; }"
  end

  test "comportamento no navegador (Playwright) quando há o pacote" do
    node = ENV.fetch("PATH", "").split(":").map { File.join(_1, "node") }.find { File.executable?(_1) }
    skip "sem node no PATH: rode rails/sample/test/js/ss_reveal_check.mjs à mão (comando no arquivo)" unless node
    found = system(node, "-e", "import('playwright').then(() => process.exit(0), () => process.exit(1))", out: File::NULL, err: File::NULL)
    skip "sem o pacote playwright: rode rails/sample/test/js/ss_reveal_check.mjs à mão (comando no arquivo)" unless found
    out = IO.popen([node, Rails.root.join("test/js/ss_reveal_check.mjs").to_s], err: %i[child out], &:read)
    assert $?.success?, out
  end
end
