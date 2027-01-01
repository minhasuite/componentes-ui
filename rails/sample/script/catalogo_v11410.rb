# Gera a <section data-comp="ss-shell-estreito"> do catálogo (rails/catalogo/index.html), v1.141.0 (minhasuite/issues#535):
# a barra do Ss::AppShellComponent com todos os slots e a escala (Ss::RosterGridComponent, semana e compact:) numa
# moldura de 390 px (iframe) com a fonte a 1,6× (html { font-size: 160% }), no claro e no escuro.
#   bin/rails runner script/catalogo_v11410.rb > /tmp/v11410.html
#   MODO=pagina bin/rails runner script/catalogo_v11410.rb > /tmp/pagina.html   (a página inteira, para medir no Playwright)
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/vitrine/x"); c.response = ActionDispatch::Response.new }
view = CTRL.view_context
clean = ->(html) { html.to_s.gsub(/<!-- (BEGIN|END) [^>]*-->/, "").gsub(/\n\s*/, " ") }

dias = ->(ate) { (Date.new(2026, 12, 7)..Date.new(2026, 12, ate)).map { |d| { date: d, note: (d.day == 12 ? "Feriado" : nil), alert: (d.day == 8 ? "1 furo na cobertura" : nil) } } }
t = { code: "T", tone: :accent, label: "Trabalha", detail: "08:00–16:20", working: true, href: "#" }
f = { code: "F", tone: :muted, label: "Folga", href: "#" }
fr = { code: "FR", tone: :warn, label: "Feriado", href: "#" }
semana = [ t, t, t, f, t, fr, t ]
pessoas = ->(n) do
  [ [ "Ana Souza", "6x1 · 08:00–16:20" ], [ "Bruno Lima", "5x2 · 08:00–17:00" ], [ "Carla Dias Menezes", "12x36 · 07:00–19:00" ] ].map do |nome, sub|
    { name: nome, sub: sub, href: "#", cells: (semana * 3).first(n) }
  end
end
escala = ->(ate, compact: false) do
  view.render(Ss::RosterGridComponent.new(caption: "Escala de 07/12 a #{ate}/12", days: dias.call(ate), people: pessoas.call(ate - 6), compact: compact,
                                          today: Date.new(2026, 12, 8), legend: [ t, f, fr ]))
