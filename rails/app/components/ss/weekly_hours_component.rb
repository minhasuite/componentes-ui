require "json"

module Ss
  # v1.86.0 (minhasuite/issues#324): horário por dia da semana (horário de funcionamento da loja, do atendimento,
  # da entrega), par do SsWeeklyHours. Uma linha por dia na ordem da tela, com a chave Aberto/Fechado e as faixas
  # de hora (início e fim, <input type="time">), o × "Tirar faixa" e o "Adicionar faixa" (Stimulus ss-weekly-hours).
  #
  #   render Ss::WeeklyHoursComponent.new(name: "loja[horario]", value: @loja.horario, errors: @erros_por_dia)
  #
  # O dado (igual ao do Flutter, JSON): { "0" => [{ "start" => "07:00", "end" => "12:00" }], … "6" => [] }, chave
  # 0 = domingo (Date#wday); lista vazia = fechado no dia; nil = horário não cadastrado (a peça mostra tudo fechado).
  # A peça não valida regra (faixa que passa da meia-noite vale); o produto valida e devolve errors: { wday => msg }.
  #
  # O POST: name[<wday>][closed] = "1" (fechado) ou "0" (aberto; o hidden "1" + a chave "0", como o check_box do
  # Rails), name[<wday>][ranges][][start] e name[<wday>][ranges][][end]. Dia fechado: as faixas somem e os campos
  # ficam disabled (não vão no POST). No controller: Ss::WeeklyHoursComponent.parse(params[:loja][:horario]).
  #
  # - first_day: 1 começa na segunda (padrão); 0 (ou 7) no domingo.
  # - Abrir um dia fechado sem faixa copia as faixas do dia aberto anterior na ordem da tela (senão, uma vazia);
  #   tirar a última faixa fecha o dia.
  # - errors: { 1 => "Fecha antes de abrir" } (chave inteira ou texto): o aviso embaixo do dia, .is-invalid na
  #   linha e aria-invalid/aria-describedby nos campos daquele dia.
  # - Sem JS: mostra o valor e posta (a chave abre e fecha pelo hidden); só não adiciona nem tira faixa.
  # - labels: troca os textos (legend:, closed:, open_day:, opens:, closes:, add:, remove:, added:, removed:,
  #   all_closed:); o padrão vem de componentes_ui.weekly_hours.* (pt-BR, en, es).
  # - Resumo curto para lista e ficha: Ss::WeeklyHoursComponent.summary(valor) ou o helper ss_weekly_hours_summary.
  class WeeklyHoursComponent < BaseComponent
    DAYS = (0..6).freeze
    SHORT_PT = %w[Dom Seg Ter Qua Qui Sex Sáb].freeze
    LONG_PT = %w[Domingo Segunda-feira Terça-feira Quarta-feira Quinta-feira Sexta-feira Sábado].freeze
    DEFAULTS = {
      legend: "Horário de funcionamento", closed: "Fechado", open_day: "%{day}: aberto", opens: "Abre",
      closes: "Fecha", add: "Adicionar faixa", remove: "Tirar faixa", added: "Faixa adicionada",
      removed: "Faixa tirada", all_closed: "Fechado todos os dias"
    }.freeze
    RANGE_SEP = "–".freeze
    GROUP_SEP = " · ".freeze

    attr_reader :name, :first_day, :id, :value

    def initialize(name:, value: nil, errors: {}, first_day: 1, legend: nil, hide_legend: false, labels: {}, id: nil,
                   disabled: false, **rest)
      super(**rest)
      @name, @legend, @hide_legend, @disabled = name, legend, hide_legend, disabled
      @value = self.class.parse(value)
      @errors = (errors || {}).to_h.each_with_object({}) { |(k, v), h| h[k.to_s] = v.to_s if v.present? }
      @first_day = first_day.to_i % 7
      @labels = (labels || {}).to_h.transform_keys(&:to_sym)
      @id = id || "ss-wh-#{SecureRandom.hex(3)}"
    end

    # ── Classe: ler o POST e resumir ──────────────────────────────────────

    # O hash do POST (ActionController::Parameters ou Hash, com closed e ranges por dia) ou já o formato final
    # (lista de faixas por dia, Hash ou JSON) → { "0" => [...], …, "6" => [...] } com as 7 chaves. closed "1" = [];
    # faixa com início e fim vazios sai; com um lado só, fica (o produto acusa). "7:00"/"07:00:00" viram "07:00".
    # nil, vazio ou formato errado → nil.
    def self.parse(params)
      h = to_plain(params)
      if h.is_a?(String)
        return nil if h.strip.empty?

        h = begin
          JSON.parse(h)
        rescue JSON::ParserError
          nil
        end
      end
      return nil unless h.is_a?(Hash) && !h.empty?

      h = h.transform_keys(&:to_s)
      DAYS.to_h { |w| [w.to_s, parse_day(to_plain(h[w.to_s] || (w.zero? ? h["7"] : nil)))] }
    end

    # Resumo curto: dias seguidos (na ordem da tela) com as mesmas faixas viram um grupo ("Seg–Sex 07:00–12:00,
    # 14:00–18:00"), grupos separados por " · ", dia fechado não entra, tudo fechado = "Fechado todos os dias" e
    # nil = nil (o produto diz "Horário não cadastrado"). A mesma regra do SsWeeklyHours.summary.
    def self.summary(value, first_day: 1, labels: {})
      v = parse(value)
      return nil if v.nil?

      short = short_days(labels)
      groups = []
      order(first_day).each do |w|
        ranges = v[w.to_s]
        if ranges.empty?
          groups << nil
        elsif groups.last && groups.last[:ranges] == ranges
          groups.last[:to] = w
        else
          groups << { from: w, to: w, ranges: }
        end
      end
      groups.compact!
      return text(:all_closed, labels) if groups.empty?

      groups.map do |g|
        days = g[:from] == g[:to] ? short[g[:from]] : "#{short[g[:from]]}#{RANGE_SEP}#{short[g[:to]]}"
        "#{days} #{g[:ranges].map { |r| "#{r["start"]}#{RANGE_SEP}#{r["end"]}" }.join(", ")}"
      end.join(GROUP_SEP)
    end

    # Dias (0 = domingo) na ordem da tela a partir de first_day.
    def self.order(first_day = 1) = DAYS.map { |i| (first_day.to_i + i) % 7 }

    def self.text(key, labels = {}, **vars)
      raw = labels[key.to_sym] || i18n("weekly_hours.#{key}", DEFAULTS[key.to_sym])
      vars.reduce(raw.to_s) { |s, (k, v)| s.gsub("%{#{k}}", v.to_s) }
    end

    # date.weekdays_short do idioma com a 1ª letra maiúscula ("Seg"), ou labels: { short_days: [...] } (domingo
    # primeiro).
    def self.short_days(labels = {})
      list = labels[:short_days] || i18n("date.weekdays_short", nil)
      list = SHORT_PT unless list.is_a?(Array) && list.size == 7
      list.map { |s| cap(s.to_s) }
    end

    def self.long_days(labels = {})
      list = labels[:days] || i18n("date.weekdays", nil)
      list = LONG_PT unless list.is_a?(Array) && list.size == 7
      list.map { |s| cap(s.to_s) }
    end

    def self.cap(s) = s.empty? ? s : s[0].upcase + s[1..]

    def self.i18n(key, default)
      I18n.t("componentes_ui.#{key}", default:)
    rescue I18n::InvalidLocale
      default
    end

    def self.to_plain(x)
      return x.to_unsafe_h if x.respond_to?(:to_unsafe_h)

      x
    end

    def self.parse_day(d)
      case d
      when Array then ranges(d)
      when Hash
        d = d.transform_keys(&:to_s)
        return [] if d.key?("closed") && %w[1 true].include?(d["closed"].to_s)

        ranges(to_plain(d["ranges"]))
      else []
      end
    end

    # ranges pode vir em lista ou indexado ({ "0" => {…}, "1" => {…} }, do fields_for).
    def self.ranges(list)
      list = list.sort_by { |k, _| k.to_s.to_i }.map(&:last) if list.is_a?(Hash)
      Array(list).filter_map do |r|
        r = to_plain(r)
        next unless r.is_a?(Hash)

        r = r.transform_keys(&:to_s)
        s, e = hhmm(r["start"]), hhmm(r["end"])
        next if s.empty? && e.empty?

        { "start" => s, "end" => e }
      end
    end

    def self.hhmm(t)
      t = t.to_s.strip
      m = t.match(/\A(\d{1,2}):(\d{2})(?::\d{2})?\z/)
      m ? format("%02d:%s", m[1].to_i, m[2]) : t
    end

    private_class_method :to_plain, :parse_day, :ranges, :hhmm, :i18n

    # ── Instância: a tela ─────────────────────────────────────────────────

    def tx(key, **vars) = self.class.text(key, @labels, **vars)
    def legend = @legend || tx(:legend)
    def disabled? = !!@disabled
    def days = self.class.order(first_day)
    def day_name(w) = (@long ||= self.class.long_days(@labels))[w]
    def ranges_for(w) = value ? value[w.to_s] : []
    def open?(w) = ranges_for(w).any?
    def error_for(w) = @errors[w.to_s]
    def error_id(w) = "#{id}-#{w}-error"
    def field(w, part) = "#{name}[#{w}][ranges][][#{part}]"

    def input_attrs(w, part)
      aria = { label: "#{tx(part == :start ? :opens : :closes)}, #{day_name(w)}" }
      aria.merge!(invalid: "true", describedby: error_id(w)) if error_for(w)
      { type: "time", class: "ss-input num ss-weekly-hours-time", step: 60, aria:,
        data: { ss_weekly_hours_part: part } }
    end

    def remove_button
      tag.button(ss_icon("x", size: :xs), type: "button", class: "ss-icon-btn is-sm ss-weekly-hours-remove", hidden: true,
                                          title: tx(:remove), "aria-label": tx(:remove), data: { action: "ss-weekly-hours#remove" })
    end

    def switch(w)
      render(Ss::SwitchComponent.new(name: "#{name}[#{w}][closed]", value: "0", unchecked_value: "1", checked: open?(w),
                                     label: tx(:open_day, day: day_name(w)), id: "#{id}-#{w}-open",
                                     css: "ss-weekly-hours-switch", disabled: disabled?))
    end

    def root_data
      { controller: "ss-weekly-hours", ss_weekly_hours_name_value: name, ss_weekly_hours_opens_value: tx(:opens),
        ss_weekly_hours_closes_value: tx(:closes), ss_weekly_hours_added_value: tx(:added),
        ss_weekly_hours_removed_value: tx(:removed), action: "change->ss-weekly-hours#toggle" }
    end
  end
end
