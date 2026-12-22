require "test_helper"

# v1.89.0 · Ss::ScrambleTextComponent (par do SsScrambleText): o texto que se decifra. O HTML do servidor já é a frase
# final (sem JS, busca, leitor de tela e movimento reduzido), as frases vão no data attribute do Stimulus
# ss-scramble-text, a largura da frase mais longa fica reservada em ch, o leitor de tela lê só a frase atual (sem
# aria-live) e o controller limpa timer, quadro e inView no disconnect. Origem: minhasuite/issues#336.
class V1890WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS_DIR = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  CSS = CSS_DIR.join("v1890_scramble_web.css").read
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers/ss_scramble_text_controller.js").read
  F1 = "Detalhe faz o produto".freeze
  F2 = "Cuidado vira hábito".freeze

  test "versão 1.100.0; seção no README, linha em Versões, catálogo, paridade, CSS e controller" do
    assert_equal "1.100.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.89.0: texto que se decifra"
    assert_includes readme, "- `v1.89.0` ("
    assert_includes readme, "ref: v1.100.0"
    assert_operator readme.index("## v1.89.0"), :<, readme.index("## v1.88.0")
    assert_includes REPO.join("paridade.yml").read, 'SsScrambleText: "Ss::ScrambleTextComponent"'
    cat = REPO.join("rails/catalogo/index.html").read
    assert_includes cat, 'data-comp="ss-scramble-text"'
    %w[frase-unica decifrando ciclo].each { |e| assert_includes cat, %(data-estado="#{e}") }
    assert_includes CSS_DIR.join("engine.css").read, '@import "./v1890_scramble_web.css";'
  end

  test "frase única: o HTML já é a frase final, com o leitor de tela na frase e a camada animada escondida" do
    html = render_inline(Ss::ScrambleTextComponent.new(text: F1))
    raiz = html.at_css("span.ss-scramble[data-controller='ss-scramble-text']")
    assert raiz
    assert_equal F1, raiz.at_css(".ss-sr").text
    out = raiz.at_css(".ss-scramble-out")
    assert_equal F1, out.text
    assert_equal "true", out["aria-hidden"]
    assert_equal [F1], JSON.parse(raiz["data-ss-scramble-text-phrases-value"])
    assert_equal "1200", raiz["data-ss-scramble-text-duration-value"]
    assert_equal "2400", raiz["data-ss-scramble-text-pause-value"]
    assert_equal "false", raiz["data-ss-scramble-text-loop-value"], "uma frase só: resolve e para"
    assert_includes raiz["style"], "--ss-scramble-ch:21"
    # Nenhum caractere aleatório no servidor (o embaralhado é só do JS, depois de entrar na tela).
    assert_nil html.at_css(".ss-scramble-c")
  end

  test "várias frases: data attributes, largura da mais longa e loop" do
    html = render_inline(Ss::ScrambleTextComponent.new(phrases: [F2, F1], duration: 900, pause: 3000, tag: :h2, id: "x", class: "extra"))
    raiz = html.at_css("h2#x.ss-scramble.extra")
    assert raiz
    assert_equal [F2, F1], JSON.parse(raiz["data-ss-scramble-text-phrases-value"])
    assert_equal "900", raiz["data-ss-scramble-text-duration-value"]
    assert_equal "3000", raiz["data-ss-scramble-text-pause-value"]
    assert_equal "true", raiz["data-ss-scramble-text-loop-value"]
    assert_includes raiz["style"], "--ss-scramble-ch:#{F1.length}"
    assert_equal F2, raiz.at_css(".ss-sr").text, "começa pela 1ª frase"
    html = render_inline(Ss::ScrambleTextComponent.new(phrases: [F1, F2], loop: false))
    assert_equal "false", html.at_css(".ss-scramble")["data-ss-scramble-text-loop-value"]
    estilo = render_inline(Ss::ScrambleTextComponent.new(text: F1, style: "margin:0")).at_css(".ss-scramble")["style"]
    assert_includes estilo, "--ss-scramble-ch:#{F1.length}", "style: do chamador não apaga a largura reservada"
    assert_includes estilo, "margin:0"
  end

  test "aria: sem aria-live nem role de região viva em lugar nenhum (a troca não é anunciada sozinha)" do
    html = render_inline(Ss::ScrambleTextComponent.new(phrases: [F1, F2]))
    assert_empty html.css("[aria-live]")
    assert_empty html.css("[role=status], [role=alert], [role=log]")
    refute_match(/aria-live|liveRegion/, JS.gsub(%r{^\s*//.*$}, ""), "nem no código do controller")
  end

  test "sem frase: erro claro" do
    assert_raises(ArgumentError) { Ss::ScrambleTextComponent.new(text: "") }
    assert_raises(ArgumentError) { Ss::ScrambleTextComponent.new(phrases: []) }
  end

  test "CSS: fonte mono, largura reservada em ch e cores só por token" do
    assert_includes CSS, "font-family: var(--font-mono)"
    assert_match(/min-width: min\(100%, calc\(var\(--ss-scramble-ch, 0\) \* 1ch\)\)/, CSS)
    %w[--accent --success --warn --danger].each { |t| assert_includes CSS, "color: var(#{t})" }
    refute_match(/#[0-9a-f]{3,8}\b|rgb\(|hsl\(/i, CSS.gsub(%r{/\*.*?\*/}m, ""), "sem cor fixa")
  end

  test "controller: inView para começar, movimento reduzido direto e limpeza no disconnect" do
    assert_includes JS, 'import { inView } from "componentes_ui/controllers/ss_in_view_controller"'
    assert_includes JS, 'matchMedia("(prefers-reduced-motion: reduce)")'
    assert_includes JS, "this.stop = inView(this.element"
    disconnect = JS[/disconnect\(\) \{(.*?)\n  \}/m, 1].to_s
    assert_includes disconnect, "this.stop?.()"
    assert_includes disconnect, "cancelAnimationFrame(this.frame)"
    assert_includes disconnect, "clearTimeout(this.timer)"
    assert_includes JS, "if (reduced() || this.durationValue <= 0) { this.show(phrase); return this.next() }"
    play = JS[/  play\(i\) \{(.*?)\n  \}/m, 1].to_s
    assert_includes play, "cancelAnimationFrame(this.frame)", "ss:replay no meio do ciclo não abre um 2º ciclo"
    assert_includes play, "clearTimeout(this.timer)"
  end
end
