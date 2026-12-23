require "test_helper"

# v1.108.0 · o morph comandado de fora (meu-financeiro#212): el.ssMorph ganha cancel(), par do SsMorphController.cancel()
# do Flutter. Volta à pílula na hora, sem ✓/✗, som, vibração nem anúncio; em idle não faz nada; vale em ring e bar. O
# markup do Ss::MorphButtonComponent não muda. O comportamento roda pelo rails/sample/test/js/ss_morph_cancel_check.mjs.
class V11080WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers/ss_morph_controller.js")
  RB = Pathname(ComponentesUi::Engine.root).join("app/components/ss/morph_button_component.rb")

  test "versão 1.110.0; seção no README, linha em Versões e paridade" do
    assert_equal "1.110.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.110.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.108.0: o SsMorphButton comandado de fora"
    assert_includes readme, "- `v1.108.0` ("
    assert_includes readme, "ref: v1.110.0"
    assert_operator readme.index("## v1.108.0"), :<, readme.index("## v1.106.0")
    assert_includes readme, "el.ssMorph.cancel()"
    assert_includes readme, "SsMorphController"
    assert_includes REPO.join("paridade.yml").read, "v1.108.0: sem par novo"
  end

  test "el.ssMorph.cancel(): na API, sem resultado e documentado no controller e no componente" do
    js = JS.read
    assert_includes js, "this.element.ssMorph.cancel = () => this.cancel()"
    corpo = js[/^  cancel\(\) \{\n(.*?)^  \}\n/m, 1]
    assert corpo, "método cancel() no controller"
    assert_includes corpo, 'if (this.state === "idle") return'
    assert_includes corpo, "clearTimeout(this.back)"
    assert_includes corpo, "this.reset()"
    assert_includes corpo, 'el.dataset.state = "idle"'
    %w[aria-busy aria-disabled].each { |a| assert_includes corpo, %(el.removeAttribute("#{a}")) }
    assert_includes corpo, 'el.style.removeProperty("--v")'
    assert_includes corpo, 'el.classList.remove("is-determinate")'
    %w[ssSuccess haptic ss:sound doneValue failedValue].each { |x| assert_not_includes corpo, x, "cancel() sem #{x}" }
    assert_includes js, "v1.108.0: el.ssMorph.cancel()"
    assert_includes RB.read, "v1.108.0: el.ssMorph.cancel()"
  end

  test "o markup do botão não muda (anel e barra)" do
    render_inline(Ss::MorphButtonComponent.new(label: "Enviar", type: :button))
    assert_selector "button.ss-morph[data-controller=ss-morph][data-state=idle][type=button]"
    render_inline(Ss::MorphButtonComponent.new(label: "Enviar", type: :button, variant: :bar, block: false))
    assert_selector ".ss-morph-wrap.is-bar.is-inline button.ss-morph.is-bar[data-state=idle]"
  end

  test "comportamento no navegador (Playwright) quando há o pacote" do
    node = ENV.fetch("PATH", "").split(":").map { File.join(_1, "node") }.find { File.executable?(_1) }
    skip "sem node no PATH: rode rails/sample/test/js/ss_morph_cancel_check.mjs à mão (comando no arquivo)" unless node
    found = system(node, "-e", "require.resolve('playwright')", out: File::NULL, err: File::NULL)
    skip "sem playwright: rode rails/sample/test/js/ss_morph_cancel_check.mjs à mão (comando no arquivo)" unless found

    out = IO.popen([node, Rails.root.join("test/js/ss_morph_cancel_check.mjs").to_s], err: %i[child out], &:read)
    assert $?.success?, out
  end
end
