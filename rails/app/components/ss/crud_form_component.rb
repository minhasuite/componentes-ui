module Ss
  # Formulário de cadastro em dois modos (v1.53.0, minhasuite/issues#203): o mesmo new/edit abre no
  # modal global do layout (Ss::DialogComponent global: true) ou em página, pelo mesmo controller.
  #
  #   <%= render(Ss::CrudFormComponent.new(title: "Nova tabela de preço", back: price_lists_path)) do |c| %>
  #     <%= ss_form_with model: @list do |f| %>
  #       <%= f.ss_text_field :name, label: "Nome", required: true %>
  #       <%= c.actions(f, save_and_new: @list.new_record?) %>
  #     <% end %>
  #   <% end %>
  #   <%= link_to "Nova tabela", new_price_list_path, data: { turbo_frame: "modal" } %>   (na lista)
  #
  # - modal: (true/false). Padrão: turbo_frame_request? (o link com data-turbo-frame="modal" abre no modal;
  #   o link direto para /new ou /edit, ou o 422 de um envio da página, abre em página).
  # - Modal: <turbo-frame id="modal"> (frame_id:; padrão o frame que pediu, senão "modal") com o cabeçalho do
  #   diálogo (.ss-dialog-panel-head: título, subtítulo e o X com data-ss-dialog-dismiss), o aviso de salvo
  #   (notice:, padrão o flash[:notice], para o "Salvar e criar outro" que volta ao formulário limpo) e o conteúdo.
  # - Página: Ss::PageComponent com "Voltar" (back:) e o conteúdo num card (size: :md 32rem, :lg 44rem, a
  #   largura do modal); card: false tira o card (o conteúdo traz o dele).
  # - c.actions(f, save_and_new:, **) é o Ss::FormActionsComponent do modo: no modal, preso no fim do painel e
  #   o Cancelar fecha; na página, solto e o Cancelar volta para back:. save_and_new: true põe o "Salvar e criar
  #   outro" (name="save_and_new", data-ss-dialog-keep-open) **só no modal** (regra da ux-design: nunca no editar
  #   nem na página). O bloco de c.actions entra antes do Salvar, como no Ss::FormActionsComponent.
  class CrudFormComponent < BaseComponent
    SIZES = %i[md lg].freeze

    attr_reader :title, :subtitle, :back

    def initialize(title:, back:, subtitle: nil, modal: nil, frame_id: nil, notice: :flash, size: :md, card: true,
                   close_label: nil, **rest)
      super(**rest)
      @title, @back, @subtitle, @modal, @frame_id = title, back, subtitle, modal, frame_id
      @notice, @card, @close_label = notice, card, close_label
      @size = SIZES.include?(size.to_s.to_sym) ? size.to_s.to_sym : :md
    end

    def before_render
      # Título da aba na página (o modal não troca o título do documento).
      helpers.content_for(:title, title) if !modal? && helpers.respond_to?(:content_for) && !helpers.content_for?(:title)
    end

    def modal?
      return @modal unless @modal.nil?

      @modal = helpers.respond_to?(:turbo_frame_request?) && helpers.turbo_frame_request? ? true : false
    end

    def frame_id
      @frame_id || (helpers.turbo_frame_request_id if helpers.respond_to?(:turbo_frame_request_id)).presence || "modal"
    end

    def card? = @card != false
    def close_label = @close_label || ss_t("common.close", default: "Fechar")
    def heading_id = "#{frame_id}-crud-title"

    def notice
      return nil unless modal?
      return @notice unless @notice == :flash

      helpers.respond_to?(:flash) ? helpers.flash[:notice].presence : nil
    end

    def root_classes = classes("ss-crud-form", modal? ? "is-modal" : "is-page", "is-#{@size}")

    # Rodapé do modo atual (ver o topo).
    def actions(form = nil, save_and_new: false, save_and_new_label: nil, **opts, &block)
      extra = block ? helpers.capture(&block) : nil
      more = save_and_new && modal? ? save_and_new_button(save_and_new_label) : nil
      args = modal? ? { dialog: true } : { dialog: false, sticky: false, cancel_href: back }
      inner = safe_join([extra, more].compact)
      helpers.render(Ss::FormActionsComponent.new(form:, **args, **opts)) { inner }
    end

    private

    def save_and_new_button(label)
      label ||= ss_t("crud_form.save_and_new", default: "Salvar e criar outro")
      tag.button(label, type: "submit", name: "save_and_new", value: "1", class: "ss-btn ss-btn-outline",
                        data: { ss_dialog_keep_open: "", turbo_submits_with: ss_t("common.saving", default: "Salvando…") })
    end
  end
end
