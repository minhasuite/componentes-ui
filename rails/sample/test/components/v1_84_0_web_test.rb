require "test_helper"

# v1.84.0 · a troca de tema claro ↔ escuro em círculo a partir do botão (minhasuite/issues#334): o ss-theme marca o
# <html> com data-ss-theme-reveal só durante a troca e anima o clip-path do ::view-transition-new(root). O
# comportamento roda no navegador pelo rails/sample/test/js/ss_theme_reveal_check.mjs.
class V1840WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")

  test "versão 1.114.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.114.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.84.0: troca de tema em círculo"
    assert_includes readme, "- `v1.84.0` ("
    assert_includes readme, "ref: v1.114.0"
    assert_includes readme, "builder: (context, child) => SsThemeReveal(child: child!)"
    assert_includes REPO.join("paridade.yml").read, 'SsThemeReveal: "js:ss-theme"'
    cat = REPO.join("rails/catalogo/index.html").read
    assert_includes cat, 'data-estado="v1840-interruptor"'
    assert_includes cat, 'data-estado="v1840-meio"'
    assert_includes cat, 'data-action="ss-theme#toggle"'
  end

  test "CSS: o círculo só com a marca no <html>; a navegação continua com o ss-vt-in/out" do
    css = CSS.join("v09_acabamento.css").read
    assert_includes css, "html[data-ss-theme-reveal]::view-transition-old(root),\n" \
                         "html[data-ss-theme-reveal]::view-transition-new(root) { animation: none; mix-blend-mode: normal; }"
    assert_includes css, "::view-transition-old(root) { animation: ss-vt-out .2s ease both; }"
    assert_includes css, "::view-transition-new(root) { animation: ss-vt-in .28s cubic-bezier(.2, .8, .2, 1) both; }"
    assert_match(/prefers-reduced-motion: reduce\)\s*\{[^}]*\}\s*::view-transition-group\(\*\), ::view-transition-old\(\*\), ::view-transition-new\(\*\) \{ animation: none !important; \}/m, css)
  end

  test "JS: origem no botão, tokens de movimento, marca por vez e reduced-motion sem view transition" do
    js = JS.join("ss_theme_controller.js").read
    assert_includes js, "event.currentTarget"
    assert_includes js, 'pseudoElement: "::view-transition-new(root)"'
    assert_includes js, '--ss-dur-long'
    assert_includes js, '--ss-ease-standard'
    assert_includes js, "Math.hypot"
    assert_includes js, "transition.finished.then(clear, clear)"
    assert_includes js, '(prefers-reduced-motion: reduce)'
    assert_includes js, "updateCallbackDone.then(changed, changed)"
  end

  test "comportamento no navegador (Playwright e Stimulus) quando há os pacotes" do
    node = ENV.fetch("PATH", "").split(":").map { File.join(_1, "node") }.find { File.executable?(_1) }
    skip "sem node no PATH: rode rails/sample/test/js/ss_theme_reveal_check.mjs à mão (comando no arquivo)" unless node
    probe = "for (const m of ['playwright', '@hotwired/stimulus/package.json']) require.resolve(m)"
    found = system(node, "-e", probe, out: File::NULL, err: File::NULL)
    skip "sem playwright/@hotwired: rode rails/sample/test/js/ss_theme_reveal_check.mjs à mão (comando no arquivo)" unless found
    out = IO.popen([node, Rails.root.join("test/js/ss_theme_reveal_check.mjs").to_s], err: %i[child out], &:read)
    assert $?.success?, out
  end
end
