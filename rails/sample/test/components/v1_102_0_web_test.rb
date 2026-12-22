require "test_helper"

# v1.102.0 · o botão de curtir com o coração que enche como líquido (minhasuite/issues#353), par do SsLikeButton.
# <button type=button aria-pressed> com o SVG do coração (o mesmo path e viewBox do Flutter) e a onda aria-hidden; o
# controller ss-like-button alterna, mantém o hidden do name: e dispara ss:like-change. O nível do líquido é o
# --ss-like-level do v11020_like_web.css; Reduzir movimento pelo @media do arquivo e pela checagem do controller.
class V11020WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  TW = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")
  HEART = "M12 21.35l-1.45-1.32C5.4 15.36 2 12.28 2 8.5 2 5.42 4.42 3 7.5 3c1.74 0 3.41.81 4.5 2.09C13.09 3.81 " \
          "14.76 3 16.5 3 19.58 3 22 5.42 22 8.5c0 3.78-3.4 6.86-8.55 11.54L12 21.35z".freeze

  test "versão 1.104.0; seção no README, paridade, catálogo, vitrine e CSS importado" do
    assert_equal "1.104.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.104.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.102.0: botão de curtir com coração de líquido (SsLikeButton ↔ Ss::LikeButtonComponent)"
    assert_operator readme.index("## v1.102.0"), :<, readme.index("## v1.100.0")
    assert_includes readme, "ref: v1.104.0"
    assert_includes REPO.join("paridade.yml").read, %(SsLikeButton: "Ss::LikeButtonComponent")
    cat = REPO.join("rails/catalogo/index.html").read
    assert_includes cat, %(data-comp="ss-like-button")
    %w[vazio cheio meio desabilitado tamanhos].each do |e|
      assert_match(/data-comp="ss-like-button".*?data-estado="#{e}"/m, cat)
    end
    assert_includes cat, "--ss-like-level: .5"
    assert_includes REPO.join("rails/sample/app/views/vitrine/acabamento_movimento_toque.html.erb").read, "Ss::LikeButtonComponent.new"
    assert_includes TW.join("engine.css").read, %(@import "./v11020_like_web.css";)
  end

  test "data: do produto soma controller e action aos do botão, sem trocar um pelo outro" do
    render_inline(Ss::LikeButtonComponent.new(data: { controller: "favorito", action: "ss:like-change->favorito#salvar", id: "7" }))
    assert_selector "button.ss-like[data-controller='ss-like-button favorito']"
    assert_selector "button.ss-like[data-action='click->ss-like-button#toggle ss:like-change->favorito#salvar'][data-id='7']"
  end

  test "button type=button com aria-pressed conforme checked:, o controller e o SVG com a onda aria-hidden" do
    render_inline(Ss::LikeButtonComponent.new(checked: false))
    assert_selector "button.ss-like[type=button][aria-pressed=false][data-controller=ss-like-button][data-action='click->ss-like-button#toggle']"
    assert_selector "button.ss-like svg.ss-like-heart[aria-hidden=true][focusable=false]"
    assert_includes rendered_content, %(viewBox="0 0 24 24")
    assert_selector "svg path.ss-like-outline[d='#{HEART}']"
    assert_selector "svg g.ss-like-liquid > g.ss-like-surface > path.ss-like-wave"
    # O parser de HTML baixa a caixa do clipPath: confere no texto.
    clip = rendered_content[/<clipPath id="(ss-like-[0-9a-f]{8})"><path d="#{Regexp.escape(HEART)}"/, 1]
    assert clip, "clipPath com o path do coração"
    assert_selector "g.ss-like-liquid[clip-path='url(##{clip})']"
    assert_no_selector "input", visible: :all

    render_inline(Ss::LikeButtonComponent.new(checked: true))
    assert_selector "button.ss-like[aria-pressed=true]"
  end

  test "o mesmo coração do Flutter (path no _HeartPainter)" do
    dart = REPO.join("flutter/lib/src/v11020/like_button.dart").read
    ["moveTo(12, 21.35)", "lineTo(10.55, 20.03)", "cubicTo(5.4, 15.36, 2, 12.28, 2, 8.5)", "cubicTo(22, 12.28, 18.6, 15.36, 13.45, 20.04)"].each do |c|
      assert_includes dart, c
    end
  end

  test "rótulo fixo: padrão por locale e label: próprio" do
    { "pt-BR": "Curtir", en: "Like", es: "Me gusta" }.each do |loc, texto|
      I18n.with_locale(loc) { render_inline(Ss::LikeButtonComponent.new) }
      assert_selector "button.ss-like[aria-label='#{texto}'][title='#{texto}']"
    end
    render_inline(Ss::LikeButtonComponent.new(checked: true, label: "Favoritar produto"))
    assert_selector "button.ss-like[aria-label='Favoritar produto'][aria-pressed=true]"
  end

  test "name: põe o hidden 1/0 que o controller mantém; disabled e size" do
    render_inline(Ss::LikeButtonComponent.new(checked: true, name: "produto[favorito]"))
    assert_selector "button.ss-like input[type=hidden][name='produto[favorito]'][value='1'][data-ss-like-button-target=input]", visible: :all
    render_inline(Ss::LikeButtonComponent.new(checked: false, name: "produto[favorito]"))
    assert_selector "input[type=hidden][value='0']", visible: :all
    render_inline(Ss::LikeButtonComponent.new(disabled: true))
    assert_selector "button.ss-like[disabled]"
    render_inline(Ss::LikeButtonComponent.new(size: 32, color: "var(--accent)", style: "--ss-like-level: .5"))
    assert_selector "button.ss-like[style*='--ss-like-size: 32px'][style*='--ss-like-color: var(--accent)'][style*='--ss-like-level: .5']"
    assert_selector "svg.ss-like-heart[width='32'][height='32']"
  end

  test "dois botões na página não dividem o clipPath" do
    ids = Array.new(2) { render_inline(Ss::LikeButtonComponent.new).to_html[/<clippath id="(ss-like-[0-9a-f]{8})"/i, 1] }
    a, b = ids
    assert a
    refute_equal a, b
  end

  test "CSS: nível por --ss-like-level com transição, onda só com .is-filling, pulo só com .is-live, token --ss-heart" do
    css = TW.join("v11020_like_web.css").read
    assert_includes css, %(@property --ss-like-level { syntax: "<number>"; inherits: true; initial-value: 0; })
    assert_includes css, %(.ss-like[aria-pressed="true"] { --ss-like-level: 1; })
    assert_match(/transition: --ss-like-level var\(--ss-like-dur\) var\(--ss-like-ease\)/, css)
    assert_includes css, "--ss-like-dur: 700ms; --ss-like-pop-dur: 200ms; --ss-like-ease: cubic-bezier(.65, 0, .35, 1);"
    assert_includes css, "translateY(calc((22.85 - 21.35 * var(--ss-like-level)) * 1px))"
    assert_includes css, ".ss-like.is-filling .ss-like-wave { animation: ss-like-wave"
    assert_includes css, "animation: ss-like-pop var(--ss-like-pop-dur) ease-in-out var(--ss-like-dur) both;"
    assert_includes css, "@keyframes ss-like-pop { 50% { scale: 1.15; } }"
    assert_includes css, "fill: var(--ss-like-color, var(--ss-heart));"
    assert_includes css, "min-width: 48px; min-height: 48px;"
    assert_match(/\.ss-like:disabled \{ opacity: \.45;/, css)
    refute_match(/#[0-9a-fA-F]{3,6}\b/, css, "cor só por token")
    engine = TW.join("engine.css").read
    assert_equal 3, engine.scan(/--ss-heart: #[0-9a-f]{6};/).size, "claro, escuro do sistema e data-theme=dark"
    assert_includes engine, "--ss-heart: #e11d48;"
  end

  test "Reduzir movimento: o @media tira transição e animação; o controller troca sem as classes" do
    css = TW.join("v11020_like_web.css").read
    assert_match(/@media \(prefers-reduced-motion: reduce\) \{\s*\.ss-like \{ transition: none; \}\s*\.ss-like \.ss-like-wave, \.ss-like \.ss-like-heart \{ animation: none; \}/, css)
    js = JS.join("ss_like_button_controller.js").read
    assert_includes js, %q{matchMedia("(prefers-reduced-motion: reduce)").matches}
    assert_match(/if \(reduced\(\)\) \{\s*el\.classList\.remove\("is-live", "is-filling"\)/, js)
  end

  test "JS: alterna o aria-pressed, mantém o hidden e dispara ss:like-change com detail { checked }; desabilitado não troca" do
    js = JS.join("ss_like_button_controller.js").read
    assert_includes js, "if (el.disabled) return"
    assert_includes js, %q{const checked = el.getAttribute("aria-pressed") !== "true"}
    assert_includes js, %q{el.setAttribute("aria-pressed", String(checked))}
    assert_includes js, %q{this.inputTarget.value = checked ? "1" : "0"}
    assert_includes js, %q{el.dispatchEvent(new CustomEvent("ss:like-change", { detail: { checked }, bubbles: true }))}
  end
end
