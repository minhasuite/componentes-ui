require "test_helper"

# v1.86.0 · desfoque de movimento no número que gira (minhasuite/issues#335): o Ss::OdometerComponent desfoca só na
# vertical enquanto o dígito gira (rastro de text-shadow na cor do texto, nunca filter: blur(), que desfoca os dois
# eixos), com pico no meio e 0 no fim, e o prefers-reduced-motion zera o filtro e a sombra.
class V1860WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui/v19_paridade_web.css").read
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers/ss_odometer_controller.js").read

  def regra(seletor)
    CSS[/#{Regexp.escape(seletor)}\s*\{([^}]*)\}/, 1].to_s
  end

  def keyframes(nome)
    CSS[/@keyframes #{nome}\s*\{(.*?)\n  \}/m, 1].to_s
  end

  test "versão 1.113.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.113.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.86.0: desfoque de movimento no número que gira"
    assert_includes readme, "- `v1.86.0` ("
    assert_includes readme, "ref: v1.113.0"
    assert_operator readme.index("## v1.86.0"), :<, readme.index("## v1.85.0")
    assert_includes REPO.join("paridade.yml").read, "v1.86.0: sem par novo"
    assert_includes REPO.join("paridade.yml").read, 'SsOdometer: "Ss::OdometerComponent"'
    cat = REPO.join("rails/catalogo/index.html").read
    assert_includes cat, 'data-estado="odo-girando-desfoque"'
    assert_includes cat, 'data-estado="odo-girando-casa-nova"'
    assert_includes cat, "Helper antigo ss_odometer"
  end

  test "desfoque só sob .is-rolling, nas colunas que giram, com a duração e o atraso do giro" do
    giro = regra(".ss-odo.is-rolling .ss-odo-col.is-moving .ss-odo-reel")
    assert_includes giro, "animation: ss-odo-blur .56s"
    assert_includes giro, "calc(var(--k, 0) * 35ms)"
    assert_includes regra(".ss-odo.is-rolling .ss-odo-reel"), "translate .56s var(--ss-bounce)"
    # Fora do .is-rolling, a .ss-odo-reel não tem filtro nem sombra.
    assert_no_match(/filter|text-shadow|animation/, regra(".ss-odo-reel"))
    # Desfoque só vertical: nada de filter: blur() no odômetro.
    assert_no_match(/\.ss-odo[^{]*\{[^}]*filter:\s*blur/, CSS)
  end

  test "keyframes: 0 no começo e no fim, pico no meio, só deslocamento vertical, cor do texto e σ de .05em (rastro até 2σ = .1em)" do
    k = keyframes("ss-odo-blur")
    assert_match(/0%, 100% \{ text-shadow: none; \}/, k)
    assert_match(/40% \{ text-shadow:/, k)
    sombras = k.scan(/(-?[\d.]+)(em)? (-?[\d.]+)em ([\d.]+)(em)? color-mix\(in srgb, currentColor/)
    assert_operator sombras.size, :>=, 8
    sombras.each do |x, _, y, _, _|
      assert_equal 0.0, x.to_f, "deslocamento horizontal tem de ser 0"
      assert_operator y.to_f.abs, :<=, 0.1
    end
    refute_match(/#[0-9a-f]{3,8}|rgb\(/i, k, "sem cor fixa")
  end

  test "prefers-reduced-motion zera transição, animação, filtro e sombra da .ss-odo-reel" do
    bloco = CSS[/@media \(prefers-reduced-motion: reduce\) \{(.*?)\n\}/m, 1].to_s
    assert_match(/\.ss-odo-reel,[^{]*\{ transition: none !important; animation: none !important; \}/, bloco)
    assert_includes bloco, ".ss-odo-reel { filter: none !important; text-shadow: none !important; }"
  end

  test "o controller marca .is-moving só onde o dígito muda e tira ao assentar" do
    assert_includes JS, 'if (animate && start !== end) col.classList.add("is-moving")'
    assert_includes JS, 'col.classList.remove("is-new", "is-moving")'
  end

  test "a API do Ss::OdometerComponent não muda: renderiza como antes, sem .is-moving parado" do
    html = render_inline(Ss::OdometerComponent.new(text: "R$ 1.248,00"))
    refute html.at_css(".ss-odo.is-rolling")
    refute html.at_css(".is-moving")
    assert_equal 6, html.css(".ss-odo-col").size
  end
end
