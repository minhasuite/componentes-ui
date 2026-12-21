module Ss
  # Cartão de ação a confirmar (v0.15, par do SsChatActionCard): o que o assistente propõe fazer
  # ("Lançar despesa de R$ 45 no Nubank"), com os dados em linhas e Confirmar/Cancelar. Vai dentro
  # de uma mensagem do Ss::ChatComponent (ou sozinho). Os botões postam em confirm_url/cancel_url
  # pelo Turbo; a resposta troca o cartão (turbo_stream replace no id:) pelo mesmo cartão com
  # state: :confirmed / :cancelled / :failed (sem botões, com a frase do resultado).
  #
  #   render Ss::ChatActionComponent.new(id: dom_id(acao), title: "Lançar despesa", icon: ss_icon("credit-card", size: nil),
  #     rows: [["Valor", "R$ 45,00"], ["Cartão", "Nubank"], ["Categoria", "Mercado"]],
  #     confirm_url: confirmar_acao_path(acao), cancel_url: cancelar_acao_path(acao))
  #
  # state: :pending (padrão, com botões), :confirmed, :cancelled, :failed. result: troca a frase do
  # estado. danger: true pinta o Confirmar de vermelho (excluir, desfazer). Enviando, os botões
  # travam (aria-busy) para não confirmar duas vezes.
  #
  # v1.13.0: review_dialog: "id" põe "Ver alterações" (botão fantasma que abre o <dialog> com o
  # Ss::AiActionPreviewComponent, o antes e depois campo a campo; data-ss-dialog-open).
  #
  # v1.78.0 (cartão de aprovação da Minha Eva, par do SsChatActionCard(onEdit:, source:, expiresLabel:)):
  # edit_url: põe Editar (link) entre Cancelar e Confirmar; source: junta o nome do produto ao rótulo de cima
  # ("Ação proposta · Meu Gestor"); expires_label: a validade no pendente ("Vale até 19/12, 14:30"). Estados novos
  # :expired ("Venceu") e :replaced ("Substituído"), sem botões como os resolvidos.
  #
  # v1.82.0: pendente sem confirm_url:/cancel_url:/edit_url:/review_dialog: é só leitura (título, description: e validade).
  class ChatActionComponent < BaseComponent
    STATES = %i[pending confirmed cancelled failed expired replaced].freeze

    attr_reader :title, :rows, :state

    def initialize(title:, rows: [], id: nil, description: nil, icon: nil, confirm_url: nil, cancel_url: nil, state: :pending,
                   result: nil, confirm_label: nil, cancel_label: nil, danger: false, http_method: :post, review_dialog: nil,
                   edit_url: nil, edit_label: nil, source: nil, expires_label: nil, **rest)
      super(**rest)
      @title, @rows, @id, @description, @icon = title, rows.map { |(k, v)| [k.to_s, v] }, id, description, icon
      @confirm_url, @cancel_url, @result, @confirm_label, @cancel_label, @danger, @http_method =
        confirm_url, cancel_url, result, confirm_label, cancel_label, danger, http_method
      @review_dialog = review_dialog
      @edit_url, @edit_label, @source, @expires_label = edit_url, edit_label, source, expires_label
      @state = STATES.include?(state.to_s.to_sym) ? state.to_s.to_sym : :pending
    end

    def pending? = @state == :pending
    # v1.82.0: pendente sem nenhum botão (o produto só mostra a situação, ex.: o web da Minha Eva) não deixa a faixa vazia.
    def buttons? = [@confirm_url, @cancel_url, @edit_url, @review_dialog].any?(&:present?)
    def id = @id || "ss-act-#{object_id}"
    def icon = @icon.presence&.to_s&.html_safe
    def description = @description
    def danger? = @danger
    def review_dialog = @review_dialog
    def review_label = ss_t("trust.preview_review", default: "Ver alterações")
    def confirm_url = @confirm_url
    def cancel_url = @cancel_url
    def http_method = @http_method
    def confirm_label = @confirm_label || ss_t("chat.confirm", default: "Confirmar")
    def cancel_label = @cancel_label || ss_t("chat.cancel", default: "Cancelar")
    def edit_url = @edit_url
    def edit_label = @edit_label || ss_t("chat_approval.edit", default: "Editar")
    def expires_label = @expires_label

    def kicker
      base = ss_t("chat.action", default: "Ação proposta")
      @source.present? ? "#{base} · #{@source}" : base
    end

    def result
      @result || { confirmed: ss_t("chat.confirmed", default: "Feito"), cancelled: ss_t("chat.cancelled", default: "Cancelado"),
                   failed: ss_t("chat.failed", default: "Não deu certo"), expired: ss_t("chat_approval.expired", default: "Venceu"),
                   replaced: ss_t("chat_approval.replaced", default: "Substituído") }[@state]
    end

    def tone = { confirmed: "success", cancelled: "muted", failed: "danger", expired: "warn", replaced: "muted" }[@state]
  end
end
