# Gera a <section> "ss-filter-input-lupa" do catálogo (rails/catalogo/index.html), v1.101.0: a busca que abre a partir da
# lupa (Ss::FilterInputComponent(collapsible: true) com o Stimulus ss-search-toggle), par do
# SsSearchField(collapsible: true), minhasuite/issues#351.
#   bin/rails runner script/catalogo_v11010.rb > /tmp/v11010.html
# e ponha a seção logo depois da "ss-filter-input" no index.html.
# O catálogo não roda o controller: cada estado é o markup do componente com o data-state fixo (o que o ss-search-toggle
# põe na caixa). Na "aberta-foco" o campo leva autofocus (o cursor e o anel do :focus-within).
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/vitrine/x"); c.response = ActionDispatch::Response.new }
view = CTRL.view_context
attr = ->(s) { ERB::Util.html_escape(s) }
json = ->(a) { ERB::Util.html_escape(a.to_json) }
busca = lambda do |estado, id:, value: nil, align: :end, density: nil, foco: false|
  html = view.render(Ss::FilterInputComponent.new(label: "Buscar produtos", placeholder: "Buscar produtos…", id:, value:,
                                                  collapsible: true, align:)).to_s.gsub(/<!--.*?-->/m, "").gsub(/\n\s*/, " ").strip
  if estado == "open" && value.blank?
    html = html.sub('data-state="closed"', 'data-state="open"').sub('aria-expanded="false"', 'aria-expanded="true" tabindex="-1"')
  end
  html = html.sub(%(id="#{id}"), %(id="#{id}" autofocus)) if foco
  dens = density ? %( data-ss-density="#{density}") : ""
  %(<div#{dens} style="width:420px;display:flex;align-items:center;gap:16px"><h3 class="ss-card-title" style="flex:none">Produtos</h3>) +
    %(<div style="flex:1;min-width:0;display:flex">#{html}</div></div>)
end

estados = [
  ["fechada", "fechada (só a lupa)", busca.call("closed", id: "lupa-1")],
  ["aberta-foco", "aberta, vazia, com o cursor", busca.call("open", id: "lupa-2", foco: true)],
  ["com-texto", "com texto (fica aberta sem foco)", busca.call("open", id: "lupa-3", value: "arroz")],
  ["fechada-inicio", "fechada com a lupa no início (align: :start)", busca.call("closed", id: "lupa-4", align: :start)],
  ["fechada-compacta", "fechada, densidade compacta", busca.call("closed", id: "lupa-5", density: "compact")],
  ["aberta-compacta", "aberta, densidade compacta", busca.call("open", id: "lupa-6", density: "compact")],
  ["fechada-confortavel", "fechada, densidade confortável", busca.call("closed", id: "lupa-7", density: "comfortable")],
  ["aberta-confortavel", "aberta com texto, densidade confortável", busca.call("open", id: "lupa-8", value: "arroz", density: "comfortable")]
]

comportamentos = [
  "collapsible: true (v1.101.0), para a busca secundária, ao lado das ações. Fechada: só a lupa, um <button type=\"button\"> com aria-label (o label:), aria-controls (o campo) e aria-expanded=\"false\", num quadrado da altura do campo (--ss-control-h) nas três densidades.",
  "Clique, Enter ou Espaço na lupa: a caixa se alarga por transição de inline-size (--ss-dur-medium, --ss-ease-standard) até a largura do pai (teto de 28rem), aria-expanded=\"true\" e o foco vai ao campo. A altura não muda: a linha não pula.",
  "align: :end (padrão): a lupa encaixa no fim e o campo cresce para o início; align: :start ao contrário. Propriedades lógicas: o RTL segue a direção.",
  "Esc em dois tempos: com texto, limpa (o ss-filter#clear de sempre) e fica aberta; com o campo vazio, fecha e devolve o foco à lupa.",
  "Sair do foco para fora do componente com o campo vazio: fecha. Com texto, fica aberta. Com value:, nasce aberta.",
  "O ss-filter não muda: filtra a lista como antes. O abrir e fechar é do Stimulus ss-search-toggle.",
  "Foco: o anel do .ss-filter-input (borda --accent e var(--ring)) acende também com a lupa focada. Cores do campo, sem cor nova, no claro e no escuro.",
  "Reduzir movimento (prefers-reduced-motion ou .ss-reduce-motion): abre e fecha direto, sem transição.",
  "Sem collapsible: o HTML de antes, byte a byte.",
  "name: (v1.107.0, com collapsible: true): a busca vai ao servidor num <form> GET do produto; o campo leva o name, sem o ss-filter. Enter envia; Esc com texto limpa e fica aberta (se nasceu com value:, também envia, para a lista voltar inteira); vazio, fecha. Com data-ss-search, o \"/\" da moldura abre a lupa fechada e põe o cursor no campo."
]

puts %(<section data-comp="ss-filter-input-lupa" data-nome="Ss::FilterInputComponent(collapsible: true)" data-descricao="#{attr.call('Busca que abre a partir da lupa (v1.101.0, par do SsSearchField(collapsible: true)): só a lupa até o clique; aí a caixa se alarga no campo, já com o cursor. Para a busca secundária; a busca principal de uma lista continua sempre aberta.')}")
puts %(  data-comportamentos='#{json.call(comportamentos)}'>)
estados.each do |(slug, titulo, html)|
  puts %(  <div data-estado="#{slug}" data-titulo="#{attr.call(titulo)}">#{html}</div>)
end
puts "</section>"
