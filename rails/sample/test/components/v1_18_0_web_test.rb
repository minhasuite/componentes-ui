require "test_helper"

# v1.18.0 · Campo desabilitado e somente leitura: .ss-input:disabled/[readonly], o .ss-affix em volta e a
# .ss-money-view do Ss::MoneyInputComponent. Par do SsTextField(enabled: false / readOnly: true).
class V1180WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS_DIR = REPO.join("rails/app/assets/tailwind/componentes_ui")
  FUNDO = "background-color: color-mix(in srgb, var(--field) 50%, var(--line))"

  # Corpo de cada regra cujo seletor contém o trecho (seletores agrupados contam).
  def regras(trecho)
    CSS_DIR.glob("*.css").flat_map do |f|
      f.read.gsub(%r{/\*.*?\*/}m, "").scan(/([^{}]+)\{([^{}]*)\}/).select { |sel, _| sel.include?(trecho) }.map { |sel, corpo| [sel.strip, corpo] }
    end
  end

  def corpo(trecho) = regras(trecho).map(&:last).join(";")

  test "a seção da versão está no README e a versão é 1.27.0" do
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.18.0"
    assert_includes readme, "- `v1.18.0` ("
    assert_equal "1.105.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.105.0"
  end

  test "o CSS novo entra pelo engine.css" do
    assert_includes CSS_DIR.join("engine.css").read, %(@import "./v1180_campos_web.css";)
  end

  test ".ss-input:disabled: fundo próprio sem apagar a seta, texto --muted sem esmaecer, not-allowed, sem anel" do
    c = corpo(".ss-input:disabled:hover")
    assert_includes c, FUNDO
    refute_match(/(^|[\s;])background:/, c, "background apagaria a seta do select")
    assert_includes c, "color: var(--muted)"
    assert_includes c, "-webkit-text-fill-color: var(--muted)"
    assert_includes c, "opacity: 1"
    assert_includes c, "cursor: not-allowed"
    assert_includes c, "border-color: var(--line)"
    assert_includes c, "box-shadow: none"
    refute_includes c, "--ring"
    sel = regras(".ss-input:disabled:hover").map(&:first).join(",")
    assert_includes sel, ".ss-input:disabled:focus"
  end

  test ".ss-input[readonly]: o mesmo fundo, texto --ink-2, cursor comum, sem anel e contorno neutro no foco do teclado" do
    c = corpo(".ss-input[readonly]:hover")
    assert_includes c, FUNDO
    assert_includes c, "color: var(--ink-2)"
    assert_includes c, "cursor: default"
    assert_includes c, "border-color: var(--line)"
    assert_includes c, "box-shadow: none"
    assert_includes c, "user-select: text"
    refute_includes c, "--ring"
    foco = corpo(".ss-input[readonly]:focus-visible")
    assert_includes foco, "outline: 2px solid var(--muted)"
    refute_includes foco, "--ring"
  end

  test ".ss-affix:has(...) com input disabled ou readonly: mesmo fundo, borda parada no hover e no foco" do
    %w[:disabled [readonly]].each do |estado|
      sels = regras(".ss-affix:has(.ss-input#{estado})").map(&:first).join(",")
      assert_includes sels, ".ss-affix:has(.ss-input#{estado}):hover"
      assert_includes sels, ".ss-affix:has(.ss-input#{estado}):focus-within"
    end
    c = corpo(".ss-affix:has(.ss-input:disabled):focus-within")
    assert_includes c, FUNDO
    assert_includes c, "border-color: var(--line)"
    assert_includes c, "box-shadow: none"
    assert_includes regras(".ss-affix:has(.ss-input:disabled)").find { |sel, _| sel == ".ss-affix:has(.ss-input:disabled)" }.last, "cursor: not-allowed"
    assert_includes corpo(".ss-affix > .ss-input:is(:disabled, [readonly])"), "background-color: transparent"
  end

  test ".ss-money-view apagada: --muted no disabled e --ink-2 no readonly; o texto do input segue transparente" do
    assert_includes corpo(".ss-money-input:has(.ss-input:disabled) .ss-money-view"), "color: var(--muted)"
    assert_includes corpo(".ss-money-input:has(.ss-input[readonly]) .ss-money-view"), "color: var(--ink-2)"
    assert_includes corpo(".ss-money-input .ss-input:is(:disabled, [readonly])"), "-webkit-text-fill-color: transparent"
  end

  test "os campos de copiar da gem são readonly e pegam o visual" do
    render_inline(Ss::ContinueOnComponent.new(url: "https://exemplo.com/x"))
    assert_selector "input.ss-input[readonly]"
    render_inline(Ss::PixCardComponent.new(code: "00020126580014br.gov.bcb.pix0136", amount_cents: 1000))
    assert_selector "input.ss-input[readonly]"
  end
end

# O catálogo tem os estados novos.
class V1180CatalogoTest < ActiveSupport::TestCase
  test "catálogo com desabilitado e somente leitura em ss-input, ss-field e ss-money-input" do
    html = Pathname(ComponentesUi::Engine.root).join("catalogo/index.html").read
    %w[ss-input ss-field ss-money-input].each do |comp|
      secao = html[/<section data-comp="#{comp}".*?<\/section>/m]
      assert secao, comp
      assert_includes secao, %(data-estado="desabilitado"), comp
      assert_includes secao, %(data-estado="somente-leitura"), comp
    end
  end
end
