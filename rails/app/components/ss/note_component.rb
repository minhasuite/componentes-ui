module Ss
  # Nota (v0.14, par do SsNote): a frase curta e apagada no lugar do conteúdo de um card ou de uma
  # seção ("Nenhum alerta aberto", "Escolha o medidor", "Sem leituras"), com ícone opcional. Não é o
  # estado vazio ilustrado (EmptyStateComponent): é uma linha.
  #
  #   render Ss::NoteComponent.new(text: "Nenhuma empresa com esse nome", icon: "search")
  #   render Ss::NoteComponent.new(text: "Nenhum alerta aberto", icon: ss_icon("check-circle", size: nil), tone: :success)
  #   render(Ss::NoteComponent.new(icon: "x-circle", tone: :danger)) { "O robô parou: #{erro}" }
  #
  # icon: (v1.21.1) o nome de um ícone do ss_icon (v1 ou v2 do Heroicons, pelos aliases: "magnifying-glass"
  # vira "search"; nome desconhecido vira o question-mark-circle, nunca texto) ou um SVG já seguro
  # (ss_icon(...)/icon(...), html_safe), que passa como está. Igual ao ButtonComponent: uma String que não
  # está marcada como segura é sempre tratada como nome, mesmo que traga "<svg...".
  #
  # tone: :muted (padrão), :accent, :success, :warn, :danger. O tom pinta o ícone; :warn e :danger
  # pintam a frase também e viram role="status" (é aviso). Sem margem: o contêiner põe (css: "mt-2").
  class NoteComponent < BaseComponent
    TONES = %i[muted accent success warn danger].freeze

    def initialize(text: nil, icon: nil, tone: :muted, **rest)
      super(**rest)
      @text, @icon = text, icon
      tone = ComponentesUi.tone(tone)
      @tone = TONES.include?(tone) ? tone : :muted
    end

    def call
      alert = %i[warn danger].include?(@tone)
      tag.p(**root_attrs(class: classes("ss-note"), data: ({ tone: @tone } unless @tone == :muted), role: ("status" if alert))) do
        safe_join([(tag.span(icon_svg, class: "ss-note-ico", "aria-hidden": "true") if @icon.present?),
                   tag.span(content.presence || @text)].compact)
      end
    end

    private

    # Mesma regra do ButtonComponent#icon_svg; size: nil para o .ss-note-ico continuar dimensionando.
    def icon_svg
      return @icon if @icon.respond_to?(:html_safe?) && @icon.html_safe?

      ss_icon(@icon.to_s, size: nil)
    end
  end
end
