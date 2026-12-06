module Ss
  # Grade de escala (v1.22, par do SsRosterGrid): pessoa × dia, com a 1ª coluna parada, o cabeçalho do dia com as
  # marcas (feriado com o nome, furo), a célula com sigla e cor (clicável) e o ponto de aviso, e a legenda numa linha
  # acima. Serve a escala de turnos, agenda de sala, reserva. Abaixo de 600 px a grade vira a **lista do dia**: a faixa
  # com os dias do período (o de hoje aberto) e, embaixo, quem trabalha e quem folga no dia escolhido, sem tabela com
  # rolagem lateral (ui-design §5).
  #
  #   render Ss::RosterGridComponent.new(caption: "Escala de 07/12 a 13/12", frame: "escala-dia",
  #     legend: [{ code: "T", tone: :accent, label: "Trabalha" }, { code: "F", tone: :muted, label: "Folga" }],
  #     days: [{ date: Date.new(2026, 12, 8), note: "Natal", alert: "1 furo na cobertura" }, ...],
  #     people: [{ name: "Ana Souza", sub: "6x1 08:00–16:20", href: "/pessoas/1",
  #                cells: [{ code: "T", tone: :accent, label: "Trabalha", detail: "08:00–16:20", working: true,
  #                          href: "/escala/dia?...", alert: "7º dia seguido" }, ...] }])
  #
  # Dia: date:, note: (texto curto embaixo do número, ex. o nome do feriado), alert: (marca de atenção no cabeçalho,
  # lida por extenso), mark: :warn | :danger (cor da marca; padrão :danger com alert:, :warn só com note:).
  # Célula: code: (a sigla, só visual), label: (o nome por extenso: é o que o leitor de tela lê, "Ana Souza, terça
  # 08/12: Folga"), tone: :accent | :success | :warn | :danger | :muted | :neutral, detail: (horário ou situação na
  # lista do dia), working: (na lista do dia, quem trabalha vem antes), href: (vira link; com frame: abre nesse
  # turbo-frame, ex. o de um Ss::DrawerComponent), alert: (ponto de aviso), data:.
  # compact: true = colunas estreitas (quinzena). selected: o dia aberto na lista do celular (padrão: hoje, se estiver no
  # período, senão o 1º). empty: Hash do Ss::EmptyStateComponent (title:, text:, primary:, secondary:) quando não há
  # pessoas. Dentro de um <turbo-frame>, a troca de período mostra o esqueleto da grade (frame [busy]) e, se a página não
  # vier, a frase de erro com "Tentar de novo" (Stimulus ss-roster).
  #
  # v1.26.0 (meu-gestor#133), opt-in: a pessoa ganha `note:` (frase curta da situação dela, ex. "sem padrão: conta como
  # trabalhando todo dia") e `action:` ({ label:, href:, data: }, ex. "Pôr num padrão"), numa linha de largura inteira
  # logo abaixo da linha dela na grade e embaixo do item na lista do dia. Com `href:` da pessoa, a lista do dia ganha à
  # direita do item o botão "Ver <nome>" (o item continua abrindo o dia): no celular o nome também abre a pessoa.
  class RosterGridComponent < BaseComponent
    TONES = %i[accent success warn danger muted neutral].freeze

    attr_reader :days, :people, :legend

    def initialize(days:, people:, caption:, legend: [], compact: false, selected: nil, today: nil, frame: nil, empty: nil, **rest)
      super(**rest)
      @caption, @compact, @frame, @empty = caption, compact, frame, empty
      @today = (today || Date.current).to_date
      @days = Array(days).map { |d| d.to_h.transform_keys(&:to_sym).tap { |h| h[:date] = h[:date].to_date } }
      @people = Array(people).map do |p|
        p = p.to_h.transform_keys(&:to_sym)
        p.merge(cells: Array(p[:cells]).map { |c| norm_cell(c) })
      end
      @legend = Array(legend).map { |l| norm_cell(l) }
      dates = @days.map { _1[:date] }
      @selected = [selected&.to_date, @today].compact.find { dates.include?(_1) } || dates.first
    end

    def call
      tag.div(**root_attrs(class: classes("ss-roster", ("is-compact" if @compact)), data: { controller: "ss-roster" })) do
        safe_join([error_box, skeleton, *(people.empty? ? [empty_state] : [legend_line, grid, day_list])].compact)
      end
    end

    private

    def norm_cell(c)
      c = c.to_h.transform_keys(&:to_sym)
      tone = c[:tone].to_s.to_sym
      c.merge(tone: TONES.include?(tone) ? tone : :neutral)
    end

    # Dia por extenso sem o "-feira" ("terça 08/12"), igual ao weekdaysLong do Flutter.
    def weekday(d, long: false) = ss_weekdays(long:)[d.wday].to_s.sub(/-feira\z/, "")
    def dm(d) = d.strftime("%d/%m")
    def long_day(d) = "#{weekday(d, long: true)} #{dm(d)}"

    def cell_label(person, day, cell) = "#{person[:name]}, #{long_day(day[:date])}: #{[cell[:label], cell[:alert]].compact_blank.join('. ')}"

    def legend_line
      return if legend.empty?

      tag.ul(class: "ss-roster-legend", "aria-label": ss_t("roster.legend", default: "Legenda")) do
        safe_join(legend.map do |l|
          tag.li(safe_join([tag.span(l[:code], class: "ss-roster-code", data: { tone: l[:tone] }, "aria-hidden": "true"), tag.span(l[:label])]))
        end)
      end
    end

    def grid
      tag.div(class: "ss-roster-scroll") do
        tag.table(class: "ss-roster-grid") do
          safe_join([
            tag.caption(@caption, class: "ss-sr"),
            tag.thead(tag.tr(safe_join([tag.th(ss_t("roster.person", default: "Pessoa"), scope: "col", class: "ss-roster-who"), *days.map { head(_1) }]))),
            tag.tbody(safe_join(people.map { row(_1) }))
          ])
        end
      end
    end

    def marks(day)
      mark = (day[:mark] || (day[:alert].present? ? :danger : :warn)).to_sym
      [(tag.span(day[:note], class: "ss-roster-note", title: day[:note]) if day[:note].present?),
       (tag.i(class: "ss-roster-mark", data: { tone: mark }, title: day[:alert]) if day[:alert].present?)].compact
    end

    def head(day)
      d = day[:date]
      sr = [long_day(d), day[:note], day[:alert], (ss_t("roster.today", default: "hoje") if d == @today)].compact_blank.join(", ")
      tag.th(scope: "col", class: "ss-roster-day", "aria-current": (d == @today ? "date" : nil), "aria-label": sr) do
        safe_join([tag.small(weekday(d)), tag.b(d.day.to_s.rjust(2, "0"), class: "num"), *marks(day)])
      end
    end

    def row(person)
      who = safe_join([
        (person[:href] ? link_to(person[:name], person[:href], class: "ss-roster-name", data: frame_data) : tag.span(person[:name], class: "ss-roster-name")),
        (tag.span(person[:sub], class: "ss-roster-sub") if person[:sub].present?)
      ].compact)
      main = tag.tr(class: ("has-flag" if flag?(person))) do
        safe_join([tag.th(who, scope: "row", class: "ss-roster-who"),
                   *days.each_with_index.map { |day, i| tag.td(cell(person, day, person[:cells][i]), class: ("is-today" if day[:date] == @today)) }])
      end
      return main unless flag?(person)

      safe_join([main, tag.tr(class: "ss-roster-flag-row") { tag.td(flag(person), colspan: days.size + 1) }])
    end

    def flag?(person) = person[:note].present? || action(person)

    def action(person)
      a = person[:action].to_h.transform_keys(&:to_sym)
      a if a[:label].present? && a[:href].present?
    end

    # A linha da situação da pessoa ("sem padrão: ...") com a ação ao lado (v1.26.0).
    def flag(person)
      a = action(person)
      tag.div(class: "ss-roster-flag") do
        safe_join([(tag.span(person[:note], class: "ss-roster-flag-note") if person[:note].present?),
                   (link_to(a[:label], a[:href], class: "ss-btn ss-btn-ghost ss-btn-sm", data: frame_data(a[:data]),
                            "aria-label": "#{a[:label]}: #{person[:name]}") if a)].compact)
      end
    end

    def frame_data(extra = nil) = { turbo_frame: @frame }.compact.merge(extra.to_h)

    def cell(person, day, c)
      return "" unless c

      label = cell_label(person, day, c)
      body = safe_join([tag.span(c[:code], "aria-hidden": "true"), (tag.i(class: "ss-roster-dot", "aria-hidden": "true") if c[:alert].present?)].compact)
      attrs = { class: "ss-roster-cell", data: frame_data(c[:data]).merge(tone: c[:tone]), "aria-label": label, title: label }
      c[:href] ? link_to(c[:href], **attrs) { body } : tag.span(body, role: "img", **attrs)
    end

    # Celular: faixa com os dias do período e a lista de cada dia (só a do dia escolhido aparece).
    def day_list
      tag.div(class: "ss-roster-list") do
        safe_join([
          tag.div(class: "ss-roster-strip", role: "group", "aria-label": ss_t("roster.days", default: "Dias do período"),
                  data: { action: "keydown->ss-roster#key" }) do
            safe_join(days.map do |day|
              d = day[:date]
              tag.button(type: "button", class: "ss-roster-pill", "aria-pressed": (d == @selected).to_s, "aria-label": head_label(day),
                         tabindex: (d == @selected ? nil : "-1"),
                         data: { day: d.iso8601, today: (d == @today ? "" : nil), action: "ss-roster#pick", ss_roster_target: "pill" }.compact) do
                safe_join([tag.small(weekday(d)), tag.b(d.day.to_s.rjust(2, "0"), class: "num"),
                           (tag.i(class: "ss-roster-mark", data: { tone: (day[:alert].present? ? :danger : :warn) }) if day[:alert].present? || day[:note].present?)].compact)
              end
            end)
          end,
          *days.each_with_index.map { |day, i| day_panel(day, i) }
        ])
      end
    end

    def open_label(person) = ss_t("roster.open_person", default: "Ver %{name}", name: person[:name])

    def head_label(day) = [long_day(day[:date]), day[:note], day[:alert]].compact_blank.join(", ")

    def day_panel(day, i)
      d = day[:date]
      rows = people.map { |p| [p, p[:cells][i]] }.select { _2 }
      rows = rows.select { _2[:working] } + rows.reject { _2[:working] }
      title = [ "#{weekday(d, long: true).capitalize}, #{dm(d)}", day[:note], day[:alert] ].compact_blank.join(" · ")
      tag.section(class: "ss-roster-panel", hidden: (d != @selected), "aria-label": title, data: { day: d.iso8601, ss_roster_target: "panel" }) do
        safe_join([
          tag.h3(title, class: "ss-roster-panel-title"),
          tag.ul(class: "ss-roster-items") do
            safe_join(rows.map do |p, c|
              label = cell_label(p, day, c)
              inner = safe_join([tag.span(c[:code], class: "ss-roster-code", data: { tone: c[:tone] }, "aria-hidden": "true"),
                                 tag.span(p[:name], class: "ss-roster-item-name"),
                                 tag.span(c[:detail].presence || c[:label], class: "ss-roster-item-detail"),
                                 (tag.i(class: "ss-roster-dot", "aria-hidden": "true") if c[:alert].present?)].compact)
              attrs = { class: "ss-roster-item", "aria-label": label }
              item = c[:href] ? link_to(c[:href], **attrs, data: frame_data(c[:data])) { inner } : tag.span(inner, **attrs)
              person_link = (if p[:href]
                               link_to(p[:href], class: "ss-roster-item-person", data: frame_data, title: open_label(p),
                                                 "aria-label": open_label(p)) { ss_icon("user-circle", size: :sm) }
                             end)
              tag.li(safe_join([item, person_link, (flag(p) if flag?(p))].compact), class: ("has-person" if p[:href]))
            end)
          end
        ])
      end
    end

    def empty_state
      e = (@empty || {}).to_h.transform_keys(&:to_sym)
      render(Ss::EmptyStateComponent.new(title: e[:title] || ss_t("roster.empty", default: "Ninguém na escala ainda."), text: e[:text],
                                         primary: e[:primary], secondary: e[:secondary], compact: true))
    end

    def skeleton
      tag.div(render(Ss::SkeletonComponent.new(shape: :table, rows: people.size.clamp(3, 8), cols: [days.size + 1, 8].min)), class: "ss-roster-skel")
    end

    def error_box
      tag.div(class: "ss-roster-error", role: "alert", hidden: true, data: { ss_roster_target: "error" }) do
        safe_join([tag.span(ss_t("roster.error", default: "Não deu para carregar a escala. Confira a conexão.")),
                   tag.button(ss_t("roster.retry", default: "Tentar de novo"), type: "button", class: "ss-btn ss-btn-ghost ss-btn-sm", data: { action: "ss-roster#retry" })])
      end
    end
  end
end
