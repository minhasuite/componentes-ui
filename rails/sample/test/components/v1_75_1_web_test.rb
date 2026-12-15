require "test_helper"

# v1.75.1 · Ctrl+K da moldura ignora keydown sem tecla. Ao escolher uma sugestão de <datalist>, o Chrome dispara um
# keydown que não é KeyboardEvent; o filtro ctrl+k do Stimulus só vale para KeyboardEvent, então o ss-shell#search
# abria a busca (duas vezes) e o :prevent da ação cancelava a escolha. Origem: minhasuite/issues#285 (Novo lançamento
# do meu-financeiro). A gem não roda JS: o comportamento no navegador é conferido no meu-financeiro.
class V1751WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CONTROLLERS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")
  NAV = [{ title: "Lançar", items: [{ label: "Lançamentos", href: "/lancamentos", current: true }] }].freeze

  def shell(**opts) = render_inline(Ss::AppShellComponent.new(brand: "Meu Financeiro", nav: NAV, **opts)) { "c" }
  def acao = page.find("[data-controller~=ss-shell]")[:"data-action"]

  test "versão 1.75.1; seção no README, linha em Versões e o ref de exemplo" do
    assert_equal "1.75.1", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.75.1: Ctrl+K da moldura ignora keydown sem tecla (datalist do Chrome)"
    assert_includes readme, "- `v1.75.1` ("
    assert_includes readme, "ref: v1.75.1"
  end

  test "a moldura liga Ctrl+K e Cmd+K ao ss-shell#search sem :prevent (com e sem search_action:)" do
    [{}, { search_action: "busca" }, { search_style: :compact }].each do |opts|
      shell(**opts)
      assert_includes acao, "keydown.ctrl+k@window->ss-shell#search"
      assert_includes acao, "keydown.meta+k@window->ss-shell#search"
      refute_includes acao, "#search:prevent"
      assert_includes acao, "keydown.esc@window->ss-shell#close"
      assert_includes acao, "keydown@window->ss-shell#slash"
    end
  end

  test "o ss-shell#search sai cedo no keydown sem tecla e só cancela o Ctrl/Cmd+K de verdade" do
    js = CONTROLLERS.join("ss_shell_controller.js").read
    corpo = js[/  search\(event\) \{.*?\n  \}\n/m]
    assert corpo, "search(event) no ss_shell_controller.js"
    guarda = corpo.index("if (!(event instanceof KeyboardEvent) || !event.key) return")
    prevent = corpo.index("event.preventDefault()")
    proprio = corpo.index("document.querySelector(OWN_SHORTCUT)")
    assert guarda && prevent && proprio
    assert guarda < prevent, "o keydown falso sai antes do preventDefault (o valor do datalist vai para o campo)"
    assert prevent < proprio, "o preventDefault vale também com paleta de atalho próprio (senão o navegador abre a busca dele)"
    assert corpo.index("this.openSearch()") > guarda
  end
end
