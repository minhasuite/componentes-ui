require "test_helper"

# v1.85.0 · arrastar a linha para a esquerda e mostrar as ações (minhasuite/issues#340): o swipe: true do
# Ss::RowActionsComponent com o Stimulus ss-row-swipe, par do SsSwipeAction(endActions:). O comportamento roda no
# navegador pelo rails/sample/test/js/ss_row_swipe_check.mjs.
class V1850WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")

  test "versão 1.113.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.113.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.85.0: arrastar a linha e mostrar as ações"
    assert_includes readme, "- `v1.85.0` ("
    assert_includes readme, "ref: v1.113.0"
    par = REPO.join("paridade.yml").read
    assert_includes par, 'SsSwipeAction: ["Ss::RowActionsComponent", "js:ss-row-swipe"]'
    assert_includes par, "v1.85.0: SsSwipeAction sai de so_app"
    cat = REPO.join("rails/catalogo/index.html").read
    assert_includes cat, 'data-estado="v1850-repouso"'
    assert_includes cat, 'data-estado="v1850-aberta"'
  end

  test "sem swipe: o HTML é o mesmo de antes (texto e ícones)" do
    html = render_inline(Ss::RowActionsComponent.new(edit: "/c/1/edit", destroy: "/c/1", confirm: "Remover a conta?")).to_html
    assert_equal '<div class="ss-row-actions is-reveal"><a class="ss-btn ss-btn-ghost ss-btn-sm" data-turbo-frame="modal" href="/c/1/edit">Editar</a>' \
                 '<form class="ss-row-actions-form" data-turbo-confirm="Remover a conta?" data-turbo-confirm-tone="danger" method="post" action="/c/1">' \
                 '<input type="hidden" name="_method" value="delete"><button class="ss-btn ss-btn-danger ss-btn-sm" type="submit">Remover</button></form></div>',
                 html.gsub(/<input type="hidden" name="authenticity_token"[^>]*>/, "")
    icons = render_inline(Ss::RowActionsComponent.new(edit: "/e", destroy: "/d", icons: true, reveal: false)).to_html
    refute_includes icons, "ss-row-swipe"
    refute_includes icons, "data-controller"
    assert_equal 2, Nokogiri::HTML.fragment(icons).css("svg").size
  end

  test "swipe: true: controller, classe is-swipe, ícone e rótulo do modo e o confirm de sempre" do
    render_inline(Ss::RowActionsComponent.new(edit: "/e", destroy: "/d", confirm: "Apagar?", destroy_label: "Apagar", swipe: true))
    assert_selector ".ss-row-actions.is-reveal.is-swipe[data-controller='ss-row-swipe']"
    assert_selector ".ss-row-actions > a.ss-btn[href='/e'] svg.ss-row-swipe-icon[data-icon=pencil][aria-hidden=true]"
    assert_selector ".ss-row-actions > a.ss-btn[href='/e']", text: "Editar"
    assert_selector "form.ss-row-actions-form[data-turbo-confirm='Apagar?'] button.ss-btn-danger svg.ss-row-swipe-icon[data-icon=trash]"
    assert_selector "form.ss-row-actions-form button.ss-btn-danger", text: "Apagar"

    render_inline(Ss::RowActionsComponent.new(edit: "/e", destroy: "/d", icons: true, swipe: true))
    assert_selector "a.ss-icon-btn[aria-label=Editar] span.ss-row-swipe-label[aria-hidden=true]", text: "Editar"
    assert_selector "button.ss-icon-btn.is-danger[aria-label=Remover] span.ss-row-swipe-label", text: "Remover"

    render_inline(Ss::RowActionsComponent.new(destroy: "/d", swipe: true, data: { x: 1 }, css: "extra"))
    assert_selector ".ss-row-actions.is-swipe.extra[data-controller='ss-row-swipe'][data-x='1']"
  end

  test "CSS: só no toque, mouse de antes, cores do tema, pan-y e menos movimento" do
    engine = CSS.join("engine.css").read
    assert_includes engine, '@import "./v1850_row_swipe_web.css";'
    css = CSS.join("v1850_row_swipe_web.css").read
    assert_includes css, "@media (hover: none), (pointer: coarse)"
    assert_includes css, "touch-action: pan-y"
    assert_includes css, "background: var(--accent-solid); color: #fff;"
    assert_includes css, ":is(.ss-btn-danger, .is-danger) { background: var(--danger); color: var(--surface); }"
    assert_includes css, ":has(.ss-row-actions.is-swipe :focus-visible)"
    assert_match(/prefers-reduced-motion: reduce\)\s*\{\s*\[data-ss-swipe-row\], \[data-ss-swipe-row\] \.ss-row-actions\.is-swipe \{ transition: none; \}/m, css)
    refute_match(/#[0-9a-f]{3,8}\b/i, css.gsub(%r{/\*.*?\*/}m, "").gsub("#fff", ""))
    # A regra do mouse continua a mesma.
    v18 = CSS.join("v18_web.css").read
    assert_includes v18, "@media (hover: hover) and (pointer: fine) {\n    :where(tr, li, .ss-item, .ss-row, .ss-card, [data-ss-row]):not(:hover, :focus-within)"
  end

  test "JS: toque só, tr ignorado, metade abre, uma aberta por página e Reduzir movimento" do
    js = JS.join("ss_row_swipe_controller.js").read
    assert_includes js, 'const TOUCH = "(hover: none), (pointer: coarse)"'
    # v1.104.0: tr fora da tabela em cartão (.ss-dt sem .is-scroll) continua sem o gesto.
    assert_includes js, 'if (!dt || dt.classList.contains("is-scroll")) return'
    assert_includes js, 'const ROW = "li, .ss-item, .ss-row, .ss-card, [data-ss-row]"'
    assert_includes js, "-this.raw >= this.openWidth / 2"
    assert_includes js, "let openOne = null"
    assert_includes js, 'const REDUCE = "(prefers-reduced-motion: reduce)"'
    assert_includes js, 'e.pointerType === "mouse"'
  end

  test "comportamento no navegador (Playwright e Stimulus) quando há os pacotes" do
    node = ENV.fetch("PATH", "").split(":").map { File.join(_1, "node") }.find { File.executable?(_1) }
    skip "sem node no PATH: rode rails/sample/test/js/ss_row_swipe_check.mjs à mão (comando no arquivo)" unless node
    probe = "for (const m of ['playwright', '@hotwired/stimulus/package.json']) require.resolve(m)"
    found = system(node, "-e", probe, out: File::NULL, err: File::NULL)
    skip "sem playwright/@hotwired: rode rails/sample/test/js/ss_row_swipe_check.mjs à mão (comando no arquivo)" unless found

    out = IO.popen([node, Rails.root.join("test/js/ss_row_swipe_check.mjs").to_s], err: %i[child out], &:read)
    assert $?.success?, out
  end
end
