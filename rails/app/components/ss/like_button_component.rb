require "securerandom"

module Ss
  # Botão de curtir/favoritar (v1.102.0, par do SsLikeButton): ao marcar, o coração enche de baixo para cima como
  # líquido, com a borda ondulada andando de lado (~700 ms), e dá um pulo leve no fim (1,0 → 1,15 → 1,0, ~200 ms);
  # ao desmarcar esvazia, sem pulo. Trocar no meio volta do ponto em que está (o nível é a variável --ss-like-level,
  # 0..1, com transição). Reduzir movimento: cheio ou vazio na hora, sem onda e sem pulo.
  #
  #   <%= render Ss::LikeButtonComponent.new(checked: produto.favorito?, label: "Favoritar produto") %>
  #   <%= render Ss::LikeButtonComponent.new(checked: false, name: "produto[favorito]") %>   (dentro de um form)
  #
  # O estado é do produto: a cada troca o controller ss-like-button dispara "ss:like-change" no botão com
  # detail { checked } (Turbo/JS) e, com name:, mantém um <input type=hidden> com "1"/"0" (form). <button> nativo
  # com aria-pressed e rótulo fixo (label:, padrão componentes_ui.like_button.label: "Curtir"); a onda é aria-hidden.
  # size: lado do coração em px (24; o alvo de toque é no mínimo 48). color: cor do líquido (padrão o token --ss-heart).
  class LikeButtonComponent < BaseComponent
    # O "favorite" de 24 × 24: o mesmo path do SsLikeButton (viewBox 0 0 24 24).
    HEART = "M12 21.35l-1.45-1.32C5.4 15.36 2 12.28 2 8.5 2 5.42 4.42 3 7.5 3c1.74 0 3.41.81 4.5 2.09C13.09 3.81 " \
            "14.76 3 16.5 3 19.58 3 22 5.42 22 8.5c0 3.78-3.4 6.86-8.55 11.54L12 21.35z".freeze
    # A onda (crista e vale de 1,5, comprimento 12) com o corpo do líquido embaixo; o CSS a sobe pelo nível.
    WAVE = "M-12 0q3-3 6 0t6 0t6 0t6 0t6 0t6 0t6 0t6 0t6 0t6 0V30H-12z".freeze

    def initialize(checked: false, size: 24, label: nil, name: nil, disabled: false, color: nil, **rest)
      super(**rest)
      @checked = checked ? true : false
      @size = size.to_i.clamp(12, 96)
      @label = label.presence || ss_t("like_button.label", default: "Curtir")
      @name = name.presence
      @disabled = disabled ? true : false
      @color = color.presence
    end

    def call
      clip = "ss-like-#{SecureRandom.hex(4)}"
      style = ["--ss-like-size: #{@size}px", ("--ss-like-color: #{@color}" if @color), @attrs[:style]].compact.join("; ")
      tag.button(type: "button", **root_attrs(class: classes("ss-like"), style:, disabled: @disabled || nil,
                                                "aria-pressed": @checked.to_s, "aria-label": @label, title: @label,
                                                data: { controller: own_data(:controller, "ss-like-button"),
                                                        action: own_data(:action, "click->ss-like-button#toggle") })) do
        safe_join([heart(clip), hidden_input].compact)
      end
    end

    private

    # Soma ao controller/action que o produto passar em data: (o merge do root_attrs é raso e trocaria um pelo outro).
    def own_data(key, own)
      [own, @attrs.dig(:data, key)].compact_blank.join(" ")
    end

    def hidden_input
      return unless @name

      tag.input(type: "hidden", name: @name, value: @checked ? "1" : "0", data: { ss_like_button_target: "input" })
    end

    def heart(clip)
      tag.svg(class: "ss-like-heart", viewBox: "0 0 24 24", width: @size, height: @size, "aria-hidden": "true", focusable: "false") do
        safe_join([
                    tag.defs { tag.clipPath(tag.path(d: HEART), id: clip) },
                    tag.g(class: "ss-like-liquid", "clip-path": "url(##{clip})") do
                      tag.g(class: "ss-like-surface") { tag.path(class: "ss-like-wave", d: WAVE) }
                    end,
                    tag.path(class: "ss-like-outline", d: HEART)
                  ])
      end
    end
  end
end
