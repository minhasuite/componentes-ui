# Gera o estado "pessoa" da <section data-comp="ss-roster-grid"> do catálogo (rails/catalogo/index.html), v1.26.0: o nome
# que abre a pessoa e a linha "sem padrão" com Pôr num padrão (meu-gestor#133).
#   bin/rails runner script/catalogo_v1260.rb > /tmp/v1260.html
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/vitrine/x"); c.response = ActionDispatch::Response.new }
view = CTRL.view_context
clean = ->(html) { html.to_s.gsub(/<!-- (BEGIN|END) [^>]*-->/, "").gsub(/\n\s*/, "") }
dias = (Date.new(2026, 12, 7)..Date.new(2026, 12, 13)).map { |d| { date: d, note: (d.day == 12 ? "Feriado" : nil), alert: (d.day == 8 ? "1 furo na cobertura" : nil) } }
t = { code: "T", tone: :accent, label: "Trabalha", detail: "08:00–16:20", working: true, href: "#" }
f = { code: "F", tone: :muted, label: "Folga", href: "#" }
fr = { code: "FR", tone: :warn, label: "Feriado", href: "#" }
people = [
  { name: "Ana Souza", sub: "6x1 · 08:00–16:20", href: "#", cells: [ t, t, t, f, t, fr, t ] },
  { name: "Bruno Lima", sub: "5x2 · 08:00–17:00", href: "#", cells: [ t, t, t, t, t, fr, f ] },
  { name: "Diego Alves", sub: "sem padrão", href: "#", note: "sem padrão: conta como trabalhando todo dia",
    action: { label: "Pôr num padrão", href: "#" }, cells: [ t, t, t, t, t, fr, t ] }
]
html = clean.call(view.render(Ss::RosterGridComponent.new(caption: "Escala de 07/12 a 13/12", days: dias, people: people, today: Date.new(2026, 12, 8),
                                                          legend: [ t, f, fr ], frame: "escala-dia")))
puts %(  <div data-estado="pessoa" data-titulo="v1.26: nome que abre a pessoa e a linha &quot;sem padrão&quot; com a ação"><div class="ss-card ss-card-pad" style="width:760px">#{html}</div></div>)
