module Ss
  # v1.16 · Novidades depois de entrar (par do showSsNewsDialog): o modal curto com o que saiu desde a última vez,
  # aberto sozinho na primeira tela depois do login. Até 3 itens (capa do vídeo, título, uma frase e "Ver vídeo"),
  # "Ver todas as novidades" e "Fechar". É um Ss::DialogComponent (Esc, X, Fechar e clique no fundo fecham; antes do
  # cache do Turbo ele fecha, e voltar não o reabre).
  #
  #   <%= render Ss::NewsDialogComponent.new(id: "novidades", all_url: "https://…/novidades/", more: 2, items: [
  #         { id: "pix-no-caixa", title: "Pix no caixa", text: "Uma frase.", date: Date.new(2026, 11, 26),
  #           image: "https://…/capa.jpg", video_url: "https://…/video.mp4" }]) %>
  #
  # items: do mais novo para o mais antigo; só os 3 primeiros aparecem (o resto soma em more:). more: quantas
  # novidades além das mostradas ("E mais 2 em Ver todas as novidades"). Sem image:, o item fica sem capa; sem
  # video_url:, sem o "Ver vídeo". Os links abrem em outra aba. O "já vi" é do produto: o modal só aparece quando ele
  # renderiza (o produto marca como visto ao mostrar ou no evento `close` do <dialog>).
  class NewsDialogComponent < BaseComponent
    MAX = 3
    PLAY = %(<svg viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M8 5.5v13a1 1 0 0 0 1.5.86l11-6.5a1 1 0 0 0 0-1.72l-11-6.5A1 1 0 0 0 8 5.5z"/></svg>).freeze

    def initialize(items:, all_url: nil, id: "ss-news", more: 0, title: nil, subtitle: nil, open: true, **opts)
      super(**opts)
      list = Array(items)
      @items = list.first(MAX)
      @more = more.to_i + [list.size - MAX, 0].max
      @all_url, @id, @open = all_url, id, open
      @title = title || ss_t("news_dialog.title", default: "Novidades")
      @subtitle = subtitle || ss_t("news_dialog.subtitle", default: "O que mudou desde a sua última visita")
    end

    def render? = @items.any?

    def call
      render(Ss::DialogComponent.new(id: @id, title: @title, subtitle: @subtitle, open: @open, size: :md,
                                     icon: ss_icon("sparkles", size: nil), css: classes("ss-news-dialog"), **@attrs)) do |d|
        d.with_footer { footer }
        safe_join([tag.ol(safe_join(@items.each_with_index.map { |it, i| item(it, i) }), class: "ss-news-list"), more_note].compact)
      end
    end

    private

    def item(it, i)
      title = it[:title].to_s
      video = it[:video_url].presence
      date = it[:date]
      date_tag = if date.respond_to?(:strftime) then tag.time(ss_date(date), datetime: date.to_date.iso8601, class: "ss-news-date num")
                 elsif date.present? then tag.small(date, class: "ss-news-date")
                 end
      cover = it[:image].presence && cover(it[:image], video, title)
      text = safe_join([date_tag, tag.h3(title, class: "ss-news-title"), (tag.p(it[:text], class: "ss-news-text") if it[:text].present?),
                        (watch(video, title) if video)].compact)
      tag.li(class: classes("ss-news-item", ("has-cover" if cover)), style: "--i:#{i}", data: { id: it[:id] }) do
        safe_join([cover, tag.div(text, class: "ss-news-body")].compact)
      end
    end

    def cover(src, video, title)
      img = tag.img(src: src, alt: "", loading: "lazy", decoding: "async")
      return tag.span(img, class: "ss-news-cover") unless video

      # A capa também abre o vídeo, mas fica fora da ordem do Tab (o "Ver vídeo" é o alvo do teclado e do leitor).
      link_to(video, class: "ss-news-cover", target: "_blank", rel: "noopener", tabindex: -1, "aria-hidden": "true") do
        safe_join([img, tag.span(PLAY.html_safe, class: "ss-news-play")])
      end
    end

    def watch(video, title)
      label = ss_t("news_dialog.watch", default: "Ver vídeo")
      link_to(video, class: "ss-btn ss-btn-ghost ss-btn-sm ss-news-watch", target: "_blank", rel: "noopener",
                     "aria-label": "#{label}: #{title} #{ss_t('app_shell.external', default: '(abre em outra aba)')}") do
        safe_join([PLAY.html_safe, tag.span(label)])
      end
    end

    def external_sr = tag.span(" #{ss_t('app_shell.external', default: '(abre em outra aba)')}", class: "ss-sr")

    def more_note
      return if @more <= 0

      text = ss_t("news_dialog.more", count: @more, default: @more == 1 ? "E mais 1 novidade em Ver todas as novidades." : "E mais %{count} novidades em Ver todas as novidades.")
      tag.p(text, class: "ss-news-more")
    end

    def footer
      close = ss_t("common.close", default: "Fechar")
      safe_join([
        (if @all_url
           link_to(@all_url, class: "ss-btn ss-btn-outline ss-news-all", target: "_blank", rel: "noopener") do
             safe_join([ss_icon("external-link", size: nil), tag.span(ss_t("news_dialog.all", default: "Ver todas as novidades")), external_sr])
           end
         end),
        tag.button(close, type: "button", class: "ss-btn ss-btn-primary ss-news-close", data: { action: "ss-dialog#close" }, autofocus: true)
      ].compact)
    end
  end
end
