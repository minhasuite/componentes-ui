module Ss
  # Campo de busca solto para o ss-filter (v0.28): filtra a lista que já está na página, sem ir ao
  # servidor e sem <form> em volta (antes o produto embrulhava num ss_form_with GET só para hospedar o
  # campo). Lupa, rótulo só para o leitor de tela, Esc limpa. Vai dentro do data-controller="ss-filter".
  #
  #   <div data-controller="ss-filter">
  #     <%= render Ss::FilterInputComponent.new(label: "Buscar no manual", placeholder: "Filtrar os verbetes") %>
  #     … itens com data-ss-filter-target="item" …
  #   </div>
  #
  # label: o nome do campo (leitor de tela; padrão "Buscar na lista", do I18n); placeholder: (padrão o label);
  # id: (padrão gerado); value: começa preenchido (o ss-filter já aplica ao conectar). O resto vira atributo
  # do .ss-search (css:, data:).
  #
  # v1.101.0 · collapsible: true (busca secundária, ao lado das ações; par do SsSearchField(collapsible: true)):
  # fechada, só a lupa, que vira <button type="button"> com aria-label (o label), aria-controls (o campo) e
  # aria-expanded. Clique, Enter ou Espaço alargam a caixa (transição de CSS, v11010_busca_lupa_web.css) e põem o
  # foco no campo; o Stimulus ss-search-toggle cuida do abrir e fechar (o ss-filter não muda). Esc em dois
  # tempos: com texto, limpa (o ss-filter#clear) e fica aberta; vazia, fecha e devolve o foco à lupa. Sair do
  # foco com o campo vazio fecha; com texto, fica aberta. Com value: nasce aberta. align: :end (padrão, a lupa
  # no fim e o campo cresce para o início) ou :start. Sem collapsible:, o HTML de antes.
  #
  # v1.107.0 · name: (só com collapsible: true; busca que vai ao servidor num <form> GET do produto, sem ss-filter em
  # volta): o <input> ganha o name e perde o data-ss-filter-target e as actions do ss-filter; Enter envia o formulário
  # nativo. O Esc em dois tempos fica com o ss-search-toggle (data-ss-search-toggle-submit-value="true" na raiz): com
  # texto, limpa o campo e fica aberta (se o campo nasceu com value:, limpar também envia o formulário, para a lista
  # voltar inteira); vazio, fecha e devolve o foco à lupa. Sem name:, o HTML sai igual ao de antes.
  #   <%= ss_form_with url: conversas_path, method: :get do %>
  #     <%= render Ss::FilterInputComponent.new(collapsible: true, name: :q, label: "Buscar conversa", value: @q,
  #                                             data: { ss_search: true }) %>
  #   <% end %>
  # data: { ss_search: true } liga o "/" da moldura (v1.73.0): com a caixa fechada, ele a abre e põe o foco no campo.
  class FilterInputComponent < BaseComponent
    LUPA = %(<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" aria-hidden="true"><circle cx="11" cy="11" r="7"/><path stroke-linecap="round" d="m20 20-3.5-3.5"/></svg>).freeze

    def initialize(label: nil, placeholder: nil, id: nil, value: nil, collapsible: false, align: :end, name: nil, **rest)
      super(**rest)
      @label, @placeholder, @id, @value = label, placeholder, id, value
      @collapsible = collapsible
      @name = name.presence&.to_s
      @align = align.to_s == "start" ? "start" : "end"
    end

    def label = @label.presence || ss_t("filter_input.label", default: "Buscar na lista")
    def input_id = @id || "ss-filter-input-#{object_id}"

    def call
      return recolhivel if @collapsible

      tag.div(**root_attrs(class: classes("ss-search", "ss-filter-input"), role: "search")) do
        safe_join([
          LUPA.html_safe,
          tag.label(label, for: input_id, class: "ss-sr"),
          tag.input(type: "search", id: input_id, value: @value, placeholder: @placeholder.presence || label, autocomplete: "off",
                    data: { ss_filter_target: "input", action: "input->ss-filter#apply keydown.esc->ss-filter#clear" })
        ])
      end
    end

    private

    def aberta? = @value.present?

    def junta(*partes) = partes.compact.map(&:to_s).reject(&:empty?).join(" ")

    def recolhivel
      data_produto = @attrs[:data].to_h
      data = { controller: junta(data_produto[:controller], "ss-search-toggle"),
               action: junta(data_produto[:action], "focusout->ss-search-toggle#blur"),
               state: aberta? ? "open" : "closed", align: @align }
      data[:ss_search_toggle_submit_value] = "true" if @name
      tag.div(**root_attrs(class: classes("ss-search", "ss-filter-input", "is-collapsible"), role: "search", data:)) do
        safe_join([
          tag.button(LUPA.html_safe, type: "button", class: "ss-search-lupa", tabindex: (aberta? ? -1 : nil),
                                     aria: { label:, controls: input_id, expanded: aberta?.to_s },
                                     data: { ss_search_toggle_target: "button", action: "ss-search-toggle#open" }),
          tag.label(label, for: input_id, class: "ss-sr"),
          campo_recolhivel
        ])
      end
    end

    def campo_recolhivel
      comum = { type: "search", id: input_id, value: @value, placeholder: @placeholder.presence || label, autocomplete: "off" }
      if @name
        tag.input(**comum, name: @name, data: { ss_search_toggle_target: "input", action: "keydown.esc->ss-search-toggle#esc" })
      else
        tag.input(**comum, data: { ss_filter_target: "input", ss_search_toggle_target: "input",
                                   action: "input->ss-filter#apply keydown.esc->ss-search-toggle#esc keydown.esc->ss-filter#clear" })
      end
    end
  end
end
