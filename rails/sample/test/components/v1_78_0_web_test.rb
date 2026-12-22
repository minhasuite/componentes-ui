require "test_helper"

# v1.78.0 · Ss::ChatActionComponent como cartão de aprovação da Minha Eva: Editar entre Cancelar e Confirmar, o nome
# do produto no rótulo, a validade no pendente e os estados Venceu e Substituído. Origem: minhasuite/minha-eva#1.
class V1780WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")

  def cartao(**o)
    Ss::ChatActionComponent.new(id: "apr", title: "Criar pedido de compra", source: "Meu Gestor", expires_label: "Vale até 19/12, 14:30",
                                rows: [["Itens", "3"]], confirm_url: "/c", edit_url: "/e", cancel_url: "/x", **o)
  end

  test "versão 1.100.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.100.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.78.0: cartão de aprovação no chat (Editar, produto, validade, Venceu)"
    assert_includes readme, "- `v1.78.0` ("
    assert_includes REPO.join("paridade.yml").read, "v1.78.0"
    cat = REPO.join("rails/catalogo/index.html").read
    assert_includes cat, %(data-comp="ss-chat-approval")
    assert_includes cat, %(data-estado="vencido")
  end

  test "pendente: Cancelar, Editar e Confirmar nessa ordem, produto e validade" do
    render_inline(cartao)
    assert_selector ".ss-chat-action-kicker", text: "Ação proposta · Meu Gestor"
    assert_selector ".ss-chat-action-expires", text: "Vale até 19/12, 14:30"
    assert_selector ".ss-chat-action-btns a.ss-chat-action-edit[href='/e']", text: "Editar"
    labels = page.all(".ss-chat-action-btns .ss-btn").map { _1.text.strip.presence || _1[:value] }
    assert_equal %w[Cancelar Editar Confirmar], labels
  end

  test "sem edit_url e source fica como antes" do
    render_inline(Ss::ChatActionComponent.new(title: "x", confirm_url: "/c", cancel_url: "/x"))
    assert_no_selector ".ss-chat-action-edit"
    assert_no_selector ".ss-chat-action-expires"
    assert_selector ".ss-chat-action-kicker", exact_text: "Ação proposta"
  end

  test "Venceu e Substituído: sem botões e sem a validade" do
    { expired: ["Venceu", "warn"], replaced: ["Substituído", "muted"] }.each do |st, (frase, tom)|
      render_inline(cartao(state: st))
      assert_selector ".ss-chat-action.is-#{st}"
      assert_selector ".ss-chat-action-result[data-tone=#{tom}][role=status]", text: frase
      assert_no_selector ".ss-chat-action-btns"
      assert_no_selector ".ss-chat-action-expires"
    end
  end

  test "textos em en e es; edit_label troca" do
    I18n.with_locale(:en) { render_inline(cartao) }
    assert_selector ".ss-chat-action-edit", text: "Edit"
    I18n.with_locale(:es) { render_inline(cartao(state: :expired)) }
    assert_selector ".ss-chat-action-result", text: "Venció"
    render_inline(cartao(edit_label: "Ajustar"))
    assert_selector ".ss-chat-action-edit", text: "Ajustar"
  end
end
