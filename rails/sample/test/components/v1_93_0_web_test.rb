require "test_helper"

# v1.93.0 · o botão ímã (Ss::ButtonComponent(magnet: true) e o Stimulus ss-magnet, par do SsMagnetic e do
# SsButton(magnetic: true)): com o mouse sobre o botão, ele é puxado de leve para o cursor (até 6 px) e volta ao
# sair; parado no toque, com reduzir movimento, desabilitado ou ocupado. Origem: minhasuite/issues#346.
class V1930WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  TW = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers/ss_magnet_controller.js")

  def controller_attr(**kw)
    render_inline(Ss::ButtonComponent.new(label: "Começar", **kw))
    el = page.first("a, button")
    el && el["data-controller"]
  end

  test "versão 1.106.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.106.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.106.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.93.0: botão ímã (SsMagnetic, SsButton(magnetic:) ↔ ss-magnet, Ss::ButtonComponent(magnet:))"
    assert_includes readme, "- `v1.93.0` ("
    assert_includes readme, "ref: v1.106.0"
    assert_includes readme, "minhasuite/issues#346"
    assert_includes readme, "**Onde usar:**"
    assert_includes readme, "**Onde não usar:**"
    assert_includes REPO.join("paridade.yml").read, %(SsMagnetic: "js:ss-magnet")
    cat = REPO.join("rails/catalogo/index.html").read
    assert_includes cat, %(data-comp="ss-magnet")
    %w[parado puxado ocupado].each { |e| assert_includes cat, %(data-estado="#{e}") }
    assert_includes cat, "--ss-magnet-x:5px"
  end

  test "magnet: true põe ss-magnet no data-controller; sem magnet: não" do
    assert_equal "ss-magnet", controller_attr(magnet: true)
    assert_equal "ss-magnet", controller_attr(magnet: true, href: "/entrar")
    assert_nil controller_attr
    assert_nil controller_attr(href: "/entrar")
  end

  test "magnet: com busy: e data: { controller: } junta os três" do
    attr = controller_attr(magnet: true, type: :submit, busy: "Entrando…", data: { controller: "x" })
    assert_equal %w[x ss-busy ss-magnet], attr.split
    assert_equal %w[x ss-magnet], controller_attr(magnet: true, data: { controller: "x" }).split
  end

  test "magnet: no button_to vai no <button>" do
    render_inline(Ss::ButtonComponent.new(label: "Começar", href: "/c", method: :post, magnet: true))
    assert_selector "form button.ss-btn[data-controller='ss-magnet']"
  end

  test "em :chip, :item e :bare o magnet: é ignorado; nas variantes de .ss-btn vale" do
    %i[chip item bare].each { |v| assert_nil controller_attr(magnet: true, variant: v), v }
    %i[primary outline ghost danger on_grad].each { |v| assert_equal "ss-magnet", controller_attr(magnet: true, variant: v), v }
  end

  test "o JS: só mouse, reduzir movimento dos dois jeitos, desabilitado/ocupado e disconnect que limpa" do
    js = JS.read
    assert_includes js, 'e.pointerType !== "mouse"'
    assert_includes js, "(hover: hover) and (pointer: fine)"
    assert_includes js, "prefers-reduced-motion: reduce"
    assert_includes js, "ss-reduce-motion"
    assert_includes js, 'getAttribute("aria-busy") === "true"'
    assert_includes js, 'getAttribute("aria-disabled") === "true"'
    assert_includes js, "disconnect()"
    %w[pointerleave pointercancel scroll blur visibilitychange].each { |ev| assert_includes js, %("#{ev}") }
    assert_includes js, "passive: true"
    assert_includes js, "const MAX = 6"
    codigo = js.lines.reject { _1.lstrip.start_with?("//") }.join
    refute_match(/pointerdown|touchstart|touchmove|preventDefault/, codigo)
    # Tudo o que entra no connect() sai no disconnect().
    adds = js.scan(/(\w+)\.addEventListener\("([a-z]+)"/)
    dels = js.scan(/(\w+)\.removeEventListener\("([a-z]+)"/)
    assert_equal adds.sort, dels.sort
  end

  test "o CSS novo está importado no engine.css e só move pelo translate com as variáveis" do
    assert_includes TW.join("engine.css").read, %(@import "./v1930_ima_web.css";)
    css = TW.join("v1930_ima_web.css").read.gsub(%r{/\*.*?\*/}m, "")
    assert_includes css, "translate: var(--ss-magnet-x, 0px) var(--ss-magnet-y, 0px)"
    assert_includes css, "prefers-reduced-motion: reduce"
    assert_includes css, ".ss-reduce-motion"
    assert_includes css, "var(--ss-dur-medium)"
    refute_match(/\b(width|height|margin|padding|top|left)\s*:/, css)
  end
end
