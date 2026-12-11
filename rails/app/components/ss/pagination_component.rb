module Ss
  # Paginação solta (fora da DataTable): anterior, números com reticências e próxima, no
  # visual do pager da tabela (.ss-dt-pager) com o anel que desliza (ss-indicator).
  #   render Ss::PaginationComponent.new(page: @pagy.page, pages: @pagy.pages, url: ->(p) { pedidos_path(page: p) })
  #   render Ss::PaginationComponent.new(page: 3, pages: 12, params: request.query_parameters, total: 230)
  # Sem url: nem params:, usa a query da requisição e troca só o param (padrão :page).
  # Com 1 página ou menos, não renderiza nada. Textos do I18n (componentes_ui.pagination.*).
  #
  # v1.53.0: pagy: (qualquer objeto com page, pages, from, to e count; não depende da gem pagy) liga o
  # contador ao lado dos botões, o rodapé padrão das listas da suíte:
  #   render Ss::PaginationComponent.new(pagy: @pagy, params: request.query_parameters)
  #   → "21–40 de 230 registros" + botões; com 1 página só "7 registros" (sem botões); com 0, nada.
  # Contador à esquerda e botões à direita; abaixo de 640px empilham centrados. inset: true é o rodapé
  # dentro de card (borda em cima e respiro interno, sem margem). Sem pagy:, tudo como antes (total: "N itens").
  #
  # v0.10.1: anterior/próxima e as reticências são SVG (a suíte não usa ‹ › … em Unicode).
  # prev_icon:/next_icon: trocam o ícone (SVG ou HTML já seguro). As mesmas constantes
  # (PREV, NEXT, GAP) servem o pager da DataTable.
  class PaginationComponent < BaseComponent
    PREV = %(<svg class="ss-pg-ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" aria-hidden="true"><path stroke-linecap="round" stroke-linejoin="round" d="M15 6l-6 6 6 6"/></svg>).html_safe.freeze
    NEXT = %(<svg class="ss-pg-ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" aria-hidden="true"><path stroke-linecap="round" stroke-linejoin="round" d="M9 6l6 6-6 6"/></svg>).html_safe.freeze
    GAP = %(<svg class="ss-pg-dots" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><circle cx="5" cy="12" r="1.7"/><circle cx="12" cy="12" r="1.7"/><circle cx="19" cy="12" r="1.7"/></svg>).html_safe.freeze

    attr_reader :page, :pages

    def initialize(page: nil, pages: nil, pagy: nil, url: nil, params: nil, param: :page, total: nil, around: 1, label: nil,
                   prev_icon: nil, next_icon: nil, inset: false, **opts)
      super(**opts)
      @prev_icon = safe_icon(prev_icon) || PREV
      @next_icon = safe_icon(next_icon) || NEXT
      @pagy = pagy
      if pagy
        page = pagy.page
        pages = pagy.pages
      end
      @inset = inset
      @pages = pages.to_i
      @page = page.to_i.clamp(1, [@pages, 1].max)
      @url = url
      @params = params
      @param = param.to_s
      @total = total
      @around = around.to_i
      @label = label
    end

    # Com pagy: aparece se há registro (1 página mostra só o contador); sem ele, só com 2 páginas ou mais.
    def render? = @pagy ? count.positive? : pages > 1

    def call
      buttons = pages > 1
      data = buttons ? { controller: "ss-indicator", ss_indicator_key_value: "pagination" } : {}
      css = classes("ss-dt-pager", "ss-pagination", ("is-counted" if @pagy), ("is-inset" if @inset), ("is-single" unless buttons))
      tag.nav(**root_attrs(class: css, "aria-label": @label || ss_t("pagination.label", default: "Paginação"), data:)) do
        safe_join([counter_tag || total_tag, *(buttons ? [prev_tag, *items.map { |n| item_tag(n) }, next_tag] : [])].compact)
      end
    end

    # v1.53.0: o texto do contador ("21–40 de 230 registros"; com 1 página, "7 registros").
    def counter_text
      return unless @pagy

      if pages > 1
        ss_t("pagination.range", from: ss_number(@pagy.from), to: ss_number(@pagy.to), count: ss_number(count),
                                 default: "%{from}–%{to} de %{count} registros")
      else
        # O plural escolhido à mão para o número ir já formatado (1.230) no %{count}.
        ss_t("pagination.count.#{count == 1 ? "one" : "other"}", count: ss_number(count),
                                                                 default: count == 1 ? "%{count} registro" : "%{count} registros")
      end
    end

    # Janela de páginas: 1 … 4 5 6 … 20 (a mesma conta do pager da DataTable).
    def items
      nums = ([1, pages] + ((page - @around)..(page + @around)).to_a).select { _1.between?(1, pages) }.uniq.sort
      nums.each_with_index.flat_map { |n, i| i.positive? && n - nums[i - 1] > 1 ? [:gap, n] : [n] }
    end

    def href(n)
      return @url.call(n) if @url.respond_to?(:call)

      base = (@params || (helpers.request&.query_parameters rescue nil) || {}).to_h.transform_keys(&:to_s)
      query = base.merge(@param => n).to_query
      "#{@url.is_a?(String) ? @url : ""}?#{query}"
    end

    private

    def safe_icon(html) = (html if html.respond_to?(:html_safe?) && html.html_safe?)

    def count = @pagy.count.to_i

    def counter_tag
      text = counter_text
      tag.span(text, class: "ss-dt-total num") if text
    end

    def total_tag
      return unless @total

      tag.span(ss_t("pagination.total", count: @total, default: "%{count} itens"), class: "ss-dt-total num")
    end

    def prev_tag
      label = ss_t("pagination.previous", default: "Página anterior")
      page > 1 ? link_to(@prev_icon, href(page - 1), rel: "prev", "aria-label": label) : tag.span(@prev_icon, "aria-disabled": "true", "aria-label": label)
    end

    def next_tag
      label = ss_t("pagination.next", default: "Próxima página")
      page < pages ? link_to(@next_icon, href(page + 1), rel: "next", "aria-label": label) : tag.span(@next_icon, "aria-disabled": "true", "aria-label": label)
    end

    def item_tag(n)
      return tag.span(GAP, class: "ss-dt-gap", "aria-hidden": "true") if n == :gap

      aria = ss_t("pagination.page", page: n, default: "Página %{page}")
      tag.a(n, href: href(n), class: "num", "aria-label": aria, "aria-current": (n == page ? "page" : nil))
    end
  end
end
