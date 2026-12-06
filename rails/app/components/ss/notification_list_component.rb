module Ss
  # Lista curta de avisos (v0.25): o miolo do Ss::NotificationBellComponent, também devolvido pela URL src: do sino
  # (com frame_id:, embrulhado no <turbo-frame> que ele espera). Cada item: ícone no quadradinho do tom, título
  # (negrito quando não lido), texto em até duas linhas, quando e o ponto de não lido.
  #
  #   render Ss::NotificationListComponent.new(frame_id: "ss-bell-list", items: [
  #     { title: "Portão aberto", text: "Há 10 min", time: "há 2 min", href: aviso_lido_path(a), method: :patch, unread: true,
  #       icon: "bell", tone: :danger }])
  #
  # href: sem method: vira <a>; com method: (:patch, :post…) vira um button_to (ex. abrir marca como lida e leva ao
  # destino). empty: texto da lista vazia (componentes_ui.bell.empty).
  #
  # v1.27.0, botões no item (minhasuite/issues#128, ex. "Correto" / "Falso alarme" num alerta da IA), opcional:
  #   actions: [{ label:, href:, method: (:post; :get = link), params: {}, variant: (:outline) }]  até 3 botões
  # pequenos (Ss::ButtonComponent size: :sm) dentro do <li>, depois da linha e fora do form/link dela, alinhados ao
  # texto; params: vão como campos escondidos do button_to. Sem actions: o HTML é o de antes.
  class NotificationListComponent < BaseComponent
    TONES = %i[accent success warn danger muted].freeze
    MAX_ACTIONS = 3

    def initialize(items: [], empty: nil, frame_id: nil, **rest)
      super(**rest)
      @items = Array(items).map { |i| i.to_h.transform_keys(&:to_sym) }
      @empty = empty
      @frame_id = frame_id
    end

    def call
      body = if @items.empty?
               tag.p(@empty || ss_t("bell.empty", default: "Nenhum aviso por aqui."), class: "ss-bell-empty")
             else
               tag.ul(safe_join(@items.map { item(_1) }), **root_attrs(class: classes("ss-bell-list")))
             end
      @frame_id ? content_tag("turbo-frame", body, id: @frame_id, target: "_top") : body
    end

    private

    def item(it)
      css = ["ss-bell-item", ("is-unread" if it[:unread])].compact.join(" ")
      inner = safe_join([
        (tag.span(svg(it[:icon]), class: ["ss-icon-tile", ("is-#{it[:tone]}" if TONES.include?(it[:tone]&.to_sym))].compact.join(" ")) if it[:icon].present?),
        tag.span(class: "ss-bell-text") do
          safe_join([tag.span(it[:title], class: "ss-bell-title"), (tag.span(it[:text], class: "ss-bell-note") if it[:text].present?),
                     (tag.span(it[:time], class: "ss-bell-time") if it[:time].present?)].compact)
        end,
        (tag.span(tag.span(ss_t("bell.unread_one", default: "não lido"), class: "ss-sr"), class: "ss-bell-dot") if it[:unread])
      ].compact)
      row = if it[:href] && it[:method].present? && it[:method].to_s != "get"
              render(ButtonComponent.new(href: it[:href], method: it[:method], variant: :bare, css: css, form: { class: "contents" })) { inner }
            elsif it[:href]
              link_to(it[:href], class: css) { inner }
            else
              tag.div(inner, class: css)
            end
      btns = actions(it)
      btns ? tag.li(safe_join([row, btns]), class: "has-actions") : tag.li(row)
    end

    # v1.27.0: botões do item, fora do form/link da linha (form e botão não aninham).
    def actions(it)
      list = Array(it[:actions]).map { _1.to_h.transform_keys(&:to_sym) }.select { _1[:label].present? && _1[:href].present? }
                                .first(MAX_ACTIONS)
      return if list.empty?

      btns = list.map do |a|
        method = (a[:method].presence || :post).to_s.downcase
        render(ButtonComponent.new(label: a[:label], href: a[:href], method: (method unless method == "get"), params: a[:params].presence,
                                   variant: a[:variant] || :outline, size: :sm, form: { class: "contents" }))
      end
      label = (ss_t("bell.actions", title: it[:title], default: "Ações: %{title}") if it[:title].present?)
      tag.div(safe_join(btns), class: ["ss-bell-actions", ("has-icon" if it[:icon].present?)].compact.join(" "),
                               role: "group", "aria-label": label)
    end

    def svg(icon)
      return icon if icon.respond_to?(:html_safe?) && icon.html_safe?

      ss_icon(icon.to_s, size: nil)
    end
  end
end
