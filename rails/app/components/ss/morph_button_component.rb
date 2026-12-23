module Ss
  # Botão que vira carregando e depois ✓/✗ (v1.9, par do SsMorphButton): a pílula encolhe num círculo com o anel
  # enquanto o formulário vai, termina em ✓ (verde) ou ✗ (vermelho, quando o servidor recusa) e volta à pílula
  # depois de 1,6 s. Diferente do Ss::ButtonComponent(loading:), que fica do tamanho do botão: use quando o
  # resultado precisa ficar visível ("Salvo", "Enviado").
  #
  #   <%= form_with model: @nota do |f| %> … <%= render Ss::MorphButtonComponent.new(label: "Salvar", icon: "check") %> <% end %>
  #   render Ss::MorphButtonComponent.new(label: "Enviar", type: :button)   # o app ouve "ss-morph:run"
  #
  # Dentro de formulário (type: :submit, o padrão): turbo:submit-start → carregando; turbo:submit-end → ✓ ou ✗.
  # Progresso real: direct-upload:progress do Active Storage no formulário, ou o evento "ss-morph:progress"
  # (detail: { value: 0..1 }) no botão; sem ele, o anel gira. type: :button dispara "ss-morph:run" (cancelável;
  # detail.waitUntil(promise) segura o carregando até a promessa: resolvida = ✓, rejeitada = ✗).
  # block: false deixa do tamanho do texto (padrão: a largura toda). O leitor de tela ouve "Salvar: carregando",
  # "concluído" ou "falhou". Reduzir movimento: troca sem animar.
  # v1.14.0: o ✓ é o Ss::SuccessCheckComponent.mark (círculo e traço que se desenham), com a vibração de sucesso;
  # sound: true dispara o gancho `ss:sound` { name: "success" } (o produto toca).
  # v1.92.0: do anel ao ✓ sem corte: o anel que gira congela no ângulo em que está (ou no progresso), fecha o círculo
  # enquanto a cor vai da marca para o branco e o ✓ se desenha em seguida; a volta à pílula espera o desenho. API,
  # eventos e el.ssMorph iguais.
  # v1.97.0, variante barra (variant: :bar, par do SsMorphButton(variant: SsMorphVariant.bar)): a pílula encolhe na
  # altura até uma barra fina na largura toda (ou na largura medida, com block: false) que enche da esquerda pelo
  # progresso (ss-morph:progress, direct-upload:progress, el.ssMorph.progress(v)) ou com uma faixa que corre; no fim
  # volta a ser botão verde com done_label (padrão "Pronto") e o ✓ que se desenha, ou vermelho com ✗ e failed_label
  # (padrão "Não deu certo"), e retorna ao rótulo em 1,6 s. O bloco (.ss-morph-wrap.is-bar) guarda a altura do botão.
  # Barra para operação longa com progresso (importação, sincronização, backup, exportação); anel (o padrão) para
  # envio curto. Sem variant, o markup e o comportamento de antes.
  #
  #   render Ss::MorphButtonComponent.new(label: "Importar planilha", icon: "arrow-up-tray", variant: :bar)
  #
  # v1.108.0: el.ssMorph.cancel() (par do SsMorphController.cancel() do Flutter) volta à pílula na hora, sem ✓, sem ✗,
  # sem som, vibração nem anúncio: para quando a tela começou o carregando e desistiu (o seletor de arquivo fechado
  # sem escolher). Em idle não faz nada; em ok/error antecipa a volta. Vale em ring e bar. Markup igual.
  #
  #   btn.ssMorph.start(); const f = await escolher(); if (!f) btn.ssMorph.cancel()
  #
  # v1.112.0: na barra com block: false o fim alarga até caber o done_label/failed_label (antes saía cortado com "…"
  # quando o rótulo era mais curto) e volta à largura medida. Confirmação antes do envio: data-turbo-confirm no form
  # (par do SsMorphButton(confirm:)). Markup igual.
  class MorphButtonComponent < BaseComponent
    attr_reader :label

    VARIANTS = %i[ring bar].freeze

    def initialize(label:, icon: nil, type: :submit, name: nil, value: nil, form: nil, block: true, disabled: false, sound: false,
                   variant: :ring, done_label: nil, failed_label: nil, **rest)
      super(**rest)
      @label, @icon, @type, @name, @value, @form, @block, @disabled = label, icon, type.to_s, name, value, form, block, disabled
      @sound = sound
      @variant = VARIANTS.include?(variant&.to_sym) ? variant.to_sym : :ring
      @done_label, @failed_label = done_label, failed_label
    end

    def bar? = @variant == :bar

    # v1.97.0: os textos curtos do fim da variante barra ("Pronto", "Não deu certo").
    def short_texts
      { done: @done_label.presence || ss_t("morph_button.done_short", default: "Pronto"),
        failed: @failed_label.presence || ss_t("morph_button.failed_short", default: "Não deu certo") }
    end

    def texts
      { loading: ss_t("morph_button.loading", default: "%{label}: carregando", label:),
        done: ss_t("morph_button.done", default: "%{label}: concluído", label:),
        failed: ss_t("morph_button.failed", default: "%{label}: falhou", label:) }
    end

    def call
      return call_bar if bar?

      tag.span(class: classes("ss-morph-wrap", ("is-inline" if !@block))) do
        tag.button(type: (@type == "button" ? "button" : "submit"), name: @name, value: @value, form: @form, disabled: (@disabled || nil),
                   **root_attrs(class: "ss-morph", data: { controller: "ss-morph", state: "idle", ss_morph_loading_value: texts[:loading],
                                                           ss_morph_done_value: texts[:done], ss_morph_failed_value: texts[:failed],
                                                           ss_morph_label_value: label, ss_morph_sound_value: (@sound || nil), action: "click->ss-morph#click" })) do
          safe_join([
            tag.span(safe_join([(ss_icon(@icon, size: nil) if @icon), tag.span(label, class: "ss-morph-text")].compact), class: "ss-morph-idle"),
            tag.svg(tag.circle(cx: 12, cy: 12, r: 9, class: "track", pathLength: 100) + tag.circle(cx: 12, cy: 12, r: 9, class: "bar", pathLength: 100),
                    class: "ss-morph-ring", viewBox: "0 0 24 24", "aria-hidden": "true"),
            Ss::SuccessCheckComponent.mark(css: "ss-morph-ok"),
            ss_icon("x", size: nil, css: "ss-morph-err"),
            tag.span(class: "ss-sr", role: "status", data: { ss_morph_target: "status" })
          ])
        end
      end
    end

    private

    # v1.97.0: a variante barra. O trilho (.ss-morph-track > .ss-morph-fill) só aparece no carregando; o fim é uma
    # linha com o ✓ (o mesmo Ss::SuccessCheckComponent.mark) ou o ✗ e o texto curto.
    def call_bar
      short = short_texts
      tag.span(class: classes("ss-morph-wrap", "is-bar", ("is-inline" if !@block))) do
        tag.button(type: (@type == "button" ? "button" : "submit"), name: @name, value: @value, form: @form, disabled: (@disabled || nil),
                   **root_attrs(class: "ss-morph is-bar", data: { controller: "ss-morph", state: "idle", variant: "bar",
                                                                  ss_morph_loading_value: texts[:loading], ss_morph_done_value: texts[:done],
                                                                  ss_morph_failed_value: texts[:failed], ss_morph_label_value: label,
                                                                  ss_morph_done_short_value: short[:done], ss_morph_failed_short_value: short[:failed],
                                                                  ss_morph_sound_value: (@sound || nil), action: "click->ss-morph#click" })) do
          safe_join([
            tag.span(safe_join([(ss_icon(@icon, size: nil) if @icon), tag.span(label, class: "ss-morph-text")].compact), class: "ss-morph-idle"),
            tag.span(tag.span(class: "ss-morph-fill"), class: "ss-morph-track", "aria-hidden": "true"),
            tag.span(Ss::SuccessCheckComponent.mark(css: "ss-morph-bar-ok") + tag.span(short[:done], class: "ss-morph-done-text",
                                                                                       data: { ss_morph_target: "doneText" }),
                     class: "ss-morph-done", "aria-hidden": "true"),
            tag.span(ss_icon("x", size: nil) + tag.span(short[:failed], class: "ss-morph-fail-text", data: { ss_morph_target: "failedText" }),
                     class: "ss-morph-fail", "aria-hidden": "true"),
            tag.span(class: "ss-sr", role: "status", data: { ss_morph_target: "status" })
          ])
        end
      end
    end
  end
end
