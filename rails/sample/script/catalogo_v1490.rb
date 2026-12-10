# Gera as <section> do catálogo (rails/catalogo/index.html), v1.49.0: data e hora em pt-BR (f.ss_date_br_field,
# f.ss_time_br_field) e o Ss::DateRangeComponent no campo novo. minhasuite/issues#235.
#   bin/rails runner script/catalogo_v1490.rb > /tmp/v1490.html
include ComponentesUi::Helpers
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/turnos"); c.response = ActionDispatch::Response.new }
def view = (@view ||= CTRL.view_context)
def clean(html) = html.to_s.gsub(/<!-- (BEGIN|END) [^>]*-->/, "").gsub(/\n\s*/, "")
def esc(s) = ERB::Util.h(s)

class Turno
  include ActiveModel::Model
  include ActiveModel::Attributes
  include ActiveModel::Validations
  def self.model_name = ActiveModel::Name.new(self, nil, "Turno")
  def self.human_attribute_name(attr, *) = { "dia" => "Dia", "entrada" => "Entrada", "saida" => "Saída", "inicio" => "A partir de" }.fetch(attr.to_s, attr.to_s)
  attribute :dia, :date
  attribute :inicio, :date
  attribute :entrada, :string
  attribute :saida, :string
  validates :dia, :entrada, presence: true
end

$n = 0
campo = lambda do |model, &blk|
  html = view.ss_form_with(model:, url: "/turnos") { |f| blk.call(f, "cat-dt#{$n += 1}") }
  clean(html[%r{<div class="ss-field.*</div>}m])
end

secao = lambda do |comp, nome, desc, comps, estados|
  out = [%(<section data-comp="#{comp}" data-nome="#{esc(nome)}" data-descricao="#{esc(desc)}"\n  data-comportamentos='#{esc(comps.to_json)}'>)]
  estados.each { |(s, t, html)| out << %(  <div data-estado="#{s}" data-titulo="#{esc(t)}">#{html}</div>) }
  out << "</section>"
  out.join("\n")
end

erro = Turno.new.tap(&:valid?)
datas = [
  ["valor", "com valor (25/12/2026; o hidden manda 2026-12-25)", campo.call(Turno.new(dia: Date.new(2026, 12, 25))) { |f, id| f.ss_date_br_field(:dia, id:) }],
  ["vazio", "vazio, com ajuda (placeholder dd/mm/aaaa)", campo.call(Turno.new) { |f, id| f.ss_date_br_field(:inicio, id:, help: "O 1º dia do ciclo.") }],
  ["faixa", "com min/max (data-ss-date-field-min-value/max-value)", campo.call(Turno.new(dia: Date.new(2026, 12, 10))) { |f, id| f.ss_date_br_field(:dia, id:, min: Date.new(2026, 12, 10), max: Date.new(2027, 2, 7)) }],
  ["erro", "obrigatório com erro do model", campo.call(erro) { |f, id| f.ss_date_br_field(:dia, id:) }],
  ["desligado", "desligado (disabled: o botão e o hidden também)", campo.call(Turno.new(inicio: Date.new(2026, 12, 25))) { |f, id| f.ss_date_br_field(:inicio, id:, disabled: true) }]
]
horas = [
  ["valor", "com valor (08:00:00 do servidor mostra 08:00)", campo.call(Turno.new(entrada: "08:00:00")) { |f, id| f.ss_time_br_field(:entrada, id:) }],
  ["vazio", "vazio (placeholder hh:mm)", campo.call(Turno.new) { |f, id| f.ss_time_br_field(:saida, id:) }],
  ["erro", "obrigatório com erro do model", campo.call(erro) { |f, id| f.ss_time_br_field(:entrada, id:) }]
]
range = ->(**o) { clean(view.render(Ss::DateRangeComponent.new(from_name: "from", to_name: "to", id: "cat-dr-#{$n += 1}", **o))) }

puts secao.call("ss-date-br-field", "f.ss_date_br_field · .ss-date-br",
                "v1.49.0: data dd/mm/aaaa em qualquer idioma do navegador (par do SsDateField): texto com máscara, hidden com o ISO e o calendário da gem em pt-BR.",
                ["Digitar só números: 25122026 vira 25/12/2026; apagar a barra apaga o número de antes; / depois de um dígito completa o zero (5/ → 05/).",
                 "Colar 25/12/2026 ou 2026-12-25 funciona.",
                 "O input visível (type=text, inputmode=numeric, maxlength 10) não tem name; o hidden leva o ISO (aaaa-mm-dd). Vazio manda vazio; só data válida chega ao hidden.",
                 "Data que não existe (31/02), incompleta ou fora de min/max: setCustomValidity em pt-BR (Data inválida, A data mínima é 01/12/2026), que o ss-validate mostra embaixo.",
                 "change no input visível só quando o ISO muda (data completa enquanto digita; vazio ou inválido ao sair), com o hidden já preenchido.",
                 "Botão Abrir calendário (alvo de 44 px): calendário da gem em pt-BR, domingo a sábado, hoje marcado, dias fora de min/max desligados; setas movem o dia, PageUp/PageDown o mês, Esc fecha e devolve o foco; Alt+↓ no campo abre.",
                 "A conta não usa new Date(aaaa-mm-dd): a data não muda com o fuso do navegador.",
                 "Largura pelo valor (11,75rem com o botão), sem esticar a linha. O f.ss_date_field nativo continua como era."],
                datas)
puts
puts secao.call("ss-time-br-field", "f.ss_time_br_field · .ss-time-br",
                "v1.49.0: hora 24h (hh:mm) em qualquer idioma do navegador, sem AM/PM (par do SsTimeField); o hidden manda HH:MM.",
                ["Digitar 0830 vira 08:30; colar 8:30 vira 08:30.",
                 "Vale de 00:00 a 23:59; 24:00, 12:60 ou incompleto ao sair ficam inválidos (setCustomValidity) e o hidden fica vazio.",
                 "value: aceita 08:00, 08:00:00 ou Time (mostra %H:%M). Sem seletor.",
                 "Largura pelo valor (6,5rem). O f.ss_time_field nativo continua como era."],
                horas)
puts
puts secao.call("ss-date-range", "Ss::DateRangeComponent",
                "Período: De e Até no campo de data pt-BR da gem (v1.49.0: dd/mm/aaaa no visível, ISO no hidden com from_name/to_name) e atalhos.",
                ["Atalho preenche De e Até em dd/mm/aaaa (Hoje, 7 dias, Este mês, Mês passado) e o form manda ISO.",
                 "O atalho que bate com as datas fica marcado (aria-pressed), comparando pelos valores ISO.",
                 "De depois de Até deixa o Até inválido: A data final precisa ser igual ou depois da inicial.",
                 "O anel do atalho marcado desliza de um atalho ao outro (ss-indicator, kind ring); datas à mão que não batem com nenhum: o anel some encolhendo; voltar a um atalho: surge com mola."],
                [["mes", "Este mês (01/12/2026 a 31/12/2026)", range.call(from: "2026-12-01", to: "2026-12-31")],
                 ["vazio", "sem datas", range.call]])
