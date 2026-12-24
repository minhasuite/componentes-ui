require "test_helper"

# v1.41.0 · blocos de painel por frame: Ss::SkeletonComponent(frame:) com target/class/data/loading, a falha com
# "Tentar de novo" no ss-skeleton, os esqueletos :chart e :kpis e o .ss-frame-busy. Origem: minhasuite/issues#204.
class V1410WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")

  test "versão 1.114.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.114.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.41.0: blocos de painel por frame com esqueleto e \"Tentar de novo\""
    assert_includes readme, "- `v1.41.0` ("
    assert_includes REPO.join("paridade.yml").read, "v1.41.0"
    catalogo = REPO.join("rails/catalogo/index.html").read
    %w[grafico kpis falha ocupado].each { |e| assert_includes catalogo, %(data-estado="#{e}" data-titulo=) }
    assert_includes catalogo, "ss-note ss-frame-failed"
  end

  test "frame com target _top, classe da grade e o ss-skeleton com os textos da falha" do
    render_inline Ss::SkeletonComponent.new(shape: :card, frame: { id: "dash-vendas", src: "/painel/parte/vendas", target: "_top", class: "block mt-8" })
    assert_selector "turbo-frame#dash-vendas[src='/painel/parte/vendas'][loading=lazy][target=_top].block.mt-8[data-controller=ss-skeleton]"
    assert_selector "turbo-frame[data-ss-skeleton-failed-value='Não deu para carregar este bloco.'][data-ss-skeleton-retry-value='Tentar de novo']"
    assert_selector "turbo-frame > .ss-skel.is-card[role=status][aria-busy=true]"
  end

  test "frame sem target continua como antes; data soma o controller; loading nil carrega na hora" do
    render_inline Ss::SkeletonComponent.new(frame: { id: "a", src: "/a" })
    assert_selector "turbo-frame#a[loading=lazy][data-controller=ss-skeleton]"
    assert_no_selector "turbo-frame[target]"

    render_inline Ss::SkeletonComponent.new(shape: :list, frame: { id: "panel", src: "/p", loading: nil, class: "block ss-frame-busy",
                                                                   data: { controller: "outro", canvas_target: "panel", action: "turbo:frame-load->canvas#panelLoaded" } })
    assert_selector "turbo-frame#panel.ss-frame-busy[data-controller='ss-skeleton outro'][data-canvas-target=panel][data-action='turbo:frame-load->canvas#panelLoaded']"
    assert_no_selector "turbo-frame[loading]"
  end

  test "frame com bloco: vários esqueletos na grade do conteúdo, num .ss-skel-group" do
    render_inline(Ss::SkeletonComponent.new(css: "grid gap-4 lg:grid-cols-3", frame: { id: "g", src: "/g", target: "_top" })) do
      "<div class='ss-skel is-chart lg:col-span-2'></div><div class='ss-skel is-card'></div>".html_safe
    end
    assert_selector "turbo-frame#g[target=_top] > .ss-skel-group.grid.lg\\:grid-cols-3[role=status][aria-busy=true] > .ss-skel", count: 2
    assert_includes JS.join("ss_skeleton_controller.js").read, ":scope > :is(.ss-skel, .ss-skel-group)"
  end

  test "textos da falha no idioma da página" do
    I18n.with_locale(:en) { render_inline Ss::SkeletonComponent.new(frame: { id: "x", src: "/x" }) }
    assert_selector "turbo-frame[data-ss-skeleton-failed-value=\"Couldn't load this section.\"][data-ss-skeleton-retry-value='Try again']"
    %w[pt-BR en es].each do |l|
      assert I18n.exists?("componentes_ui.common.load_failed", l.to_sym), "common.load_failed em #{l}"
    end
  end

  test "esqueleto :chart (barras na altura pedida) e :kpis (cartões lado a lado)" do
    render_inline Ss::SkeletonComponent.new(shape: :chart, height: 160, css: "min-h-[300px]")
    assert_selector ".ss-skel.is-chart.min-h-\\[300px\\][style='--h:160px'] .ss-skel-bars i", count: 12
    render_inline Ss::SkeletonComponent.new(shape: :kpis, cols: 2)
    assert_selector ".ss-skel.is-kpis[style='--cols:2'] .ss-skel-kpi", count: 2
    render_inline Ss::SkeletonComponent.new(shape: :kpis)
    assert_selector ".ss-skel-kpi", count: 3
  end

  test "controller ss-skeleton trata a falha do frame com a nota e o Tentar de novo" do
    js = JS.join("ss_skeleton_controller.js").read
    ["turbo:frame-missing", "turbo:fetch-request-error", "turbo:before-fetch-response", "res.succeeded", "event.preventDefault()", "ss-note ss-frame-failed", "this.failedValue",
     "this.retryValue", "this.element.reload()", "this.skeleton.cloneNode(true)", "turbo:before-frame-render"].each { |k| assert_includes js, k }
  end

  test "CSS: barras, KPIs, nota de falha e frame ocupado, importado no engine" do
    css = CSS.join("v1410_frames_web.css").read
    [".ss-skel.is-chart", ".ss-skel-bars", ".ss-skel.is-kpis", ".ss-skel-kpi", ".ss-note.ss-frame-failed",
     "turbo-frame.ss-frame-busy[busy] > :not(.ss-skel, .ss-skel-group)", "pointer-events: none", "prefers-reduced-motion"].each { |k| assert_includes css, k }
    assert_includes CSS.join("engine.css").read, '@import "./v1410_frames_web.css";'
  end
end
