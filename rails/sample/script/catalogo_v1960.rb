# Gera a <section> "ss-seg-desliza" do catálogo (rails/catalogo/index.html), v1.96.0: o destaque do seletor de abas
# que desliza (Ss::SegmentedComponent com o ss-indicator e a barra de baixo do Ss::AppShellComponent), par do
# SsSegmented e do SsNavBar, minhasuite/issues#347.
#   bin/rails runner script/catalogo_v1960.rb > /tmp/v1960.html
# e troque a seção no index.html pelo que saiu (ou acrescente antes do </body>).
# O catálogo não roda JS: os estados "parado" são o markup do componente (sem o controller ligado vale o desenho de
# antes, igual ao parado), e o "deslizando" fixa a pílula (.ss-ind) no meio do caminho, com a largura do grupo fixa.
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/vitrine/x"); c.response = ActionDispatch::Response.new }
view = CTRL.view_context
attr = ->(s) { ERB::Util.html_escape(s) }
json = ->(a) { ERB::Util.html_escape(a.to_json) }
seg = ->(**kw) { view.render(Ss::SegmentedComponent.new(**kw)).to_s.gsub(/<!--.*?-->/m, "").gsub(/\n\s*/, " ").strip }
periodos = %w[Dia Semana Mês Ano]
links = ->(atual) { periodos.map { |p| { label: p, href: "?p=#{I18n.transliterate(p.downcase)}", current: p == atual } } }
periodo = seg.call(label: "Período", items: links.call("Semana"))
# Deslizando de Dia para Semana: 432 px de grupo, 4 itens de 106 px (432 − 8 de respiro ÷ 4); no meio do caminho a
# pílula está esticada (+20%) entre os dois.
desliza = seg.call(label: "Período", items: links.call("Semana"))
  .sub('class="ss-seg"', 'class="ss-seg" data-ss-ind="still" style="width:432px;--ind-x:52px;--ind-y:4px;--ind-w:127px;--ind-h:calc(var(--ss-control-h) - 6px);--ind-r:999px"')
  .sub(%r{</div>\z}, '<span class="ss-ind is-pill" aria-hidden="true" data-ss-indicator-target="ink"></span></div>')
raise "deslizando não aplicou" unless desliza.include?("ss-ind is-pill")
cinco = seg.call(label: "Mês", items: %w[Jan Fev Mar Abr Mai].map { |m| { label: m, pressed: m == "Mar" } })
# 5 itens de 84,8 px (432 − 8 ÷ 5), a pílula no 3º: sem JS o ::before para em 4 itens, então a pílula vai fixa.
cinco = cinco.sub('class="ss-seg"', 'class="ss-seg" data-ss-ind="still" style="width:432px;--ind-x:173.6px;--ind-y:4px;--ind-w:84.8px;--ind-h:calc(var(--ss-control-h) - 6px);--ind-r:999px"')
  .sub(%r{</div>\z}, '<span class="ss-ind is-pill" aria-hidden="true" data-ss-indicator-target="ink"></span></div>')
andares = seg.call(label: "Andar", scroll: true, items: ["Térreo", "1º andar", "2º andar", "Cobertura", "Garagem", "Área externa"].map { |a| { label: a, pressed: a == "2º andar" } })

