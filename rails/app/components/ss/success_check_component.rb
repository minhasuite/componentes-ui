module Ss
  # Check que se desenha (v1.14.0, par do SsSuccessCheck): o círculo e depois o traço, na cor de sucesso, com a
  # vibração de sucesso e, com sound: true, o gancho do som curto: o evento `ss:sound` { name: "success" } no window
  # (o produto toca o áudio dele; o pacote não traz som). Toca uma vez, quando aparece (entra na tela ou deixa de
  # estar escondido). Reduzir movimento: aparece pronto, sem desenhar.
  #
  #   render Ss::SuccessCheckComponent.new                                  # 4rem, "Concluído" no leitor de tela
  #   render Ss::SuccessCheckComponent.new(size: "2.5rem", label: "Pago", sound: true)
  #
  # Dentro de outra peça (o ✓ do MorphButtonComponent, do SwipeToConfirmComponent), use Ss::SuccessCheckComponent.mark:
  # só o desenho, que se desenha quando o estado da peça vira "feito" (a vibração e o som ficam com ela, pelo
  # ssSuccess(el, { sound }) do ss_success_check_controller).
  #
  # v1.92.0, carregando que vira check: com loading: true, um arco gira no lugar do círculo (aria-busy e o rótulo
  # "Carregando" no leitor de tela) e o check não toca sozinho ao aparecer. O produto conclui de dois jeitos:
  #   - a ação `ss-success-check#done` (ex.: data-action="turbo:submit-end->ss-success-check#done" num elemento
  #     com o controller), ou
  #   - o evento `ss-success-check:done` disparado no elemento:
  #       el.dispatchEvent(new CustomEvent("ss-success-check:done"))
  # Na conclusão, o arco congela no ângulo em que está, fecha até 360° e só então o ✓ se desenha; a vibração e o som
  # disparam ali, uma vez, e no fim do desenho sai o evento `ss-success-check:drawn` (par do onDone). O inverso
  # (`ss-success-check#start` ou o evento `ss-success-check:start`) volta ao carregando. progress: (0..1) deixa o arco
  # determinado (o produto atualiza pelo `--v` no elemento). Reduzir movimento: o arco fica parado e o check aparece
  # pronto.
  #
  #   render Ss::SuccessCheckComponent.new(loading: true, id: "pagamento-ok")
  #   document.getElementById("pagamento-ok").dispatchEvent(new CustomEvent("ss-success-check:done"))
  class SuccessCheckComponent < BaseComponent
    PATHS = %(<circle class="ss-sc-circle" cx="26" cy="26" r="23" pathLength="1"/><path class="ss-sc-mark" d="M15.5 27.5l7 7L37 19" pathLength="1"/>).freeze

    # O desenho sozinho (sem controller): o traço segue o currentColor.
    def self.mark(css: nil)
      %(<svg class="#{["ss-sc-svg", css].compact.join(" ")}" viewBox="0 0 52 52" aria-hidden="true" focusable="false">#{PATHS}</svg>).html_safe
    end

    def initialize(size: nil, label: nil, sound: false, haptic: true, loading: false, progress: nil, **rest)
      super(**rest)
      @size, @label, @sound, @haptic, @loading, @progress = size, label, sound, haptic, loading, progress
    end

    def call
      size = @size.is_a?(Numeric) ? "#{@size}px" : @size
      label = @label || ss_t("interface.success", default: "Concluído")
      return loading_tag(size, label) if @loading

      tag.span(self.class.mark, **root_attrs(class: classes("ss-success-check"), role: "img", "aria-label": label,
                                                 style: (size && "--ss-sc-size:#{ERB::Util.h(size)}"),
                                                 data: { controller: "ss-success-check", ss_success_check_sound_value: (@sound || nil),
                                                         ss_success_check_haptic_value: (@haptic ? nil : false) }.compact))
    end

    private

    # v1.92.0: o mesmo desenho, com o arco girando (ou determinado pelo --v) até a conclusão.
    def loading_tag(size, label)
      v = @progress && @progress.to_f.clamp(0.0, 1.0)
      style = [(size && "--ss-sc-size:#{ERB::Util.h(size)}"), (v && "--v:#{format("%.3f", v)}")].compact.join(";").presence
      svg = %(<svg class="ss-sc-svg" viewBox="0 0 52 52" aria-hidden="true" focusable="false"><circle class="ss-sc-track" cx="26" cy="26" r="23" pathLength="1"/>#{PATHS}</svg>).html_safe
      tag.span(svg, **root_attrs(class: classes("ss-success-check", "is-loading", ("is-determinate" if v)), role: "img",
                                                 "aria-label": ss_t("interface.loading", default: "Carregando"), "aria-busy": "true", style:,
                                                 data: { controller: "ss-success-check", ss_success_check_loading_value: true,
                                                         ss_success_check_label_value: label,
                                                         ss_success_check_loading_label_value: ss_t("interface.loading", default: "Carregando"),
                                                         ss_success_check_sound_value: (@sound || nil),
                                                         ss_success_check_haptic_value: (@haptic ? nil : false),
                                                         action: "ss-success-check:done->ss-success-check#done ss-success-check:start->ss-success-check#start" }.compact))
    end
  end
end
