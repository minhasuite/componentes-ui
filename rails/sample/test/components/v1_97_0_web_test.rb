require "test_helper"

# v1.97.0 · o botão que vira barra (minhasuite/issues#349): Ss::MorphButtonComponent(variant: :bar), par do
# SsMorphButton(variant: SsMorphVariant.bar). A pílula encolhe até uma barra fina que enche e termina em botão verde
# "Pronto ✓" ou vermelho com ✗ e texto curto; sem variant, o anel e o markup de antes. Textos done_short/failed_short
# em pt-BR, en e es; done_label/failed_label trocam. CSS só com .is-bar, Reduzir movimento no @media do
# v19_paridade_web.css.
class V1970WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  TW = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers/ss_morph_controller.js")
  LOCALES = Pathname(ComponentesUi::Engine.root).join("config/locales")

  def sem_comentarios(css) = css.gsub(%r{/\*.*?\*/}m, "")

  test "versão 1.105.0; seção no README, linha em Versões, catálogo, vitrine e CSS importado" do
    assert_equal "1.105.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.105.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.97.0: botão que vira barra"
    assert_includes readme, "- `v1.97.0` ("
    assert_includes readme, "ref: v1.105.0"
    assert_operator readme.index("## v1.97.0"), :<, readme.index("## v1.96.0")
    assert_includes readme, "variant: :bar"
    assert_includes readme, "SsMorphVariant.bar"
    cat = REPO.join("rails/catalogo/index.html").read
    assert_includes cat, %(data-comp="ss-morph-barra")
    %w[ocioso rodando rodando-indeterminado pronto erro].each { |e| assert_includes cat, %(data-estado="#{e}") }
    assert_includes Rails.root.join("app/views/vitrine/pecas_v190_paridade.html.erb").read, "variant: :bar"
    assert_includes TW.join("engine.css").read, %(@import "./v1970_morph_barra_web.css";)
    assert_includes REPO.join("paridade.yml").read, "Ss::MorphButtonComponent"
  end

  test "sem variant: o markup de hoje (anel, ✓ e ✗), sem nada da barra" do
    render_inline(Ss::MorphButtonComponent.new(label: "Salvar", icon: "check"))
    assert_selector ".ss-morph-wrap:not(.is-bar) button.ss-morph:not(.is-bar)[type=submit][data-state=idle][data-controller=ss-morph]"
    assert_selector ".ss-morph-ring circle.bar"
    assert_selector "svg.ss-morph-ok"
    assert_selector "svg.ss-morph-err"
    assert_no_selector "[data-variant]"
    assert_no_selector ".ss-morph-track, .ss-morph-done, .ss-morph-fail"
    assert_no_selector "[data-ss-morph-done-short-value]"
    # variant: :ring explícito e valor desconhecido caem no anel.
    a = render_inline(Ss::MorphButtonComponent.new(label: "Salvar", icon: "check")).to_html
    assert_equal a, render_inline(Ss::MorphButtonComponent.new(label: "Salvar", icon: "check", variant: :ring)).to_html
    assert_equal a, render_inline(Ss::MorphButtonComponent.new(label: "Salvar", icon: "check", variant: :xpto)).to_html
  end

  test "variant: :bar: classe, data-variant, trilho, ✓, ✗, textos curtos e o status do leitor de tela" do
    render_inline(Ss::MorphButtonComponent.new(label: "Importar", icon: "arrow-up-tray", variant: :bar))
    assert_selector ".ss-morph-wrap.is-bar > button.ss-morph.is-bar[data-variant=bar][data-state=idle][data-controller=ss-morph]"
    assert_selector "button[data-ss-morph-loading-value='Importar: carregando'][data-ss-morph-done-value='Importar: concluído']" \
                    "[data-ss-morph-failed-value='Importar: falhou']"
    assert_selector "button[data-ss-morph-done-short-value='Pronto'][data-ss-morph-failed-short-value='Não deu certo']"
    assert_selector ".ss-morph-idle .ss-morph-text", text: "Importar"
    assert_selector ".ss-morph-track[aria-hidden=true] > .ss-morph-fill", visible: :all
    assert_selector ".ss-morph-done[aria-hidden=true] svg.ss-morph-bar-ok.ss-sc-svg", visible: :all
    assert_selector ".ss-morph-done .ss-morph-done-text[data-ss-morph-target=doneText]", text: "Pronto", visible: :all
    assert_selector ".ss-morph-fail[aria-hidden=true] svg", visible: :all
    assert_selector ".ss-morph-fail .ss-morph-fail-text[data-ss-morph-target=failedText]", text: "Não deu certo", visible: :all
    assert_selector "span.ss-sr[role=status][data-ss-morph-target=status]", visible: :all
    assert_no_selector ".ss-morph-ring"
  end

  test "done_label, failed_label, block: false e type: :button" do
    render_inline(Ss::MorphButtonComponent.new(label: "Exportar", variant: :bar, done_label: "Exportado", failed_label: "Sem conexão",
                                               block: false, type: :button))
    assert_selector ".ss-morph-wrap.is-bar.is-inline button.ss-morph.is-bar[type=button]"
    assert_selector "button[data-ss-morph-done-short-value='Exportado'][data-ss-morph-failed-short-value='Sem conexão']"
    assert_selector ".ss-morph-done-text", text: "Exportado", visible: :all
    assert_selector ".ss-morph-fail-text", text: "Sem conexão", visible: :all
    render_inline(Ss::MorphButtonComponent.new(label: "Exportar", variant: "bar"))
    assert_selector "button.ss-morph.is-bar"
  end

  test "textos curtos em pt-BR, en e es" do
    { "pt-BR" => %w[Pronto Não\ deu\ certo], "en" => ["Done", "Didn't work"], "es" => ["Listo", "No funcionó"] }.each do |loc, (ok, erro)|
      yml = YAML.load_file(LOCALES.join("componentes_ui.#{loc}.yml"))
      mb = yml.dig(loc, "componentes_ui", "morph_button")
      assert_equal ok, mb["done_short"], loc
      assert_equal erro, mb["failed_short"], loc
      I18n.with_locale(loc) do
        render_inline(Ss::MorphButtonComponent.new(label: "X", variant: :bar))
        assert_selector "button[data-ss-morph-done-short-value='#{ok}']"
        assert_selector ".ss-morph-fail-text", text: erro, visible: :all
      end
    end
  end

  test "CSS: só .is-bar mexe; barra fina, bloco com a altura do botão, cores e Reduzir movimento" do
    css = sem_comentarios(TW.join("v1970_morph_barra_web.css").read)
    regras = css.scan(/^\s*([^{}@]+)\{/).map(&:first).reject { |s| s.strip.match?(/^(from|to)\b/) }
    regras.each { |sel| assert_match(/is-bar|ss-morph-(fill|done|fail|bar-ok)/, sel, "regra fora da barra: #{sel}") }
    assert_match(/\.ss-morph-wrap\.is-bar \{[^}]*height: max\(var\(--ss-control-h, 2\.75rem\), 44px\)/, css)
    assert_match(/\.ss-morph\.is-bar\[data-state="idle"\]:not\(:disabled\) \{ background: var\(--accent-solid, var\(--accent\)\)/, css)
    assert_match(/\.ss-morph\.is-bar\[data-state="running"\] \{ height: 5px; background: var\(--accent-soft\)/, css)
    assert_match(/\.ss-morph-fill \{[^}]*background: var\(--accent\)/, css)
    assert_match(/is-determinate \.ss-morph-fill \{ width: calc\(var\(--v\) \* 100%\)/, css)
    assert_match(/\[data-state="running"\]:not\(\.is-determinate\) \.ss-morph-fill \{\s*width: 35%; animation: ss-morph-slide/, css)
    assert_match(/\[data-state="ok"\], \.ss-morph\.is-bar\[data-state="error"\] \{ color: var\(--surface\)/, css)
    assert_match(/\.ss-morph\.is-bar\[data-state="ok"\] \{ background: var\(--success\)/, css)
    assert_match(/\.ss-morph\.is-bar\[data-state="error"\] \{ background: var\(--danger\)/, css)
    rm = TW.join("v19_paridade_web.css").read[/@media \(prefers-reduced-motion: reduce\) \{.*\z/m]
    assert_includes rm, %(.ss-morph.is-bar[data-state="running"]:not(.is-determinate) .ss-morph-fill { width: 50%; translate: none; })
    assert_includes rm, ".ss-morph, .ss-morph *"
  end

  test "contraste AA do texto da barra no claro, escuro e OLED (var(--surface) sobre --success e --danger)" do
    lum = lambda do |hex|
      r, g, b = hex.delete("#").scan(/../).map { |c| c.to_i(16) / 255.0 }.map { |c| c <= 0.03928 ? c / 12.92 : ((c + 0.055) / 1.055)**2.4 }
      (0.2126 * r) + (0.7152 * g) + (0.0722 * b)
    end
    contraste = ->(a, b) { (([lum.(a), lum.(b)].max + 0.05) / ([lum.(a), lum.(b)].min + 0.05)) }
    eng = TW.join("engine.css").read
    claro = eng[/^:root \{.*?^\}/m] || eng
    escuro = eng[/\[data-theme="dark"\] \{.*?\}/m]
    oled = TW.join("v09_fundacao.css").read
    tok = ->(bloco, nome) { bloco[/--#{nome}: (#[0-9a-fA-F]{6})/, 1] }
    temas = { "claro" => [tok.(claro, "surface"), claro], "escuro" => [tok.(escuro, "surface"), escuro], "OLED" => [tok.(oled, "surface"), escuro] }
    temas.each do |nome, (tinta, bloco)|
      %w[success danger].each do |fundo|
        cor = tok.(bloco, fundo)
        assert cor && tinta, "#{nome}: faltou token"
        assert_operator contraste.(tinta, cor), :>=, 4.5, "#{nome}: #{tinta} sobre #{fundo} #{cor}"
      end
    end
  end

  test "controller: valores e alvos do texto curto; mesmos eventos e el.ssMorph" do
    js = JS.read
    assert_includes js, %(static targets = ["status", "doneText", "failedText"])
    assert_includes js, "doneShort: String, failedShort: String"
    assert_includes js, "this.doneTextTarget.textContent = this.doneShortValue"
    assert_includes js, "this.failedTextTarget.textContent = this.failedShortValue"
    assert_includes js, %(if (this.state !== "idle") { e.preventDefault(); return })
    assert_includes js, %(this.element.setAttribute("aria-busy", "true"))
    assert_includes js, %(this.element.setAttribute("aria-disabled", "true"))
  end
end
