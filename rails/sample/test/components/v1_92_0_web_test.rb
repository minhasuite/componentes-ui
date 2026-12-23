require "test_helper"

# v1.92.0 · carregando que vira check (Ss::SuccessCheckComponent(loading:), par do SsSuccessCheck(loading:)): o arco
# gira no lugar do círculo, fecha de onde parou na conclusão (ação ss-success-check#done ou evento
# ss-success-check:done) e só então o ✓ se desenha; Reduzir movimento sem animar. O MorphButtonComponent passa do anel
# ao ✓ sem corte, com a mesma API. Origem: minhasuite/issues#341.
class V1920WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui/v1140_web.css")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")

  # O HTML da v1.91.0 (antes da mudança): sem loading: tem de sair igual.
  SVG = %(<svg class="ss-sc-svg" viewBox="0 0 52 52" aria-hidden="true" focusable="false"><circle class="ss-sc-circle" cx="26" cy="26" r="23" pathLength="1"/><path class="ss-sc-mark" d="M15.5 27.5l7 7L37 19" pathLength="1"/></svg>)
  ANTES = %(<span class="ss-success-check" role="img" aria-label="Concluído" data-controller="ss-success-check">#{SVG}</span>)
  ANTES_PAGO = %(<span class="ss-success-check" role="img" aria-label="Pago" style="--ss-sc-size:48px" data-controller="ss-success-check" data-ss-success-check-sound-value="true" data-ss-success-check-haptic-value="false">#{SVG}</span>)
  MORPH = %(<span class="ss-morph-wrap"><button type="submit" class="ss-morph" data-controller="ss-morph" data-state="idle" data-ss-morph-loading-value="Salvar: carregando" data-ss-morph-done-value="Salvar: concluído" data-ss-morph-failed-value="Salvar: falhou" data-ss-morph-label-value="Salvar" data-ss-morph-sound-value="true" data-action="click-&gt;ss-morph#click"><span class="ss-morph-idle"><svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" class="ss-icon is-free" data-icon="check" aria-hidden="true" focusable="false"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M5 13l4 4L19 7"/></svg><span class="ss-morph-text">Salvar</span></span><svg class="ss-morph-ring" viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="9" class="track" pathLength="100" /><circle cx="12" cy="12" r="9" class="bar" pathLength="100" /></svg><svg class="ss-sc-svg ss-morph-ok" viewBox="0 0 52 52" aria-hidden="true" focusable="false"><circle class="ss-sc-circle" cx="26" cy="26" r="23" pathLength="1"/><path class="ss-sc-mark" d="M15.5 27.5l7 7L37 19" pathLength="1"/></svg><svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" class="ss-icon is-free ss-morph-err" data-icon="x" aria-hidden="true" focusable="false"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12"/></svg><span class="ss-sr" role="status" data-ss-morph-target="status"></span></button></span>)

  def html(component)
    render_inline(component)
    rendered_content.to_s.gsub(/<!-- (BEGIN|END) [^>]*-->/, "")
  end

  def sem_comentarios(css) = css.gsub(%r{/\*.*?\*/}m, "")

  test "versão 1.109.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.109.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.92.0: carregando que vira check"
    assert_includes readme, "- `v1.92.0` ("
    assert_includes readme, "ref: v1.109.0"
    assert_includes readme, "ss-success-check:done"
    assert_includes REPO.join("paridade.yml").read, "v1.92.0: sem par novo"
    cat = REPO.join("rails/catalogo/index.html").read
    %w[carregando fechando concluido botao-fechando].each { |e| assert_includes cat, %(data-estado="#{e}") }
    assert_includes cat, "ss-success-check is-loading"
    vitrine = Rails.root.join("app/views/vitrine/pecas_v1140.html.erb").read
    assert_includes vitrine, "loading: true"
    assert_includes vitrine, "ss-success-check:done"
    assert_includes vitrine, ">Concluir<"
  end

  test "sem loading: o HTML é igual ao de antes (check e MorphButton)" do
    assert_equal ANTES, html(Ss::SuccessCheckComponent.new)
    assert_equal ANTES_PAGO, html(Ss::SuccessCheckComponent.new(size: 48, label: "Pago", sound: true, haptic: false))
    assert_equal MORPH, html(Ss::MorphButtonComponent.new(label: "Salvar", icon: "check", sound: true))
  end

  test "loading: aria-busy, rótulo de carregando, o controller sem tocar sozinho e o rótulo de concluído guardado" do
    render_inline(Ss::SuccessCheckComponent.new(loading: true, label: "Pago", sound: true))
    el = "span.ss-success-check.is-loading[role=img][aria-busy=true][aria-label=Carregando][data-controller=ss-success-check]"
    assert_selector "#{el}[data-ss-success-check-loading-value=true][data-ss-success-check-label-value=Pago][data-ss-success-check-sound-value=true]"
    assert_selector "#{el}[data-action*='ss-success-check:done->ss-success-check#done'][data-action*='ss-success-check:start->ss-success-check#start']"
    assert_selector ".ss-sc-svg circle.ss-sc-track + circle.ss-sc-circle + path.ss-sc-mark"
    refute_selector ".is-determinate"
    render_inline(Ss::SuccessCheckComponent.new(loading: true, progress: 1.4, size: "2.5rem"))
    assert_selector ".ss-success-check.is-loading.is-determinate[style='--ss-sc-size:2.5rem;--v:1.000'][data-ss-success-check-label-value=Concluído]"
  end

  test "loading: o texto de carregando em pt, en e es" do
    { "pt-BR": "Carregando", en: "Loading", es: "Cargando" }.each do |loc, txt|
      I18n.with_locale(loc) do
        render_inline(Ss::SuccessCheckComponent.new(loading: true))
        assert_selector "[aria-label='#{txt}'][data-ss-success-check-loading-label-value='#{txt}']"
      end
    end
  end

  test "controller: done congela pela Web Animations API, fecha e desenha; start volta; ssSuccess só na conclusão" do
    js = JS.join("ss_success_check_controller.js").read
    assert_includes js, "getAnimations"
    assert_includes js, "currentTime"
    assert_match(/connect\(\) \{\s*if \(this\.loadingValue\) return/, js, "com loading o IntersectionObserver não toca")
    done = js[/^  done\(\) \{.*?^  \}/m]
    assert done, "done()"
    assert_includes done, 'removeAttribute("aria-busy")'
    assert_includes done, 'setAttribute("aria-label", this.labelValue)'
    assert_equal 1, done.scan("ssSuccess(").size
    assert_match(/if \(!el\.classList\.contains\("is-loading"\)\) return/, done, "uma vez só")
    assert_includes done, "ss-success-check:drawn"
    start = js[/^  start\(\) \{.*?^  \}/m]
    assert start, "start()"
    refute_includes start, "ssSuccess("
    assert_includes start, 'setAttribute("aria-busy", "true")'
  end

  test "CSS: o arco gira por token, fecha e desenha; reduzir movimento parado; sem duração solta" do
    css = sem_comentarios(CSS.read)
    assert_match(/\.ss-success-check\.is-loading \.ss-sc-circle \{[^}]*stroke-dasharray: \.28 1;[^}]*animation: ss-sc-spin calc\(var\(--ss-dur-long\)/, css)
    assert_match(/\.ss-success-check\.is-loading\.is-determinate \.ss-sc-circle \{[^}]*stroke-dasharray: var\(--v, 0\) 1/, css)
    assert_match(/\.ss-success-check:is\(\.is-loading, \.is-closing\) \.ss-sc-mark \{ opacity: 0; \}/, css)
    assert_match(/\.ss-success-check\.is-closed \.ss-sc-mark \{ animation: ss-sc-draw/, css)
    assert_match(/@keyframes ss-sc-spin/, css)
    reduzido = css[/@media \(prefers-reduced-motion: reduce\) \{.*\z/m]
    assert_includes reduzido, ".ss-sc-svg circle, .ss-sc-svg path"
    assert_match(/\.ss-success-check\.is-loading:not\(\.is-determinate\) \.ss-sc-circle \{ stroke-dasharray: \.3 1; \}/, reduzido)
    novas = css.lines.grep(/is-loading|is-closing|is-closed|ss-sc-track|ss-sc-spin|\.ss-morph/).join
    refute_match(/(?<![\w-])\d*\.?\d+m?s\b/, novas.gsub(/var\([^)]*\)/, ""), "duração solta (use --ss-dur-*)")
  end

  test "MorphButton: o anel fica no ok e fecha de onde parou; a volta espera o desenho; API e eventos iguais" do
    css = sem_comentarios(CSS.read)
    assert_match(/\.ss-morph\[data-state="ok"\] \.ss-morph-ring \{ opacity: 1; scale: 1; \}/, css)
    assert_match(/\.ss-morph\[data-state="ok"\] \.ss-morph-ring \.bar \{ stroke: currentColor; animation: none; stroke-dasharray: 100 100; \}/, css)
    assert_match(/\.ss-morph-ok\.ss-sc-svg \.ss-sc-circle \{ display: none; \}/, css)
    assert_match(/\.ss-morph\[data-state="ok"\] \.ss-morph-ok \.ss-sc-mark \{ animation: ss-sc-draw var\(--ss-dur-medium\) var\(--ss-ease-enter\) var\(--ss-dur-medium\) both, ss-sc-show var\(--ss-dur-medium\) step-end both; \}/, css)
    assert_match(/@keyframes ss-sc-show \{ from \{ opacity: 0; \} to \{ opacity: 1; \} \}/, css)
    js = JS.join("ss_morph_controller.js").read
    assert_includes js, "ssSpinAngle(bar, \"ss-morph-spin\""
    assert_includes js, "ssCloseArc(bar"
    assert_match(/Math\.max\(1600, ok \? 2 \* medium \+ 400 : 0\)/, js)
    %w[ss-morph:run ss-morph:progress direct-upload:progress turbo:submit-start turbo:submit-end].each { |e| assert_includes js, e }
    assert_includes js, "this.element.ssMorph = { start: () => this.start(), succeed: () => this.end(true), fail: () => this.end(false), progress: (v) => this.progress(v) }"
    # SwipeToConfirm não muda: o círculo dele ainda se desenha.
    assert_match(/\.ss-swipe-confirm\[data-state="done"\] \.ss-swipe-ok \.ss-sc-circle \{ animation: ss-sc-draw/, css)
  end
end
