module Ss
  # Planos lado a lado com mensal/anual (sem JS: rádio + :has), plano destacado
  # com .ss-card-grad, recursos e CTA. Para /assinar/<produto>.
  #   render Ss::PricingTableComponent.new(plans: [
  #     { name: "Pro", description: "…", monthly: "R$ 19,90", yearly: "R$ 199,00", yearly_note: "2 meses grátis",
  #       features: ["IA ilimitada", "5 usuários"], cta: { label: "Assinar", url: "/assinar/financeiro?plano=pro", yearly_url: "…&periodo=anual" }, featured: true }])
  #
  # v1.55.0 · página de plano do produto (o modelo do Meu Financeiro), só com opções novas:
  #   render(Ss::PricingTableComponent.new(price_mode: :both, plans: [
  #     { key: "free", name: "Grátis", monthly: "R$ 0", features: ["Lançamentos", { label: "IA", included: false }] },
  #     { key: "pro", name: "Pro", monthly: "R$ 6,90", yearly: "R$ 69,00", featured: true, current: true,
  #       badge: { label: "Libera o que você pediu", tone: :warn }, note: "…", id: "plan_pro",
  #       features: [{ label: "Conciliação", strong: true }] }])) do |t|
  #     t.with_action(key: "pro") { link_to "Assinar", "…", class: "ss-btn ss-btn-primary" }
  #   end
  # - price_mode: :both: "R$ 6,90/mês" grande e "ou R$ 69,00/ano" embaixo, sem alternância; preço zero mostra
  #   a nota do grátis (free_note: do plano ou "para começar, sem cartão"). Grade de 3 colunas a partir de 768 px e
  #   1 no celular (com 1 plano o card fica na largura de uma coluna). Anel e selo dentro do card (sem .ss-card-grad).
  # - Um selo por card: current ("Seu plano", anel forte) > badge: { label:, tone: :accent|:warn } > featured
  #   ("Mais escolhido"); nos dois modos.
  # - features: string ou { label:, included: false (riscado, apagado, "–" no lugar do check), strong: true }.
  # - note: texto abaixo dos recursos. with_action(key:): área livre do plano (key: do plano ou o índice), sem estilo.
  class PricingTableComponent < BaseComponent
    include InView
    CHECK = %(<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12.5l4.5 4.5L19 7.5" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/></svg>).freeze
    PRICE_MODES = %w[toggle both].freeze
    BADGE_TONES = %w[accent warn].freeze

    # Área livre de ação de um plano (botão, link, formulário ou texto de ajuda).
    class Action < ViewComponent::Base
      attr_reader :key

      def initialize(key:)
        @key = key.to_s
      end

      def call = content
    end

    renders_many :actions, Action

    attr_reader :plans

    def initialize(plans:, period: :monthly, yearly_badge: nil, price_mode: :toggle, **opts)
      super(**opts)
      @plans = plans
      @period = period.to_s
      @yearly_badge = yearly_badge
      @price_mode = PRICE_MODES.include?(price_mode.to_s) ? price_mode.to_s : "toggle"
    end

    def uid = @uid ||= "ss-price-#{object_id}"
    def yearly? = @period == "yearly"
    def both? = @price_mode == "both"
    def any_yearly? = !both? && @plans.any? { _1[:yearly] }
    attr_reader :yearly_badge
    def check = CHECK.html_safe

    def plan_key(plan, index) = (plan[:key] || index).to_s
    def action_for(plan, index) = actions.find { _1.key == plan_key(plan, index) }

    # O selo que vence: [texto, tom, tipo]. current > badge livre > featured.
    def seal(plan)
      if plan[:current]
        [plan[:current_label] || ss_t("pricing.current", default: "Seu plano"), "accent", "current"]
      elsif (b = plan[:badge]).present?
        tone = BADGE_TONES.include?(b[:tone].to_s) ? b[:tone].to_s : "accent"
        [b[:label], tone, "badge"]
      elsif plan[:featured]
        [plan[:featured_label] || ss_t("pricing.featured", default: "Mais escolhido"), "accent", "featured"]
      end
    end

    def plan_classes(plan, seal)
      css = ["ss-card", "ss-pricing-plan"]
      if both?
        css << "is-current" if seal&.last == "current"
        css << "is-marked" if seal && seal.last != "current"
      else
        css << "ss-card-grad is-featured" if plan[:featured]
        css << "is-current" if plan[:current]
      end
      css.join(" ")
    end

    def feature(item) = item.is_a?(Hash) ? item : { label: item }
    def included?(item) = feature(item)[:included] != false

    def zero?(value)
      return value.zero? if value.is_a?(Numeric)

      value.to_s.gsub(/\D/, "").to_i.zero?
    end
  end
end
