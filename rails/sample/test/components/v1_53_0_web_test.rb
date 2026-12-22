require "test_helper"

# v1.53.0 · Ss::FabComponent(dock: true): o botão de todas as telas (a Eva). Abaixo de 1280 px ele fica no canto e
# as barras fixas de baixo sobem para acima dele, só com ele na tela e sem classe no <body>; sem dock: nada muda.
# Origem: minhasuite/issues#202 (a Eva igual no web do Financeiro, do Vendas e do Gestor, parte 1).
class V1530WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  DIR = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  DOCK = DIR.join("v1530_fab_dock_web.css").read
  MIC = %(<svg viewBox="0 0 24 24"><path d="M12 3v18"/></svg>).freeze
  SUBIDA = "calc(max(1rem, env(safe-area-inset-bottom)) + var(--ss-control-h) + 1.5rem)".freeze

  # As regras do bloco abaixo de 1280 px, sem os comentários.
  def bloco
    css = DOCK.gsub(%r{/\*.*?\*/}m, "")
    css[css.index("@media (max-width: 1279px)")..]
  end

  test "versão 1.102.0; seção no README, linha em Versões, catálogo, vitrine, paridade e import" do
    assert_equal "1.102.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.53.0: botão flutuante encaixado (Ss::FabComponent(dock: true))"
    assert_includes readme, "- `v1.53.0` ("
    assert_operator readme.index("## v1.53.0"), :<, readme.index("## v1.52.0: foco no erro do servidor")
    assert_includes REPO.join("paridade.yml").read, "v1.53.0"
    catalogo = REPO.join("rails/catalogo/index.html").read
    assert_includes catalogo, "v1.53.0: dock: true (.is-docked)"
    assert_includes catalogo, 'data-estado="encaixado"'
    assert_includes REPO.join("rails/sample/app/views/vitrine/pecas_v017.html.erb").read, "dock: true"
    assert_includes DIR.join("engine.css").read, '@import "./v1530_fab_dock_web.css";'
  end

  test "dock: true põe .is-docked; sem dock: a classe não aparece e o resto é igual" do
    render_inline(Ss::FabComponent.new(icon: MIC, label: "Eva", extended: true, dock: true, id: "eva-fab"))
    assert_selector "button#eva-fab.ss-fab.is-docked.is-still:not([style]) .ss-fab-label", text: "Eva"
    render_inline(Ss::FabComponent.new(icon: MIC, label: "Eva", extended: true, id: "eva-fab"))
    assert_selector "button#eva-fab.ss-fab.is-still"
    assert_no_selector ".is-docked"
    render_inline(Ss::FabComponent.new(icon: MIC, label: "Casa", lift: "4.5rem"))
    assert_selector "button.ss-fab[style='--ss-fab-lift: 4.5rem']:not(.is-docked)"
  end

  test "o comentário do componente documenta o dock:" do
    rb = REPO.join("rails/app/components/ss/fab_component.rb").read
    assert_includes rb, "dock: true (v1.53.0, classe .is-docked)"
    assert_includes rb, "dock: false,"
  end

  test "tudo só abaixo de 1280 px e só com o botão encaixado na tela" do
    assert_includes DOCK, "@media (max-width: 1279px) {"
    css = DOCK.gsub(%r{/\*.*?\*/}m, "")
    assert_equal 1, css.scan("@media").size
    seletores = bloco.scan(/^\s*([^{}\n][^{}]*)\{/).flatten.map(&:strip).reject { _1.start_with?("@media") }
    assert_equal 4, seletores.size, seletores.inspect
    seletores.each { |s| assert_includes s, ".ss-fab.is-docked:not(.is-static)", "regra sem o botão encaixado: #{s}" }
    refute_includes bloco, "body." # nada de classe no <body>
  end

  test "o botão fica no canto, sem o lift da .ss-sticky-bar nem o do produto" do
    assert_includes bloco, "body .ss-fab.is-docked:not(.is-static) { --ss-fab-lift: 0px; bottom: max(1rem, env(safe-area-inset-bottom)); }"
  end

  test "as três barras sobem acima do botão" do
    regra = "body:has(.ss-fab.is-docked:not(.is-static)) :is(.ss-actions, .ss-sticky-bar, .ss-selection-bar) {\n    bottom: #{SUBIDA}; }"
    assert_includes bloco, regra
  end

  test "o <html> ganha o --ss-bar-room do campo em foco e o .ss-shell-main o respiro com a área segura" do
    assert_includes bloco, "html:has(.ss-fab.is-docked:not(.is-static)) { --ss-bar-room: calc(var(--ss-control-h) * 2 + 4rem); }"
    assert_includes bloco, "body:has(.ss-fab.is-docked:not(.is-static)) .ss-shell-main {\n    " \
                           "padding-bottom: calc(max(1rem, env(safe-area-inset-bottom)) + var(--ss-control-h) + 2rem); }"
  end

  test "fora das camadas (a .ss-actions do engine.css também está) e sem mexer no .ss-fab sem dock nem no speed dial" do
    refute_match(/@layer/, DOCK.gsub(%r{/\*.*?\*/}m, ""))
    refute_includes DOCK.gsub(%r{/\*.*?\*/}m, ""), ".ss-speed-dial"
    v17 = DIR.join("v17_web.css").read
    assert_includes v17, "body:has(.ss-sticky-bar) .ss-fab:not(.is-static) { --ss-fab-lift: calc(var(--ss-control-h) + 2.5rem); }"
    assert_includes v17, "body:has(.ss-fab:not(.is-static)) .ss-shell-main { padding-bottom: calc(var(--ss-control-h) + 2rem); }"
  end

  test "f.ss_file_field(icon:): botão de ícone com o input .ss-sr, sem a área de arrastar" do
    view = ApplicationController.new.view_context
    html = view.ss_form_with(url: "/x", scope: :chat) do |f|
      f.ss_file_field(:files, label: "Anexar foto ou PDF", icon: "paper-clip", id: "anexo", accept: "image/*",
                              data: { assistant_target: "file" })
    end
    page = Capybara.string(html)
    assert page.has_css?(".ss-field.ss-icon-btn.ss-file-btn > label[for=anexo] svg")
    assert page.has_css?(".ss-file-btn > label span.ss-sr", text: "Anexar foto ou PDF")
    assert page.has_css?(".ss-file-btn > input#anexo.ss-sr[type=file][accept='image/*'][title='Anexar foto ou PDF'][data-assistant-target=file]")
    assert page.has_no_css?(".ss-file-drop, .ss-file-drop-zone, .ss-input")
    css = DIR.join("v1530_file_btn_web.css").read
    assert_includes css, ".ss-file-btn:has(input:focus-visible) { outline: 2px solid var(--accent); outline-offset: 2px; }"
    assert_includes DIR.join("engine.css").read, '@import "./v1530_file_btn_web.css";'
  end
end
