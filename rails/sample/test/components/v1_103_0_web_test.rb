require "test_helper"

# v1.103.0 · o título que se decifra na tela de entrada e no onboarding (minhasuite/issues#354). O
# Ss::AuthLayoutComponent põe o Ss::ScrambleTextComponent(mono: false, once: true) dentro do h1.ss-auth-title nas 4
# variantes (ligado por padrão; scramble_title: false devolve o h1 de antes). mono: false herda a fonte do pai (sem DM
# Mono nem ch) e reserva o espaço com o próprio texto final no fluxo; once: o 422 do login com erro não toca de novo.
class V11030WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui/v1890_scramble_web.css").read
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers/ss_scramble_text_controller.js").read
  VARIANTES = %i[sheet wall pad cartaz].freeze

  def entrada(**o)
    render_inline(Ss::AuthLayoutComponent.new(product: "Meu Gestor", tagline: "A loja em dia.", title: "Entrar",
                                              subtitle: "no Meu Gestor", date: Date.new(2026, 12, 22), **o)) { "<form></form>".html_safe }
  end

  test "versão 1.112.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.112.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.112.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.103.0: o título que se decifra na entrada e no onboarding"
    assert_includes readme, "- `v1.103.0` ("
    assert_includes readme, "minhasuite/issues#354"
    assert_includes readme, "ref: v1.112.0"
    assert_operator readme.index("## v1.103.0"), :<, readme.index("## v1.102.0")
    %w[scramble_title scrambleTitle scrambleTitles mono:\ false .ss-onboarding].each { |t| assert_includes readme, t }
    assert_includes REPO.join("paridade.yml").read, "v1.103.0:"
    cat = REPO.join("rails/catalogo/index.html").read
    assert_includes cat, %(data-comp="ss-scramble-title")
    %w[sheet-decifrando wall-decifrando pad-decifrando cartaz-decifrando desligado onboarding-decifrando].each do |e|
      assert_includes cat, %(data-estado="#{e}")
    end
  end

  test "as 4 variantes: o h1.ss-auth-title sai com o título final e o texto que se decifra dentro" do
    VARIANTES.each do |v|
      html = entrada(variant: v)
      h1s = html.css("h1")
      assert_equal 1, h1s.size, "#{v}: um h1 só"
      h1 = html.at_css("h1.ss-auth-title")
      assert h1, v
      raiz = h1.at_css(".ss-scramble.ss-scramble--inherit[data-controller='ss-scramble-text']")
      assert raiz, "#{v}: texto que se decifra dentro do h1"
      assert_equal ["Entrar"], JSON.parse(raiz["data-ss-scramble-text-phrases-value"])
      assert_equal "false", raiz["data-ss-scramble-text-mono-value"]
      assert_equal "true", raiz["data-ss-scramble-text-once-value"]
      assert_nil raiz["style"], "#{v}: sem largura em ch (a fonte é a do título)"
      assert_equal "Entrar", raiz.at_css(".ss-sr").text, "#{v}: o leitor de tela lê o título uma vez"
      out = raiz.at_css(".ss-scramble-out")
      assert_equal "Entrar", out.text, "#{v}: sem JS, o título já está legível"
      assert_equal "true", out["aria-hidden"]
      assert_nil html.at_css(".ss-scramble-c"), "#{v}: nenhum glifo sorteado no servidor"
    end
  end

  test "scramble_title: false devolve o h1 só com o texto, como antes, nas 4 variantes" do
    VARIANTES.each do |v|
      html = entrada(variant: v, scramble_title: false)
      h1 = html.at_css("h1.ss-auth-title")
      assert_equal "Entrar", h1.inner_html, v
      assert_nil html.at_css("[data-controller~='ss-scramble-text']"), v
    end
  end

  test "título com caracteres especiais sai escapado e o motion da :wall segue igual" do
    html = entrada(variant: :wall, motion: true, title: "Criar <conta>")
    assert_equal "Criar <conta>", html.at_css("h1.ss-auth-title .ss-sr").text
    refute_includes html.to_html, "<conta>"
    assert_equal "ss-auth", html.at_css("main.ss-auth")["data-controller"]
  end

  test "onboarding do web: o h2 do .ss-onboarding herda a fonte e não reserva em ch" do
    html = render_inline(Ss::ScrambleTextComponent.new(text: "Venda na rua", mono: false, tag: :h2))
    h2 = html.at_css("h2.ss-scramble.ss-scramble--inherit")
    assert h2
    assert_nil h2["style"]
    assert_nil h2["data-ss-scramble-text-once-value"], "once: é só da entrada"
    # O modo mono (padrão da v1.89.0) não muda.
    mono = render_inline(Ss::ScrambleTextComponent.new(text: "Venda na rua")).at_css(".ss-scramble")
    refute_includes mono["class"], "ss-scramble--inherit"
    assert_includes mono["style"], "--ss-scramble-ch:12"
    assert_nil mono["data-ss-scramble-text-mono-value"]
  end

  test "CSS do modo que herda: fonte do pai, letra transparente no fluxo e o glifo numa camada fora do fluxo, cores só por token" do
    assert_match(/\.ss-scramble\.ss-scramble--inherit \{[^}]*font-family: inherit/m, CSS)
    refute_match(/font: inherit/, CSS.gsub(%r{/\*.*?\*/}m, ""), "no h2 o tamanho e o peso são do título")
    assert_includes CSS, ".ss-scramble--inherit.is-scrambling > .ss-scramble-out { color: transparent; }"
    assert_match(/\.ss-scramble-layer \{ position: absolute;/, CSS)
    assert_match(/\.ss-scramble-g \{ position: absolute;/, CSS)
    { 0 => "--accent", 1 => "--success", 2 => "--warn", 3 => "--danger" }.each do |i, t|
      assert_includes CSS, ".ss-scramble-g.is-t#{i} { color: var(#{t}); }"
    end
    refute_match(/::after|::before/, CSS, "nada posicionado dentro do texto (o kerning e a largura não mudam)")
  end

  test "controller: mono false desenha as letras numa camada sobre o texto final intacto; once marca o envio e pula a renderização seguinte" do
    assert_includes JS, "mono: { type: Boolean, default: true }, once: Boolean"
    assert_includes JS, "if (!this.monoValue) return this.paintLayer(phrase, p, step)"
    assert_includes JS, "document.createRange()", "as caixas das letras vêm do texto final intacto"
    show = JS[/  show\(text\) \{(.*?)\n  \}/m, 1].to_s
    assert_includes show, "this.layer?.remove()", "no fim (e no disconnect) a camada sai e fica o texto final"
    assert_includes show, 'this.element.classList.remove("is-scrambling")'
    assert_includes JS, 'document.addEventListener("submit", this.onSubmit, true)'
    assert_includes JS, 'document.removeEventListener("submit", this.onSubmit, true)'
    assert_includes JS, "if (skip) return"
    # Reduzir movimento e o fim (disconnect) continuam deixando o texto final.
    assert_includes JS, "if (reduced() || this.durationValue <= 0) { this.show(phrase); return this.next() }"
    refute_match(/\.focus\(|aria-live/, JS.gsub(%r{^\s*//.*$}, ""), "não rouba o foco nem anuncia")
  end
end
