module Ss
  # Texto que se decifra (v1.89.0, par do SsScrambleText): a frase em DM Mono começa em caracteres aleatórios
  # (letras, dígitos e símbolos como #%&) coloridos com a marca e as cores semânticas, e se resolve letra a letra da
  # esquerda para a direita; com várias frases, depois da pausa embaralha de novo e resolve a próxima, em ciclo.
  #
  #   render Ss::ScrambleTextComponent.new(text: "Detalhe faz o produto")
  #   render Ss::ScrambleTextComponent.new(phrases: ["Detalhe faz o produto", "Cuidado vira hábito"], loop: true)
  #
  # O HTML do servidor já traz a 1ª frase (sem JS, busca e leitor de tela leem a frase). A animação começa quando a
  # peça entra na tela (inView). Largura reservada pela frase mais longa (min-width em ch, fonte mono): o texto não
  # pula. Leitor de tela: só a frase atual num .ss-sr, sem aria-live (a troca não é anunciada sozinha); a camada
  # animada é aria-hidden. Reduzir movimento: a frase aparece direto e, com várias, troca direto depois da pausa.
  # duration:/pause: em ms (padrão 1200 e 2400, os mesmos do app); tag: o elemento raiz (padrão :span; :p, :h1...).
  class ScrambleTextComponent < BaseComponent
    DURATION = 1200
    PAUSE = 2400

    attr_reader :phrases

    def initialize(text: nil, phrases: nil, duration: DURATION, pause: PAUSE, loop: true, tag: :span, **rest)
      super(**rest)
      @phrases = Array(phrases.presence || text).map(&:to_s).reject(&:empty?)
      raise ArgumentError, "Ss::ScrambleTextComponent precisa de text: ou phrases:" if @phrases.empty?

      @duration, @pause, @loop, @tag = duration.to_i, pause.to_i, loop, tag
    end

    # Largura da frase mais longa, em caracteres (com DM Mono, 1ch por caractere).
    def width_ch = phrases.map(&:length).max

    def call
      data = { controller: "ss-scramble-text", ss_scramble_text_phrases_value: phrases.to_json,
               ss_scramble_text_duration_value: @duration, ss_scramble_text_pause_value: @pause,
               ss_scramble_text_loop_value: (phrases.size > 1 && @loop).to_s }
      # style: do chamador soma com a largura reservada, sem apagá-la.
      style = ["--ss-scramble-ch:#{width_ch}", @attrs[:style].presence].compact.join(";")
      content_tag(@tag, **root_attrs(class: classes("ss-scramble"), style:, data:)) do
        safe_join([
          tag.span(phrases.first, class: "ss-sr", data: { ss_scramble_text_target: "sr" }),
          tag.span(phrases.first, class: "ss-scramble-out", "aria-hidden": "true", data: { ss_scramble_text_target: "out" })
        ])
      end
    end
  end
end
