module Ss
  # v1.139.0 (par do SsBoletoCard, minhasuite/meu-contador#3): o cartão de uma guia ou boleto a pagar. Serve ao DAS do
  # MEI (Meu Contador), às contas do Financeiro e aos títulos do Vendas. Só exibe: emitir a guia e saber que pagou é
  # do produto. Título e selo do estado, o valor grande com os centavos menores (ss_amount), o vencimento, a
  # composição com o total, a linha digitável em blocos (quebra entre os blocos, nunca no meio; cabe em 390 px) e o
  # "Copiar código" com retorno (ss-copy), que copia só os dígitos.
  #
  #   render(Ss::BoletoCardComponent.new(line: das.linha, amount_cents: das.total_cents, due_on: das.vencimento,
  #                                      title: "DAS de janeiro/2026", status: :open,
  #                                      rows: [{ label: "INSS", amount_cents: 7590 }, { label: "ISS", amount_cents: 500 }])) do |c|
  #     c.with_action { link_to "Ver detalhes", das_path(das), class: "ss-btn ss-btn-ghost" }
  #   end
  #
  # line: a linha digitável (47 ou 48 dígitos, com ou sem pontuação) ou o código de barras de 44 (vira a linha).
  # status: :open (aviso), :overdue (perigo), :paid (sucesso) ou :expired (neutro); status_label: troca o texto do selo.
  # :paid e :expired tiram a linha e o copiar; o valor fica. due_label: pronto ganha do due_on:. hint: false (ou "")
  # tira a dica. rows: só com amount_cents: sai a linha de total (total_label:, padrão "Total").
  class BoletoCardComponent < BaseComponent
    STATUSES = %i[open overdue paid expired].freeze
    TONES = { open: "warn", overdue: "danger", paid: "success", expired: "muted" }.freeze

    renders_many :actions

    attr_reader :status, :rows

    def initialize(line:, amount_cents: nil, due_on: nil, due_label: nil, title: nil, subtitle: nil, rows: [],
                   total_label: nil, status: nil, status_label: nil, hint: nil, **opts)
      super(**opts)
      @line = line.to_s
      @amount_cents = amount_cents
      @due_on = due_on
      @due_label = due_label
      @title = title
      @subtitle = subtitle
      @rows = Array(rows).map { |r| r.to_h.transform_keys(&:to_sym) }
      @total_label = total_label
      @status = STATUSES.include?(status.to_s.to_sym) ? status.to_s.to_sym : nil
      @status_label = status_label
      @hint = hint
    end

    def t(key, **o) = ss_t("br.#{key}", **o)
    def uid = @uid ||= "ss-boleto-#{object_id}"
    def title = @title.presence || t("boleto_card_title")
    def subtitle = @subtitle.presence

    # Os dígitos que vão para a área de transferência (o código de barras de 44 vira a linha).
    def digits
      d = ComponentesUi::Br.digits(@line)
      d.length == 44 ? (ComponentesUi::Br.boleto_line_from_barcode(d) || d) : d
    end

    def blocks = ComponentesUi::Br.format_boleto(digits).split
    def payable? = !%i[paid expired].include?(@status)
    def tone = TONES[@status]
    def status_text = @status && (@status_label.presence || t("boleto_card_status.#{@status}"))
    def amount? = !@amount_cents.nil?
    def amount_text = money(@amount_cents)
    def money(cents) = ss_money(cents.to_i / 100.0)
    def total? = @rows.any? && amount?
    def total_label = @total_label.presence || t("boleto_card_total")

    def due_text
      return @due_label.presence if @due_label.present?

      t("boleto_card_due", date: ss_date(@due_on)) if @due_on
    end

    def hint
      return nil if @hint == false || @hint == ""
      return @hint if @hint.present?

      case @status
      when :paid then t("boleto_card_paid_hint")
      when :expired then t("boleto_card_expired_hint")
      else t("boleto_card_hint")
      end
    end

    def root
      root_attrs(class: classes("ss-card", "ss-boleto-card"), data: { state: @status || "none" }, "aria-labelledby": "#{uid}-title")
    end
  end
end
