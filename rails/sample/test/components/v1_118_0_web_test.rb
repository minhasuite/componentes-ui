require "test_helper"

# v1.118.0 · responder aviso pelo controle da TV (minha-automacao-app#40): no web, o botão de resposta da central
# (Ss::NotificationCenterComponent actions:) aceita confirm: e confirm_title:, que viram data-turbo-confirm e
# data-turbo-confirm-title no form e abrem o Ss::ConfirmDialogComponent do layout; o Ss::ButtonComponent ganha o
# confirm_title:. Sem as chaves, o HTML é o de antes.
class V11180WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  AT = Time.zone.parse("2026-12-24 19:42")

  def central(actions)
    render_inline(Ss::NotificationCenterComponent.new(id: "nc", now: AT, items: [ { id: 1, title: "Alguém no portão", at: AT, actions: } ]))
  end

  def forms = page.native.css("form").select { |f| f.at_css("input[name=action_id]") }

  test "versão 1.118.0; seção no README, linha em Versões e paridade" do
    assert_equal "1.118.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.118.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.118.0: responder aviso pelo controle da TV"
    assert_includes readme, "- `v1.118.0` ("
    assert_includes readme, "ref: v1.118.0"
    assert_operator readme.index("## v1.118.0"), :<, readme.index("## v1.117.0")
    assert_includes REPO.join("paridade.yml").read, "v1.118.0:"
  end

  test "confirm: e confirm_title: vão no form do botão; o turbo_frame continua" do
    central([ { label: "Abrir o portão", href: "/avisos/1/responder", params: { action_id: "abrir" }, confirm: "Acionar Portão?", confirm_title: "Crítico" },
              { label: "Agora não", href: "/avisos/1/responder", params: { action_id: "nada" } } ])
    abrir, nada = forms
    assert_equal "Acionar Portão?", abrir["data-turbo-confirm"]
    assert_equal "Crítico", abrir["data-turbo-confirm-title"]
    assert_equal "_top", abrir["data-turbo-frame"]
    assert_nil nada["data-turbo-confirm"]
    assert_nil nada["data-turbo-confirm-title"]
    assert_equal "_top", nada["data-turbo-frame"]
  end

  test "sem as chaves (ou com elas vazias), o HTML é o de antes" do
    base = [ { label: "Agora não", href: "/avisos/1/responder", params: { action_id: "nada" } } ]
    antes = central(base).to_html
    assert_equal antes, central([ base.first.merge(confirm: nil, confirm_title: "") ]).to_html
    refute_includes antes, "turbo-confirm"
  end

  test "Ss::ButtonComponent(confirm_title:) põe o título; sem confirm:, nada" do
    render_inline(Ss::ButtonComponent.new(label: "Abrir", href: "/x", method: :post, confirm: "Abrir?", confirm_title: "Sensível"))
    form = page.native.at_css("form")
    assert_equal "Abrir?", form["data-turbo-confirm"]
    assert_equal "Sensível", form["data-turbo-confirm-title"]

    render_inline(Ss::ButtonComponent.new(label: "Abrir", href: "/x", method: :post, confirm_title: "Sensível"))
    refute page.native.at_css("form")["data-turbo-confirm-title"]
  end
end
