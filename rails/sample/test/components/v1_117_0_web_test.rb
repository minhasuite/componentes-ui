require "test_helper"

# v1.117.0 · troca de conteúdo com efeito em registro (minhasuite/issues#409): Ss::SwapComponent + ss-swap, par do
# SsSwap. O registro (none, fade, slide, zoom; efeito novo = uma entrada; desconhecido = none), o markup, o tempo dos
# tokens e o Reduzir movimento (none) no controller.
class V11170WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers/ss_swap_controller.js").read
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui/v11170_swap_web.css").read

  test "versão 1.117.0; seção no README, linha em Versões, paridade, doc e catálogo" do
    assert_equal "1.118.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.118.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.117.0: troca de conteúdo com efeito em registro"
    assert_includes readme, "- `v1.117.0` ("
    assert_includes readme, "ref: v1.118.0"
    assert_operator readme.index("## v1.117.0"), :<, readme.index("## v1.116.0")
    paridade = REPO.join("paridade.yml").read
    assert_includes paridade, 'SsSwap: ["Ss::SwapComponent", "js:ss-swap"]'
    assert_includes paridade, "v1.117.0: SsSwap"
    assert_includes REPO.join("docs/v19/paridade_web.md").read, "`Ss::SwapComponent(effect:, tag:)`"
    cat = REPO.join("rails/catalogo/index.html").read[/<section data-comp="ss-swap".*?\n<\/section>/m]
    assert cat, "seção ss-swap no catálogo"
    %w[parado deslizando esmaecendo zoom].each { |e| assert_includes cat, %(data-estado="#{e}") }
    assert_includes Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui/engine.css").read, '@import "./v11170_swap_web.css";'
  end

  test "registro: os quatro de fábrica, efeito novo por uma entrada, desconhecido vira none" do
    assert_equal %w[none fade slide zoom], Ss::SwapComponent.effects.first(4)
    assert Ss::SwapComponent.effect?("slide")
    refute Ss::SwapComponent.effect?("girar")
    assert_equal "girar", Ss::SwapComponent.register(:girar)
    assert Ss::SwapComponent.effect?(:girar)
    assert_includes Ss::SwapComponent.options.map(&:last), "girar"
    assert_raises(ArgumentError) { Ss::SwapComponent.register("Com Espaço") }
    Ss::SwapComponent.unregister(:girar)
    refute Ss::SwapComponent.effect?("girar")
    Ss::SwapComponent.unregister(:fade)
    assert Ss::SwapComponent.effect?("fade"), "os de fábrica ficam"
    I18n.with_locale(:"pt-BR") { assert_equal "Deslizar", Ss::SwapComponent.label("slide") }
    I18n.with_locale(:en) { assert_equal [["None", "none"], ["Fade", "fade"], ["Slide", "slide"], ["Zoom", "zoom"]], Ss::SwapComponent.options }
    I18n.with_locale(:es) { assert_equal "Desvanecer", Ss::SwapComponent.label("fade") }
  end

  test "markup: contêiner com o controller, o efeito e o painel de agora; desconhecido = none" do
    render_inline(Ss::SwapComponent.new(effect: "slide", id: "rodizio", css: "mt-4", data: { controller: "kiosk" })) { "Câmeras" }
    assert_selector 'div#rodizio.ss-swap.mt-4[data-controller="ss-swap kiosk"][data-ss-swap-effect-value="slide"] > .ss-swap-pane[data-ss-swap-target="pane"]', text: "Câmeras"
    render_inline(Ss::SwapComponent.new(effect: "girar", tag: :section)) { "x" }
    assert_selector 'section.ss-swap[data-ss-swap-effect-value="none"]'
  end

  test "controller: registro sem case por efeito, tempo dos tokens, Reduzir movimento e quem sai deixa o DOM" do
    %w[none fade slide zoom].each { |e| assert_includes JS, "registerSwapEffect(\"#{e}\"" }
    assert_includes JS, "export function registerSwapEffect(name, def)"
    assert_includes JS, 'EFFECTS.get(String(name)) || EFFECTS.get("none")'
    assert_includes JS, 'duration: "--ss-dur-medium"'
    assert_includes JS, 'duration: "--ss-dur-long"'
    assert_includes JS, '"--ss-ease-enter"'
    assert_includes JS, '"--ss-ease-exit"'
    assert_includes JS, 'matchMedia("(prefers-reduced-motion: reduce)")'
    assert_includes JS, 'classList.contains("ss-reduce-motion")'
    assert_includes JS, "r.old.remove()"
    assert_includes JS, "old.inert = true"
    assert_includes JS, '"ss-swap:done"'
    assert_includes JS, "this.element.ssSwap = (content, effect) => this.swap(content, effect)"
    refute_match(/switch\s*\(|case\s+"/, JS)
    assert_includes CSS, "grid-area: 1 / 1"
  end
end
