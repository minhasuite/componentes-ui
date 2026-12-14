module Ss
  # v1.61.0 (minhasuite/issues#265, par do SsApprovalCard): o cartão de aprovação, que pede a autorização da pessoa
  # antes de mudar dado do negócio, para a ação preparada pela IA ou a aprovação humana (alçada, fluxo). O cartão não
  # executa nada: Aprovar e Recusar são forms (button_to, post por padrão) para as URLs do produto; Editar é link.
  #
  #   render Ss::ApprovalCardComponent.new(id: dom_id(acao), ai: true, assistant: "Eva",
  #     summary: "Criar pedido de compra: Laticínios Serra Azul, 3 itens, R$ 1.837,20",
  #     details: [["Fornecedor", "Laticínios Serra Azul"], ["Total", ss_money(183_720)]],
  #     reason: "O queijo acaba em 2 dias.", expires_at: acao.expira_em,
  #     approve_url: aprovar_acao_path(acao), reject_url: recusar_acao_path(acao), edit_href: edit_acao_path(acao),
  #     review_dialog: "previa-acao")
  #
  # summary: o que muda em texto de negócio pronto; details: [[rótulo, valor]] (valor em DM Mono); reason: o porquê, em
  # bloco rotulado. expires_at: (Time com fuso) sai no Time.zone: "Vale até 15/12 às 14h" ou, faltando menos de 24 h,
  # "Expira em 3 h" (now: fixa o agora no teste). review_dialog: "id" põe "Ver alterações", que abre o <dialog> com o
  # Ss::AiActionPreviewComponent (o mesmo padrão do Ss::ChatActionComponent). Editar some sem edit_href:.
  #
  # state: :pending (padrão; com a validade vencida vira :expired sozinho), :sending (o servidor renderiza com o
  # Aprovar carregando e o resto travado), :expired ("Expirou em …", sem botões; "Preparar de novo" só com
  # prepare_again_url:), :approved / :rejected ("Aprovado por <decided_by> em <decided_at>", sem botões). O nome do
  # estado vai em texto no selo do topo (a cor nunca é o único sinal). Ao enviar, o form trava os botões com o
  # ss-chat-action#busy que já existe e o Aprovar troca o texto pelo data-turbo-submits-with ("Aprovando…").
  # ai: true põe o .ss-ai-badge com o nome do assistente; sem ele, o rótulo é kicker: ("Aprovação").
  #
  # v1.62.0 (meu-gestor#198): state: :failed (a execução deu erro: "Não deu para executar" e a mensagem do produto em
  # failure_message:, sem Aprovar nem Recusar; Editar fica se houver edit_href:, para abrir a origem) e notice: (texto)
  # no pendente: o aviso de que o dado mudou desde a preparação, em bloco de alerta acima dos botões (título padrão
  # "O dado mudou", troque com notice_title:). reject_prompt: "id" troca o form do Recusar por um botão que abre o
  # Ss::PromptDialogComponent desse id (o motivo obrigatório; no app é o onReject que pergunta). Acréscimo: quem não
  # passa nada vê o mesmo de antes.
  class ApprovalCardComponent < BaseComponent
    STATES = %i[pending sending expired approved rejected failed].freeze
    STATE_ICONS = { pending: "clock", sending: "upload", expired: "x-circle", approved: "check-circle", rejected: "ban", failed: "exclamation-circle" }.freeze
    STATE_TONES = { pending: :accent, sending: :accent, expired: :muted, approved: :success, rejected: :muted, failed: :danger }.freeze

    def initialize(summary:, details: [], reason: nil, expires_at: nil, now: nil, state: :pending, decided_by: nil, decided_at: nil,
                   ai: false, assistant: nil, kicker: nil, approve_url: nil, reject_url: nil, edit_href: nil, review_dialog: nil,
                   prepare_again_url: nil, http_method: :post, id: nil, approve_label: nil, reject_label: nil, edit_label: nil,
                   failure_message: nil, notice: nil, notice_title: nil, reject_prompt: nil, **rest)
      super(**rest)
      @failure_message, @notice, @notice_title, @reject_prompt = failure_message, notice, notice_title, reject_prompt
      @summary, @details, @reason = summary, Array(details).map { |(k, v)| [k.to_s, v] }, reason
      @expires_at, @now, @decided_by, @decided_at = expires_at&.in_time_zone, now, decided_by, decided_at&.in_time_zone
      @ai, @assistant, @kicker = ai, assistant, kicker
      @approve_url, @reject_url, @edit_href, @review_dialog, @prepare_again_url = approve_url, reject_url, edit_href, review_dialog, prepare_again_url
      @http_method, @id = http_method, id
      @approve_label, @reject_label, @edit_label = approve_label, reject_label, edit_label
      st = state.to_s.to_sym
      @state = STATES.include?(st) ? st : :pending
    end

    attr_reader :failure_message, :reject_prompt, :summary, :details, :reason, :review_dialog, :edit_href, :approve_url, :reject_url, :prepare_again_url, :http_method

    def id = @id || "ss-approval-#{object_id}"
    def now = @now || Time.current
    def ai? = @ai

    # O estado que aparece: o pendente com a validade vencida é expirado.
    def state
      return :expired if @state == :pending && @expires_at && @expires_at <= now

      @state
    end

    def open? = %i[pending sending].include?(state)
    def failed? = state == :failed
    # O aviso de mudança só no pendente (no enviando ainda aparece: a pessoa aprovou a versão nova).
    def notice = (@notice.presence if open?)
    def notice_title = @notice_title.presence || ss_t("agent.notice_title", default: "O dado mudou")
    def failed_label = ss_t("agent.failed_result", default: "Não deu para executar")
    def sending? = state == :sending
    def state_name = ss_t("agent.state_#{state}", default: { pending: "Pendente", sending: "Enviando", expired: "Expirado", approved: "Aprovado", rejected: "Recusado", failed: "Falhou" }[state])
    def state_icon = STATE_ICONS[state]
    def state_tone = STATE_TONES[state]
    def assistant = @assistant.presence || ss_t("agent.assistant", default: "IA")
    def kicker = @kicker || ss_t("agent.approval_kicker", default: "Aprovação")
    def reason_label = ss_t("agent.approval_reason", default: "Por quê")
    def approve_label = @approve_label || ss_t("agent.approve", default: "Aprovar")
    def approving_label = ss_t("agent.approving", default: "Aprovando…")
    def reject_label = @reject_label || ss_t("agent.reject", default: "Recusar")
    def edit_label = @edit_label || ss_t("agent.edit", default: "Editar")
    def prepare_again_label = ss_t("agent.prepare_again", default: "Preparar de novo")
    def review_label = ss_t("trust.preview_review", default: "Ver alterações")

    # Menos de 24 h para vencer.
    def near? = @expires_at && (@expires_at - now) < 86_400

    def validity
      return nil unless open? && @expires_at

      if near?
        mins = [((@expires_at - now) / 60).floor, 1].max
        left = mins >= 60 ? ss_t("agent.hours", n: mins / 60, default: "%{n} h") : ss_t("agent.minutes", n: mins, default: "%{n} min")
        mold("agent.expires_in", "Expira em %{left}", left:)
      else
        mold("agent.valid_until", "Vale até %{date} às %{time}", **when_values(@expires_at))
      end
    end

    def result
      case state
      when :expired
        mold("agent.expired_on", "Expirou em %{date} às %{time}", **when_values(@expires_at)) if @expires_at
      when :approved
        mold("agent.approved_by", "Aprovado por %{name} em %{date} às %{time}", name: @decided_by.to_s, **when_values(@decided_at))
      when :rejected
        mold("agent.rejected_by", "Recusado por %{name} em %{date} às %{time}", name: @decided_by.to_s, **when_values(@decided_at))
      end
    end

    def button_form_data = { action: "submit->ss-chat-action#busy" }

    private

    def when_values(time)
      return { date: "", time: "" } unless time

      { date: ss_date(time, :day_month), time: ss_trust_clock(time) }
    end

    # O molde do I18n com as datas, horas e prazos em DM Mono (.ss-approval-num) e o nome em negrito.
    def mold(key, default, **values)
      template = ss_t(key, default:).to_s
      parts = template.split(/(%\{\w+\})/).map do |part|
        m = part.match(/\A%\{(\w+)\}\z/)
        next part unless m

        v = values[m[1].to_sym].to_s
        m[1] == "name" ? tag.strong(v) : tag.span(v, class: "ss-approval-num")
      end
      safe_join(parts)
    end
  end
end
