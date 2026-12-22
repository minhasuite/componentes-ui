module Ss
  # Esqueleto de carregamento com brilho que passa: shape :line, :table, :card, :list e (v1.41) :chart e :kpis.
  # Com frame: vira o recheio de um <turbo-frame loading="lazy"> que busca o conteúdo (v1.9: e o conteúdo
  # entra com crossfade e subida curta, pelo controller ss-skeleton).
  #   render Ss::SkeletonComponent.new(shape: :table, rows: 5)
  #   render Ss::SkeletonComponent.new(shape: :list, frame: { id: "ultimos", src: ultimos_path })
  #
  # v1.41.0 · blocos de painel por frame:
  #   - frame[:target] ("_top": links e formulários de dentro navegam a página, não o frame), frame[:class]
  #     (a grade do bloco final, para a página não pular), frame[:data] (somado ao controller ss-skeleton) e
  #     frame[:loading] (nil tira o atributo: o frame carrega na hora). Outras chaves viram atributos do frame.
  #   - Falha (resposta sem o frame, 4xx/5xx ou rede): o ss-skeleton troca o recheio por uma nota curta com
  #     "Tentar de novo" (common.load_failed / common.retry), sem a página de erro do Rails; o botão põe o
  #     esqueleto de volta e chama frame.reload().
  #   - shape :chart (título e barras; height: em px, padrão 220) e :kpis (cols: cartões de número lado a lado,
  #     a linha de KPIs do painel). css: com min-h-* segura a altura do bloco final.
  #   - Com bloco, o recheio do frame é o bloco num .ss-skel-group (vários esqueletos na grade do conteúdo final):
  #       render(Ss::SkeletonComponent.new(css: "grid gap-4 lg:grid-cols-3", frame: { ... })) { esqueletos }
  #   - v1.95.0: o conteúdo que chega no frame se revela com uma varredura da esquerda para a direita (.ss-skel-reveal,
  #     da direita em RTL) enquanto o esqueleto sai no mesmo ritmo. Para o crossfade de antes:
  #       frame: { id: "ultimos", src: ultimos_path, data: { ss_skeleton_reveal_value: "fade" } }
  #   - Frame que troca de conteúdo depois (painel lateral): classe .ss-frame-busy; com o [busy] do Turbo o
  #     conteúdo esmaece e não recebe clique enquanto a próxima carga chega.
  class SkeletonComponent < BaseComponent
    def initialize(shape: :line, lines: 3, rows: 4, cols: nil, height: 220, frame: nil, label: nil, **opts)
      super(**opts)
      @shape = shape.to_sym
      @lines = lines
      @rows = rows
      @cols = cols || { chart: 12, kpis: 3 }.fetch(@shape, 4)
      @height = height
      @frame = frame
      @label = label || ss_t("common.loading", default: "Carregando…")
    end

    def call
      style = ("--h:#{@height.to_i}px" if @shape == :chart)
      style = "--cols:#{@cols.to_i}" if @shape == :kpis
      # Com frame e bloco: o recheio é o bloco (vários esqueletos na grade do conteúdo final), num .ss-skel-group.
      return tag.turbo_frame(group, **frame_attrs) if @frame && content?

      body = tag.div(**root_attrs(class: classes("ss-skel", "is-#{@shape}"), role: "status", "aria-busy": "true", style: style)) do
        safe_join([tag.span(@label, class: "ss-sr"), shape])
      end
      return body unless @frame

      tag.turbo_frame(body, **frame_attrs)
    end

    private

    def group
      tag.div(**root_attrs(class: classes("ss-skel-group"), role: "status", "aria-busy": "true")) do
        safe_join([tag.span(@label, class: "ss-sr"), content])
      end
    end

    # v1.9: o ss-skeleton troca o esqueleto pelo conteúdo com crossfade e subida curta (v1.95.0: com a varredura, e o
    # crossfade com data: { ss_skeleton_reveal_value: "fade" }); v1.41: e mostra a nota com
    # "Tentar de novo" quando a carga falha (textos pelo idioma da página).
    def frame_attrs
      extra = @frame.except(:id, :src, :loading, :target, :class, :data)
      data = (@frame[:data] || {}).to_h.symbolize_keys
      controller = [ "ss-skeleton", data.delete(:controller) ].compact.join(" ")
      { id: @frame[:id], src: @frame[:src], loading: @frame.fetch(:loading, "lazy"), target: @frame[:target], class: @frame[:class],
        data: { controller: controller,
                ss_skeleton_failed_value: ss_t("common.load_failed", default: "Não deu para carregar este bloco."),
                ss_skeleton_retry_value: ss_t("common.retry", default: "Tentar de novo"), **data },
        **extra }.compact
    end

    def bar(css = nil, w = nil) = tag.i(class: css, style: (w ? "width:#{w}" : nil))
    WIDTHS = %w[92% 78% 64% 85% 56% 70%].freeze
    BARS = [ 46, 62, 38, 74, 55, 88, 66, 42, 80, 58, 70, 95 ].freeze

    def shape
      case @shape
      when :table
        safe_join([tag.div(safe_join(Array.new(@cols) { bar }), class: "ss-skel-row is-head"),
                   *Array.new(@rows) { |r| tag.div(safe_join(Array.new(@cols) { |c| bar(nil, WIDTHS[(r + c) % 6]) }), class: "ss-skel-row") }])
      when :card
        safe_join([bar("ss-skel-media"), bar("ss-skel-title", "60%"), *Array.new(@lines) { |i| bar(nil, WIDTHS[i % 6]) }])
      when :list
        safe_join(Array.new(@rows) { |i| tag.div(safe_join([bar("ss-skel-dot"), tag.span(safe_join([bar(nil, WIDTHS[i % 6]), bar("ss-skel-sub", "40%")])), bar("ss-skel-val")]), class: "ss-skel-item") })
      when :chart
        safe_join([bar("ss-skel-title", "45%"), bar("ss-skel-sub", "25%"),
                   tag.div(safe_join(Array.new(@cols) { |i| tag.i(style: "height:#{BARS[i % BARS.size]}%") }), class: "ss-skel-bars")])
      when :kpis
        safe_join(Array.new(@cols) { |i| tag.div(safe_join([bar("ss-skel-dot"), tag.span(safe_join([bar("ss-skel-sub", WIDTHS[i % 6]), bar("ss-skel-title", "35%")]))]), class: "ss-skel-kpi") })
      else
        safe_join(Array.new(@lines) { |i| bar(nil, i == @lines - 1 ? "55%" : WIDTHS[i % 6]) })
      end
    end
  end
end
