require "test_helper"

# v1.72.0 · footer: no item do Ss::AiInboxComponent (par do SsAiInboxItem(footer:)): o voto "Útil / Não útil" embaixo
# da linha, fora do link. Origem: minhasuite/meu-financeiro#172.
class V1720WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")

  def caixa(footer: nil)
    Ss::AiInboxComponent.new(assistant: "Eva", now: Time.zone.parse("2026-12-15 12:00"), items: [
      { id: "a1", kind: :suggestion, title: "Orçamento de Mercado em 85%", summary: "Dezembro", href: "/caixa/a1",
        at: Time.zone.parse("2026-12-15 11:00"), footer: footer }
    ])
  end

  test "versão 1.109.0; seção no README, linha em Versões, catálogo, paridade e CSS" do
    assert_equal "1.109.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.72.0: rodapé no item da caixa da IA"
    assert_includes readme, "- `v1.72.0` ("
    assert_includes REPO.join("paridade.yml").read, "v1.72.0"
    cat = REPO.join("rails/catalogo/index.html").read
    assert_includes cat, 'data-comp="ss-ai-inbox-footer"'
    assert_includes CSS.join("engine.css").read, '@import "./v1720_ai_inbox_footer_web.css";'
    assert_includes CSS.join("v1720_ai_inbox_footer_web.css").read, ".ss-ai-inbox-footer"
  end

  test "footer: sai dentro do li, depois do link, e o form do voto não fica dentro do <a>" do
    voto = vc_test_controller.view_context.render(Ss::FeedbackVoteComponent.new(url: "/caixa/a1/feedback", question: false))
    render_inline(caixa(footer: voto))
    assert_selector "li#ss-ai-inbox-a1 > a.ss-item[href='/caixa/a1']"
    assert_selector "li#ss-ai-inbox-a1 > .ss-ai-inbox-footer form[action='/caixa/a1/feedback']"
    assert_no_selector "a.ss-item form"
    assert_selector "li#ss-ai-inbox-a1 .ss-ai-inbox-footer button", text: "Não útil"
  end

  test "sem footer: a linha fica como antes" do
    render_inline(caixa)
    assert_selector "li#ss-ai-inbox-a1 > a.ss-item"
    assert_no_selector ".ss-ai-inbox-footer"
  end
end
