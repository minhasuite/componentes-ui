require "test_helper"

# v1.99.0 · o menu e o balão nascem do botão (minhasuite/issues#350), par do SsOverflowMenu e do SsPopover. O markup do
# .ss-menu (details/summary) e do .ss-popover não muda: a entrada e a saída são do CSS (v1990_menu_nasce_web.css e
# v09_feedback.css) e a origem exata vem do ss-menu e do ss-popover. Reduzir movimento pela regra geral do engine.css.
class V1990WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  TW = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")

  def sem_comentarios(css) = css.gsub(%r{/\*.*?\*/}m, "")

  test "versão 1.112.0; seção no README, linha em Versões, catálogo e CSS importado" do
    assert_equal "1.112.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.112.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.99.0: menu e balão que nascem do botão"
    assert_includes readme, "- `v1.99.0` ("
    assert_includes readme, "ref: v1.112.0"
    assert_operator readme.index("## v1.99.0"), :<, readme.index("## v1.97.0")
    cat = REPO.join("rails/catalogo/index.html").read
    %w[v199-video-mais v199-video-novo v199-nascendo v199-bottom-start v199-top-start].each { |e| assert_includes cat, %(data-estado="#{e}") }
    %w[Renomear Duplicar Mover\ para… Apagar].each { |t| assert_includes cat, t }
    assert_includes cat, %(class="is-danger">)
    assert_includes TW.join("engine.css").read, %(@import "./v1990_menu_nasce_web.css";)
  end

  test "Ss::MenuButtonComponent: o mesmo details.ss-menu com o controller ss-menu e os alvos" do
    render_inline(Ss::MenuButtonComponent.new(label: "Novo", icon: "plus", align: :end, items: [
                                                { label: "Cliente", href: "/c" }, { label: "Fornecedor", href: "/f" }
                                              ]))
    assert_selector "details.ss-menu.ss-menu-button.is-end[data-controller=ss-menu]"
    assert_selector "details[data-action='toggle->ss-menu#toggled focusout->ss-menu#left']"
    assert_selector "details > summary.ss-menu-btn[data-ss-menu-target=trigger]"
    assert_selector "details > div[data-ss-menu-target=panel][data-action='click->ss-menu#chosen'] > a", count: 2, visible: :all
    assert_no_selector "details[open]"
  end

  test "componentes da gem com .ss-menu seguem details > summary + div, sem atributo novo" do
    render_inline(Ss::StatusTabCardComponent.new(status: "Concluída", title: "Aula 3")) { "<a href='#'>Renomear</a>".html_safe }
    assert_selector "details.ss-menu > summary[aria-label] + div > a", text: "Renomear", visible: :all
    assert_no_selector "details.ss-menu[data-controller]"
  end

  test "Ss::PopoverComponent: botão e painel com os alvos e o toggle do ss-popover, nos três lugares" do
    { bottom_start: "bottom-start", bottom_end: "bottom-end", top_start: "top-start" }.each do |placement, attr|
      render_inline(Ss::PopoverComponent.new(label: "Mais", title: "Vídeo", placement:, id: "p-#{attr}")) { "Texto" }
      assert_selector "span.ss-popover-host[data-controller=ss-popover] > button[popovertarget='p-#{attr}'][data-ss-popover-target=trigger]"
      assert_selector "div#p-#{attr}.ss-popover[popover=auto][data-placement=#{attr}][data-ss-popover-target=panel][data-action='toggle->ss-popover#place']"
    end
  end

  test "CSS: o .ss-menu nasce do summary e fecha animando pelo ::details-content; sem markup novo" do
    css = sem_comentarios(TW.join("v1990_menu_nasce_web.css").read)
    assert_includes css, "details.ss-menu > :not(summary)"
    assert_match(/transform-origin: var\(--ss-menu-ox, calc\(var\(--ss-menu-cx\) - var\(--ss-menu-dx, 0px\)\)\) var\(--ss-menu-oy/, css)
    assert_match(/details\.ss-menu > :not\(summary\) \{[^}]*opacity: 0; scale: \.2/m, css)
    assert_match(/details\.ss-menu\[open\] > :not\(summary\) \{[^}]*transition: none;[^}]*animation: ss-menu-in/m, css)
    assert_match(/details\.ss-menu::details-content \{ transition: content-visibility [^;]*allow-discrete; \}/, css)
    assert_includes css, "@keyframes ss-menu-in { from { scale: .2; } }"
    # O lado do painel (esquerda no .ss-fb-add e no .ss-menu-btn sem .is-end) vira o --ss-menu-start, sem transform-origin fixo.
    assert_includes TW.join("v09_dados.css").read, ".ss-menu.ss-fb-add > div { left: 0; right: auto; --ss-menu-start: 1;"
    v101 = TW.join("v10_1_web.css").read
    assert_includes v101, ".ss-menu > summary.ss-menu-btn + * { left: 0; right: auto; --ss-menu-start: 1; }"
    assert_includes v101, ".ss-menu.is-end > summary.ss-menu-btn + * { left: auto; right: 0; --ss-menu-start: 0; }"
  end

  test "CSS: o .ss-popover nasce do ponto do botão com escala .2 e fade, e a saída anima" do
    css = TW.join("v09_feedback.css").read
    assert_includes css, "transform-origin: var(--ss-pop-ox, var(--ss-pop-ox0)) var(--ss-pop-oy, var(--ss-pop-oy0)); opacity: 0; scale: .2;"
    assert_includes css, %(.ss-popover[data-placement="top-start"] { --ss-pop-oy0: calc(100% + 8px + var(--ss-control-h) / 2); })
    assert_includes css, "@starting-style { .ss-popover:popover-open { opacity: 0; scale: .2; } }"
    assert_match(/\.ss-popover \{ --ss-pop-ox0[^}]*display var\(--ss-dur-short\) allow-discrete/m, css)
  end

  test "Reduzir movimento: a regra geral tira animação e transição (abre e fecha direto)" do
    assert_match(/@media \(prefers-reduced-motion: reduce\) \{\s*\*, \*::before, \*::after \{ transition: none !important; animation: none !important; \}/,
                 TW.join("engine.css").read)
    # O ::details-content não casa com o `*` da regra geral: a transição dele sai à parte.
    assert_match(/@media \(prefers-reduced-motion: reduce\) \{\s*details\.ss-menu::details-content \{ transition: none; \}/,
                 TW.join("v1990_menu_nasce_web.css").read)
  end

  test "JS: ss-popover mede a origem nos dois modos; ss-menu mede a origem e fecha só tirando o open" do
    pop = JS.join("ss_popover_controller.js").read
    assert_includes pop, %q{addEventListener("beforetoggle"}
    assert_includes pop, "--ss-pop-ox"
    assert_includes pop, "--ss-pop-oy"
    assert_includes pop, "measure(r)"
    assert_no_match(/transformOrigin =/, pop)
    assert_includes pop, %q{(panel.dataset.placement || "").startsWith("top") ? cabeEmCima || !cabeEmbaixo}
    menu = JS.join("ss_menu_controller.js").read
    assert_includes menu, "--ss-menu-ox"
    assert_includes menu, "--ss-menu-oy"
    assert_includes menu, "this.element.open = false"
    assert_no_match(/animationend|transitionend|setTimeout/, menu.gsub(%r{^\s*//.*$}, ""))
  end
end
