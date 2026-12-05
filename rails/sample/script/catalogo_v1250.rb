# Gera a <section> do catálogo (rails/catalogo/index.html) da v1.25.0 "efeitos dos componentes de painel": a sparkline
# com gradiente e ponto no último valor (e area: false), o card de indicador com link no hover e os KPIs em cascata.
#   bin/rails runner script/catalogo_v1250.rb > /tmp/v1250.html
include ComponentesUi::Helpers
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/vitrine/x"); c.response = ActionDispatch::Response.new }
def view = (@view ||= CTRL.view_context)
# O id do gradiente é aleatório por chamada: no catálogo, fixo (a exportação não muda a cada geração).
def clean(html) = html.to_s.gsub(/<!-- (BEGIN|END) [^>]*-->/, "").gsub(/\n\s*/, "").gsub(/ss-spark-g-\h+/, "ss-spark-g-cat")
def r(c, &blk) = clean(view.render(c, &blk))
def esc(s) = ERB::Util.h(s)
def section(slug, nome, desc, comps, estados)
  out = +%(<section data-comp="#{slug}" data-nome="#{esc(nome)}" data-descricao="#{esc(desc)}"\n  data-comportamentos='#{esc(comps.to_json)}'>\n)
  estados.each { |(s, t, html, acao)| out << %(  <div data-estado="#{s}" data-titulo="#{esc(t)}"#{%( data-acao="#{acao}") if acao}>#{html}</div>\n) }
  out << "</section>\n"
end
def box(w, html, style = "") = %(<div style="width:#{w}px;#{style}">#{html}</div>)

SERIE = [4, 6, 5, 8, 7, 9.5, 8.8, 11]
spark = ->(**o) { box(320, clean(ss_sparkline(SERIE, height: 56, **o)), "color:var(--accent)") }
kpi = ->(label, valor, i, **o) { r(Ss::KpiCardComponent.new(label:, value: valor, money: true, animate: false, spark: SERIE.rotate(i), index: i, **o)) }
cascata = %(<div style="display:grid;grid-template-columns:repeat(4,1fr);gap:12px">) +
          [["Receitas", "R$ 8.240,00"], ["Despesas", "R$ 5.112,40"], ["Saldo do mês", "R$ 3.127,60"], ["Cartão de crédito", "R$ 1.980,15"]]
          .each_with_index.map { |(l, v), i| kpi.call(l, v, i, url: "#") }.join + "</div>"
hover = kpi.call("Receitas", "R$ 8.240,00", 0, url: "#").sub('class="ss-card ss-kpi-card', 'data-alvo="true" class="ss-card ss-kpi-card')

print section("ss-painel-v125", "Efeitos de painel (v1.25)", "Sparkline com gradiente e ponto no último valor, transição ao trocar os dados, hover do card de indicador com link e entrada em cascata (v1.25, pares do SsSparkline, SsStatCard/SsKpiCard(onTap:) e SsMasonry).",
  ["ss_sparkline: área em gradiente de 24% da cor até transparente, com id próprio por chamada; ponto no último valor (halo 22% + miolo), redondo apesar do preserveAspectRatio=none. area: false tira o gradiente; o ponto fica.",
   "Troca de dados (morph do Turbo, turbo_stream): linha, área e ponto animam o d em .52s; com menos movimento, trocam direto.",
   ".ss-kpi-card.is-link (url:) no hover: sombra de hover e sobe 2 px; com menos movimento, só a sombra. Sem url:, nada muda.",
   "Ss::KpiCardComponent entra subindo em cascata (70 ms entre um e outro) pelo --i: index: ou o pai com ss-in-view e stagger; enter: false tira.",
   "Ss::MasonryComponent liga o ss-in-view com stagger nos filhos (stagger: false tira)."],
  [["gradiente-ponto", "gradiente e ponto no último valor", spark.call],
   ["sem-area", "area: false (só a linha e o ponto)", spark.call(area: false)],
   ["kpi-hover", "card com link no hover (sobe 2 px)", box(240, hover), "hover"],
   ["kpis-cascata", "quatro KPIs com index: 0 a 3 (entram em cascata)", box(960, cascata)]])
