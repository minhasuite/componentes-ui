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
  #
  # v1.103.0 · mono: false (par do SsScrambleText(mono: false)): herda a fonte, o tamanho e a cor do pai (título na
  # fonte de exibição). Sem largura em ch: durante a animação o texto final fica intacto no fluxo, transparente (a
  # cópia invisível), e uma camada fora do fluxo desenha cada letra, resolvida ou sorteada, na caixa dela; a linha
  # quebra onde a frase final quebra, o kerning é o mesmo e nada pula. once: true: depois de enviar um
  # formulário da página, a próxima renderização (o 422 do login com a senha errada) mostra a frase pronta, sem tocar
  # de novo.
  #
  #   <h1 class="ss-auth-title"><%= render Ss::ScrambleTextComponent.new(text: "Entrar", mono: false) %></h1>
  class ScrambleTextComponent < BaseComponent
    DURATION = 1200
    PAUSE = 2400

    attr_reader :phrases

    def initialize(text: nil, phrases: nil, duration: DURATION, pause: PAUSE, loop: true, tag: :span, mono: true,
                   once: false, **rest)
      super(**rest)
      @mono, @once = mono, once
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
      data[:ss_scramble_text_mono_value] = "false" unless @mono
      data[:ss_scramble_text_once_value] = "true" if @once
      # style: do chamador soma com a largura reservada, sem apagá-la (fonte herdada não reserva em ch).
      style = [("--ss-scramble-ch:#{width_ch}" if @mono), @attrs[:style].presence].compact.join(";").presence
      css = classes("ss-scramble", ("ss-scramble--inherit" unless @mono))
      content_tag(@tag, **root_attrs(class: css, style:, data:)) do
        safe_join([
          tag.span(phrases.first, class: "ss-sr", data: { ss_scramble_text_target: "sr" }),
          tag.span(phrases.first, class: "ss-scramble-out", "aria-hidden": "true", data: { ss_scramble_text_target: "out" })
        ])
      end
    end
  end
end
