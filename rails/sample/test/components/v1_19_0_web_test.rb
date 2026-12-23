require "test_helper"

# v1.19.0 · Busca compacta na moldura: Ss::AppShellComponent(search_style: :compact | :field), padrão :compact.
# O compacto é o botão lupa + "Ctrl K" (só a lupa abaixo de 1024 px); :field é o "campo" da v1.18.0.
class V1190WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = REPO.join("rails/app/assets/tailwind/componentes_ui/v09_layout.css")
  NAV = [].freeze

  def shell(**opts) = render_inline(Ss::AppShellComponent.new(brand: "Minhas Vendas", nav: NAV, **opts)) { "c" }

  # Corpo das regras cujo seletor é exatamente o dado (no arquivo inteiro, dentro ou fora de @media).
  def regras(seletor) = CSS.read.gsub(%r{/\*.*?\*/}m, "").scan(/([^{}]+)\{([^{}]*)\}/).select { |sel, _| sel.strip == seletor }.map(&:last)

  test "a seção da versão está no README e a versão é 1.27.0" do
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.19.0: busca compacta na moldura"
    assert_includes readme, "- `v1.19.0` ("
    assert_equal "1.112.2", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.112.2"
  end

  test "padrão compacto: lupa e tecla, sem o rótulo escrito, com aria-label, title e aria-keyshortcuts" do
    shell
    assert_selector "button.ss-shell-search.is-compact[data-action='ss-shell#search']", count: 1
    assert_selector "button.ss-shell-search.is-compact > svg[aria-hidden='true']"
    assert_selector "button.ss-shell-search.is-compact > kbd.ss-kbd", text: "Ctrl K"
    refute_selector "button.ss-shell-search span"
    assert_selector "button.ss-shell-search.is-compact[aria-label='Buscar…'][title='Buscar (Ctrl+K)'][aria-keyshortcuts='Control+K Meta+K']"
    refute_selector "button.ss-shell-search[aria-controls]"
    # mesmo lugar no DOM: depois do burger e da marca, antes do canto direito
    assert_selector ".ss-shell-top > .ss-shell-burger + .ss-shell-top-brand + .ss-shell-search + .ss-shell-top-end"
  end

  test "compacto com search_action: aria-controls e aria-haspopup" do
    shell(search_action: "busca")
    assert_selector "button.ss-shell-search.is-compact[aria-controls='busca'][aria-haspopup='dialog'][title='Buscar (Ctrl+K)']"
    assert_selector ".ss-shell[data-ss-shell-search-action-value='busca']"
  end

  test "search_label: do app vira o aria-label e o title" do
    shell(search_label: "Buscar pedido")
    assert_selector "button.ss-shell-search.is-compact[aria-label='Buscar pedido'][title='Buscar pedido (Ctrl+K)']"
    shell(search_label: "Buscar pedido, cliente...")
    assert_selector "button.ss-shell-search[title='Buscar pedido, cliente (Ctrl+K)']"
  end

  test "o title vem do idioma" do
    I18n.with_locale(:es) { shell }
    assert_selector "button.ss-shell-search.is-compact[aria-label='Buscar…'][title='Buscar (Ctrl+K)']"
    I18n.with_locale(:en) { shell }
    assert_selector "button.ss-shell-search.is-compact[aria-label='Search…'][title='Search (Ctrl+K)']"
  end

  test "search_style: :field mantém o formato da v1.18.0; valor desconhecido cai no compacto" do
    shell(search_style: :field, search_action: "busca")
    assert_selector "button.ss-shell-search:not(.is-compact)[aria-label='Buscar…'][aria-controls='busca'][aria-haspopup='dialog']"
    assert_selector "button.ss-shell-search > span", text: "Buscar…"
    assert_selector "button.ss-shell-search > kbd.ss-kbd", text: "Ctrl K"
    refute_selector "button.ss-shell-search[title]"
    refute_selector "button.ss-shell-search[aria-keyshortcuts]"
    shell(search_style: "field")
    assert_selector "button.ss-shell-search:not(.is-compact) > span"
    shell(search_style: :qualquer)
    assert_selector "button.ss-shell-search.is-compact"
    [nil, 1, true].each do |valor|
      shell(search_style: valor)
      assert_selector "button.ss-shell-search.is-compact"
    end
  end

  test "Ctrl+K e Cmd+K seguem na moldura nos dois formatos" do
    %i[compact field].each do |style|
      shell(search_style: style)
      acao = page.find(".ss-shell")["data-action"]
      # v1.75.1: sem :prevent (o preventDefault é dentro do ss-shell#search, só na tecla de verdade).
      assert_includes acao, "keydown.ctrl+k@window->ss-shell#search"
      assert_includes acao, "keydown.meta+k@window->ss-shell#search"
    end
  end

  test "CSS: o compacto não cresce, só tokens, foco com --ring e quadrado abaixo de 1024 px" do
    base = regras(".ss-shell-search.is-compact").join(";")
    assert_includes base, "flex: none"
    refute_match(/#[0-9a-f]{3,8}\b|rgba?\(/i, base)
    foco = regras(".ss-shell-search.is-compact:focus-visible").join(";")
    assert_includes foco, "var(--ring)"
    assert_includes CSS.read, "@media (max-width: 1023px)"
    tablet = CSS.read[/@media \(max-width: 1023px\) \{.*?\n\}/m]
    assert_includes tablet, ".ss-shell-search.is-compact { width: var(--ss-control-h); padding: 0; justify-content: center; }"
    assert_includes tablet, ".ss-shell-search kbd { display: none; }"
    # o campo da v1.18.0 fica como estava
    assert_includes regras(".ss-shell-search").join, "flex: 0 1 24rem"
  end
end
