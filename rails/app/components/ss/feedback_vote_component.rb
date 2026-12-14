module Ss
  # v1.70.0 (meu-gestor#205, par do SsFeedbackVote): o voto "Útil / Não útil" num aviso da IA (insight, sugestão,
  # relatório). Dois botões com o polegar e o rótulo em texto (nunca só ícone), a pergunta opcional antes. Um form só
  # faz POST para url: com o campo name: (padrão "value") = "util" ou "nao_util", pelo botão tocado.
  #
  #   render Ss::FeedbackVoteComponent.new(url: insight_feedback_path(insight), value: insight.feedback)
  #   render Ss::FeedbackVoteComponent.new(url: ..., value: "util", question: false)              (sem a pergunta visível)
  #   render Ss::FeedbackVoteComponent.new(url: ..., error: "Não deu para gravar.", retry_value: "nao_util")
  #
  # value: o voto atual: o botão fica marcado (aria-pressed="true", cor da marca, polegar preenchido) e vira
  # type="button", então tocar de novo nele não envia nada; o outro troca o voto. question: nil usa o texto do idioma
  # ("Este aviso ajudou?"); false ou "" tira a pergunta visível (ela continua como aria-label do grupo).
  # useful_label:/not_useful_label: trocam os rótulos.
  #
  # Enviando: cada botão de enviar liga o ss-busy (o mesmo do Ss::ButtonComponent(busy:)): ao enviar, o form ganha
  # aria-busy (os outros botões travam, sem duplo envio, também fora do Turbo) e o tocado gira no lugar do polegar com
  # o texto "Enviando…"; o erro de rede do Turbo devolve tudo ao normal. sending: "util" renderiza esse estado pelo
  # servidor (o catálogo usa).
  #
  # error: a mensagem (true usa a do idioma, "Não deu para enviar seu voto."): sai embaixo, com role="alert", e o
  # "Tentar de novo" reenvia retry_value: (sem ele, só a mensagem). disabled: true desliga todos os botões (o voto
  # marcado continua visível). params: { aviso_id: 7 } vira campos escondidos; http_method: :patch troca o método.
  class FeedbackVoteComponent < BaseComponent
    VALUES = %w[util nao_util].freeze
    ICONS = { "util" => "thumb-up", "nao_util" => "thumb-down" }.freeze

    def initialize(url:, value: nil, name: "value", question: nil, useful_label: nil, not_useful_label: nil, error: nil,
                   retry_value: nil, disabled: false, sending: nil, params: {}, http_method: :post, id: nil, **rest)
      super(**rest)
      @url, @name, @question, @params, @http_method, @id = url, name.to_s, question, params || {}, http_method, id
      @value = value.to_s.presence_in(VALUES)
      @useful_label, @not_useful_label = useful_label, not_useful_label
      @error, @disabled = error, disabled
      @retry_value = retry_value.to_s.presence_in(VALUES)
      @sending = sending.to_s.presence_in(VALUES)
    end

    attr_reader :url, :name, :value, :params, :http_method, :retry_value, :sending

    def id = @id || "ss-feedback-vote-#{object_id}"
    def disabled? = @disabled == true
    def sending? = !@sending.nil?
    def error? = @error.present? && @error != false

    def default_question = ss_t("feedback_vote.question", default: "Este aviso ajudou?")
    # A pergunta visível (nil quando question: false/"").
    def question
      return nil if @question == false || (@question.is_a?(String) && @question.strip.empty?)

      @question.presence || default_question
    end

    def sending_label = ss_t("feedback_vote.sending", default: "Enviando…")
    def retry_label = ss_t("feedback_vote.retry", default: "Tentar de novo")
    def error_text = @error == true ? ss_t("feedback_vote.error", default: "Não deu para enviar seu voto.") : @error.to_s

    def label_for(v)
      v == "util" ? (@useful_label || ss_t("feedback_vote.useful", default: "Útil")) : (@not_useful_label || ss_t("feedback_vote.not_useful", default: "Não útil"))
    end

    # Os dois botões: o marcado é type="button" (não envia); os outros enviam name=value pelo ss-busy.
    def buttons
      VALUES.map do |v|
        selected = v == value
        busy = v == sending
        attrs = { class: "ss-feedback-vote-btn", "aria-pressed": selected.to_s, disabled: (disabled? || sending?) ? true : nil, "aria-busy": (busy ? "true" : nil) }
        if selected
          attrs[:type] = "button"
        else
          attrs.merge!(type: "submit", name: name, value: v, data: { controller: "ss-busy", ss_busy_label_value: sending_label })
        end
        { value: v, label: (busy ? sending_label : label_for(v)), icon: ICONS[v], attrs: attrs }
      end
    end

    def retry_attrs
      { type: "submit", name: name, value: retry_value, class: "ss-btn ss-btn-ghost ss-btn-sm ss-feedback-vote-retry",
        disabled: (disabled? || sending?) ? true : nil, data: { controller: "ss-busy", ss_busy_label_value: sending_label } }
    end

    def form_html = sending? ? { "aria-busy": "true" } : {}
  end
end
