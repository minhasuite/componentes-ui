require "test_helper"

# v1.77.0 · Ss::HelpMenuComponent com learn_href opcional: sem a página Aprenda, o "?" mostra só as outras linhas
# (ex. a ajuda no WhatsApp); sem nenhuma linha, não renderiza nada. Origem: minhasuite/issues#210.
class V1770WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  WHATS = { label: "Ajuda no WhatsApp", text: "Fale com o suporte", href: "https://wa.me/5511999990000", icon: "chat", external: true }.freeze

  test "versão 1.104.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.104.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.77.0: Aprenda opcional no HelpMenuComponent"
    assert_includes readme, "- `v1.77.0` ("
    assert_includes REPO.join("paridade.yml").read, "v1.77.0"
    assert_includes REPO.join("rails/catalogo/index.html").read, %(data-estado="so-itens")
  end

  test "só items (learn_href nil): o botão e só a linha extra, em outra aba" do
    render_inline(Ss::HelpMenuComponent.new(items: [WHATS]))
    assert_selector "button.ss-help-btn[aria-label=Ajuda]"
    assert_selector "#ss-help-panel ul.ss-help-list > li", count: 1
    assert_selector "a.ss-help-item[href='https://wa.me/5511999990000'][target=_blank][rel=noopener][data-action='ss-help#close']"
    assert_selector ".ss-help-title", text: "Ajuda no WhatsApp"
    assert_selector ".ss-help-note", text: "Fale com o suporte"
    assert_selector "svg[data-icon=chat]"
    assert_no_text "Aprenda"
    assert_no_text "Novidades"
  end

  test "learn_href nil com news_href: Novidades e o item, sem Aprenda" do
    render_inline(Ss::HelpMenuComponent.new(learn_href: nil, news_href: "/novidades", unseen_news: 1, items: [WHATS]))
    assert_selector "ul.ss-help-list > li", count: 2
    assert_selector ".ss-help-title", text: "Novidades"
    assert_no_text "Aprenda"
  end

  test "learn + items: Aprenda primeiro e o item depois (quem passa learn_href continua igual)" do
    render_inline(Ss::HelpMenuComponent.new(learn_href: "/aprenda", items: [WHATS]))
    assert_selector "ul.ss-help-list > li", count: 2
    titles = page.all(".ss-help-title").map(&:text)
    assert_equal ["Aprenda", "Ajuda no WhatsApp"], titles
    assert_selector "a.ss-help-item[href='/aprenda']"
  end

  test "sem learn, news e items: não renderiza nada" do
    render_inline(Ss::HelpMenuComponent.new)
    assert_no_selector ".ss-help"
    assert_equal "", rendered_content.strip
    render_inline(Ss::HelpMenuComponent.new(learn_href: nil, news_href: nil, items: []))
    assert_equal "", rendered_content.strip
  end
end
