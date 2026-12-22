# Gera a <section> "ss-weekly-hours" do catálogo (rails/catalogo/index.html), v1.86.0: o horário por dia da semana
# (Ss::WeeklyHoursComponent, par do SsWeeklyHours), minhasuite/issues#324.
#   bin/rails runner script/catalogo_v1860.rb > /tmp/v1860.html
# e troque a seção no index.html pelo que saiu (ou acrescente antes do </body>).
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/vitrine/x"); c.response = ActionDispatch::Response.new }
view = CTRL.view_context
attr = ->(s) { ERB::Util.html_escape(s) }
json = ->(a) { ERB::Util.html_escape(a.to_json) }
r = ->(a, b) { { "start" => a, "end" => b } }
comercial = { "0" => [], "6" => [r.call("08:00", "12:00")] }
(1..5).each { |w| comercial[w.to_s] = [r.call("07:00", "12:00"), r.call("14:00", "18:00")] }
seg_sab = (0..6).to_h { |w| [w.to_s, w.zero? ? [] : [r.call("07:00", "20:00")]] }
peca = ->(id, value, **kw) { view.render(Ss::WeeklyHoursComponent.new(name: "horario", value:, id:, **kw)).to_s.gsub(/\n\s*/, " ") }

estados = [
  ["comercial", "Seg–Sex em duas faixas, sábado de manhã", peca.call("cat-wh1", comercial)],
  ["fechado-domingo", "Seg–Sáb 07:00–20:00, domingo fechado", peca.call("cat-wh2", seg_sab)],
  ["com-erro", "erro no sábado", peca.call("cat-wh3", comercial, errors: { 6 => "Fecha antes de abrir" })],
  ["nao-cadastrado", "não cadastrado (tudo fechado)", peca.call("cat-wh4", nil)]
]

comportamentos = [
  "Dado: chave 0 = domingo … 6 = sábado; lista vazia = fechado; nil = não cadastrado (tudo fechado).",
  "POST: name[wday][closed] (1 fechado, 0 aberto) e name[wday][ranges][][start]/[end]; dia fechado não manda faixa (disabled).",
  "Abrir um dia fechado copia as faixas do dia aberto anterior na ordem da tela (senão, uma faixa vazia).",
  "Tirar a última faixa fecha o dia; \"Adicionar faixa\" põe uma faixa vazia (precisa de JS; sem ele, só mostra e posta).",
  "errors: a mensagem do produto embaixo do dia (.is-invalid), com aria-invalid e aria-describedby nos campos.",
  "Abaixo de 32rem de largura o dia empilha: nome e chave em cima, faixas embaixo.",
  "Ss::WeeklyHoursComponent.parse lê o POST; summary/ss_weekly_hours_summary: \"Seg–Sex 07:00–12:00, 14:00–18:00 · Sáb 08:00–12:00\"."
]

puts %(<section data-comp="ss-weekly-hours" data-nome=".ss-weekly-hours" data-descricao="#{attr.call('Horário por dia da semana (v1.86.0, Ss::WeeklyHoursComponent, par do SsWeeklyHours): uma linha por dia com a chave Aberto/Fechado e as faixas Abre – Fecha.')}")
puts %(  data-comportamentos='#{json.call(comportamentos)}'>)
estados.each do |(slug, titulo, html)|
  puts %(  <div data-estado="#{slug}" data-titulo="#{attr.call(titulo)}" style="max-width:640px">#{html}</div>)
end
puts "</section>"
