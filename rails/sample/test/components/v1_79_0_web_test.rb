require "test_helper"

# v1.79.0 · footer: no item do Ss::NotificationCenterComponent (par do SsNotificationItem(footer:)): o voto "Útil / Não
# útil" embaixo do aviso, dentro do .ss-ncenter-extra e fora do link/form de abrir. Origem: minhasuite/minha-eva#9.
class V1790WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  AGORA = Time.zone.parse("2026-12-18 12:00")

  def central(footer: nil, **extra)
    Ss::NotificationCenterComponent.new(id: "avisos", now: AGORA, items: [
      { id: "a1", title: "Conta de luz vence amanhã", text: "R$ 230,00", at: AGORA - 1.hour, unread: true,
        href: "/avisos/a1", footer: footer, **extra }
    ])
  end

  def voto = vc_test_controller.view_context.render(Ss::FeedbackVoteComponent.new(url: "/avisos/a1/feedback", question: false))

  test "versão 1.112.2; seção no README, linha em Versões, catálogo, paridade e CSS" do
    assert_equal "1.112.2", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.79.0: rodapé no aviso da central de notificações"
    assert_includes readme, "- `v1.79.0` ("
    assert_includes readme, "ref: v1.112.2"
    assert_includes REPO.join("paridade.yml").read, "v1.79.0: sem par novo, só o footer do SsNotificationItem"
    cat = REPO.join("rails/catalogo/index.html").read
    assert_includes cat, 'data-comp="ss-notification-footer"'
    assert_includes cat, "ss-ncenter-footer"
    assert_includes CSS.join("engine.css").read, '@import "./v1790_ncenter_footer_web.css";'
    assert_includes CSS.join("v1790_ncenter_footer_web.css").read, ".ss-ncenter-footer"
  end

  test "footer: sai dentro do li, no .ss-ncenter-extra, e o form do voto fica fora do link de abrir" do
    render_inline(central(footer: voto))
    assert_selector "li#avisos-item-a1.has-extra > a.ss-ncenter-main[href='/avisos/a1']"
    assert_selector "li#avisos-item-a1 > .ss-ncenter-extra > .ss-ncenter-footer form[action='/avisos/a1/feedback']"
    assert_no_selector "a.ss-ncenter-main form"
    assert_no_selector ".ss-ncenter-main .ss-ncenter-footer"
    assert_selector "li#avisos-item-a1 .ss-ncenter-footer button", text: "Não útil"
  end

  test "com abrir por PATCH (form), o voto não fica aninhado no form da linha" do
    render_inline(central(footer: voto, method: :patch))
    assert_selector "li#avisos-item-a1 .ss-ncenter-footer form[action='/avisos/a1/feedback']"
    assert_no_selector "form form"
    assert_no_selector "form[action='/avisos/a1'] .ss-ncenter-footer"
  end

  test "footer: depois da foto e dos botões de resposta" do
    render_inline(central(footer: voto, image: "/foto.jpg", actions: [{ label: "Pagar", href: "/pagar" }]))
    extra = page.find("li#avisos-item-a1 > .ss-ncenter-extra")
    filhos = extra.all(:xpath, "./*").map { _1[:class] }
    assert_equal %w[ss-ncenter-img ss-ncenter-replies ss-ncenter-footer], filhos
  end

  test "sem footer: o aviso fica como antes" do
    render_inline(central)
    assert_selector "li#avisos-item-a1 > a.ss-ncenter-main"
    assert_no_selector ".ss-ncenter-footer"
    assert_no_selector ".ss-ncenter-extra"
    assert_no_selector "li.has-extra"
  end
end
