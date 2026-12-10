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

    def texts_json = ComponentesUi::FormBuilder.datetime_texts(true).to_json

    def br(iso) = iso ? Date.iso8601(iso).strftime("%d/%m/%Y") : ""

    def to_min_text = ss_t("date_range.order", default: "A data final precisa ser igual ou depois da inicial.")

    # Um campo (De ou Até): o mesmo markup do f.ss_date_br_field.
    def date_field(side, name, iso, label)
      input_id = "#{id}-#{side == :from ? 'de' : 'ate'}"
      ctrl = { controller: "ss-date-field", ss_date_field_texts_value: texts_json }
      if side == :to
        ctrl[:ss_date_field_min_text_value] = to_min_text
        ctrl[:ss_date_field_min_value] = from if from
      end
      tag.div(class: "ss-field ss-date-br is-sized", data: ctrl) do
        safe_join([
          tag.label(label, for: input_id),
          tag.div(class: "ss-date-box") do
            safe_join([
              tag.input(type: "text", id: input_id, value: br(iso), class: "ss-input num ss-datetime-input", inputmode: "numeric",
                        autocomplete: "off", maxlength: 10, placeholder: ss_t("date_field.placeholder", default: "dd/mm/aaaa"),
                        data: { ss_date_field_target: "input", action: "input->ss-date-field#format keydown->ss-date-field#key" }),
              tag.button(ss_icon("calendar"), type: "button", class: "ss-date-btn",
                                                      "aria-label": ss_t("date_field.open", default: "Abrir calendário"),
                                                      "aria-haspopup": "dialog", "aria-expanded": "false",
                                                      data: { action: "ss-date-field#toggle", ss_date_field_target: "button" })
            ])
          end,
          tag.input(type: "hidden", name:, value: iso.to_s, data: { ss_date_field_target: "hidden", ss_date_range_target: side.to_s })
        ])
      end
    end
  end
end
