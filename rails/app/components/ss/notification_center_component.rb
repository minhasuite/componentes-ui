module Ss
  # Central de notificações (v1.9 · produto, par do SsNotificationCenter): a página inteira dos avisos, agrupada por dia
  # ("Hoje", "Ontem", "segunda-feira, 5 de outubro", outro ano com a data), com a faixa "3 não lidas · Marcar todas como
  # lidas", cada aviso lido/não lido (negrito e o ponto), abrir (marca como lida e leva ao destino), marcar como lida e
  # arquivar, e "Carregar mais" que pagina sozinho (turbo-frame lazy). O sino do topo continua sendo o
  # Ss::NotificationBellComponent (que usa o Ss::NotificationListComponent no popover).
  #
  #   render Ss::NotificationCenterComponent.new(id: "avisos", unread_count: 3, read_all_href: avisos_lidos_path,
  #     next_href: avisos_path(page: 2), items: @avisos.map { |a|
  #       { id: a.id, title: a.title, text: a.body, at: a.created_at, unread: a.read_at.nil?, icon: "check-circle", tone: :success,
  #         href: abrir_aviso_path(a), method: :patch, read_href: aviso_lido_path(a), archive_href: arquivar_aviso_path(a) } })
  #
  # items: [{ id:, title:, text:, at: (Time/Date; agrupa e mostra a hora), unread:, icon:, tone: (:accent/:success/:warn/
  # :danger/:muted), href:, method: (abrir com PATCH/POST = button_to; sem method, link), read_href:, archive_href:,
  # read_method: (:patch), archive_method: (:patch) }]. read_all_href: vira PATCH (read_all_method: troca).
  #
  # Paginação: com next_href:, o fim da lista é um <turbo-frame id="<id>-p<page+1>" src=next_href loading=lazy> com o
  # "Carregar mais". A resposta da próxima página é o mesmo componente com fragment: true, page: (2, 3…) e o mesmo id:;
  # sai só o <turbo-frame id="<id>-p<page>"> com os grupos e o frame da página seguinte. after: (o at: do último aviso
  # da página anterior) evita repetir o título do dia na emenda. Os links dentro vão para a página inteira (_top).
  # now: (padrão Time.current) é o "hoje" dos grupos. empty:/empty_text: trocam o vazio.
  #
  # v1.9.2, aviso rico (tudo opcional, par do SsNotificationItem(level:, image:, actions:, onMute:)):
  #   level: :info/:warning/:critical  aviso e crítico ganham o tom (âmbar, vermelho) no ícone e no contorno, o ícone do
  #                                    nível (icon:/tone: passados ganham)
  #                                    nível e o selo com o nome ("Aviso", "Crítico"); info fica como antes.
  #   image: "url" (image_alt:)        foto embaixo do texto (instantâneo da câmera), preguiçosa, 16:9 no máximo.
  #   actions: [{ label:, href:, method: (:patch; :get = link), params:, icon: }]  botões de resposta embaixo (o 1º
  #                                    cheio, os outros fantasma). v1.9.3: link (:get) para URL externa (http(s) de
  #                                    outro host) abre em outra aba (target="_blank" rel="noopener"); target: troca.
  #                                    v1.118.0: confirm: e confirm_title: viram data-turbo-confirm(-title) no form e
  #                                    abrem o Ss::ConfirmDialogComponent do layout antes de enviar (o botão que
  #                                    abre o portão). Sem eles, nada muda.
  #   mute: { href:, method: (:patch), label:, params: } ou { label:, options: [{ label:, href:, method:, params: }] }
  #                                    "Silenciar": um botão, ou o menu com as opções ("Por 1 hora", "Por 8 horas").
  #
  #   { id: n.id, title: n.title, text: n.body, at: n.created_at, unread: n.read_at.nil?, level: :critical,
  #     image: n.image_url, actions: n.actions.map { |a| { label: a["title"], href: responder_path(n), params: { action_id: a["id"] } } },
  #     mute: { options: [1, 8, 24].map { |h| { label: "Por #{h} h", href: silenciar_path(n, hours: h) } } } }
  #
  # v1.14.2, arquivadas e desfazer (par do SsNotificationCenter(loadArchived:, unarchive:)):
  #   archived_url: "/avisos?arquivadas=1", inbox_url: "/avisos"  o topo ganha "Caixa de entrada | Arquivadas"
  #                                    (Ss::SegmentedComponent com links; a aba atual leva aria-current).
  #   archived: true                   a página é a das arquivadas: sem a contagem de não lidas e sem o ponto (o sino
  #                                    não conta), o vazio próprio e, por aviso, o "Desarquivar" (unarchive_href: ou
  #                                    unarchive_url:, PATCH; unarchive_method: troca) no lugar de ler/arquivar.
  #   archive_undo: true               na caixa de entrada, o "Arquivar" vira remoção com desfazer (o ss-undoable do
  #                                    Ss::UndoableRemovalComponent): o aviso sai encolhendo, entra "Notificação
  #                                    arquivada · Desfazer" e o PATCH só vai quando o tempo passa sem desfazer.
  #                                    Desfazer devolve o aviso ao lugar sem ir ao servidor.
  #
  #   render Ss::NotificationCenterComponent.new(archived: params[:arquivadas].present?, archive_undo: true,
  #     archived_url: avisos_path(arquivadas: 1), inbox_url: avisos_path, items: @avisos.map { |a|
  #       { id: a.id, title: a.title, at: a.created_at, unread: a.read_at.nil?, archive_href: arquivar_aviso_path(a),
  #         unarchive_href: desarquivar_aviso_path(a) } })
  #
  # v1.79.0 (minha-eva#9), footer: (HTML, ex. o Ss::FeedbackVoteComponent "Útil / Não útil") no hash do item sai num
  #   <div class="ss-ncenter-footer"> dentro do .ss-ncenter-extra (alinhado ao texto), depois da foto e dos botões, fora
  #   do link/form de abrir o aviso (form do voto não fica aninhado). Par do SsNotificationItem(footer:).
  #
  #   { id: n.id, title: n.title, href: aviso_path(n), footer: render(Ss::FeedbackVoteComponent.new(
  #       url: feedback_aviso_path(n), value: n.voto, question: false)) }
  #
  # v1.110.0 (minhasuite/issues#373), swipe: true (par do SsNotificationCenter(swipeActions: true)): no toque, arrastar o
  #   aviso para a esquerda mostra os botões dele e a linha fica aberta (o gesto do Ss::RowActionsComponent(swipe: true)
  #   da v1.85.0, Stimulus ss-row-swipe): Lida (só não lido, com read_href:), Silenciar (só com mute:; com options:, o
  #   botão abre as horas num balão, o Ss::PopoverComponent, e a linha não fecha; com href:, silencia direto) e Arquivar
  #   (sempre o último, na borda, com o desfazer do archive_undo:). Nas arquivadas, o Desarquivar. Com o mouse nada
  #   muda (o Silenciar do gesto é .ss-row-swipe-only e o de baixo do aviso fica onde está). Sem swipe:, o HTML é o
  #   mesmo de antes. read_swipe_only: true no item põe o Lida só no gesto (com o mouse, sem o ✓).
  class NotificationCenterComponent < BaseComponent
    TONES = %i[accent success warn danger muted].freeze
    LEVELS = { warning: ["warn", "exclamation-triangle", "ss-badge-warning"], critical: ["danger", "exclamation-circle", "ss-badge-danger"] }.freeze

    def initialize(items: [], id: "ss-ncenter", unread_count: nil, read_all_href: nil, read_all_method: :patch, next_href: nil,
                   fragment: false, page: 1, after: nil, now: nil, empty: nil, empty_text: nil, label: nil,
                   archived: false, archived_url: nil, inbox_url: nil, archive_undo: false, swipe: false, **rest)
      super(**rest)
      @swipe = swipe
      @archived, @archived_url, @inbox_url, @archive_undo = archived, archived_url, inbox_url, archive_undo
      @items = Array(items).map { |i| i.to_h.transform_keys(&:to_sym) }
      @id, @read_all_href, @read_all_method, @next_href, @fragment = id.to_s, read_all_href, read_all_method, next_href, fragment
      @page, @after = [page.to_i, 1].max, after
      # Arquivada não conta (nem no sino, nem na faixa).
      @items = @items.map { _1.merge(unread: false) } if @archived
      @unread = unread_count.nil? || @archived ? @items.count { _1[:unread] } : unread_count.to_i
      @now = now || (Time.respond_to?(:current) ? Time.current : Time.now)
      @empty, @empty_text, @label = empty, empty_text, label
    end

    def frame_id(page = @page) = "#{@id}-p#{page}"

    def call
      return content_tag("turbo-frame", safe_join([groups, next_frame].compact), id: frame_id, target: "_top") if @fragment

      tag.section(**root_attrs(id: @id, class: classes("ss-ncenter"), "aria-label": label)) do
        if @items.empty?
          safe_join([tabs, render(EmptyStateComponent.new(title: @empty || empty_title, text: @empty_text || empty_text))].compact)
        else
          safe_join([tabs, (head unless @archived), groups, next_frame].compact)
        end
      end
    end

    # "Hoje", "Ontem", "segunda-feira, 5 de outubro" (no ano) ou a data do idioma.
    def day_label(at)
      d = at.to_date
      today = @now.to_date
      return ss_t("notification_center.today", default: "Hoje") if d == today
      return ss_t("notification_center.yesterday", default: "Ontem") if d == today - 1
      return ss_date(d) unless d.year == today.year

      ss_t("notification_center.day_pattern", default: "%{weekday}, %{day} de %{month}",
                                               weekday: ss_weekdays(long: true)[d.wday], day: d.day, month: ss_months[d.month - 1])
    end

    private

    def empty_title
      return ss_t("notification_center.archived_empty", default: "Nenhuma notificação arquivada") if @archived

      ss_t("notification_center.empty", default: "Nenhuma notificação")
    end

    def empty_text
      return ss_t("notification_center.archived_empty_text", default: "O que você arquivar fica aqui, fora da caixa de entrada.") if @archived

      ss_t("notification_center.empty_text", default: "Os avisos do app aparecem aqui.")
    end

    # v1.14.2: "Caixa de entrada | Arquivadas".
    def tabs
      return unless @archived_url

      inbox = @inbox_url || (helpers.request.path if helpers.respond_to?(:request) && helpers.request) || "?"
      tag.div(class: "ss-ncenter-tabs") do
        render(SegmentedComponent.new(label: ss_t("notification_center.tabs", default: "Caixa"), items: [
          { label: ss_t("notification_center.inbox", default: "Caixa de entrada"), icon: "inbox", href: inbox, current: !@archived,
            data: { turbo_frame: "_top" } },
          { label: ss_t("notification_center.archived_tab", default: "Arquivadas"), icon: "archive", href: @archived_url, current: @archived,
            data: { turbo_frame: "_top" } }
        ]))
      end
    end

    def label = @label || ss_t("notification_center.title", default: "Notificações")

    def head
      count = tag.p(unread_text, class: "ss-ncenter-count", role: "status")
      button = if @read_all_href && @unread.positive?
                 render(ButtonComponent.new(label: ss_t("notification_center.read_all", default: "Marcar todas como lidas"), icon: "check",
                                            href: @read_all_href, method: @read_all_method, variant: :ghost, size: :sm, form: { class: "contents" }))
               end
      tag.div(safe_join([count, button].compact), class: "ss-ncenter-head")
    end

    def unread_text
      return ss_t("notification_center.all_read", default: "Tudo lido") unless @unread.positive?

      if @unread == 1
        ss_t("notification_center.unread_one", default: "1 não lida")
      else
        ss_t("notification_center.unread_other", count: @unread, default: "%{count} não lidas")
      end
    end

    def groups
      grupos = @items.chunk_while { |a, b| same_day?(a[:at], b[:at]) }
      safe_join(grupos.map do |its|
        primeiro = its.first[:at]
        titulo = primeiro && !(@after && primeiro.to_date == @after.to_date) ? day_label(primeiro) : nil
        tag.div(class: "ss-ncenter-group") do
          safe_join([(tag.h3(titulo, class: "ss-ncenter-day") if titulo), tag.ul(safe_join(its.map { item(_1) }), class: "ss-ncenter-list")].compact)
        end
      end)
    end

    def same_day?(a, b) = a.nil? == b.nil? && (a.nil? || a.to_date == b.to_date)

    def level_of(it) = LEVELS[it[:level]&.to_sym]

    def item(it)
      lv = level_of(it)
      extra = extra(it)
      css = ["ss-ncenter-item", ("is-unread" if it[:unread]), ("is-#{it[:level]}" if lv), ("has-extra" if extra)].compact.join(" ")
      tone = it[:tone] || lv&.first
      icon = it[:icon] || (lv ? lv[1] : "bell")
      time = it[:at] && tag.time(ss_date(it[:at], :time), datetime: it[:at].respond_to?(:iso8601) ? it[:at].iso8601 : it[:at].to_s, class: "ss-ncenter-time")
      body = safe_join([
        (tag.span(svg(icon), class: ["ss-icon-tile", ("is-#{tone}" if TONES.include?(tone&.to_sym))].compact.join(" ")) if it[:icon] != false),
        tag.span(class: "ss-ncenter-text") do
          safe_join([tag.span(it[:title], class: "ss-ncenter-title"),
                     (tag.span(safe_join([ss_icon(lv[1], size: nil), tag.span(level_label(it[:level]))]), class: "ss-badge #{lv[2]} ss-ncenter-level") if lv),
                     (tag.span(it[:text], class: "ss-ncenter-note") if it[:text].present?)].compact)
        end,
        time,
        (tag.span(tag.span(ss_t("notification_center.unread", default: "não lida"), class: "ss-sr"), class: "ss-ncenter-dot") if it[:unread])
      ].compact)
      main = if it[:href] && it[:method].present? && it[:method].to_s != "get"
               render(ButtonComponent.new(href: it[:href], method: it[:method], variant: :bare, css: "ss-ncenter-main", form: { class: "contents", data: { turbo_frame: "_top" } })) { body }
             elsif it[:href]
               link_to(it[:href], class: "ss-ncenter-main", data: { turbo_frame: "_top" }) { body }
             else
               tag.div(body, class: "ss-ncenter-main")
             end
      undo = undo?(it)
      css = [css, ("ss-undoable" if undo)].compact.join(" ")
      tag.li(safe_join([main, actions(it), extra].compact), class: css, id: (it[:id] && "#{@id}-item-#{it[:id]}"),
                                                           data: (undo_data if undo))
    end

    def level_label(level) = ss_t("notification_center.level_#{level}", default: { warning: "Aviso", critical: "Crítico" }.fetch(level.to_sym, level.to_s))

    # Foto, botões de resposta e "Silenciar" e (v1.79.0) o footer, embaixo do aviso, alinhados ao texto.
    def extra(it)
      img = (tag.img(src: it[:image], alt: it[:image_alt] || "", loading: "lazy", class: "ss-ncenter-img") if it[:image].present?)
      btns = Array(it[:actions]).map { _1.to_h.transform_keys(&:to_sym) }.each_with_index.map do |a, i|
        reply_button(a, variant: i.zero? ? :primary : :ghost)
      end
      btns << mute(it[:mute].to_h.transform_keys(&:to_sym)) if it[:mute].present?
      footer = (tag.div(it[:footer], class: "ss-ncenter-footer") if it[:footer].present?)
      parts = [img, (tag.div(safe_join(btns), class: "ss-ncenter-replies") if btns.any?), footer].compact
      tag.div(safe_join(parts), class: "ss-ncenter-extra") if parts.any?
    end

    def reply_button(a, variant:, label: a[:label], icon: a[:icon])
      method = (a[:method] || :patch).to_s
      target = (a.key?(:target) ? a[:target] : ("_blank" if method == "get" && external?(a[:href])))
      render(ButtonComponent.new(label:, icon:, href: a[:href], method: (method unless method == "get"), params: a[:params], target:,
                                 confirm: a[:confirm].presence, confirm_title: a[:confirm_title].presence,
                                 variant:, size: :sm, form: { class: "contents", data: { turbo_frame: "_top" } },
                                 data: ({ turbo_frame: "_top" } if method == "get" && target.blank?)))
    end

    # URL absoluta (http/https) de outro host que não o da página.
    def external?(href)
      uri = URI.parse(href.to_s)
      return false unless %w[http https].include?(uri.scheme) && uri.host.present?

      host = (helpers.request.host if helpers.respond_to?(:request) && helpers.request)
      host.blank? || uri.host.casecmp(host).nonzero?
    rescue URI::InvalidURIError, NoMethodError
      false
    end

    def mute(m)
      label = m[:label] || ss_t("notification_center.mute", default: "Silenciar")
      opts = Array(m[:options]).map { _1.to_h.transform_keys(&:to_sym) }
      return reply_button(m, variant: :ghost, label:, icon: m[:icon] || "volume-off") if opts.empty?

      tag.details(class: "ss-menu ss-ncenter-mute") do
        safe_join([tag.summary(safe_join([ss_icon(m[:icon] || "volume-off", size: nil), tag.span(label)]), class: "ss-menu-btn"),
                   tag.div(safe_join(opts.map { |o| reply_button(o, variant: :item, icon: o[:icon] || "clock") }), class: "ss-ncenter-mute-list")])
      end
    end

    # v1.14.2: arquivar com desfazer (o ss-undoable) só na caixa de entrada.
    def undo?(it) = @archive_undo && !@archived && it[:archive_href].present?

    def undo_data
      { controller: "ss-undoable",
        ss_undoable_message_value: ss_t("notification_center.archived", default: "Notificação arquivada"),
        ss_undoable_label_value: ss_t("undoable_removal.undo", default: "Desfazer"),
        ss_undoable_close_value: ss_t("undoable_removal.close", default: "Fechar aviso"),
        ss_undoable_error_value: ss_t("undoable_removal.error", default: "Não deu para concluir. Tente de novo."),
        ss_undoable_duration_value: 5 }
    end

    def actions(it)
      if @archived
        href = it[:unarchive_href] || it[:unarchive_url]
        return unless href

        text = ss_t("notification_center.unarchive", default: "Desarquivar")
        return actions_box(action(href, it[:unarchive_method] || :patch, "inbox", text, swipe_label: text))
      end
      archive = ss_t("notification_center.archive", default: "Arquivar")
      btns = [
        (action(it[:read_href], it[:read_method] || :patch, "check", ss_t("notification_center.mark_read", default: "Marcar como lida"),
                swipe_label: ss_t("notification_center.swipe_read", default: "Lida"), only: it[:read_swipe_only]) if read?(it)),
        (swipe_mute(it[:mute].to_h.transform_keys(&:to_sym), it) if @swipe && it[:mute].present?),
        (action(it[:archive_href], it[:archive_method] || :patch, "archive", archive, undo: undo?(it), swipe_label: archive) if it[:archive_href])
      ].compact
      actions_box(safe_join(btns)) if btns.any?
    end

    # v1.110.0: read_swipe_only: true deixa o Lida só no gesto (o produto em que, com o mouse, abrir o aviso já marca como
    # lido e a faixa não tinha o ✓); sem swipe:, esse Lida não existe.
    def read?(it) = it[:unread] && it[:read_href] && (@swipe || !it[:read_swipe_only])

    # v1.110.0: com swipe:, a faixa das ações é também a do gesto (.ss-row-actions.is-swipe + ss-row-swipe).
    def actions_box(inner)
      return tag.div(inner, class: "ss-ncenter-actions") unless @swipe

      tag.div(inner, class: "ss-ncenter-actions ss-row-actions is-swipe", data: { controller: "ss-row-swipe" })
    end

    # Com swipe:, o form é .ss-row-actions-form (o "contents" do Tailwind, na camada de utilitários, venceria a regra do
    # gesto que faz de cada form um botão de 80 px).
    def action(href, method, icon, text, undo: false, swipe_label: nil, only: false, params: nil)
      css = @swipe ? ["ss-row-actions-form", ("ss-row-swipe-only" if only)].compact.join(" ") : "contents"
      data = { turbo_frame: "_top" }
      data = data.merge(UndoableRemovalComponent::FORM_DATA) if undo
      button_to(href, method: method, params:, class: "ss-icon-btn is-sm", title: text, "aria-label": text, form: { class: css, data: }) do
        safe_join([ss_icon(icon, size: nil), (tag.span(swipe_label, class: "ss-row-swipe-label", "aria-hidden": true) if @swipe && swipe_label)].compact)
      end
    end

    # v1.110.0: o Silenciar do gesto (só aparece com ele). Com options:, o botão abre as horas num balão; com href:, silencia direto.
    def swipe_mute(m, it)
      label = m[:label] || ss_t("notification_center.mute", default: "Silenciar")
      opts = Array(m[:options]).map { _1.to_h.transform_keys(&:to_sym) }
      if opts.empty?
        return action(m[:href], m[:method] || :patch, m[:icon] || "volume-off", label, swipe_label: label, only: true, params: m[:params])
      end

      trigger = safe_join([ss_icon(m[:icon] || "volume-off", size: nil), tag.span(label, class: "ss-row-swipe-label", "aria-hidden": true)])
      pop = render(PopoverComponent.new(label:, trigger:, trigger_class: "ss-icon-btn is-sm", placement: :bottom_end,
                                        id: "#{@id}-mute-#{it[:id] || object_id}")) do
        tag.div(safe_join(opts.map { |o| reply_button(o, variant: :item, icon: o[:icon] || "clock") }), class: "ss-ncenter-mute-list")
      end
      tag.span(pop, class: "ss-row-swipe-only")
    end

    def next_frame
      return unless @next_href

      more = ss_t("notification_center.load_more", default: "Carregar mais")
      nid = frame_id(@page + 1)
      content_tag("turbo-frame", id: nid, src: @next_href, loading: "lazy", target: "_top", class: "ss-ncenter-next") do
        link_to(more, @next_href, class: "ss-btn ss-btn-ghost ss-btn-sm", data: { turbo_frame: nid })
      end
    end

    def svg(icon)
      return icon if icon.respond_to?(:html_safe?) && icon.html_safe?

      ss_icon(icon.to_s, size: nil)
    end
  end
end
