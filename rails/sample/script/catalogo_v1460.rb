# Gera a <section data-comp="ss-period-picker"> do catálogo (rails/catalogo/index.html), v1.46.0: o seletor de
# período dos relatórios (Ss::PeriodPickerComponent: mês com setas, atalhos e De/Até). minhasuite/issues#209.
# v1.59.0: De/Até no campo de data pt-BR da gem (minhasuite/issues#235).
#   bin/rails runner script/catalogo_v1460.rb > /tmp/v1460.html
include ComponentesUi::Helpers
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/relatorio", "QUERY_STRING" => "by=value"); c.response = ActionDispatch::Response.new }
def view = (@view ||= CTRL.view_context)
def clean(html) = html.to_s.gsub(/<!-- (BEGIN|END) [^>]*-->/, "").gsub(/\n\s*/, "")
def esc(s) = ERB::Util.h(s)

HOJE = Date.new(2026, 12, 10)
SC = %w[today 7d 30d 90d month last_month].freeze
$n = 0
pp = ->(w, **o) { %(<div style="width:#{w}px">#{clean(view.render(Ss::PeriodPickerComponent.new(today: HOJE, id: "cat-pp-#{$n += 1}", shortcuts: SC, **o)))}</div>) }

estados = [
  ["mes", "mês inteiro (Novembro 2026): título do mês e Mês passado marcado", pp.call(720, from: "2026-11-01", to: "2026-11-30")],
  ["mes-corrente", "mês corrente até hoje: Dezembro 2026 e Este mês marcado", pp.call(720, from: "2026-12-01", to: "2026-12-10")],
  ["atalho", "90 dias: atalho marcado e título neutro (Período personalizado)", pp.call(720, from: "2026-09-12", to: "2026-12-10")],
  ["invertido", "De depois de Até: aviso no campo Até", pp.call(720, from: "2026-12-10", to: "2026-12-01")],
  ["celular", "celular (358 px): atalhos quebram embaixo do mês, De e Até lado a lado", pp.call(358, from: "2026-09-12", to: "2026-12-10")],
  ["so-atalhos", "modo só atalhos (days_param: :days): 30, 90 e 180 dias por ?days=N",
   pp.call(480, days_param: :days, days: 90, shortcuts: %w[30d 90d 180d], show_month: false, show_range: false)]
]
comps = [
  "Funciona sem JS: setas do mês e atalhos são links GET para a URL atual com from/to trocados, mantendo os outros parâmetros da query (sem page).",
  "O atalho que bate com o período sai marcado do servidor (aria-current); N dias = hoje−(N−1) até hoje; Este mês vale também do 1º até hoje.",
  "O título mostra o mês quando o intervalo é um mês inteiro (ou o mês corrente até hoje); senão Período personalizado, apagado, e as setas partem do mês do De.",
  "v1.59.0: De/Até no campo de data pt-BR da gem: dd/mm/aaaa no visível (teclado numérico, sem name) em qualquer idioma do navegador, ISO no hidden com from_name/to_name; calendário da gem no botão ao lado (Esc fecha).",
  "Com JS, o atalho dentro do form preenche De/Até (ISO no hidden, dd/mm/aaaa no visível) e dispara um único change (o auto-envio do form.ss-filters envia uma vez).",
  "← → com o foco no mês trocam o mês (ss-month-switcher); Tab passa pelas setas, pelos atalhos e pelos campos, com foco visível.",
  "De depois de Até: o mínimo do Até é o De (o calendário do Até desliga os dias antes dele, também ao mudar o De no navegador), .is-invalid, aria-invalid no visível e o aviso embaixo; os campos alinham pelo topo.",
  "Modo só atalhos (days_param:): links ?days=N, marcado o que bate com days:; valor fora dos atalhos não marca nenhum."
]
puts %(<section data-comp="ss-period-picker" data-nome="Ss::PeriodPickerComponent · .ss-period-picker" data-descricao="#{esc('v1.46.0: seletor de período dos relatórios: mês com setas, atalhos e De/Até, sem JS por links GET. v1.59.0: De/Até no campo de data pt-BR (dd/mm/aaaa, ISO no hidden, calendário da gem).')}"\n  data-comportamentos='#{esc(comps.to_json)}'>)
estados.each { |(s, t, html)| puts %(  <div data-estado="#{s}" data-titulo="#{esc(t)}">#{html}</div>) }
puts "</section>"
