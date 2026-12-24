require "test_helper"

# v1.89.1 · levantar e assentar da lista de arrastar (Ss::SortableListComponent, ss-sortable), igual ao
# SsReorderableList: escala 1.02 e sombra grande na cor da marca, sem transição de translate durante o arrasto,
# assentar pela transição do item ao soltar e nada de escala nem deslize com reduzir movimento.
# Origem: minhasuite/issues#337.
class V1891WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui/v10_2_web.css")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers/ss_sortable_controller.js")

  def regra(css, seletor)
    css[/^\s*#{Regexp.escape(seletor)} \{([^}]*)\}/m, 1].to_s
  end

  test "versão 1.116.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.118.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.89.1: levantar e assentar da lista de arrastar"
    assert_includes readme, "- `v1.89.1` ("
    assert_includes REPO.join("paridade.yml").read, "v1.89.1: sem par novo"
    assert_includes REPO.join("rails/catalogo/index.html").read, "Assentar: ao soltar ou cancelar"
  end

  test "levantado: escala 1.02, sombra só com --accent e sem transição de translate" do
    css = CSS.read.gsub(%r{/\*.*?\*/}m, "")
    drag = regra(css, ".ss-sortable-item.is-dragging")
    assert_match(/scale: 1\.02;/, drag)
    assert_match(/box-shadow: [^;]*color-mix\(in srgb, var\(--accent\)/, drag)
    assert_empty drag.scan(/#[0-9a-f]{3,8}\b|rgba?\(|hsla?\(/i)
    transicao = drag[/transition:([^;]*);/, 1]
    assert transicao, "o .is-dragging define a própria transição"
    refute_match(/translate/, transicao)
    assert_match(/scale var\(--ss-dur-short\)/, transicao)
    item = regra(css, ".ss-sortable-item")
    assert_match(/translate var\(--ss-dur-medium\) var\(--ss-bounce\)/, item, "assenta com a mola")
    assert_match(/scale var\(--ss-dur-short\)/, item)
  end

  test "reduzir movimento: sem escala e sem transição no item levantado" do
    css = CSS.read
    bloco = css[/@media \(prefers-reduced-motion: reduce\) \{(.*?)\n\}/m, 1]
    assert_match(/\.ss-sortable-item\.is-dragging \{ scale: none; transition: none; \}/, bloco)
  end

  test "soltar assenta pela transição (is-settling) e o evento sai só depois de soltar" do
    js = JS.read
    assert_match(/settle\(li\) \{/, js)
    assert_match(/classList\.add\("is-settling"\)/, js)
    assert_match(/!this\.reduce/, js[/settle\(li\) \{.*?\n  \}/m])
    assert_match(/this\.settle\(d\.li\)\n    this\.drag = null\n    if \(commit && this\.ids\.join\(\) !== d\.start\) this\.changed\(d\.li\)/, js)
  end
end
