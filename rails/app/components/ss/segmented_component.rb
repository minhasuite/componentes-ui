module Ss
  # Seletor segmentado (v0.23, par do SsSegmented): o .ss-seg com a pílula que desliza, montado sem <button>/<a> à mão.
  #
  #   render Ss::SegmentedComponent.new(label: "Período", items: [
  #     { label: "Dia", href: "?p=dia", current: true }, { label: "Semana", href: "?p=semana" }])            (links)
  #   render Ss::SegmentedComponent.new(label: "Andar", scroll: true, items: andares.map { |a|
  #     { label: a.nome, pressed: a == atual, data: { action: "planta#andar", andar: a.id } } })            (botões do JS)
  #   render Ss::SegmentedComponent.new(label: "Modo", items: [{ label: "Frio", name: "mode", value: "cool", type: :submit }])
  #
  # items: label: (ou html: já seguro), icon:, href: (vira <a> com aria-current), sem href vira <button> com aria-pressed
  # (type: :submit + name:/value:/form: envia o form); pressed:/current: marca o escolhido; data:, aria:, title:, id:,
  # disabled: vão no item. label: do grupo é o aria-label (role="group"). scroll: true = itens do tamanho do texto
  # numa faixa que rola (abas leves, ex. andares de uma planta); sem scroll, até 4 itens de largura igual.
  # O JS do produto troca só o aria-pressed/aria-selected/aria-current: a pílula segue pelo CSS.
  # v0.23.3: role: no componente troca o role="group" (ex. "tablist") e role: no item vai nele (ex. "tab", com aria: { selected: }).
  #
  # v1.96.0 (minhasuite/issues#347): a pílula é o .ss-ind do Stimulus ss-indicator, ligado sempre (data-controller soma
  # com o do produto: data: { controller: "x" } vira "ss-indicator x"). Desliza com qualquer número de itens, de largura
  # igual ou do tamanho do texto (scroll: true, que também traz o item atual para a vista com o ss-scroll-current).
  # Só os filhos diretos são itens (":scope > a, :scope > button"): link ou botão aninhado num html: não conta.
  # Com item href:, a chave (key-value) sai do label: do grupo e dos labels dos itens (números fora, para a contagem
  # do AiInbox não trocar a chave): a página nova continua o deslize do clique, como o menu lateral.
  # key: "minha-chave" troca essa chave; key: false desliga a lembrança entre páginas.
  class SegmentedComponent < BaseComponent
    SELECTOR = ":scope > a, :scope > button".freeze

    def initialize(items:, label: nil, scroll: false, key: nil, **rest)
      super(**rest)
      @items, @label, @scroll, @key = items, label, scroll, key
    end

    def call
      attrs = { role: "group" }.merge(root_attrs(class: classes("ss-seg", ("is-scroll" if @scroll)), "aria-label": @label))
      attrs[:data] = indicator_data(attrs[:data])
      tag.div(**attrs) do
        safe_join(@items.map { |i| item(i.to_h) })
      end
    end

    private

    # data: do produto + o ss-indicator. Os controllers somam (sem repetir); um valor do ss-indicator que o produto
    # passou (ex. ss_indicator_kind_value) vence o daqui.
    def indicator_data(data)
      data = data.to_h.dup
      ctrl_key = data.keys.find { |k| k.to_s == "controller" }
      theirs = ctrl_key ? data.delete(ctrl_key).to_s.split : []
      ours = ["ss-indicator", ("ss-scroll-current" if @scroll)].compact
      given = data.keys.map { |k| k.to_s.tr("_", "-") }
      values = { "ss-indicator-kind-value" => "pill", "ss-indicator-selector-value" => SELECTOR,
                 "ss-indicator-key-value" => indicator_key }.compact.reject { |k, _| given.include?(k) }
      { controller: (ours + theirs).uniq.join(" ") }.merge(data).merge(values)
    end

    def indicator_key
      return nil if @key == false
      return @key.to_s if @key.present?
      return nil unless @items.any? { |i| i.to_h[:href] }

      texts = @items.map { |i| i = i.to_h; i[:label] || strip_tags(i[:html].to_s) }
      ["seg", @label, *texts].map { |t| t.to_s.gsub(/\d+/, "").squish }.join("|")
    end

    def item(i)
      body = safe_join([(icon_svg(i[:icon]) if i[:icon]), (i[:html] || tag.span(i[:label]))].compact)
      common = { data: i[:data], title: i[:title], id: i[:id], role: i[:role] }.compact
      if i[:href]
        aria = i[:aria].to_h.merge(current: (i[:current] || i[:pressed]) ? "true" : nil).compact
        link_to(i[:href], **common, aria:) { body }
      else
        aria = i[:aria].to_h
        aria = aria.merge(pressed: (i[:pressed] || i[:current]) ? "true" : "false") unless aria.key?(:selected) || aria.key?(:checked)
        type = i[:type].to_s == "submit" ? "submit" : "button"
        tag.button(type:, name: i[:name], value: i[:value], form: i[:form], disabled: i[:disabled], **common, aria:) { body }
      end
    end

    def icon_svg(icon)
      return icon if icon.respond_to?(:html_safe?) && icon.html_safe?

      ss_icon(icon.to_s, size: :xs)
    end
  end
end
