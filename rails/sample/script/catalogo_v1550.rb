# Gera os estados "v1550-pagina" e "v1550-um" da <section data-comp="ss-pricing"> do catálogo (rails/catalogo/index.html),
# v1.55.0: a página de plano do produto (price_mode: :both), minhasuite/issues#169.
#   bin/rails runner script/catalogo_v1550.rb > /tmp/v1550.html
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/vitrine/x"); c.response = ActionDispatch::Response.new }
view = CTRL.view_context
clean = ->(html) { html.to_s.gsub(/<!-- (BEGIN|END) [^>]*-->/, "").gsub(/\n\s*/, " ").gsub(/ss-price-\d+/, "ss-price-1550") }
planos = [
  { key: "free", name: "Grátis", description: "O controle do dia a dia.", monthly: "R$ 0",
    features: ["Contas: 2", "Lançamentos e categorias", { label: "Pergunte à IA", included: false }] },
  { key: "pro", name: "Pro", description: "A IA trabalhando por você.", monthly: "R$ 6,90", yearly: "R$ 69,00", featured: true,
    badge: { label: "Libera o que você pediu", tone: :warn }, features: ["Contas: ilimitado", { label: "Pergunte à IA", strong: true }] },
  { key: "max", name: "Max", description: "Tudo, para a casa toda.", monthly: "R$ 14,90", yearly: "R$ 149,00", current: true,
    features: ["Contas: ilimitado", "Pergunte à IA", "Conciliação bancária"], note: "Cancele quando quiser." }
]
pagina = view.render(Ss::PricingTableComponent.new(price_mode: :both, plans: planos)) do |t|
  t.with_action(key: "pro") { %(<a class="ss-btn ss-btn-primary" href="#">Assinar</a>).html_safe }
end
um = view.render(Ss::PricingTableComponent.new(price_mode: :both, plans: [
  { key: "mv", name: "Minhas Vendas", monthly: "R$ 129,90", yearly: "R$ 1.299", badge: { label: "Cortesia" },
    features: ["Web, desktop e caixa (PDV) na mesma assinatura", "1 caixa incluído"], note: "Caixa a mais é cobrado à parte." }
]))
puts %(  <div data-estado="v1550-pagina" data-titulo="v1.55: página de plano (mês + ano, Seu plano, selo livre, Mais escolhido, riscado, ação livre)">#{clean.call(pagina)}</div>)
puts %(  <div data-estado="v1550-um" data-titulo="v1.55: um plano só, na largura de uma coluna (selo Cortesia)">#{clean.call(um)}</div>)
