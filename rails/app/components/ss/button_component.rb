module Ss
  # Botão da suíte (v0.19, par do SsButton): o .ss-btn como componente, para o produto não escrever
  # <button> à mão nem button_to com classe. Um só para os três jeitos de agir:
  #
  #   render Ss::ButtonComponent.new(label: "Novo pedido", icon: "plus", href: new_pedido_path, data: { turbo_frame: "modal" })  (link)
  #   render Ss::ButtonComponent.new(label: "Ler", variant: :outline, data: { action: "boleto#ler" })                           (botão do JS)
  #   render Ss::ButtonComponent.new(label: "Salvar", type: :submit, name: "op", value: "x", formaction: lote_path)              (envia o form)
  #   render Ss::ButtonComponent.new(label: "Remover", href: pedido_path(p), method: :delete, variant: :danger,
  #                                  size: :sm, confirm: "Remover o pedido?")                                                   (button_to)
  #   render(Ss::ButtonComponent.new(variant: :ghost)) { … conteúdo livre … }
  #
  # label: o texto (ou o bloco); icon:/trailing_icon: nome do ss_icon ou SVG já seguro (antes/depois do
  # texto). variant: :primary (padrão), :outline, :ghost, :danger, :on_grad (sobre o gradiente: o
  # .is-on-grad), :chip (a ficha .ss-chip, ex. "Hoje", "+R$ 10"), :item (linha de menu .ss-item, ex. no
  # popover ⋯; tone: :danger pinta o texto). size: :sm. block: true = largura toda.
  # href: sem method: (ou :get) vira <a>; com method: :post/:patch/:put/:delete vira um button_to (form
  # com o token); params: vão como campos escondidos; form: {} vai no <form> (data, class).
  # confirm: põe data-turbo-confirm (o Ss::ConfirmDialogComponent global mostra) com confirm_tone:
  # (:danger no Remover) e confirm_button: (verbo do OK). v1.118.0: confirm_title: (data-turbo-confirm-title, o título
  # da caixa). Sem href: <button type="button"> ou
  # type: :submit; o resto (name:, value:, form:, formaction:, data:, aria:, title:, id:, disabled:)
  # vai no elemento. submitting: "Salvando…" põe data-turbo-submits-with.
  # v0.23.1: form: "id" (texto) num <button> sem href vira o atributo form= (botão fora do form que ele envia);
  # o form: {} (hash) continua indo no <form> do button_to.
  # v0.19.2 (par do SsButton.onGradient(solid:, stacked:)): solid: true no :on_grad = branco com o texto na
  # cor funda da marca (.is-solid); stacked: true = ícone em cima do rótulo (.is-stacked), para os atalhos
  # lado a lado no herói:
  #   render Ss::ButtonComponent.new(label: "Voo", icon: "paper-airplane", variant: :on_grad, solid: true, stacked: true, href: "#")
  # v0.23 (par do SsPressable): variant: :bare = botão sem desenho (.ss-btn-bare) para conteúdo livre que já é a
  # peça (um card, uma amostra, uma linha): só o foco, o cursor e o toque que encolhe.
  #   render(Ss::ButtonComponent.new(variant: :bare, type: :submit, name: "style", value: "glass")) { render Ss::... }
  # v1.9.3: target: no link (<a>), ex. target: "_blank" para link externo abrir em outra aba; ganha
  # rel="noopener" (rel: troca). Em <button>/button_to não tem efeito.
  #   render Ss::ButtonComponent.new(label: "Ver no site", href: "https://exemplo.com", target: "_blank", trailing_icon: "external-link")
  # v1.28.0 (par do SsButton(loading:)): busy: "Pedindo à IA…" num botão de enviar (type: :submit, sem href) liga o
  # Stimulus ss-busy: ao enviar o form por este botão, ele fica ocupado (aria-busy, aria-disabled, girando, o texto
  # do busy:) e o form inteiro trava (aria-busy), também fora do Turbo (form com data-turbo="false"). Com o Turbo,
  # o submitting: (data-turbo-submits-with) continua valendo; os dois juntos não brigam.
  #   render Ss::ButtonComponent.new(label: "Sugerir com IA", type: :submit, name: "ai_suggest", value: "1", busy: "Pedindo à IA…")
  # v1.40.0: submitting: true e busy: true tiram o texto de espera do verbo do label: (ss_submitting_text: "Gerar" →
  # "Gerando…", "Ler arquivo e conferir" → "Lendo…"; verbo fora da tabela → "Salvando…"). Texto explícito continua
  # valendo; submitting: false/nil não põe espera. Erro de rede no Turbo devolve o botão do busy: ao normal.
  #   render Ss::ButtonComponent.new(label: "Gerar", type: :submit, busy: true)                 (Gerando…)
  # v1.88.0: confirm_hold: true troca o OK da caixa pelo segurar (data-turbo-confirm-hold; fora do Turbo, o
  # ss-submit-confirm com hold); o confirm_button: vira o rótulo do segurar ("Segure para acionar").
  #   render Ss::ButtonComponent.new(label: "Abrir", href: cmd_path, method: :post, confirm: "Abrir o portão?", confirm_hold: true)
  # v1.93.0 (par do SsButton(magnetic: true)): magnet: true liga o ímã (Stimulus ss-magnet): com o mouse sobre o
  # botão, ele é puxado de leve para o cursor e volta ao sair; parado no toque, com reduzir movimento, desabilitado
  # ou ocupado. Junta o ss-magnet ao data: { controller: } de quem chama e ao ss-busy do busy:. Vale nas variantes
  # de .ss-btn (primary, outline, ghost, danger, on_grad); em :chip, :item e :bare é ignorado. Só no site e no botão
  # principal da tela de entrada; nunca em tela de trabalho, lista, formulário nem com block: true.
  #   render Ss::ButtonComponent.new(label: "Começar", trailing_icon: "arrow-right", href: "/entrar", magnet: true)
  class ButtonComponent < BaseComponent
    VARIANTS = { primary: "ss-btn ss-btn-primary", outline: "ss-btn ss-btn-outline", ghost: "ss-btn ss-btn-ghost",
                 danger: "ss-btn ss-btn-danger", on_grad: "ss-btn is-on-grad", chip: "ss-chip", item: "ss-item",
                 bare: "ss-btn-bare" }.freeze
    METHODS = %w[post patch put delete].freeze

    def initialize(label: nil, icon: nil, trailing_icon: nil, href: nil, method: nil, variant: :primary, size: :md, block: false,
                   type: :button, confirm: nil, confirm_title: nil, confirm_tone: nil, confirm_button: nil, confirm_hold: false, params: nil, form: nil, submitting: nil,
                   tone: nil, solid: false, stacked: false, target: nil, rel: nil, busy: nil, magnet: false, **rest)
      super(**rest)
      @target = target.presence&.to_s
      @rel = rel.presence || ("noopener" if @target && @target != "_self")
      @solid, @stacked = solid, stacked
      @label, @icon, @trailing_icon, @href = label, icon, trailing_icon, href
      @method = method.to_s.downcase.presence
      @variant = VARIANTS.key?(variant.to_s.to_sym) ? variant.to_s.to_sym : :primary
      @size = size.to_s == "sm" ? :sm : :md
      @block = block
      @type = type.to_s == "submit" ? "submit" : (type.to_s == "reset" ? "reset" : "button")
      @confirm, @confirm_tone, @confirm_button, @confirm_hold = confirm, confirm_tone, confirm_button, confirm_hold
      @confirm_title = confirm_title.presence
      @params, @form, @submitting, @tone = params, form, submitting, tone
      @busy = busy.presence
      @magnet = magnet && !%i[chip item bare].include?(@variant)
    end

    def call
      return button_to_form if @href && METHODS.include?(@method)
      return link_to(@href, **attrs(confirm_data).merge({ target: @target, rel: @rel }.compact)) { body } if @href

      tag.button(type: @type, form: (@form.to_s if @form.is_a?(String) || @form.is_a?(Symbol)), **attrs(confirm_data.merge(submitting_data).merge(busy_data))) { body }
    end

    private

    def css
      sm = case @variant
           when :chip, :item, :bare then nil
           else ("ss-btn-sm" if @size == :sm)
           end
      classes(VARIANTS[@variant], sm, ("is-block" if @block), ("is-danger" if @tone.to_s == "danger"),
              ("is-solid" if @solid && @variant == :on_grad), ("is-stacked" if @stacked && !%i[chip item bare].include?(@variant)))
    end

    def attrs(extra_data = {})
      root_attrs(class: css, data: magnet_data(extra_data))
    end

    # v1.93.0: o ss-magnet entra no fim do data-controller, junto com o de quem chama e o ss-busy.
    def magnet_data(data)
      return data unless @magnet

      atual = data[:controller] || @attrs.dig(:data, :controller) || @attrs.dig(:data, "controller")
      data.merge(controller: [ atual, "ss-magnet" ].compact_blank.join(" "))
    end

    def confirm_data
      return {} unless @confirm

      { turbo_confirm: @confirm, turbo_confirm_title: @confirm_title, turbo_confirm_tone: @confirm_tone&.to_s, turbo_confirm_button: @confirm_button,
        turbo_confirm_hold: ("true" if @confirm_hold) }.compact
    end

    def no_turbo?(data) = @confirm && [false, "false"].include?(data.to_h.with_indifferent_access[:turbo])

    def submit_confirm_data(data)
      { controller: [data.to_h.with_indifferent_access[:controller], "ss-submit-confirm"].compact.join(" "),
        ss_submit_confirm_message_value: @confirm, ss_submit_confirm_tone_value: @confirm_tone&.to_s,
        ss_submit_confirm_ok_value: @confirm_button, ss_submit_confirm_hold_value: (true if @confirm_hold) }.compact
    end

    def submitting_data = (@submitting ? { turbo_submits_with: (@submitting == true ? ss_submitting_text(@label) : @submitting) } : {})

    # Só no <button type=submit> (o ss-busy olha o envio do form dele).
    def busy_data
      return {} unless @busy && @type == "submit"

      { controller: [ @attrs.dig(:data, :controller), "ss-busy" ].compact.join(" "), ss_busy_label_value: (@busy == true ? (ss_submitting_text(@label) unless @label.nil?) : @busy) }.compact
    end

    # button_to: o confirm vai no <form> (o Turbo lê dele), o resto no <button>.
    # v1.40.0: form fora do Turbo (form: { data: { turbo: false } }) não roda o data-turbo-confirm: o confirm: liga o
    # ss-submit-confirm no <form>, que abre a mesma caixa da suíte (window.confirm só de reserva).
    def button_to_form
      form = (@form.is_a?(Hash) ? @form : {}).dup
      form[:data] = form[:data].to_h.merge(no_turbo?(form[:data]) ? submit_confirm_data(form[:data]) : confirm_data)
      opts = attrs(submitting_data).merge(method: @method.to_sym, form:)
      opts[:params] = @params if @params
      button_to(@href, **opts) { body }
    end

    def body
      safe_join([icon_svg(@icon), (content.presence || (@label.nil? ? nil : tag.span(@label))), icon_svg(@trailing_icon)].compact)
    end

    def icon_svg(icon)
      return nil if icon.blank?
      return icon if icon.respond_to?(:html_safe?) && icon.html_safe?

      ss_icon(icon.to_s, size: @stacked ? :sm : :xs)
    end
  end
end
