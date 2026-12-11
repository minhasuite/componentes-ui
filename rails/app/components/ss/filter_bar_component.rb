module Ss
  # Barra de filtros por GET: visões salvas em abas, busca, chips dos filtros ativos
  # (com × que tira o filtro) e "+ Filtro" com as opções. Tudo é link ou form GET:
  # funciona sem JS, com Turbo e com o botão voltar.
  #
  #   render Ss::FilterBarComponent.new(
  #     views: [{ label: "Todos", params: {} }, { label: "Vencidos esta semana", params: { status: "vencido", periodo: "semana" }, count: 4 }],
  #     filters: [{ param: :status, label: "Situação", options: [["Pago", "pago"], ["Vencido", "vencido"]] }],
  #     search: :q, placeholder: "Buscar cliente ou número")
  #
  # v0.10.3:
  # - Filtro de vários valores: { param: :tag, multiple: true, options: [...] } usa tag[] na URL;
  #   cada valor vira um chip (o × tira só aquele) e "+ Filtro" acrescenta. Valor em array
  #   (?tag[]=a&tag[]=b) também é lido em filtro simples (um chip por valor).
  # - A busca leva todos os filtros ativos em campos escondidos, arrays (name[]) e hashes
  #   (name[k]) inclusive.
  # - url: com query ("/pontos?site_id=3") mantém esses parâmetros em todo link, na busca e no
  #   "Limpar filtros" (que tira só os filtros, não o site_id).
  #
  # v1.24.0 (Lançamentos do meu-financeiro, minhasuite/meu-financeiro#90). Tudo opcional: sem os parâmetros novos o
  # HTML é o de antes.
  # - Filtro livre (sem options:): { param: :from, label: "De", value_label: ->(v) { ... } } vira chip com × mas não
  #   entra na lista do "+ Filtro". Faixa: { param: [:min_amount, :max_amount], label: "Valor",
  #   value_label: ->(min, max) { ... } } dá um chip só, e o × tira os dois. Sem value_label: o valor cru.
  # - with_fields { campos }: os campos livres (datas, faixa de valor) dentro do painel do "+ Filtro", num form GET
  #   que leva os demais filtros em campos escondidos e termina em "Aplicar" (fields_label: é o título do grupo).
  # - search_form: e fields_form: { frame:, turbo_action:, autosubmit:, **html }: frame: = data-turbo-frame,
  #   turbo_action: = data-turbo-action, autosubmit: liga o ss-autosubmit (Integer = delay em ms; true = o padrão).
  #   O resto vira atributo do <form>. Com autosubmit: na busca entra um <noscript> "Filtrar".
  # - shortcut: "/" põe aria-keyshortcuts na busca e "/" (fora de campo e sem diálogo aberto) foca nela.
  #   v1.53.0: a busca com shortcut: ganha data-ss-search, e quem trata o "/" é a moldura (Ss::AppShellComponent,
  #   ss-shell#slash); o ss-filter-bar não escuta mais o teclado. Sem a moldura na página, o "/" não faz nada.
  # Com a busca num turbo-frame, a barra não é redesenhada a cada letra: o ss-filter-bar leva o texto da busca para
  # os links (chips, opções) e para o form dos campos na hora do clique.
  #
  # v1.33.0 (minhasuite/issues#178). Tudo opcional: sem os parâmetros novos o HTML é o de antes.
  # - period: { from: :from, to: :to, label: "Período" }: o Ss::DateRangeComponent (atalhos Hoje, 7 dias, Este mês,
  #   Mês passado e os campos De/Até) no topo do form dos campos livres, e um chip só "Período: 01/12/2026–07/12/2026"
  #   ("a partir de …" / "até …" com uma data) cujo × tira as duas. As datas são um filtro livre de faixa
  #   (param: [from, to]): ficam fora dos campos escondidos do form. legend:/shortcuts: vão para o DateRange.
  # - view_param: :origem: a visão atual é a que bate só nesse parâmetro (params: {} vale quando ele está ausente) e o
  #   link da visão mantém a busca e os filtros (tira só a page). Sem view_param:, a regra de antes (todos os filtros).
  class FilterBarComponent < BaseComponent
    IGNORE = %w[page sort dir].freeze

    renders_one :fields

    def initialize(views: [], filters: [], search: :q, placeholder: nil, url: nil, params: nil,
                   search_form: nil, fields_form: nil, fields_label: nil, shortcut: nil, period: nil, view_param: nil, **opts)
      super(**opts)
      @views = views
      @period = period&.to_h
      @view_param = view_param&.to_s
      @filters = @period ? [*filters, period_filter] : filters
      @search_form = search_form&.to_h
      @fields_form = fields_form&.to_h
      @fields_label = fields_label
      @shortcut = shortcut.presence
      @search = search&.to_s
      @placeholder = placeholder || ss_t("filter_bar.placeholder", default: "Buscar")
      @path, query = url.to_s.split("?", 2)
      @path = nil if url.nil?
      @base = query.present? ? Rack::Utils.parse_nested_query(query) : {}
      @params = params
    end

    # Parâmetros fixos do url: (ficam em todo link e no "Limpar filtros").
    attr_reader :base

    def current
      @current ||= base.merge(
        (@params || (helpers.request&.query_parameters rescue {}) || {}).to_h.deep_stringify_keys
      ).reject { |_, v| blank_value?(v) }
    end

    def multiple?(f) = !!f[:multiple]

    # Valores de um parâmetro como lista (aceita "a", ["a", "b"] e { "0" => "a" }).
    def values_of(param)
      v = current[param.to_s]
      list = case v
             when Array then v
             when Hash then v.values
             when nil then []
             else [v]
             end
      list.map(&:to_s).reject(&:blank?)
    end

    # Filtros ativos: [{ param:, label:, value_label:, value:, href: }] — um por valor (filtro livre: um por filtro).
    def active
      @filters.flat_map do |f|
        next [free_chip(f)].compact if free?(f)

        values_of(f[:param]).map do |v|
          opt = f[:options].find { |(_, val)| val.to_s == v }
          { param: f[:param].to_s, label: f[:label], value_label: opt ? opt[0] : v, value: v,
            href: remove_href(f[:param], v) }
        end
      end
    end

    # Filtro sem options: (data, faixa de valor): só chip, fora da lista do "+ Filtro".
    def free?(f) = f[:options].nil?
    def option_filters = @filters.reject { free?(_1) }
    def free_params = @filters.select { free?(_1) }.flat_map { Array(_1[:param]).map(&:to_s) }

    def view_current?(view)
      return view[:params].to_h.stringify_keys[@view_param].to_s == current[@view_param].to_s if @view_param

      want = normalize(view[:params].to_h.deep_stringify_keys)
      have = normalize(current.except(*IGNORE, @search, *base.keys))
      want == have
    end

    def href(params)
      q = params.reject { |_, v| blank_value?(v) }.to_query
      q.empty? ? (@path || "?") : "#{@path}?#{q}"
    end
    def view_href(view)
      own = view[:params].to_h.deep_stringify_keys
      return href(current.except("page", @view_param).merge(own)) if @view_param

      href(base.merge(own).merge(@search => current[@search]))
    end

    # Tira o filtro (ou só aquele valor, quando há vários).
    def remove_href(param, value = nil)
      rest = values_of(param) - [value.to_s]
      p = current.except(param.to_s, "page")
      p[param.to_s] = rest if value && rest.any?
      href(p)
    end

    def add_href(param, value, multiple: false)
      v = multiple ? (values_of(param) | [value.to_s]) : value
      href(current.except("page").merge(param.to_s => v))
    end

    def option_current?(f, value) = values_of(f[:param]).include?(value.to_s)
    def clear_href = href(base)

    # Campos escondidos do form dos campos livres: os filtros ativos menos os do próprio form.
    def fields_hidden
      q = current.except("page", *free_params).to_query
      q.split("&").map { |kv| kv.split("=", 2).map { |x| CGI.unescape(x.to_s) } }
    end

    def fields_label = @fields_label || ss_t("filter_bar.fields", default: "Período e valor")
    def menu? = option_filters.any? || fields? || period?

    # Form dos campos livres: os do app (with_fields) e/ou o período. Só com o período, o título do grupo é a legenda
    # do próprio DateRange.
    def fields_form? = fields? || period?
    def fields_heading? = fields? || @fields_label.present?
    def period? = !@period.nil?

    def period_range
      Ss::DateRangeComponent.new(
        from_name: @period[:from].to_s, to_name: @period[:to].to_s,
        from: values_of(@period[:from]).first, to: values_of(@period[:to]).first,
        legend: @period[:legend] || period_label, shortcuts: @period[:shortcuts] || Ss::DateRangeComponent::SHORTCUTS.keys,
        class: "ss-fb-period", id: @period[:id]
      )
    end
    def live? = !!(@shortcut || @search_form&.dig(:frame))
    def shortcut = @shortcut

    # ss-filter-bar na raiz só com a busca num frame ou com atalho (soma ao data-controller/action do app).
    def live_attrs
      return {} unless live?

      app = (@attrs[:data] || {}).to_h
      { data: { controller: [app[:controller], "ss-filter-bar"].compact.join(" "),
                action: [app[:action], "click->ss-filter-bar#follow submit->ss-filter-bar#sync"].compact.join(" ") } }
    end

    # Atributos do <form> da busca e do dos campos (frame:, turbo_action:, autosubmit:, resto em HTML).
    # Só o input agenda (Enter envia na hora): o change do blur reenviaria o frame no mesmo clique que leva a um
    # filtro, e a visita do frame (turbo_action) cancelaria a da página.
    def search_form_attrs = form_attrs(@search_form, "input->ss-autosubmit#queue")
    def fields_form_attrs = form_attrs(@fields_form, "change->ss-autosubmit#now")
    def search_autosubmit? = @search_form&.dig(:autosubmit).present?

    # Campos escondidos da busca: [[nome, valor]], com name[] e name[k] para array e hash.
    def hidden_fields
      q = current.except(@search, "page").to_query
      q.split("&").map { |kv| kv.split("=", 2).map { |x| CGI.unescape(x.to_s) } }
    end
    def hidden_params = current.except(@search, "page")
    def query = current[@search]
    def search? = !@search.nil?
    def url = @path
    attr_reader :views, :filters, :placeholder

    private

    def form_attrs(opts, action)
      return {} if opts.blank?

      o = opts.dup
      frame, turbo_action, auto = o.delete(:frame), o.delete(:turbo_action), o.delete(:autosubmit)
      data = (o.delete(:data) || {}).to_h.dup
      data[:turbo_frame] = frame if frame
      data[:turbo_action] = turbo_action if turbo_action
      if auto.present?
        data[:controller] = [data[:controller], "ss-autosubmit"].compact.join(" ")
        data[:ss_autosubmit_delay_value] = auto if auto.is_a?(Integer)
        data[:action] = [data[:action], action].compact.join(" ")
      end
      o.merge(data: data)
    end

    def period_label = @period[:label] || ss_t("filter_bar.period", default: "Período")

    def period_filter
      { param: [@period[:from], @period[:to]], label: period_label,
        value_label: ->(from, to) { period_text(from, to) } }
    end

    def period_text(from, to)
      a, b = period_date(from), period_date(to)
      return "#{a}–#{b}" if a && b
      return ss_t("filter_bar.period_from", default: "a partir de %{date}", date: a) if a

      ss_t("filter_bar.period_to", default: "até %{date}", date: b)
    end

    def period_date(v)
      return nil if v.blank?

      Date.iso8601(v.to_s).strftime("%d/%m/%Y")
    rescue ArgumentError
      v.to_s
    end

    def free_chip(f)
      params = Array(f[:param]).map(&:to_s)
      vals = params.map { |p| values_of(p).first }
      return nil if vals.all?(&:blank?)

      fmt = f[:value_label]
      text = fmt ? fmt.call(*vals) : vals.compact.join("–")
      p = current.except("page", *params)
      { param: params.join(","), label: f[:label], value_label: text, value: vals.compact.join(","), href: href(p) }
    end

    def blank_value?(v)
      case v
      when Array then v.all? { blank_value?(_1) }
      when Hash then v.values.all? { blank_value?(_1) }
      else v.blank?
      end
    end

    def normalize(h) = h.transform_values { |v| v.is_a?(Array) ? v.map(&:to_s).sort : v.is_a?(Hash) ? v.transform_values(&:to_s) : v.to_s }
  end
end
