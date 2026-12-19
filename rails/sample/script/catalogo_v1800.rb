# Gera a <section> "ss-soil-moisture" do catálogo (rails/catalogo/index.html), v1.80.0: a umidade do solo com
# planta (helper ss_soil_moisture, par do SsSoilMoisture), minhasuite/issues#310.
#   bin/rails runner script/catalogo_v1800.rb > /tmp/v1800.html
# e troque a seção no index.html pelo que saiu (ou acrescente antes do </body>).
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/vitrine/x"); c.response = ActionDispatch::Response.new }
view = CTRL.view_context
attr = ->(s) { ERB::Util.html_escape(s) }
json = ->(a) { ERB::Util.html_escape(a.to_json) }
n = 0
vaso = lambda do |*args, **kw|
  n += 1
  view.ss_soil_moisture(*args, **kw).to_s.gsub(/ss-soil-[0-9a-f]{8}/, "ss-soil-cat#{n}")
end

estados = [
  ["ok", "ok, 42%", vaso.call(0.42, label: "Vaso da varanda", band: :ok)],
  ["atencao", "atenção, 22%", vaso.call(0.22, label: "Horta", band: :warn)],
  ["seco", "seco, 9%", vaso.call(0.09, label: "Samambaia", band: :dry)],
  ["sem-leitura", "sem sinal", vaso.call(nil, label: "Orquídea", band: :unknown)],
  ["dado-velho", "ok com dado velho", vaso.call(0.35, label: "Jabuticabeira", band: :ok, stale: true)]
]

comportamentos = [
  "value de 0 a 1 = a água no vaso (--v); text = o número na pílula (padrão: a porcentagem).",
  "band: ok (viçosa, verde), warn (meio caída), dry (murcha e amarelada), unknown (neutra, sem água, \"—\").",
  "Mudou o valor ou a faixa: transição de 0,4 s (--ss-dur-long), sem loop; entra na tela com a água subindo (ss-in-view). Menos movimento: direto.",
  "stale: true esmaece o desenho (data-stale) e o leitor de tela ouve \"dado antigo\".",
  "role=img com \"rótulo: valor, faixa\"."
]

puts %(<section data-comp="ss-soil-moisture" data-nome=".ss-soil" data-descricao="#{attr.call('Umidade do solo com planta (v1.80.0, helper ss_soil_moisture, par do SsSoilMoisture): vaso com terra, água até o valor e a planta viçosa, meio caída ou murcha conforme a faixa.')}")
puts %(  data-comportamentos='#{json.call(comportamentos)}'>)
estados.each do |(slug, titulo, html)|
  puts %(  <div data-estado="#{slug}" data-titulo="#{attr.call(titulo)}" style="width:200px">#{html}</div>)
end
puts "</section>"
