require "test_helper"

# v1.55.0 · Ss::PricingTableComponent com o visual da página de plano do Meu Financeiro (minhasuite/issues#169):
# selo "Seu plano" com anel, selo livre, recurso riscado, preço do mês e do ano juntos, preço zero com nota, nota livre
# e área de ação livre por plano. Só acréscimo: a alternância mensal/anual de antes fica igual.
class V1550WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = REPO.join("rails/app/assets/tailwind/componentes_ui/v09_cards.css").read

  PLANOS = [
    { key: "free", name: "Grátis", monthly: "R$ 0", features: ["Lançamentos", { label: "Pergunte à IA", included: false }] },
    { key: "pro", name: "Pro", monthly: "R$ 6,90", yearly: "R$ 69,00", featured: true, id: "plan_pro",
      features: [{ label: "Conciliação", strong: true }], note: "Cancele quando quiser." },
    { key: "max", name: "Max", monthly: "R$ 12,90", yearly: "R$ 129,00", current: true,
      badge: { label: "Libera o que você pediu", tone: :warn }, featured: true, features: ["Tudo do Pro"] }
  ].freeze

  def tabela(plans = PLANOS, &block)
    render_inline(Ss::PricingTableComponent.new(price_mode: :both, plans: plans), &block)
  end

  test "versão 1.115.0; seção e linha em Versões no README" do
    assert_equal "1.115.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.55.0: página de plano no Ss::PricingTableComponent"
    assert_includes readme, "- `v1.55.0` ("
    assert_operator readme.index("## v1.55.0"), :<, readme.index("## v1.54.0")
  end

  test "plano atual: anel forte e o selo Seu plano vence o selo livre e o Mais escolhido" do
    tabela
    assert_selector ".ss-pricing.is-both article.ss-pricing-plan.is-current[data-plan=max]"
    assert_selector "article[data-plan=max] .ss-pricing-badge.ss-badge-accent[data-seal=current]", text: "Seu plano"
    assert_no_text "Libera o que você pediu"
    assert_selector "article[data-plan=pro].is-marked .ss-pricing-badge[data-seal=featured]", text: "Mais escolhido"
    assert_no_selector "article.ss-card-grad"
    assert_selector "article#plan_pro"
  end

  test "selo livre vence o Mais escolhido, no tom pedido" do
    tabela([{ key: "pro", name: "Pro", monthly: "R$ 6,90", featured: true, badge: { label: "Libera o que você pediu", tone: :warn } }])
    assert_selector ".ss-pricing-badge.ss-badge-warn[data-seal=badge]", text: "Libera o que você pediu"
    assert_no_text "Mais escolhido"
  end

  test "recurso riscado e em negrito" do
    tabela
    assert_selector "article[data-plan=free] li.is-off .ss-pricing-off", text: "–"
    assert_selector "article[data-plan=free] li.is-off .ss-sr", text: "Não incluído:"
    assert_no_selector "article[data-plan=free] li.is-off svg"
    assert_selector "article[data-plan=pro] li.is-strong svg"
    assert_selector "article[data-plan=pro] li.is-strong", text: "Conciliação"
    assert_includes CSS, ".ss-pricing-features li.is-off { color: var(--muted); text-decoration: line-through; }"
    refute_match(/li\.is-off \{[^}]*opacity/, CSS)
  end

  test "mês e ano juntos, sem alternância; preço zero com a nota do grátis" do
    tabela
    assert_no_selector "[role=radiogroup]"
    assert_selector "article[data-plan=pro] .ss-pricing-price .ss-pricing-amount", text: "R$ 6,90"
    assert_selector "article[data-plan=pro] .ss-pricing-price small", text: "/mês"
    assert_selector "article[data-plan=pro] .ss-pricing-sub", text: "ou R$ 69,00/ano"
    assert_selector "article[data-plan=free] .ss-pricing-price .ss-pricing-amount", text: "R$ 0"
    assert_selector "article[data-plan=free] .ss-pricing-sub", text: "para começar, sem cartão"
    assert_selector "article[data-plan=pro] .ss-pricing-plan-note", text: "Cancele quando quiser."
    tabela([{ name: "Grátis", monthly: "R$ 0", free_note: "sempre grátis" }])
    assert_selector ".ss-pricing-sub", text: "sempre grátis"
  end

  test "área de ação livre por chave do plano ou índice, sem estilo imposto" do
    tabela do |t|
      t.with_action(key: "pro") { %(<form action="/assinar" method="post"><button data-testid="assinar">Mensal</button></form>).html_safe }
      t.with_action(key: 0) { %(<p data-testid="ajuda">Peça ao administrador.</p>).html_safe }
    end
    assert_selector "article[data-plan=pro] .ss-pricing-action form[action='/assinar'] button[data-testid=assinar]"
    assert_no_selector "article[data-plan=max] .ss-pricing-action"
    render_inline(Ss::PricingTableComponent.new(price_mode: :both, plans: [{ name: "Único", monthly: "R$ 9,90" }])) do |t|
      t.with_action(key: 0) { %(<p data-testid="ajuda">Peça ao administrador.</p>).html_safe }
    end
    assert_selector ".ss-pricing-action [data-testid=ajuda]"
  end

  test "grade de 3 colunas a partir de 768 px e 1 no celular; tokens só" do
    assert_includes CSS, ".ss-pricing.is-both .ss-pricing-grid { grid-template-columns: minmax(0, 1fr); gap: 1rem; }"
    assert_includes CSS, "@media (min-width: 768px) { .ss-pricing.is-both .ss-pricing-grid { grid-template-columns: repeat(3, minmax(0, 1fr)); } }"
    bloco = CSS[CSS.index("v1.55.0: página de plano")..CSS.index("Card com aba de situação")]
    assert_no_match(/#[0-9a-f]{3,8}\b|rgb\(/i, bloco)
  end

  test "alternância mensal/anual de antes intacta" do
    render_inline(Ss::PricingTableComponent.new(plans: [{ name: "Grátis", monthly: "R$ 0,00", features: ["1"] },
                                                       { name: "Pro", monthly: "R$ 19,90", yearly: "R$ 199,00", featured: true, features: ["IA"],
                                                         cta: { label: "Assinar", url: "/m", yearly_url: "/a" } }]))
    assert_selector ".ss-pricing:not(.is-both) [role=radiogroup] input[type=radio][value=monthly][checked]"
    assert_selector ".ss-pricing-plan.ss-card-grad.is-featured .ss-seal.ss-pricing-seal", text: "Mais escolhido"
    assert_selector ".ss-pricing-price.is-yearly .ss-amount", text: "R$ 199,00"
    assert_selector "a.ss-pricing-cta.is-monthly[href='/m']"
    assert_selector "a.ss-pricing-cta.is-yearly[href='/a']"
    assert_selector ".ss-pricing-features li svg"
    assert_no_selector ".ss-pricing-sub, .ss-pricing-badge, .is-current"
  end

  test "textos novos nos 3 idiomas" do
    %w[pt-BR en es].each do |l|
      yml = YAML.load_file(REPO.join("rails/config/locales/componentes_ui.#{l}.yml"))[l]["componentes_ui"]["pricing"]
      %w[current free_note not_included or_yearly].each { assert yml[_1].present?, "#{l}: pricing.#{_1}" }
    end
  end
end
