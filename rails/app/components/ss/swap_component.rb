module Ss
  # Troca de conteúdo com efeito (v1.117.0, par do SsSwap), minhasuite/issues#409: um contêiner com o conteúdo
  # atual num painel (.ss-swap-pane); el.ssSwap(conteudo) troca pelo novo com o efeito, os dois empilhados na mesma
  # célula da grade, e tira o de antes do DOM no fim (os controllers dele desconectam: uma câmera ao vivo fecha).
  #
  #   <%= render Ss::SwapComponent.new(effect: "slide", id: "rodizio") do %> …conteúdo… <% end %>
  #   document.getElementById("rodizio").ssSwap(fragmento_ou_html)  // → Promise, depois "ss-swap:done"
  #
  # Os efeitos vêm do registro (aberto/fechado): none, fade, slide e zoom de fábrica, iguais ao SsSwapEffects do
  # app. No JS, efeito novo = registerSwapEffect(nome, { duration, enter, leave }) do ss_swap_controller; no Ruby,
  # Ss::SwapComponent.register(:nome) para o nome valer em effects/effect?/label (a validação do produto lê daqui).
  # Efeito desconhecido = none. Reduzir movimento (prefers-reduced-motion ou .ss-reduce-motion no <html>) = none.
  class SwapComponent < BaseComponent
    DEFAULT_EFFECTS = %w[none fade slide zoom].freeze
    @effects = DEFAULT_EFFECTS.dup

    class << self
      # Os nomes no registro, na ordem em que entraram.
      def effects = @effects.dup.freeze
      def effect?(name) = @effects.include?(name.to_s)

      def register(name)
        name = name.to_s
        raise ArgumentError, "nome de efeito inválido: #{name.inspect}" unless name.match?(/\A[a-z][a-z0-9_-]{0,31}\z/)

        @effects << name unless @effects.include?(name)
        name
      end

      def unregister(name) = (DEFAULT_EFFECTS.include?(name.to_s) ? nil : @effects.delete(name.to_s))

      # Nome do efeito para o usuário (componentes_ui.swap.effects.<nome>; sem tradução, o próprio nome).
      def label(name) = I18n.t("componentes_ui.swap.effects.#{name}", default: name.to_s.humanize)

      # [[rótulo, nome], ...] para um select.
      def options = effects.map { |e| [label(e), e] }
    end

    def initialize(effect: "fade", tag: :div, **rest)
      super(**rest)
      @effect = self.class.effect?(effect) ? effect.to_s : "none"
      @tag = tag
    end

    attr_reader :effect

    def call
      content_tag(@tag, **root_attrs(class: classes("ss-swap"),
                                      data: { controller: own_data(:controller, "ss-swap"), ss_swap_effect_value: @effect })) do
        tag.div(content, class: "ss-swap-pane", data: { ss_swap_target: "pane" })
      end
    end

    private

    def own_data(key, own) = [own, @attrs.dig(:data, key)].compact_blank.join(" ")
  end
end
