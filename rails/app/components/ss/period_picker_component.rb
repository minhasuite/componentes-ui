module Ss
  # v1.46.0 · seletor de período dos relatórios (minhasuite/issues#209): o mês com setas
  # (‹ Outubro 2026 ›), os atalhos (Hoje, 7/30/90/180 dias, Este mês, Mês passado) e os campos
  # De/Até, numa peça só. Funciona sem JS: as setas e os atalhos são links GET que trocam
  # from/to (calculados aqui) e mantêm os outros parâmetros da query (group, by, seller_id…).
  # O atalho que bate com o período sai marcado (aria-current) já do servidor; o título do mês
  # só aparece quando o intervalo é um mês inteiro (ou o mês corrente até hoje), senão fica
  # "Período personalizado" e as setas partem do mês do from.
  #
  #   render Ss::PeriodPickerComponent.new(from: @from, to: @to)                  # dentro do form GET
  #   render Ss::PeriodPickerComponent.new(from: @from, to: @to, shortcuts: %w[today 7d 30d 90d month last_month])
  #   render Ss::PeriodPickerComponent.new(days_param: :days, days: @days, shortcuts: %w[30d 90d 180d],
  #                                        show_month: false, show_range: false)   # só atalhos ?days=N
  #
  # Com JS (ss-period-picker): clicar num atalho dentro de um <form> preenche De/Até e dispara
  # UM change (no campo Até, que sobe até o form); ← → com o foco no mês trocam o mês (o
  # ss-month-switcher de sempre, por composição).
  #
  # v1.59.0 · De/Até usam o campo de data pt-BR da gem (o mesmo markup do f.ss_date_br_field e do
  # DateRange): o visível é type=text em dd/mm/aaaa (com o id do label), o hidden leva from_name/to_name
  # em aaaa-mm-dd e o calendário é o da gem. O min do Até segue o De no navegador (dias antes do De
  # ficam desligados) e Até antes do De sai .is-invalid com aria-invalid no visível. Params iguais.
  class PeriodPickerComponent < BaseComponent
    # Rótulos pt-BR de reserva; o texto sai de componentes_ui.period_picker.shortcuts.<chave>
    # ("Nd" sai de period_picker.days com count).
    SHORTCUTS = { "today" => "Hoje", "7d" => "7 dias", "30d" => "30 dias", "90d" => "90 dias", "180d" => "180 dias",
                  "month" => "Este mês", "last_month" => "Mês passado" }.freeze
    DEFAULT_SHORTCUTS = %w[today 7d 30d month last_month].freeze

    attr_reader :from_name, :to_name, :from, :to, :shortcuts, :id, :days_param, :days

    def initialize(from: nil, to: nil, from_name: :from, to_name: :to, shortcuts: DEFAULT_SHORTCUTS, show_month: true,
                   show_range: true, days_param: nil, days: nil, legend: nil, today: nil, id: nil, **rest)
      super(**rest)
      @from_name, @to_name = from_name.to_s, to_name.to_s
      @from, @to = self.class.parse_date(from), self.class.parse_date(to)
      @shortcuts = Array(shortcuts).map(&:to_s).select { |k| self.class.known?(k) }
      @days_param = days_param&.to_s
      @days = days&.to_i
      @show_month = show_month && !@days_param
      @show_range = show_range && !@days_param
      @legend = legend
      @today = today&.to_date
      @id = id || "ss-period-#{SecureRandom.hex(3)}"
    end

    def self.parse_date(v)
      case v
      when nil, "" then nil
      when Date, Time, DateTime, ActiveSupport::TimeWithZone then v.to_date
      else Date.iso8601(v.to_s) rescue nil
      end
    end

    def self.known?(key) = SHORTCUTS.key?(key) || key.match?(/\A\d+d\z/)

    def today = @today ||= Date.current
    def show_month? = @show_month
    def show_range? = @show_range
    def legend = @legend || ss_t("period_picker.legend", default: "Período")

    # [from, to] de um atalho; "Nd" = de hoje−(N−1) até hoje (igual ao "7 dias" do DateRange).
    def range_of(key)
      case key
      when "today" then [today, today]
      when "month" then [today.beginning_of_month, today.end_of_month]
      when "last_month" then [today.prev_month.beginning_of_month, today.prev_month.end_of_month]
      else
        n = key.to_i
        [today - (n - 1), today]
      end
    end

    def days_of(key) = key.match?(/\A\d+d\z/) ? key.to_i : nil

    def shortcut_label(key)
      return ss_t("period_picker.shortcuts.#{key}", default: SHORTCUTS.fetch(key)) if %w[today month last_month].include?(key)

      ss_t("period_picker.days", count: key.to_i, default: "%{count} dias")
    end

    def shortcut_active?(key)
      if @days_param
        days_of(key) == @days
      elsif key == "month"
        from == today.beginning_of_month && [today.end_of_month, today].include?(to)
      else
        [from, to] == range_of(key)
      end
    end

    def shortcut_href(key)
      return query_href(@days_param => days_of(key)) if @days_param

      a, b = range_of(key)
      query_href(from_name => a.iso8601, to_name => b.iso8601)
    end

    # Mês do período: from = 1º dia de M e to = último dia de M (ou hoje, no mês corrente).
    def month
      return @month if defined?(@month)

      @month = if from && to && from == from.beginning_of_month &&
                  (to == from.end_of_month || (from.beginning_of_month == today.beginning_of_month && to == today))
        from
      end
    end

    def base_month = month || (from || today).beginning_of_month
    def prev_month = base_month.prev_month
    def next_month = base_month.next_month

    def month_href(m) = query_href(from_name => m.iso8601, to_name => m.end_of_month.iso8601)

    def title_of(m)
      name = ss_months[m.month - 1].to_s
      "#{name[0].to_s.upcase}#{name[1..]} #{m.year}"
    end

    def custom_label = ss_t("period_picker.custom", default: "Período personalizado")
    def month_label = ss_t("month_switcher.label", default: "Mês")
    def prev_label = ss_t("month_switcher.previous", default: "Mês anterior")
    def next_label = ss_t("month_switcher.next", default: "Próximo mês")
    def shortcuts_label = ss_t("period_picker.shortcuts_label", default: "Atalhos de período")
    def from_label = ss_t("period_picker.from", default: "De")
    def to_label = ss_t("period_picker.to", default: "Até")

    def inverted? = from && to && from > to
    def invalid_text = ss_t("period_picker.invalid", default: "A data final precisa ser igual ou depois da inicial.")

    # Nomes dos meses para o JS montar o título ao preencher De/Até por atalho.
    def months_json = ss_months.to_a.to_json

    def chevron(d) = %(<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="#{d}"/></svg>).html_safe

    private

    # A URL atual com os parâmetros trocados, mantendo os outros (menos page, que volta à 1ª).
    def query_href(changes)
      query = request.query_parameters.except("page").merge(changes.transform_keys(&:to_s))
      "#{request.path}?#{query.to_query}"
    end
  end
end
