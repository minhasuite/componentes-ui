require "test_helper"

# v1.73.0 · "/" na moldura (busca da tela [data-ss-search] ou a paleta), teclas soltas desligáveis e o rodapé
# "Ctrl K de qualquer tela" na paleta que a moldura abre. Origem: minhasuite/issues#182 (atalhos iguais no
# Financeiro, no Vendas e no Gestor). O comportamento no navegador é conferido nos produtos.
class V1730WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CONTROLLERS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")
  NAV = [{ title: "Vender", items: [{ label: "Pedidos", href: "/pedidos", current: true }] }].freeze
  GROUPS = [{ title: "Telas", items: [{ label: "Pedidos", url: "/pedidos", hint: "Vender" }] }].freeze

  def shell(**opts) = render_inline(Ss::AppShellComponent.new(brand: "Minhas Vendas", nav: NAV, **opts)) { "c" }
  def palette(**opts) = render_inline(Ss::CommandPaletteComponent.new(id: "busca", groups: GROUPS, **opts))
  def foot = page.find("p.ss-command-foot", visible: :all)

  test "versão 1.112.2; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.112.2", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, %(## v1.73.0: "/", teclas soltas e o rodapé da paleta iguais nos produtos)
    assert_includes readme, "- `v1.73.0` ("
    assert_includes REPO.join("paridade.yml").read, "v1.73.0"
    catalogo = REPO.join("rails/catalogo/index.html").read
    assert_includes catalogo, %(data-estado="v1730-rodape-ctrl-k")
    assert_includes catalogo, "data-ss-single-keys"
    assert_includes catalogo, "data-ss-search"
  end

  test "a moldura liga o \"/\" ao ss-shell#slash (com e sem search:)" do
    shell(search_action: "busca")
    assert_includes page.find("[data-controller~=ss-shell]")[:"data-action"], "keydown@window->ss-shell#slash"
    shell(search: false)
    assert_includes page.find("[data-controller~=ss-shell]")[:"data-action"], "keydown@window->ss-shell#slash"
  end

  test "o ss-shell trata o \"/\": [data-ss-search], <details>, foco, seleção, paleta e as condições de silêncio" do
    js = CONTROLLERS.join("ss_shell_controller.js").read
    assert_includes js, "slash(event)"
    assert_includes js, "[data-ss-search]"
    assert_includes js, %([data-ss-single-keys="off"])
    assert_includes js, "dialog[open]"
    assert_includes js, "event.defaultPrevented"
    assert_includes js, "d.open = true"
    assert_includes js, "field.select"
    assert_includes js, "this.openSearch()"
  end

  test "FilterBar com shortcut: marca a busca com data-ss-search; sem shortcut, não; a barra não escuta o teclado" do
    render_inline(Ss::FilterBarComponent.new(search: :q, url: "/pedidos", params: {}, shortcut: "/"))
    input = page.find("input[type=search][name=q]")
    assert input.native.has_attribute?("data-ss-search")
    refute_includes page.find("div.ss-filterbar")[:"data-action"].to_s, "#key"
    render_inline(Ss::FilterBarComponent.new(search: :q, url: "/pedidos", params: {}))
    refute page.find("input[type=search][name=q]").native.has_attribute?("data-ss-search")
    refute_includes CONTROLLERS.join("ss_filter_bar_controller.js").read, "key(event)"
  end

  test "ss-shortcuts: tecla solta quieta com qualquer dialog[open] e com data-ss-single-keys=off; o ? vem antes" do
    js = CONTROLLERS.join("ss_shortcuts_controller.js").read
    assert_includes js, %(document.querySelector("dialog[open]"))
    assert_includes js, %([data-ss-single-keys="off"])
    code = js[js.index("key(event)")..]
    assert_operator code.index(%(event.key === "?")), :<, code.index(%([data-ss-single-keys="off"]))
  end

  test "lista do ?: Ctrl K é uma tecla só (combinação); g p segue como sequência" do
    render_inline(Ss::ShortcutsComponent.new(groups: [
      { title: "Ir para", items: [{ keys: "g p", label: "Pedidos", url: "/pedidos" }] },
      { title: "Em qualquer tela", items: [{ keys: "Ctrl K", label: "Buscar" }, { keys: "/", label: "Buscar" },
                                           { keys: "P", label: "Esconder ou mostrar valores" }, { keys: "?", label: "Esta ajuda" }] }
    ]))
    ctrl = page.all(".ss-sc-dialog dl > div", visible: :all).find { _1.find("dt", visible: :all).text(:all) == "Buscar" }
    assert_equal ["Ctrl K"], ctrl.all("kbd", visible: :all).map { _1.text(:all) }
    refute ctrl.has_css?(".ss-sc-then", visible: :all)
    seq = page.all(".ss-sc-dialog dl > div", visible: :all).find { _1.find("dt", visible: :all).text(:all) == "Pedidos" }
    assert_equal %w[g p], seq.all("kbd", visible: :all).map { _1.text(:all) }
    assert seq.has_css?(".ss-sc-then", visible: :all)
  end

  test "tecla do atalho com url em maiúscula: mostra N e liga ao n" do
    render_inline(Ss::ShortcutsComponent.new(groups: [{ title: "Ir para", items: [{ keys: "N", label: "Novo pedido", url: "/pedidos/novo" }] }]))
    assert_selector "kbd", text: "N", visible: :all
    assert_equal [{ "keys" => "n", "url" => "/pedidos/novo" }], JSON.parse(page.find(".ss-shortcuts", visible: :all)[:"data-ss-shortcuts-bindings-value"])
  end

  test "rodapé com Ctrl K na paleta de atalho próprio" do
    palette
    assert foot.has_css?(".ss-command-foot-k kbd", text: "Ctrl K")
    assert_includes foot.text, "de qualquer tela"
  end

  test "rodapé com Ctrl K na paleta que a moldura abre, mesmo com shortcut: nil" do
    shell(search_action: "busca")
    palette(shortcut: nil)
    assert foot.has_css?(".ss-command-foot-k kbd", text: "Ctrl K")
  end

  test "moldura sem search_action: só a 1ª paleta desenhada depois dela ganha a dica" do
    shell
    palette(shortcut: nil)
    assert foot.has_css?(".ss-command-foot-k", text: "Ctrl K")
    render_inline(Ss::CommandPaletteComponent.new(id: "produto", groups: GROUPS, shortcut: nil))
    refute foot.has_css?(".ss-command-foot-k")
  end

  test "paleta de seletor (sem atalho, outra id que a da moldura) fica sem a dica; anywhere: força" do
    shell(search_action: "busca")
    render_inline(Ss::CommandPaletteComponent.new(id: "produto", groups: GROUPS, shortcut: nil)) do |p|
      p.with_action { "Ler código" }
    end
    refute foot.has_css?(".ss-command-foot-k")
    render_inline(Ss::CommandPaletteComponent.new(id: "solta", groups: GROUPS, shortcut: nil, anywhere: true))
    assert foot.has_css?(".ss-command-foot-k", text: "Ctrl K")
    render_inline(Ss::CommandPaletteComponent.new(id: "busca", groups: GROUPS, anywhere: false))
    refute foot.has_css?(".ss-command-foot-k")
  end

  test "sem moldura na página, paleta sem atalho fica sem a dica" do
    palette(shortcut: nil)
    refute foot.has_css?(".ss-command-foot-k")
  end

  test "o hint: do item aparece à direita (a área do menu)" do
    palette
    assert_selector "a.ss-command-item small", text: "Vender", visible: :all
  end

  test "comentários dos componentes documentam a v1.73.0" do
    comps = Pathname(ComponentesUi::Engine.root).join("app/components/ss")
    %w[app_shell_component.rb command_palette_component.rb shortcuts_component.rb].each do |f|
      assert_includes comps.join(f).read, "v1.73.0", f
    end
    assert_includes comps.join("command_palette_component.rb").read, "a área do menu onde a tela mora"
    assert_includes comps.join("app_shell_component.rb").read, %(data-ss-single-keys="off")
  end
end
