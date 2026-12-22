# Gera a <section> "ss-magnet" do catálogo (rails/catalogo/index.html), v1.93.0: o botão ímã
# (Ss::ButtonComponent(magnet: true) e data-controller="ss-magnet", par do SsMagnetic/SsButton(magnetic: true)),
# minhasuite/issues#346.
#   bin/rails runner script/catalogo_v1930.rb > /tmp/v1930.html
# e troque a seção no index.html pelo que saiu (ou acrescente antes do </body>).
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/vitrine/x"); c.response = ActionDispatch::Response.new }
view = CTRL.view_context
attr = ->(s) { ERB::Util.html_escape(s) }
json = ->(a) { ERB::Util.html_escape(a.to_json) }
botao = ->(**kw) { view.render(Ss::ButtonComponent.new(**kw)).to_s.gsub(/\n\s*/, " ") }
comecar = botao.call(label: "Começar", trailing_icon: "arrow-right", href: "#", magnet: true)
planos = botao.call(label: "Ver os planos", variant: :outline, href: "#", magnet: true)
# Puxado, parado para o catálogo: as variáveis que o controller põe com o cursor no canto de cima à direita.
puxado = comecar.sub('class="ss-btn ss-btn-primary"', 'class="ss-btn ss-btn-primary is-magnet" style="--ss-magnet-x:5px;--ss-magnet-y:-4px"')
raise "puxado não aplicou" if puxado == comecar
ocupado = botao.call(label: "Começar", trailing_icon: "arrow-right", magnet: true, aria: { busy: "true", disabled: "true" })
linha = "display:flex;gap:16px;align-items:center;padding:24px"

estados = [
  ["parado", "parado: Começar → primário e um secundário (outline)", "#{comecar}#{planos}"],
  ["puxado", "puxado: cursor no canto de cima à direita do Começar (até 6 px)", "#{puxado}#{planos}"],
  ["ocupado", "ocupado (aria-busy) ou desabilitado: parado", "#{ocupado}#{planos}"]
]

comportamentos = [
  "Com o mouse sobre o botão, ele é puxado na direção do cursor, proporcional à distância do centro, até 6 px em cada eixo; a área de atração é o próprio botão.",
  "Só move pelo translate (--ss-magnet-x/--ss-magnet-y): layout, tamanho e área de clique não mudam; soma com o scale(.96) do :active.",
  "Só mouse: pointerType === \"mouse\" com (hover: hover) and (pointer: fine). No toque e na caneta não anda, e o clique segue igual, sem atraso.",
  "Reduzir movimento (prefers-reduced-motion ou .ss-reduce-motion no <html>, conferidos a cada movimento): parado e funciona normal.",
  "Desabilitado ([disabled], aria-disabled=\"true\") ou ocupado (aria-busy=\"true\"): parado.",
  "Ao sair (pointerleave, pointercancel, rolagem da página, janela sem foco, aba escondida): volta ao centro em --ss-dur-medium com --ss-ease-enter; enquanto anda, transição de 0,1 s para não tremer.",
  "Foco pelo teclado não move; o anel de foco segue visível. disconnect() tira os listeners e limpa as variáveis.",
  "Ss::ButtonComponent(magnet: true) junta ss-magnet ao data-controller de quem chama e ao ss-busy; em :chip, :item e :bare é ignorado. HTML puro: data-controller=\"ss-magnet\" no .ss-btn.",
  "Onde usar: site e o botão principal da tela de entrada. Onde não usar: telas de trabalho, listas, formulários, botão de largura toda (block)."
]

puts %(<section data-comp="ss-magnet" data-nome="Ss::ButtonComponent(magnet: true) · ss-magnet" data-descricao="#{attr.call('Botão ímã (v1.93.0, par do SsMagnetic e do SsButton(magnetic: true)): com o mouse sobre ele, o botão é puxado de leve na direção do cursor e volta ao centro ao sair.')}")
puts %(  data-comportamentos='#{json.call(comportamentos)}'>)
estados.each do |(slug, titulo, html)|
  puts %(  <div data-estado="#{slug}" data-titulo="#{attr.call(titulo)}" style="#{linha}">#{html}</div>)
end
puts "</section>"