icone = ->(nome) { %(<span class="ss-tab-ico">#{view.ss_icon(nome, size: nil, css: "is-outline")}#{view.ss_icon(nome, variant: :solid, size: nil, css: "is-solid")}</span>) }
abas = [["Início", "home"], ["Pedidos", "shopping-bag"], ["Clientes", "users"], ["Relatórios", "chart-bar"]]
tabbar = lambda do |atual, extra = ""|
  tabs = abas.map do |(l, i)|
    %(<a class="ss-shell-tab" href="#"#{' aria-current="page"' if l == atual}>#{icone.call(i)}<span class="ss-shell-tab-label">#{l}</span></a>)
  end
  %(<nav class="ss-shell-tabbar" style="display:flex;position:relative;width:390px" aria-label="Abas" data-controller="ss-tab-transition ss-indicator" data-action="click-&gt;ss-tab-transition#mark" data-ss-indicator-kind-value="pill" data-ss-indicator-selector-value=".ss-tab-ico" data-ss-indicator-active-value="[aria-current=page] .ss-tab-ico" data-ss-indicator-key-value="shell-tabs"#{extra}>#{tabs.join}#{'<span class="ss-ind is-pill" aria-hidden="true" data-ss-indicator-target="ink"></span>' unless extra.empty?}</nav>)
end
# Deslizando de Início para Clientes: abas de 95,5 px (390 − 8 ÷ 4), ícone de 52 px no meio da aba; no meio do
# caminho a pílula está em cima de Pedidos, esticada.
tab_desliza = tabbar.call("Clientes", ' data-ss-ind="still" style="--ind-x:112px;--ind-y:10px;--ind-w:64px;--ind-h:28px;--ind-r:999px"')
                    .sub('style="display:flex;position:relative;width:390px"', "")
                    .sub('data-ss-ind="still" style="', 'data-ss-ind="still" style="display:flex;position:relative;width:390px;')

estados = [
  ["dia-semana-mes-ano", "Dia/Semana/Mês/Ano por link, parado em Semana", periodo, ""],
  ["deslizando", "deslizando de Dia para Semana (esticada no meio do caminho)", desliza, ""],
  ["cinco-itens", "5 itens (Jan…Mai), parado em Mar", cinco, ""],
  ["scroll", "scroll: true (andares), parado em 2º andar", andares, "width:432px"],
  ["tabbar", "barra de baixo do celular, parada em Clientes", tabbar.call("Clientes"), ""],
  ["tabbar-deslizando", "barra de baixo deslizando de Início para Clientes", tab_desliza, ""]
]

comportamentos = [
  "Ss::SegmentedComponent liga o ss-indicator sozinho (kind pill, selector \":scope > a, :scope > button\"); data: { controller: } do produto soma (\"ss-indicator x\").",
  "Links (href:): key automática (label: do grupo + labels dos itens, sem números); o clique move na hora e a página nova continua o deslize depois da visita do Turbo. key: troca a chave; key: false desliga.",
  "Qualquer quantidade e largura: 5+ itens e scroll: true (a pílula anda dentro da faixa que rola; ao abrir, o item atual vem para a vista).",
  "No .is-scroll a pílula é var(--surface) + var(--shadow-card), também no escuro (o fundo saiu do item).",
  "Barra de baixo (Ss::AppShellComponent(tabs:)): a pílula accent-soft atrás do ícone desliza entre as abas (key shell-tabs), somada ao ss-tab-transition; o ícone vazado vira cheio como antes.",
  "Mola --ss-bounce (passa ~12% e assenta) e estica no sentido do movimento no meio do caminho.",
  "Reduzir movimento: sem transição, sem esticar e sem continuar o deslize de outra página; o destaque aparece direto na opção nova.",
  "Item disabled não move a pílula; voltar/avançar do navegador reaproveita a pílula do snapshot (nunca duas)."
]

puts %(<section data-comp="ss-seg-desliza" data-nome="Ss::SegmentedComponent · .ss-shell-tabbar (ss-indicator)" data-descricao="#{attr.call('O destaque do seletor de abas desliza em todos os casos (v1.96.0, par do SsSegmented e do SsNavBar): links com Turbo, 5+ itens, scroll: true e a barra de baixo do celular.')}")
puts %(  data-comportamentos='#{json.call(comportamentos)}'>)
estados.each do |(slug, titulo, html, estilo)|
  inner = estilo.empty? ? html : %(<div style="#{estilo}">#{html}</div>)
  puts %(  <div data-estado="#{slug}" data-titulo="#{attr.call(titulo)}">#{inner}</div>)
end
puts "</section>"
