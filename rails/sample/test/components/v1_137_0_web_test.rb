require "test_helper"

# v1.137.0 · hierarquia da tela inicial no web (ui-design 4b, minhasuite/minhas-vendas#199): Ss::HeroSlotComponent/
# ss_hero_attrs (par do SsHeroSlot) e o respiro do botão encaixado de 1280 px em diante. A linha de avisos é o
# Ss::AttentionLineComponent da v1.136.0 (v1_136_0_web_test.rb).
class V11370WebTest < ComponentTest
  ROOT = Pathname(ComponentesUi::Engine.root)
  REPO = ROOT.join("..")
  CSS = ROOT.join("app/assets/tailwind/componentes_ui/v11370_hero_dock_web.css").read

  test "versão 1.137.0; seção no README, linha em Versões, paridade, doc, catálogo e CSS" do
    assert_equal "1.138.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.138.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.137.0: a marca do herói no web"
    assert_includes readme, "- `v1.137.0` ("
    assert_includes readme, "ref: v1.138.0"
    assert_operator readme.index("## v1.137.0"), :<, readme.index("## v1.136.0")
    paridade = YAML.load_file(REPO.join("paridade.yml"))
    assert_equal ["Ss::HeroSlotComponent", "helper:ss_hero_attrs"], paridade["pares"]["SsHeroSlot"]
    refute paridade["so_app"].key?("SsHeroSlot")
    assert_includes REPO.join("docs/v19/paridade_web.md").read, "`Ss::HeroSlotComponent(tag:)` ou `**ss_hero_attrs` (v1.137.0)"
    cat = REPO.join("rails/catalogo/index.html").read
    assert cat[/<section data-comp="ss-hero-slot".*?\n<\/section>/m], "seção ss-hero-slot no catálogo"
    assert_includes ROOT.join("app/assets/tailwind/componentes_ui/engine.css").read, '@import "./v11370_hero_dock_web.css";'
  end

  test "a marca do herói: wrapper sem efeito visual e o helper que mescla o data" do
    render_inline(Ss::HeroSlotComponent.new(tag: :section, id: "heroi")) { "R$ 10,00" }
    assert_selector "section#heroi.ss-hero-slot[data-ss-hero]", text: "R$ 10,00"
    render_inline(Ss::HeroSlotComponent.new(tag: :script)) { "x" }
    assert_selector "div.ss-hero-slot[data-ss-hero]"
    helper = Class.new { include ComponentesUi::Helpers }.new
    assert_equal({ class: "grid", data: { foo: 1, ss_hero: "" } }, helper.ss_hero_attrs(class: "grid", data: { foo: 1 }))
  end

  test "CSS: sem cor literal e o respiro do botão encaixado em toda largura" do
    assert_match(/\.ss-hero-slot \{ display: contents; \}/, CSS)
    refute_match(/#[0-9a-fA-F]{3,8}\b/, CSS.gsub(%r{/\*.*?\*/}m, ""), "sem cor literal")
    regra = CSS[/body:has\(\.ss-fab\.is-docked:not\(\.is-static\)\) \.ss-shell-main \{[^}]*\}/m]
    assert regra, "respiro do botão encaixado"
    assert_includes regra, "calc(max(1rem, env(safe-area-inset-bottom)) + var(--ss-control-h) + 2rem)"
    refute_match(/@media[^{]*\{\s*body:has\(\.ss-fab\.is-docked/, CSS, "vale em toda largura")
  end
end
