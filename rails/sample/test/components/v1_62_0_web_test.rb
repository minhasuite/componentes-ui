require "test_helper"

# v1.62.0 · o Ss::ApprovalCardComponent ganha state: :failed (com failure_message:, sem Aprovar nem Recusar) e o
# notice: de mudança no pendente. Pares do SsApprovalState.failed e do SsApprovalCard(notice:). Origem: meu-gestor#198.
class V1620WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  LOCALES = Pathname(ComponentesUi::Engine.root).join("config/locales")
  AGORA = Time.zone.local(2026, 12, 14, 10)

  def cartao(**opts)
    Ss::ApprovalCardComponent.new(id: "ap", ai: true, assistant: "Eva", summary: "Pedido de compra: 3 itens", now: AGORA,
                                  expires_at: AGORA + 3.hours, approve_url: "/aprovar", reject_url: "/recusar", **opts)
  end

  test "versão 1.114.0; seção no README, linha em Versões e paridade" do
    assert_equal "1.114.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.62.0: cartão de aprovação com falha e aviso de mudança"
    assert_includes readme, "- `v1.62.0` ("
    assert_includes REPO.join("paridade.yml").read, "v1.62.0"
  end

  test "textos novos nos três idiomas" do
    %w[pt-BR en es].each do |loc|
      agent = YAML.load_file(LOCALES.join("componentes_ui.#{loc}.yml")).dig(loc, "componentes_ui", "agent")
      %w[state_failed failed_result notice_title].each { |k| assert agent[k].present?, "#{loc}: #{k}" }
    end
  end

  test "falhou: selo, 'Não deu para executar' e a mensagem; sem Aprovar, Recusar nem validade; Editar fica" do
    render_inline(cartao(state: :failed, failure_message: "Produto saiu da cópia.", edit_href: "/origem"))
    assert_selector "article.ss-approval.is-failed[data-state='failed']"
    assert_selector ".ss-approval-state", text: "Falhou"
    assert_selector ".ss-approval-failure[role='alert']", text: "Não deu para executar"
    assert_selector ".ss-approval-failure p", text: "Produto saiu da cópia."
    assert_no_selector "button", text: "Aprovar"
    assert_no_selector "button", text: "Recusar"
    assert_no_selector ".ss-approval-validity"
    assert_selector "a.ss-btn[href='/origem']", text: "Editar"
  end

  test "aviso de mudança só no pendente, título padrão ou do produto" do
    render_inline(cartao(notice: "Preço sugerido: de R$ 10,00 para R$ 11,00."))
    assert_selector ".ss-approval-notice[role='status'] strong", text: "O dado mudou"
    assert_selector ".ss-approval-notice p", text: "Preço sugerido"
    assert_selector "button", text: "Aprovar"

    render_inline(cartao(notice: "x", notice_title: "Mudou desde que preparei"))
    assert_selector ".ss-approval-notice strong", text: "Mudou desde que preparei"

    render_inline(cartao(notice: "x", state: :approved, decided_by: "Ana", decided_at: AGORA))
    assert_no_selector ".ss-approval-notice"
  end

  test "reject_prompt: o Recusar abre a caixa do motivo em vez de postar" do
    render_inline(cartao(reject_prompt: "recusar-1"))
    assert_selector "button[type='button'][data-ss-prompt-open='recusar-1']", text: "Recusar"
    assert_no_selector "form[action='/recusar']"
    assert_selector "form[action='/aprovar']"
  end

  test "falhou em inglês" do
    I18n.with_locale(:en) { render_inline(cartao(state: :failed)) }
    assert_selector ".ss-approval-state", text: "Failed"
    assert_selector ".ss-approval-failure", text: "Could not run it"
  end
end
