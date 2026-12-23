require "test_helper"

# v1.83.0 · a pilha de avisos empilhada (minhasuite/issues#339): a .ss-toasts fora do .is-inline com os antigos acima,
# menores e mais apagados, no máximo 3, repetido que renova, aberta em lista no mouse/foco/toque. O comportamento roda
# no navegador pelo rails/sample/test/js/ss_toast_stack_check.mjs.
class V1830WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")

  test "versão 1.110.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.110.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.83.0: avisos empilhados"
    assert_includes readme, "- `v1.83.0` ("
    assert_includes readme, "ref: v1.110.0"
    par = REPO.join("paridade.yml").read
    assert_includes par, "v1.83.0: SsToastStack"
    assert_includes par, 'SsToastStack: "Ss::ToastStackComponent"'
    assert_includes par, 'showSsUndo: ["Ss::ToastComponent", "Ss::ToastStackComponent"]'
    cat = REPO.join("rails/catalogo/index.html").read
    assert_includes cat, 'data-estado="v1830-empilhada"'
    assert_includes cat, 'data-estado="v1830-aberta"'
  end

  test "pilha com 3 avisos, data-position e a região viva de sempre" do
    html = render_inline(Ss::ToastStackComponent.new(position: :bottom_center, toasts: [
                                                       { message: "Upload concluído", tone: :good },
                                                       { message: "Novo comentário" },
                                                       { message: "Alterações salvas", tone: :good }
                                                     ]))
    stack = html.at_css("#ss-toasts.ss-toasts")
    assert_equal "bottom-center", stack["data-position"]
    assert_equal "polite", stack["aria-live"]
    assert_equal "additions", stack["aria-relevant"]
    toasts = stack.css("> .ss-toast")
    assert_equal ["Upload concluído", "Novo comentário", "Alterações salvas"], toasts.map { _1.at_css(".ss-toast-msg").text }
    assert(toasts.all? { _1["data-controller"] == "ss-toast" })
    assert_equal %w[status status status], toasts.map { _1["role"] }
  end

  test "pilha no topo: posição própria e a mesma pilha empilhada" do
    html = render_inline(Ss::ToastStackComponent.new(position: :top_right, toasts: [{ message: "Um" }, { message: "Dois" }]))
    assert_equal "top-right", html.at_css("#ss-toasts")["data-position"]
    assert_equal 2, html.css("#ss-toasts > .ss-toast").size
  end

  test "CSS: os números da pilha nomeados, iguais ao SsToastStackSpec, e menos movimento sem transição" do
    css = CSS.join("v09_feedback.css").read
    { "--ss-toast-stack-max" => "3", "--ss-toast-stack-step" => "12px", "--ss-toast-stack-gap" => "8px",
      "--ss-toast-stack-scale-1" => ".94", "--ss-toast-stack-scale-2" => ".88",
      "--ss-toast-stack-opacity-1" => ".7", "--ss-toast-stack-opacity-2" => ".4" }.each do |var, v|
      assert_match(/#{Regexp.escape(var)}: #{Regexp.escape(v)};/, css)
    end
    assert_includes css, "transform: translateY(var(--ss-ty, 0px)) scale(var(--ss-sc, 1)); opacity: var(--ss-op, 1);"
    assert_includes css, "transition: transform var(--ss-dur-indicator) var(--ss-bounce)"
    assert_match(/prefers-reduced-motion: reduce\)\s*\{\s*\/\*[^*]*\*\/\s*\.ss-toasts \.ss-toast[^{]*\{ transition: none; animation: none; \}/m, css)
    dart = REPO.join("flutter/lib/src/ss_toast.dart").read
    assert_includes dart, "static const int max = 3;"
    assert_includes dart, "static const List<double> scales = [1, .94, .88];"
    assert_includes dart, "static const List<double> opacities = [1, .7, .4];"
    assert_includes dart, "static const double step = 12;"
    assert_includes dart, "static const double gap = 8;"
  end

  test "JS: limite, corte do não sticky, renovar sem reinserir e a lista aberta" do
    js = JS.join("ss_toast_controller.js").read
    assert_includes js, "const STACK = { max: 3, step: 12, gap: 8, scales: [1, 0.94, 0.88], opacities: [1, 0.7, 0.4] }"
    assert_includes js, 'pool.find((t) => t.dataset.ssToastStickyValue !== "true") || pool[0]'
    assert_includes js, "turbo:before-stream-render"
    assert_includes js, 'stack.classList.add("is-open")'
    assert_includes js, 'new CustomEvent("ss-toast:closed", { bubbles: true })'
  end

  test "comportamento no navegador (Playwright, Turbo e Stimulus) quando há os pacotes" do
    node = ENV.fetch("PATH", "").split(":").map { File.join(_1, "node") }.find { File.executable?(_1) }
    skip "sem node no PATH: rode rails/sample/test/js/ss_toast_stack_check.mjs à mão (comando no arquivo)" unless node
    probe = "for (const m of ['playwright', '@hotwired/turbo/package.json', '@hotwired/stimulus/package.json']) require.resolve(m)"
    found = system(node, "-e", probe, out: File::NULL, err: File::NULL)
    skip "sem playwright/@hotwired: rode rails/sample/test/js/ss_toast_stack_check.mjs à mão (comando no arquivo)" unless found
    out = IO.popen([node, Rails.root.join("test/js/ss_toast_stack_check.mjs").to_s], err: %i[child out], &:read)
    assert $?.success?, out
  end
end
