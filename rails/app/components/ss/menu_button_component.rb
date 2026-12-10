module Ss
  # Botão com menu (v1.17): um gatilho com rótulo que abre a lista de ações do mesmo tipo ("Novo" → Cliente, Fornecedor),
  # no lugar de dois ou três botões de criar lado a lado. Montado sobre o .ss-menu (details/summary), com o teclado
  # nativo: Tab chega ao gatilho, Enter ou Espaço abre, Tab percorre os itens. O controller ss-menu fecha com Esc (o foco
  # volta ao gatilho), ao clicar fora, ao sair com o Tab, ao escolher um item e antes do cache do Turbo, e mantém a lista
  # dentro da tela.
  #
  #   render Ss::MenuButtonComponent.new(label: "Novo", icon: "plus", align: :end, items: [
  #     { label: "Cliente", single_label: "Novo cliente", href: new_person_path, icon: "user" },
  #     ({ label: "Fornecedor", single_label: "Novo fornecedor", href: new_person_path(role: "supplier"), icon: "truck" } if pode)
  #   ])
  #
  # items: [{ label:, href:, icon:, single_label: }]; os nil saem, então a condição de acesso fica na própria lista. Com 2
  # ou mais, o gatilho com o label: (single_label é ignorada); com 1, um Ss::ButtonComponent comum com o single_label do
  # item (v1.45.0: o rótulo de criar, "Novo cliente") ou, sem ela, o label do item (menus que não são de criar, como
  # "Mais"), e o icon: do gatilho (sem ele, o do item); sem nenhum, nada. No cabeçalho da página, o menu de criar vai
  # por último nas ações e com align: :end. icon: nome do ss_icon ou SVG já seguro. variant: :primary (padrão) ou :secondary (o .ss-menu-btn de
  # borda; com um item só, o botão :outline). align: :start (padrão, abre para a direita) ou :end (.is-end).
  class MenuButtonComponent < BaseComponent
    VARIANTS = { primary: :primary, secondary: :outline }.freeze

    def initialize(label:, items: [], icon: nil, variant: :primary, align: :start, **rest)
      super(**rest)
      @label, @icon = label, icon
      @items = Array(items).compact.map { |i| i.to_h.transform_keys(&:to_sym) }
      @variant = VARIANTS.key?(variant.to_s.to_sym) ? variant.to_s.to_sym : :primary
      @end = align.to_s == "end"
    end

    def render? = @items.any?

    def call
      return single if @items.one?

      tag.details(**root_attrs(class: classes("ss-menu", "ss-menu-button", ("is-end" if @end)),
                               data: { controller: "ss-menu", action: "toggle->ss-menu#toggled focusout->ss-menu#left" })) do
        safe_join([trigger, tag.div(safe_join(@items.map { item(_1) }), data: { ss_menu_target: "panel", action: "click->ss-menu#chosen" })])
      end
    end

    private

    def single
      it = @items.first
      render(Ss::ButtonComponent.new(label: it[:single_label].presence || it[:label], href: it[:href], icon: @icon.presence || it[:icon], variant: VARIANTS[@variant],
                                     css: @css, **@attrs))
    end

    def trigger
      tag.summary(class: ["ss-menu-btn", ("is-primary" if @variant == :primary)].compact.join(" "), data: { ss_menu_target: "trigger" }) do
        safe_join([svg(@icon), tag.span(@label), ss_icon("chevron-down", size: nil)].compact)
      end
    end

    def item(it) = link_to(safe_join([svg(it[:icon]), tag.span(it[:label])].compact), it[:href])

    def svg(icon)
      return nil if icon.blank?
      return icon if icon.respond_to?(:html_safe?) && icon.html_safe?

      ss_icon(icon.to_s, size: nil)
    end
  end
end
