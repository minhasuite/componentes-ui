module Ss
  # v1.61.0 (minhasuite/issues#265, par do SsAiInbox): a caixa da IA, a lista do que o assistente produziu
  # (sugestões, ações preparadas e relatórios). Recebe a lista inteira e filtra sozinha pelo filter: atual; o filtro é
  # o Ss::SegmentedComponent com links (Todos, Sugestões, Ações, Relatórios, cada um com a contagem), sem JS.
  #
  #   render Ss::AiInboxComponent.new(items: @itens, filter: params[:tipo], assistant: "Eva",
  #     filter_href: ->(slug) { caixa_path(tipo: slug) })
  #
  # Item (hash): { id:, kind: :suggestion | :action | :report, title:, summary:, at: (Time/DateTime com fuso, sai
  # relativo no Time.zone: "há 2 h", "ontem") ou at_text: (texto pronto), unread: true, href:, status: ("Expira em 3 h"),
  # status_tone: (:warn, :success…, o Ss::BadgeComponent) }. Cada linha é o Ss::ListItemComponent: ícone e nome do tipo
  # em texto, título, resumo numa linha (…), data em DM Mono e, se novo, o ponto e "Novo" em texto (o leitor de tela
  # ouve "Novo" antes do título).
  #
  # filter: :all/:suggestion/:action/:report ou o slug da URL ("todos", "sugestoes", "acoes", "relatorios"); nil = todos.
  # filter_href: recebe o slug e devolve a URL (padrão "?tipo=<slug>"). Vazio geral ("Nada por aqui ainda", com o nome
  # do assistente: assistant:, empty_title:, empty_text:) e vazio do filtro ("Nenhuma ação preparada", com "Ver todos").
  # A página chega pronta do servidor: sem carregando nem erro (o so_app do SsAsyncBody).
  #
  # O badge do menu com os novos é o badge: do item no Ss::AppShellComponent (0 some): AiInboxComponent.unread(itens).
  #
  # v1.72.0 (meu-financeiro#172): footer: (HTML, ex. o Ss::FeedbackVoteComponent) sai embaixo da linha, dentro do <li> e
  # fora do link (form e botões não ficam aninhados no <a>), alinhado ao título. Par do SsAiInboxItem(footer:).
  class AiInboxComponent < BaseComponent
    KINDS = %i[suggestion action report].freeze
    FILTERS = %i[all suggestion action report].freeze
    SLUGS = { all: "todos", suggestion: "sugestoes", action: "acoes", report: "relatorios" }.freeze
    ICONS = { suggestion: "light-bulb", action: "clipboard-check", report: "document-chart-bar" }.freeze
    TONES = { suggestion: :info, action: :accent, report: :success }.freeze

    # Quantos itens novos (o badge: do menu).
    def self.unread(items) = Array(items).count { |i| i.to_h.transform_keys(&:to_sym)[:unread] }

    # :action a partir de :action, "action", "acoes" ou "ações"; nil vira :all.
    def self.filter_key(value)
      return :all if value.blank?

      v = value.to_s.strip.downcase
      FILTERS.find { |f| f.to_s == v } || SLUGS.key(v) || SLUGS.key(v.unicode_normalize(:nfkd).gsub(/\p{Mn}/, "")) || :all
    end

    def initialize(items: [], filter: nil, filter_href: nil, assistant: nil, empty_title: nil, empty_text: nil, now: nil, **rest)
      super(**rest)
      @items = Array(items).map { |i| normalize(i) }
      @filter = self.class.filter_key(filter)
      @filter_href = filter_href || ->(slug) { "?tipo=#{slug}" }
      @assistant, @empty_title, @empty_text, @now = assistant, empty_title, empty_text, now
    end

    attr_reader :filter

    def items = @items
    def visible = @filter == :all ? @items : @items.select { |i| i[:kind] == @filter }
    def count(f) = f == :all ? @items.size : @items.count { |i| i[:kind] == f }
    def empty? = @items.empty?
    def assistant = @assistant.presence || ss_t("agent.assistant", default: "IA")
    def kind_name(kind) = ss_t("agent.kind_#{kind}", default: { suggestion: "Sugestão", action: "Ação preparada", report: "Relatório" }[kind])
    def new_label = ss_t("agent.inbox_new", default: "Novo")

    def segments
      FILTERS.map do |f|
        label = ss_t("agent.inbox_#{f == :all ? "all" : "#{f}s"}", default: { all: "Todos", suggestion: "Sugestões", action: "Ações", report: "Relatórios" }[f])
        { html: safe_join([tag.span(label), tag.span(count(f), class: "ss-ai-inbox-count")], " "),
          href: @filter_href.call(SLUGS[f]), current: f == @filter }
      end
    end

    def filter_label = ss_t("agent.inbox_label", default: "Tipo")

    def empty_title = @empty_title || ss_t("agent.inbox_empty_title", default: "Nada por aqui ainda")

    def empty_text
      @empty_text || ss_t("agent.inbox_empty_text", assistant:,
                                                    default: "Quando houver sugestões, ações para aprovar ou relatórios de %{assistant}, eles aparecem aqui.")
    end

    def filter_empty_title
      ss_t("agent.inbox_empty_#{@filter}s", default: { suggestion: "Nenhuma sugestão", action: "Nenhuma ação preparada", report: "Nenhum relatório" }[@filter])
    end

    def filter_empty_text = ss_t("agent.inbox_empty_filter_text", default: "Nada deste tipo por enquanto. O resto está em Todos.")
    def see_all = { label: ss_t("agent.inbox_see_all", default: "Ver todos"), url: @filter_href.call(SLUGS[:all]) }

    def when_text(item)
      return item[:at_text] if item[:at_text].present?
      return nil if item[:at].nil?

      ss_trust_ago(item[:at].in_time_zone, now: @now || Time.current)
    end

    def when_tag(item)
      text = when_text(item)
      return nil if text.blank?
      return text unless item[:at]

      tag.time(text, datetime: item[:at].in_time_zone.iso8601)
    end

    def subtitle(item)
      name = kind_name(item[:kind])
      item[:summary].present? ? "#{name} · #{item[:summary]}" : name
    end

    private

    def normalize(item)
      i = item.to_h.transform_keys(&:to_sym)
      kind = i[:kind].to_s.to_sym
      i.merge(kind: KINDS.include?(kind) ? kind : :suggestion, unread: i[:unread] ? true : false)
    end
  end
end
