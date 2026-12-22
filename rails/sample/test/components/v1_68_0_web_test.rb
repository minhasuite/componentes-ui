require "test_helper"

# v1.68.0 · Ss::ConfirmDangerComponent(param:): o texto digitado vai no envio para o servidor conferir.
# Origem: minhasuite/issues#173 (excluir conta e zerar dados no Financeiro, no Vendas e no Gestor).
class V1680WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")

  def confirm(**opts)
    render_inline(Ss::ConfirmDangerComponent.new(name: "Mercado Bom Preço", url: "/conta", **opts))
  end

  test "versão 1.102.0; seção no README, linha em Versões, catálogo, vitrine e paridade" do
    assert_equal "1.102.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.68.0: texto digitado do ConfirmDanger no envio (param:)"
    assert_includes readme, "- `v1.68.0` ("
    assert_includes REPO.join("paridade.yml").read, "v1.68.0"
    assert_includes REPO.join("rails/catalogo/index.html").read, %(data-estado="com-param")
    assert_includes REPO.join("rails/sample/app/views/vitrine/retorno_avisos.html.erb").read, "param: :confirm"
  end

  test "com param: o campo tem name e pertence ao form do rodapé" do
    page = confirm(param: :confirm, method: :post)
    input = page.at_css("input.ss-input[data-ss-confirm-target=input]")
    form = page.at_css("form.ss-dialog-actions")
    assert_equal "confirm", input["name"]
    assert form["id"].present?
    assert_equal form["id"], input["form"]
    assert_equal "/conta", form["action"]
    assert page.css("form.ss-dialog-actions input[type=hidden]").none? { |h| h["name"] == "confirm" }, "nada de campo escondido extra"
  end

  test "param: aceita String" do
    page = confirm(param: "confirm_name")
    assert_equal "confirm_name", page.at_css("input.ss-input")["name"]
  end

  test "sem param: o campo não tem name nem form= e o form não ganha id (HTML de antes)" do
    page = confirm
    input = page.at_css("input.ss-input")
    assert_nil input["name"]
    assert_nil input["form"]
    assert_nil page.at_css("form.ss-dialog-actions")["id"]
  end

  test "dois diálogos na mesma página não dividem o form" do
    a = Ss::ConfirmDangerComponent.new(name: "A", url: "/a", param: :confirm)
    b = Ss::ConfirmDangerComponent.new(name: "B", url: "/b", param: :confirm)
    refute_equal a.form_id, b.form_id
  end
end
