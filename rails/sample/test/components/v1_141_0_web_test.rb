require "test_helper"
require_relative "../support/trava_espacamento"

# v1.141.0 · a barra do Ss::AppShellComponent e a escala (Ss::RosterGridComponent) cabendo em 390 px com a fonte a 1,6×
# (minhasuite/issues#535). Só CSS, por container query em rem (v11410_estreito_web.css): o HTML e a API dos slots são os
# de antes. A medida de verdade (scrollWidth, itens sem se cobrir, contador dentro da tela) é feita no Playwright com
# html { font-size: 160% }; aqui fica o que garante o contrato.
class V11410WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  TAILWIND = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  CSS = TAILWIND.join("v11410_estreito_web.css")

  test "versão 1.141.0; seção no README acima da v1.140.0, linha em Versões, catálogo e CSS no engine" do
    assert_equal "1.141.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.141.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.141.0: a barra do AppShell e a escala cabendo em 390 px com a fonte a 1,6×"
    assert_includes readme, "- `v1.141.0` (01/01/2027): "
    assert_includes readme, "minhasuite/issues#535"
    assert_includes readme, "ref: v1.141.0"
    refute_includes readme, "ref: v1.140.0"
    assert_operator readme.index("## v1.141.0"), :<, readme.index("## v1.140.0")
    assert_operator readme.index("- `v1.141.0`"), :<, readme.index("- `v1.140.0`")
    assert_includes TAILWIND.join("engine.css").read, '@import "./v11410_estreito_web.css";'
  end

  test "catálogo: barra e escala em iframe de 390 px com a fonte a 1,6×, no claro e no escuro, e 390/360 px a 1×" do
    cat = REPO.join("rails/catalogo/index.html").read[/<section data-comp="ss-shell-estreito".*?\n<\/section>/m]
    assert cat, "seção ss-shell-estreito no catálogo"
    %w[barra-390-16-claro barra-390-16-escuro barra-390-1 barra-360-1].each { |e| assert_includes cat, %(data-estado="#{e}") }
    assert_equal 4, cat.scan("<iframe ").size
    assert_includes cat, "font-size:160%"
    assert_includes cat, "data-theme=&quot;dark&quot;"
    assert_includes cat, "width:390px"
    assert_includes cat, "width:360px"
    assert_includes cat, "ss-roster is-compact"
    assert_includes cat, "ss-bell-count"
  end

  test "a barra aperta pela largura da coluna, em rem (acompanha a fonte), e não por media query em px" do
    css = CSS.read
    assert_includes css, ".ss-shell-main { container: ss-shell / inline-size; }"
    assert_includes css, "@container ss-shell (max-width: 36rem)"
    assert_includes css, "@container ss-shell (max-width: 30rem)"
    assert_includes css, "--ss-shell-btn: max(min(var(--ss-control-h), 44px), var(--ss-control-px))"
    # Nunca menor que o botão de hoje a 1× em cada densidade.
    assert_includes css, ':root, [data-ss-density="standard"] { --ss-control-px: 40px; }'
    assert_includes css, '[data-ss-density="compact"] { --ss-control-px: 34px; }'
    assert_includes css, '[data-ss-density="comfortable"] { --ss-control-px: 46px; }'
    assert_includes css, ".ss-shell-top-brand .ss-shell-brand-name { display: none; }"
    assert_includes css, ".ss-shell-top .ss-bell-count { top: -2px; right: -2px;"
    refute_match(/@media[^{]*px/, css)
  end

  test "espaçamento do CSS novo só na escala SsSpace" do
    erros = TravaEspacamento.conferir_texto(CSS.read, "v11410_estreito_web.css")
    assert_empty erros, erros.join("\n")
  end

  test "escala: trilha que não alarga pelo conteúdo e troca grade ↔ lista pela largura do bloco" do
    css = CSS.read
    assert_includes css, ".ss-roster { container: ss-roster / inline-size; grid-template-columns: minmax(0, 1fr); }"
    assert_includes css, "@container ss-roster (max-width: 37.5rem)"
    escala = TAILWIND.join("v1220_escala_web.css").read
    refute_includes escala, "@media (max-width: 599.98px)"
    assert_includes escala, ".ss-roster-who { position: sticky; left: 0;"
  end

  test "HTML da barra e da escala é o de antes: nenhuma classe nova exigida do produto" do
    ajuda = render_inline(Ss::HelpMenuComponent.new(learn_href: "/a", news_href: "/n", unseen_news: 1)).to_html.html_safe
    sino = render_inline(Ss::NotificationBellComponent.new(count: 12, items: [])).to_html.html_safe
    render_inline(Ss::AppShellComponent.new(brand: "Meu Gestor", nav: [{ items: [{ label: "Escala", href: "/e", current: true }] }])) do |s|
      s.with_top_mobile { "<button type=\"button\" class=\"ss-btn ss-btn-ghost ss-btn-sm ss-btn-icon\" aria-label=\"Esconder valores\"></button>".html_safe }
      s.with_help { ajuda }
      s.with_bell { sino }
      "conteúdo"
    end
    assert_selector ".ss-shell-main > header.ss-shell-top > button.ss-shell-burger"
    assert_selector "header.ss-shell-top > .ss-shell-top-brand .ss-shell-logo"
    assert_selector "header.ss-shell-top > button.ss-shell-search.is-compact"
    assert_selector "header.ss-shell-top > .ss-shell-top-end > .ss-shell-top-mobile > button.ss-btn-icon"
    assert_selector ".ss-shell-top-end .ss-help-btn"
    assert_selector ".ss-shell-top-end .ss-bell .ss-bell-count", text: "12"
  end
end
