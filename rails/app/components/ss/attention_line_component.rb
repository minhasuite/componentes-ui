module Ss
  # v1.136.0 (ui-design 4b, par do SsAttentionLine): a linha que resume os avisos da tela, logo abaixo do herói.
  # Sem item não renderiza nada. Com um item só de link, a linha é o título dele com o link. Com dois ou mais (ou um
  # item com ações), a linha é um botão "N coisas pedem atenção ›" que abre a lista num Ss::DialogComponent (folha
  # de baixo no celular, caixa no desktop; Esc, X e clique no fundo fecham), com o link e as ações de cada item e o
  # footer: no fim. Tudo numa cor só, a do tom mais grave presente (danger > warn > success/info/accent; no empate,
  # o primeiro), pelo token (--danger/--warn/...), nunca cor literal. No máximo 2 linhas, com reticências.
  #
  #   render Ss::AttentionLineComponent.new(id: "avisos", items: [
  #     { title: "3 alertas urgentes", subtitle: "ruptura, vencidos", tone: :danger, icon: "light-bulb", href: alertas_path },
  #     { title: "2 provas para conferir", tone: :accent, icon: "camera", href: provas_path,
  #       actions: [{ label: "Conferir", href: provas_path, primary: true }] }],
  #     footer: [{ label: "Ver todos os alertas", href: alertas_path }])
  #
  # items: title: (obrigatório), subtitle:, tone: (:danger, :warn/:warning, :success, :info, :accent; padrão :info),
  # icon: (nome do ss_icon ou <svg>), href: (o item vira link na lista), id:/data: (no <li>, v1.138.0) e actions:
  # [{ label:, href:, method:, primary:, data:, aria:, submitting:, confirm: }] (botões pequenos pelo Ss::ButtonComponent;
  # method: :post etc. vira button_to; primary: true = o primário; aria:/submitting:/confirm* desde a v1.138.0).
  # footer: [{ label:, href: }].
  # id: o do diálogo (padrão "ss-attention"; dois na mesma página pedem ids diferentes). title: o do diálogo
  # (padrão "Pedem atenção"). Textos em componentes_ui.attention_line.*.
  # v1.138.0: drawer: true abre a lista num Ss::DrawerComponent (folha de baixo com alturas no celular, detents:
  # padrão [0.5, 1]; painel lateral no computador) no lugar do diálogo. Sem drawer:, nada muda.
  class AttentionLineComponent < BaseComponent
    TONES = %i[danger warn success info accent].freeze
    GRAVITY = { danger: 3, warn: 2 }.freeze
    ICONS = { danger: "exclamation-circle", warn: "exclamation", success: "check-circle", info: "information-circle",
              accent: "information-circle" }.freeze

    def initialize(items:, footer: [], id: "ss-attention", title: nil, drawer: false, detents: [0.5, 1], **opts)
      super(**opts)
      @drawer = drawer
      @detents = detents
      @items = Array(items).map { |i| normalize(i) }.select { |i| i[:title].present? }
      @footer = Array(footer).map { |f| f.to_h.symbolize_keys }.select { |f| f[:label].present? && f[:href].present? }
      @id = id
      @title = title
    end

    def render? = @items.any?

    # O tom da linha: o do item mais grave (no empate, o primeiro).
    def self.tone_of(items)
      items.map { |i| tone(i.is_a?(Hash) ? (i[:tone] || i["tone"]) : i) }.max_by.with_index { |t, idx| [GRAVITY.fetch(t, 1), -idx] }
    end

    def self.tone(value)
      t = ComponentesUi.tone(value.presence || :info)
      TONES.include?(t) ? t : :info
    end

    def tone = self.class.tone_of(@items)

    def text
      return @items.first[:title] if @items.one?

      ss_t("attention_line.count", count: @items.size, default: "%{count} coisas pedem atenção")
    end

    def call
      single = @items.one? && @items.first[:href].present? && @items.first[:actions].empty?
      single ? link_line : safe_join([button_line, @drawer ? drawer_list : dialog])
    end

    private

    def normalize(item)
      h = item.to_h.symbolize_keys
      { title: h[:title].to_s, subtitle: h[:subtitle].presence, tone: self.class.tone(h[:tone]), icon: h[:icon], href: h[:href].presence,
        id: h[:id].presence, data: h[:data].presence,
        actions: Array(h[:actions]).map { |a| a.to_h.symbolize_keys }.select { |a| a[:label].present? } }
    end

    def line_inner
      safe_join([ss_icon(ICONS[tone], css: "ss-attention-ico"), tag.span(text, class: "ss-attention-text"),
                 ss_icon("chevron-right", css: "ss-attention-go")])
    end

    def link_line
      item = @items.first
      link_to(item[:href], **root_attrs(class: classes("ss-attention"), "data-tone": tone)) { line_inner }
    end

    def button_line
      hint = ss_t("attention_line.open_hint", default: "Abre a lista de avisos")
      tag.button(type: "button", **root_attrs(class: classes("ss-attention"), "data-tone": tone, "aria-haspopup": "dialog",
                                              "aria-controls": @id, "aria-label": "#{text}. #{hint}",
                                              data: (@attrs[:data] || {}).merge(open_data))) { line_inner }
    end

    def open_data = @drawer ? { ss_drawer_open: @id } : { ss_dialog_open: @id }
    def list_title = @title || ss_t("attention_line.title", default: "Pedem atenção")

    def list
      safe_join([tag.ul(safe_join(@items.map { |i| item(i) }), class: "ss-attention-list"),
                 (tag.p(safe_join(@footer.map { |f| link_to(f[:label], f[:href], class: "ss-link") }, " · "), class: "ss-attention-footer") if @footer.any?)].compact)
    end

    def dialog
      render(Ss::DialogComponent.new(id: @id, title: list_title, size: :md, css: "ss-attention-dialog")) { list }
    end

    def drawer_list
      render(Ss::DrawerComponent.new(id: @id, title: list_title, detents: @detents, css: "ss-attention-dialog")) { list }
    end

    def item(i)
      icon = i[:icon].to_s.start_with?("<") ? i[:icon].to_s.html_safe : ss_icon(i[:icon].presence || ICONS[i[:tone]])
      body = safe_join([tag.span(icon, class: "ss-attention-tile", "data-tone": i[:tone]),
                        tag.span(class: "ss-attention-body") do
                          safe_join([tag.span(i[:title], class: "ss-attention-title"),
                                     (tag.span(i[:subtitle], class: "ss-attention-sub") if i[:subtitle])].compact)
                        end,
                        (ss_icon("chevron-right", css: "ss-attention-go") if i[:href])].compact)
      head = i[:href] ? link_to(i[:href], class: "ss-attention-item-link") { body } : tag.div(body, class: "ss-attention-item-link")
      tag.li(class: "ss-attention-item", id: i[:id], data: i[:data]) do
        safe_join([head, (tag.div(safe_join(i[:actions].map { |a| action(a) }), class: "ss-attention-actions") if i[:actions].any?)].compact)
      end
    end

    ACTION_OPTS = %i[aria submitting confirm confirm_title confirm_tone confirm_button].freeze

    def action(a)
      opts = a.slice(*ACTION_OPTS).compact
      render(Ss::ButtonComponent.new(label: a[:label], href: a[:href], method: a[:method], size: :sm,
                                     variant: (a[:primary] ? :primary : :ghost), data: a[:data] || {}, **opts))
    end
  end
end
