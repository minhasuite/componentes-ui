require "test_helper"

# v1.42.0 · card apagado por token, sem opacidade (.ss-card.is-dimmed ↔ SsCard(dimmed:)). Origem: minhasuite/issues#211.
class V1420WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")

  def regra(css, seletor)
    css[/#{Regexp.escape(seletor)}\s*\{([^}]*)\}/m, 1]
  end

  test "versão 1.103.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.103.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.42.0: card apagado por token, sem opacidade"
    assert_includes readme, "- `v1.42.0` ("
    assert_includes REPO.join("paridade.yml").read, "v1.42.0: sem par novo, só o dimmed: do SsCard"
    catalogo = REPO.join("rails/catalogo/index.html").read
    assert_includes catalogo, %(data-estado="apagado" data-titulo=)
    assert_includes catalogo, %(class="ss-card ss-card-pad is-dimmed")
  end

  test "CSS: card apagado só por token, sem opacity nem filter, importado no engine" do
    css = CSS.join("v1420_card_apagado_web.css").read
    corpo = regra(css, ".ss-card.is-dimmed:not(.ss-photo)")
    assert corpo, "regra .ss-card.is-dimmed:not(.ss-photo)"
    ["background: var(--page)", "border-color: var(--line)", "box-shadow: none", "color: var(--ink-2)",
     "--ink: var(--ink-2)", "--color-ink: var(--ink-2)"].each { |k| assert_includes corpo, k }
    codigo = css.gsub(%r{/\*.*?\*/}m, "")
    refute_match(/opacity|filter/, codigo, "o card apagado não usa opacity nem filter")
    assert_includes CSS.join("engine.css").read, '@import "./v1420_card_apagado_web.css";'
    assert_operator CSS.join("engine.css").read.index("v1420_card_apagado_web.css"), :>, CSS.join("engine.css").read.index("v1410_frames_web.css")
  end

  test "card de foto e linhas apagadas continuam como estavam" do
    assert_includes CSS.join("v13_web.css").read, ".ss-photo.is-dimmed img { filter: grayscale(.85) brightness(.6); }"
    v20 = CSS.join("v20_web.css").read
    assert_includes v20, ":is(.ss-item, .ss-sortable-item, .ss-kanban-card, .ss-row, [data-ss-row]).is-dimmed,"
    assert_includes v20, ".ss-table tr.is-dimmed > :is(td, th) { opacity: .5; }"
    refute_match(/\.ss-card\.is-dimmed/, v20)
  end

  test "texto do card apagado ≥ 4,5:1 contra o --page no claro, escuro e OLED" do
    engine = CSS.join("engine.css").read
    claro = engine[/^:root \{.*?\n\}/m] || engine
    tok = lambda do |bloco, nome|
      hex = bloco[/#{Regexp.escape(nome)}:\s*#(\h{6}|\h{3})\b/, 1]
      hex && "#" + (hex.size == 3 ? hex.chars.map { |c| c * 2 }.join : hex)
    end
    escuro = engine[/^\[data-theme="dark"\] \{.*?\n\}/m]
    oled = CSS.join("v09_fundacao.css").read[/:root\[data-theme="dark"\]\[data-oled\] \{.*?\}/m]
    temas = {
      "claro" => [tok.(claro, "--page"), tok.(claro, "--ink-2"), tok.(claro, "--muted")],
      "escuro" => [tok.(escuro, "--page"), tok.(escuro, "--ink-2"), tok.(escuro, "--muted")],
      "oled" => [tok.(oled, "--page"), tok.(escuro, "--ink-2"), tok.(escuro, "--muted")]
    }
    lum = lambda do |hex|
      r, g, b = hex.delete("#").scan(/../).map { |c| c.to_i(16) / 255.0 }.map { |c| c <= 0.03928 ? c / 12.92 : ((c + 0.055) / 1.055)**2.4 }
      0.2126 * r + 0.7152 * g + 0.0722 * b
    end
    razao = ->(a, b) { (([lum.(a), lum.(b)].max + 0.05) / ([lum.(a), lum.(b)].min + 0.05)) }
    temas.each do |nome, (fundo, ink2, muted)|
      assert fundo && ink2 && muted, "tokens do tema #{nome}"
      assert_operator razao.(fundo, ink2), :>=, 4.5, "#{nome}: --ink-2 sobre --page"
      assert_operator razao.(fundo, muted), :>=, 4.5, "#{nome}: --muted sobre --page"
    end
  end
end
