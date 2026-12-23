require "test_helper"

# v1.91.0 · o carrossel com profundidade, Ss::SnapCarouselComponent(depth: true) ↔ SsSnapCarousel(depth: true): o item
# do centro à frente e os vizinhos (até 2 de cada lado) menores, desfocados e por trás. Confere a classe, o HTML padrão
# inalterado, o CSS (por --d/--dx, z-index, sem cor literal, Reduzir movimento por [data-current]), o controller (que
# publica --dx só no modo profundidade), o catálogo e a versão. Origem: minhasuite/issues#342.
class V1910WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui/v19_paridade_web.css").read
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers/ss_carousel_controller.js").read

  def carrossel(**opts)
    render_inline(Ss::SnapCarouselComponent.new(label: "Cartões", initial: 1, **opts)) do |c|
      %w[Halo Órbita Maré Flor].each { |n| c.with_slide { n } }
    end
  end

  test "versão 1.108.0; seção no README, linha em Versões, catálogo e doc de paridade" do
    assert_equal "1.108.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.91.0: carrossel com profundidade"
    assert_includes readme, "- `v1.91.0` ("
    assert_includes readme, "ref: v1.108.0"
    assert_operator readme.index("## v1.91.0"), :<, readme.index("## v1.90.0")
    assert_includes REPO.join("paridade.yml").read, "v1.91.0:"
    assert_includes REPO.join("docs/v19/paridade_web.md").read, "depth:"
    cat = REPO.join("rails/catalogo/index.html").read[/<section data-comp="ss-carousel".*?\n<\/section>/m]
    assert_includes cat, %(data-estado="profundidade")
    assert_includes cat, %(class="ss-carousel ss-carousel--depth")
    %w[Halo Órbita Maré Flor].each { |n| assert_includes cat, "<strong style=\"font-size:1.25rem\">#{n}</strong>" }
    assert_includes REPO.join("rails/sample/app/views/vitrine/pecas_v190_paridade.html.erb").read, "depth: true"
  end

  test "depth: true põe .ss-carousel--depth na section e mantém setas, bolinhas e rótulos" do
    carrossel(depth: true)
    assert_selector "section.ss-carousel.ss-carousel--depth[aria-roledescription=carrossel][aria-label='Cartões'][data-controller='ss-carousel']"
    assert_selector ".ss-carousel-slide[role=group]", count: 4
    assert_selector ".ss-carousel-slide[aria-label='Item 2 de 4'][data-current]", text: "Órbita"
    assert_selector ".ss-carousel-dots i", count: 4
    assert_selector "button.ss-carousel-arrow[aria-label=Anterior][data-action='ss-carousel#prev']"
    assert_selector "button.ss-carousel-arrow[aria-label=Próximo][data-action='ss-carousel#next']"
    assert_selector ".ss-carousel-track[data-action~='keydown->ss-carousel#key']"
  end

  test "sem depth o HTML é o de antes" do
    padrao = carrossel.to_html
    assert_equal padrao, carrossel(depth: false).to_html
    assert_no_selector ".ss-carousel--depth"
    assert_selector "section[class='ss-carousel']"
    refute_includes padrao, "--dx"
  end

  test "CSS: escala, desfoque, opacidade, z-index e sobreposição por --d/--dx, sem cor literal" do
    slide = CSS[/  \.ss-carousel--depth \.ss-carousel-slide \{(.*?)\n  \}/m, 1]
    filho = CSS[/  \.ss-carousel--depth \.ss-carousel-slide > \* \{(.*?)\n  \}/m, 1]
    assert slide && filho, "blocos do modo profundidade"
    # O slide fica parado (o scroll-snap mede por ele) e só leva a ordem; quem anda e desfoca é o filho.
    assert_includes slide, "--a: max(var(--dx), calc(-1 * var(--dx)))"
    assert_includes slide, "z-index: var(--z); transform: none; opacity: 1;"
    assert_includes slide, "--ss-carousel-blur: 6px"
    assert_includes filho, "translateX(calc((var(--shift) - var(--dx)) * (100% + 12px)))"
    assert_includes filho, "scale(calc(1 - .18 * var(--near) - .14 * var(--far)))"
    assert_includes filho, "filter: blur(calc(var(--ss-carousel-blur) * var(--near)))"
    assert_includes filho, "opacity: calc(1 - .24 * clamp(0, calc(var(--a) - .5), .5) - .38 * var(--far))"
    assert_includes CSS, ".ss-carousel--depth .ss-carousel-slide[data-sharp] > * { filter: none; }"
    assert_includes CSS, ".ss-carousel--depth .ss-carousel-slide[data-far] { visibility: hidden; }"
    # O primeiro e o último chegam ao meio: espaçadores em % da faixa no lugar do padding.
    assert_includes CSS, ".ss-carousel--depth .ss-carousel-track { padding-inline: 0; }"
    assert_includes CSS, 'content: ""; flex: 0 0 calc((100% - var(--ss-carousel-peek)) / 2); }'
    regras = CSS.lines.grep(/ss-carousel--depth/).join + slide + filho
    assert_no_match(/#[0-9a-f]{3,8}\b|rgba?\(|hsla?\(/i, regras.gsub(%r{/\*.*?\*/}m, ""))
    # O modo padrão segue igual; a faixa passa a ser o offsetParent dos itens (o controller mede por ela).
    assert_includes CSS, "transform: scale(calc(1 - .1 * var(--d))); opacity: calc(1 - .35 * var(--d));"
    assert_match(/\.ss-carousel-track \{ position: relative;/, CSS)
  end

  test "CSS: Reduzir movimento mostra o estado final por [data-current], sem transição; o padrão segue sem encolher" do
    reduced = CSS[/@media \(prefers-reduced-motion: reduce\) \{(.*?)\n\}/m, 1]
    assert_includes reduced, ".ss-carousel-slide { transform: none; opacity: 1; }"
    assert_includes reduced, ".ss-carousel--depth .ss-carousel-slide > * { transition: none; }"
    assert_includes reduced, ".ss-carousel--depth .ss-carousel-slide[data-current] { visibility: visible; z-index: 3; }"
    assert_includes reduced, ".ss-carousel--depth .ss-carousel-slide[data-current] > * { transform: none; filter: none; opacity: 1; }"
    assert_includes reduced, ".ss-carousel--depth [data-current] + .ss-carousel-slide > * { transform: translateX(calc(-.5 * (100% + 12px))) scale(.82); opacity: .88; }"
    assert_includes reduced, ".ss-carousel--depth .ss-carousel-slide:has(+ [data-current]) > * { transform: translateX(calc(.5 * (100% + 12px))) scale(.82); opacity: .88; }"
    assert_includes reduced, "filter: blur(var(--ss-carousel-blur))"
  end

  test "controller: publica --dx, --z, data-far e data-sharp só no modo profundidade, sem mudar o --d" do
    assert_includes JS, %(const depth = this.element.classList.contains("ss-carousel--depth"))
    assert_includes JS, %(s.style.setProperty("--d", Math.min(1, d).toFixed(3)))
    corpo = JS[/if \(depth\) \{(.*?)\n      \}/m, 1]
    assert_includes corpo, %(s.style.setProperty("--dx", Math.max(-3, Math.min(3, dx)).toFixed(3)))
    assert_includes corpo, 's.style.setProperty("--z", String(100 - Math.round(Math.min(d, 9) * 10)))'
    assert_includes corpo, %(s.toggleAttribute("data-far", d >= 2.5))
    assert_includes corpo, %(s.toggleAttribute("data-sharp", d < 0.02))
    assert_includes JS, %(this.dispatch("change", { detail: { index: best }, prefix: "ss-carousel" }))
  end
end
