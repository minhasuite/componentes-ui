module Ss
  # Ações no fim de uma linha de tabela/lista (v0.18): no computador (dispositivo com hover de
  # verdade: mouse/trackpad) aparecem ao passar o mouse na linha ou ao focar nela; no toque (celular,
  # tablet) ficam sempre à vista. CSS puro do Tailwind 4: @media (hover: hover) and (pointer: fine);
  # nada de @custom-variant hover no produto. Abertas também com o menu (popover/details) aberto.
  #
  #   <%= render Ss::RowActionsComponent.new(edit: edit_conta_path(c), destroy: conta_path(c), confirm: "Remover a conta?") %>
  #   <%= render(Ss::RowActionsComponent.new) do %>…botões e menu próprios…<% end %>
  #
  # edit: URL do Editar (abre no diálogo global: edit_frame: "modal"; nil = navega); destroy: URL do
  # Remover (button_to DELETE; confirm: põe data-turbo-confirm, o Ss::ConfirmDialogComponent global
  # mostra); edit_label:/destroy_label:; icons: true = botões só de ícone (lápis/lixeira) com o rótulo
  # no aria-label e na dica; reveal: false = sempre à vista. O bloco vem depois do Editar e antes do
  # Remover. Na Ss::DataTableComponent, use t.actions { |row| … } (mesma regra).
  #
  # Fora de tabela: a "linha" é o tr, li, .ss-item, .ss-row, .ss-card ou [data-ss-row] mais próximo.
  #
  # v1.85.0, swipe: true (par do SsSwipeAction(endActions:) do app): no toque ((hover: none) ou (pointer: coarse)),
  # as ações ficam atrás da linha e arrastar a linha para a esquerda as mostra, cada uma como botão com ícone e
  # rótulo (Editar e o neutro na cor da marca, Remover/.ss-btn-danger/.is-danger no perigo). Soltar da metade da
  # largura aberta em diante deixa a linha aberta; antes, ela volta; tocar fora, tocar na linha, rolar a página ou
  # abrir outra linha fecha (uma aberta por página); Tab até um botão abre. A ação é só no toque no botão (o Remover
  # continua pelo data-turbo-confirm). Arraste vertical continua rolando (touch-action: pan-y). Com o mouse
  # ((hover: hover) and (pointer: fine)) nada muda: aparecem ao passar o mouse, como acima. Dentro de tr (tabela)
  # o swipe é ignorado e as ações ficam à vista no toque, como sem ele. Stimulus ss-row-swipe; CSS em
  # v1850_row_swipe_web.css. Sem swipe: o HTML é o mesmo de antes.
  #
  #   <%= render(Ss::RowActionsComponent.new(destroy: item_path(i), confirm: "Apagar?", destroy_label: "Apagar", swipe: true)) do %>
  #     <%= button_to item_archive_path(i), class: "ss-btn ss-btn-ghost ss-btn-sm" do %><%= ss_icon("archive", size: nil, css: "ss-row-swipe-icon") %>Arquivar<% end %>
  #   <% end %>
  class RowActionsComponent < BaseComponent
    def initialize(edit: nil, destroy: nil, confirm: nil, edit_label: nil, destroy_label: nil, edit_frame: "modal",
                   icons: false, reveal: true, method: :delete, swipe: false, **rest)
      super(**rest)
      @edit, @destroy, @confirm, @edit_frame, @icons, @reveal, @method = edit, destroy, confirm, edit_frame, icons, reveal, method
      @swipe = swipe
      @edit_label = edit_label || ss_t("common.edit", default: "Editar")
      @destroy_label = destroy_label || ss_t("common.remove", default: "Remover")
    end

    def call
      tag.div(**root_attrs(**own_attrs)) do
        safe_join([edit_button, (content if content.present?), destroy_button].compact)
      end
    end

    private

    def own_attrs
      return { class: classes("ss-row-actions", ("is-reveal" if @reveal)) } unless @swipe

      { class: classes("ss-row-actions", ("is-reveal" if @reveal), "is-swipe"), data: { controller: "ss-row-swipe" } }
    end

    # v1.85.0: no modo de arrastar, o botão mostra ícone e rótulo (só no toque; com o mouse, o desenho de antes).
    def swipe_icon(name)
      ss_icon(name, size: nil, css: "ss-row-swipe-icon") if @swipe
    end

    def swipe_label(text)
      tag.span(text, class: "ss-row-swipe-label", "aria-hidden": true) if @swipe
    end

    def edit_button
      return unless @edit

      data = @edit_frame ? { turbo_frame: @edit_frame } : {}
      if @icons
        link_to(@edit, class: "ss-icon-btn is-sm", title: @edit_label, "aria-label": @edit_label, data:) do
          safe_join([ss_icon("pencil", size: nil), swipe_label(@edit_label)].compact)
        end
      elsif @swipe
        link_to(@edit, class: "ss-btn ss-btn-ghost ss-btn-sm", data:) { safe_join([swipe_icon("pencil"), @edit_label]) }
      else
        link_to(@edit_label, @edit, class: "ss-btn ss-btn-ghost ss-btn-sm", data:)
      end
    end

    def destroy_button
      return unless @destroy

      form = { class: "ss-row-actions-form", data: (@confirm ? { turbo_confirm: @confirm, turbo_confirm_tone: "danger" } : {}) }
      if @icons
        button_to(@destroy, method: @method, class: "ss-icon-btn is-sm is-danger", title: @destroy_label, "aria-label": @destroy_label, form:) do
          safe_join([ss_icon("trash", size: nil), swipe_label(@destroy_label)].compact)
        end
      elsif @swipe
        button_to(@destroy, method: @method, class: "ss-btn ss-btn-danger ss-btn-sm", form:) { safe_join([swipe_icon("trash"), @destroy_label]) }
      else
        button_to(@destroy_label, @destroy, method: @method, class: "ss-btn ss-btn-danger ss-btn-sm", form:)
      end
    end
  end
end
