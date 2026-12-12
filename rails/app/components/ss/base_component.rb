module Ss
  # Base dos componentes da gem. Convenções:
  # - Só classes .ss-* (CSS em app/assets/tailwind/componentes_ui) e tokens: nada de cor solta.
  # - Comportamento em controller Stimulus da gem (data-controller="ss-x").
  # - `css:` acrescenta classes do app no elemento raiz; `**attrs` vira atributo HTML.
  class BaseComponent < ViewComponent::Base
    # Os helpers da gem (ss_amount, ss_sparkline, ss_avatar...) também dentro dos componentes:
    # o on_load(:action_view) da engine não chega neles.
    include ComponentesUi::Helpers
    include ComponentesUi::TransitionHelpers # v1.9

    # v0.10.1: class: vale como css: (as duas somam). Antes o class: era trocado pela
    # classe do componente e sumia.
    def initialize(css: nil, **attrs)
      extra = attrs.key?(:class) ? attrs.delete(:class) : attrs.delete("class")
      @css = [css, extra].flatten.compact.reject { |c| c.to_s.strip.empty? }.join(" ").presence
      @attrs = attrs
    end

    private

    # v1.59.0: o campo de data pt-BR dos componentes de período (Ss::DateRangeComponent e Ss::PeriodPickerComponent),
    # o mesmo markup do f.ss_date_br_field: visível type=text (dd/mm/aaaa, teclado numérico, sem name, com o id do
    # <label>), botão do calendário da gem e o hidden com o name e o ISO (aaaa-mm-dd), que é o que vai no form.
    #   min:/min_text: o Até não aceita (e o calendário desliga) dia antes do De, com a mensagem do componente.
    #   invalid:/error:/error_id: o aviso do servidor (aria-invalid e aria-describedby no visível, .is-invalid no campo).
    #   hidden_data:/field_data:/error_data: os alvos do controller do componente no hidden, no .ss-field e no aviso.
    def ss_date_br_input(id:, name:, iso:, label:, min: nil, min_text: nil, invalid: false, error: nil, error_id: nil,
                         hidden_data: {}, field_data: {}, error_data: {})
      ctrl = { controller: "ss-date-field", ss_date_field_texts_value: ComponentesUi::FormBuilder.datetime_texts(true).to_json }
      ctrl[:ss_date_field_min_text_value] = min_text if min_text
      ctrl[:ss_date_field_min_value] = min if min
      text = iso ? Date.iso8601(iso).strftime("%d/%m/%Y") : ""
      aria = invalid ? { "aria-invalid": "true", "aria-describedby": error_id } : {}
      tag.div(class: ["ss-field", "ss-date-br", "is-sized", ("is-invalid" if invalid)].compact.join(" "), data: field_data.merge(ctrl)) do
        safe_join([
          tag.label(label, for: id),
          tag.div(class: "ss-date-box") do
            safe_join([
              tag.input(type: "text", id:, value: text, class: "ss-input num ss-datetime-input", inputmode: "numeric",
                        autocomplete: "off", maxlength: 10, placeholder: ss_t("date_field.placeholder", default: "dd/mm/aaaa"), **aria,
                        data: { ss_date_field_target: "input", action: "input->ss-date-field#format keydown->ss-date-field#key" }),
              tag.button(ss_icon("calendar"), type: "button", class: "ss-date-btn",
                                              "aria-label": ss_t("date_field.open", default: "Abrir calendário"),
                                              "aria-haspopup": "dialog", "aria-expanded": "false",
                                              data: { action: "ss-date-field#toggle", ss_date_field_target: "button" })
            ])
          end,
          (tag.small(error, class: "ss-field-error", id: error_id, data: error_data) if error),
          tag.input(type: "hidden", name:, value: iso.to_s, data: hidden_data.merge(ss_date_field_target: "hidden"))
        ].compact)
      end
    end

    # Classes do elemento raiz: as do componente + as do app.
    def classes(*base)
      [*base, @css].flatten.compact.reject { |c| c.to_s.empty? }.join(" ")
    end

    # Atributos extras do elemento raiz (data:, aria:, id: ...), para tag.div(**root_attrs).
    def root_attrs(**own)
      merged = @attrs.merge(own) { |key, a, b| key == :data || key == :aria ? a.to_h.merge(b.to_h) : b }
      merged
    end
  end
end
