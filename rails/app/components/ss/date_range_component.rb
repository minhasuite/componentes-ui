module Ss
  # Período: De e Até no campo de data pt-BR da gem (v1.49.0: dd/mm/aaaa no visível, ISO no hidden com o from_name/
  # to_name, calendário da gem; o mesmo markup do f.ss_date_br_field) + atalhos (Hoje, 7 dias, Este mês, Mês passado).
  #   render Ss::DateRangeComponent.new(from_name: "de", to_name: "ate", from: params[:de], to: params[:ate])
  # from:/to: aceitam Date ou "aaaa-mm-dd". De depois de Até deixa o Até inválido ("A data final precisa ser igual ou
  # depois da inicial.").
  class DateRangeComponent < BaseComponent
    # Rótulos pt-BR de reserva; o texto sai de componentes_ui.date_range.shortcuts.<chave>.
    SHORTCUTS = { "today" => "Hoje", "7d" => "7 dias", "month" => "Este mês", "last_month" => "Mês passado" }.freeze

    attr_reader :from_name, :to_name, :from, :to, :legend, :shortcuts, :id

    def initialize(from_name:, to_name:, from: nil, to: nil, legend: nil, shortcuts: SHORTCUTS.keys, id: nil, **rest)
      super(**rest)
      @from_name, @to_name, @legend, @shortcuts = from_name, to_name, legend, shortcuts
      @from = ComponentesUi::FormBuilder.date_iso(from)
      @to = ComponentesUi::FormBuilder.date_iso(to)
      @legend ||= ss_t("date_range.legend", default: "Período")
      @id = id || "ss-range-#{SecureRandom.hex(3)}"
    end

    def shortcut_label(key) = ss_t("date_range.shortcuts.#{key}", default: SHORTCUTS.fetch(key))

    def to_min_text = ss_t("date_range.order", default: "A data final precisa ser igual ou depois da inicial.")

    # Um campo (De ou Até): o campo de data pt-BR do BaseComponent (o mesmo markup do f.ss_date_br_field).
    def date_field(side, name, iso, label)
      ss_date_br_input(id: "#{id}-#{side == :from ? 'de' : 'ate'}", name:, iso:, label:,
                       min: (from if side == :to), min_text: (to_min_text if side == :to),
                       hidden_data: { ss_date_range_target: side.to_s })
    end
  end
end
