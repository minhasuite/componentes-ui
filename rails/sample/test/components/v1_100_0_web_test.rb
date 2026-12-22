require "test_helper"

# v1.100.0 · o balão de valor do slider (minhasuite/issues#352): Ss::RangeComponent(bubble: true) ganha a faixa
# .ss-range-bubble-lane (container da largura do slider) para o balão não sair da borda no mínimo e no máximo, com a
# setinha no seletor; abre arrastando e com o foco do teclado. bubble: continua desligado por padrão (no app o
# SsSlider(showBubble:) vem ligado). Reduzir movimento pela regra geral do engine.css.
class V11000WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  TW = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")

  def sem_comentarios(css) = css.gsub(%r{/\*.*?\*/}m, "")

  test "versão 1.100.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.100.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.100.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.100.0: o balão de valor do slider"
    assert_includes readme, "- `v1.100.0` ("
    assert_includes readme, "ref: v1.100.0"
    assert_operator readme.index("## v1.100.0"), :<, readme.index("## v1.99.0")
    assert_includes REPO.join("paridade.yml").read, "v1.100.0: sem par novo"
    assert_includes REPO.join("paridade.yml").read, "SsSlider: \"Ss::RangeComponent\""
    cat = REPO.join("rails/catalogo/index.html").read
    %w[bolha bolha-max bolha-min].each { |e| assert_includes cat, %(data-estado="#{e}") }
    assert_includes cat, "6500 K</span></span>"
  end

  test "bubble: segue desligado por padrão e a marcação v0.9 não muda" do
    render_inline(Ss::RangeComponent.new(name: "v", label: "Volume", value: 40, format: "%d%%"))
    assert_no_selector ".ss-range-track, .ss-range-bubble-lane, .ss-range-bubble"
    assert_selector ".ss-range-field > input.ss-range[style='--p:40.0%']"
    render_inline(Ss::RangeComponent.new(name: "v", label: "Volume", value: 40, format: "%d%%", track: :brightness))
    assert_selector ".ss-range-track"
    assert_no_selector ".ss-range-bubble"
  end

  test "bubble: true põe o balão na faixa da largura do slider, fora do leitor de tela" do
    render_inline(Ss::RangeComponent.new(name: "k", label: "Cor", value: 6500, min: 2000, max: 6500, step: 100,
                                         track: :kelvin, bubble: true, format: "%d K"))
    assert_selector ".ss-range-track[style='--pn:1.0'] > span.ss-range-bubble-lane[aria-hidden=true] > " \
                    "span.ss-range-bubble.num[data-ss-range-target=bubble]", text: "6500 K"
    assert_selector ".ss-range-track > input.ss-range + .ss-range-bubble-lane"
  end

  test "CSS: o corpo é empurrado para dentro nas pontas e a setinha fica no seletor" do
    css = sem_comentarios(TW.join("v10_controles.css").read)
    lane = css[/\.ss-range-bubble-lane \{[^}]*\}/]
    assert lane, "falta a regra da faixa"
    assert_includes lane, "container-type: inline-size"
    assert_includes lane, "left: 0; right: 0"
    assert_includes lane, "pointer-events: none"
    corpo = css[/\.ss-range-bubble-lane > \.ss-range-bubble \{[^}]*\}/m]
    assert corpo, "falta a regra do corpo na faixa"
    assert_includes corpo, "--ss-bub-x: calc(.75rem + (100cqw - 1.5rem) * var(--pn, .5))"
    assert_includes corpo, "--ss-bub-tx: clamp(calc(-1 * var(--ss-bub-x)), -50%, calc(100cqw - var(--ss-bub-x) - 100%))"
    assert_includes corpo, "translate: var(--ss-bub-tx) 0"
    assert_includes corpo, "transform-origin: calc(-1 * var(--ss-bub-tx))"
    assert_match(/\.ss-range-bubble-lane > \.ss-range-bubble::after \{ left: calc\(-1 \* var\(--ss-bub-tx\)\); \}/, css)
    # A setinha na cor do corpo e o balão aberto arrastando ou com o foco do teclado.
    assert_match(/\.ss-range-bubble \{[^}]*background: var\(--ink\)/m, css)
    assert_match(/\.ss-range-bubble::after \{[^}]*border-top-color: var\(--ink\)/m, css)
    assert_includes css, ".ss-range-field:has(.ss-range:is([data-dragging], :focus-visible)) .ss-range-bubble { scale: 1; }"
    assert_includes css, ".ss-range-field:has(.ss-range-bubble-lane):has(.ss-range:is([data-dragging], :focus-visible)) " \
                         ".ss-range-head .ss-range-out { opacity: 0; }"
    assert_match(/\.ss-range-bubble \{[^}]*transition: scale var\(--ss-dur-medium\) var\(--ss-bounce\)/m, css)
  end

  test "Reduzir movimento: um bloco prefers-reduced-motion zera a transição e cobre o .ss-range-bubble" do
    engine = TW.join("engine.css").read
    assert_includes engine, %(@import "./v10_controles.css";)
    css = TW.glob("*.css").map { |f| sem_comentarios(f.read) }.join("\n")
    blocos = css.scan(/@media \(prefers-reduced-motion: reduce\) \{((?:[^{}]*\{[^{}]*\})*[^{}]*)\}/m).flatten
    cobre = blocos.any? do |b|
      b.scan(/([^{}]+)\{([^{}]*)\}/).any? do |sel, decl|
        zera = decl.match?(/transition:\s*none\s*!important/)
        seletores = sel.split(",").map(&:strip)
        zera && (seletores.include?("*") || seletores.any? { |s| s.include?(".ss-range-bubble") })
      end
    end
    assert cobre, "nenhum bloco prefers-reduced-motion: reduce zera a transição do .ss-range-bubble"
  end
end