end
produtos = [
  { id: "vendas", name: "Minhas Vendas", icon: "shopping-bag", color: "#0f766e", href: "#vendas" },
  { id: "gestor", name: "Meu Gestor", icon: "chart-bar", color: "#5a45e8", href: "#gestor", current: true }
]
olho = %(<button type="button" class="ss-btn ss-btn-ghost ss-btn-sm ss-btn-icon" aria-label="Esconder valores" title="Esconder valores">#{view.ss_icon('eye')}</button>).html_safe

# Barra com todos os slots de hoje (burger, marca do celular, busca compacta, top_mobile, help, sino com contador, suite, user).
moldura = ->(corpo) do
  view.render(Ss::AppShellComponent.new(brand: "Meu Gestor", nav: [ { items: [ { label: "Escala", href: "#", icon: view.ss_icon("calendar"), current: true } ] } ])) do |s|
    s.with_top_mobile { olho }
    s.with_help { view.render(Ss::HelpMenuComponent.new(learn_href: "#", news_href: "#", unseen_news: 2)) }
    s.with_bell { view.render(Ss::NotificationBellComponent.new(count: 12, items: [], all_href: "#")) }
    s.with_suite { view.render(Ss::SuiteSwitcherComponent.new(products: produtos)) }
    s.with_user { view.ss_avatar("Ana Souza", size: 34) }
    corpo
  end
end
escalas = ->(ate) { %(<div class="ss-card ss-card-pad">#{escala.call(13)}</div><div class="ss-card ss-card-pad" style="margin-top:1rem">#{escala.call(ate, compact: true)}</div>).html_safe }

if ENV["MODO"] == "pagina"
  puts clean.call(moldura.call(escalas.call(21)))
  exit
end

fontes = %(<link href="https://fonts.googleapis.com/css2?family=DM+Mono:wght@400;500&amp;family=Manrope:wght@400;500;600;700;800&amp;display=swap" rel="stylesheet">)
quadro = ->(tema, escala_fonte, largura, altura, corpo) do
  doc = %(<!doctype html><html lang="pt-BR" data-theme="#{tema}" style="font-size:#{(escala_fonte * 100).round}%"><head><meta charset="utf-8">) +
        %(<link rel="stylesheet" href="catalogo.css">#{fontes}</head><body style="margin:0">#{clean.call(corpo)}</body></html>)
  %(<iframe title="Moldura de #{largura} px com a fonte a #{escala_fonte.to_s.tr('.', ',')}×" srcdoc="#{ERB::Util.html_escape(doc)}" ) +
    %(style="display:block;width:#{largura}px;height:#{altura}px;border:1px solid var(--line);border-radius:16px;background:var(--page)" loading="eager"></iframe>)
end
estados = []
{ "light" => "claro", "dark" => "escuro" }.each do |tema, nome|
  estados << [ "barra-390-16-#{nome}", "#{nome}: 390 px com a fonte a 1,6× (barra e escala)", quadro.call(tema, 1.6, 390, 900, moldura.call(escalas.call(21))) ]
end
estados << [ "barra-390-1", "claro: 390 px com a fonte a 1×", quadro.call("light", 1, 390, 640, moldura.call(escalas.call(21))) ]
estados << [ "barra-360-1", "claro: 360 px com a fonte a 1×", quadro.call("light", 1, 360, 640, moldura.call(escalas.call(21))) ]

comportamentos = [
  "v1.141.0: a coluna da barra (.ss-shell-main) é um container e a barra aperta pela largura que sobra, não pela largura da tela: com até 36rem de coluna (36rem acompanha a fonte aumentada) os botões ficam em min(--ss-control-h, 44px), nunca abaixo do de hoje a 1× (--ss-control-px), o espaço entre eles e a margem lateral diminuem e a marca não encolhe até sumir; com até 30rem o nome da marca some (fica o logo).",
  "v1.141.0: barra cheia (5 ou mais itens no canto direito) usa espaço de 4 px e margem de 8 px (2 px e 4 px com até 23,5rem); o contador do sino fica em até 20 px, rente ao botão.",
  "v1.141.0: a 390 px com a fonte a 1,6× a página não rola de lado: burger, marca, busca, olho, ajuda e sino ficam à vista sem se cobrir, e o contador do sino fica dentro da tela. Suite e user, se houver, encolhem no mesmo passo.",
  "v1.141.0: a escala (.ss-roster) é container também: a troca grade ↔ lista do dia vale pela largura do bloco (37,5rem, que acompanha a fonte), a grade e a faixa dos dias rolam dentro do próprio bloco (a 1ª coluna continua parada à esquerda) e, com até 20rem de bloco, o horário da lista desce para baixo do nome.",
  "v1.141.0: no computador (≥ 1024 px, fonte a 1×) nada muda."
]
puts %(<section data-comp="ss-shell-estreito" data-nome="Ss::AppShellComponent + Ss::RosterGridComponent: 390 px com a fonte a 1,6× (v1.141)" ) +
     %(data-descricao="A barra de cima com todos os slots e a escala (semana e compact: true) numa moldura de 390 px, com html { font-size: 160% }, no claro e no escuro; e a mesma moldura a 390 px e a 360 px com a fonte a 1× (minhasuite/issues#535)." ) +
     %(data-comportamentos='#{ERB::Util.html_escape(comportamentos.to_json)}'>)
estados.each { |id, titulo, html| puts %(  <div data-estado="#{id}" data-titulo="#{titulo}" style="width:auto">#{html}</div>) }
puts "</section>"
