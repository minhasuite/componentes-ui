# Gera a <section> "ss-like-button" do catálogo (rails/catalogo/index.html), v1.102.0: o botão de curtir com o coração
# que enche como líquido (Ss::LikeButtonComponent, par do SsLikeButton), minhasuite/issues#353.
#   bin/rails runner script/catalogo_v11020.rb > /tmp/v11020.html
# e troque a seção no index.html pelo que saiu (ou acrescente antes do </body>).
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/vitrine/x"); c.response = ActionDispatch::Response.new }
view = CTRL.view_context
attr = ->(s) { ERB::Util.html_escape(s) }
json = ->(a) { ERB::Util.html_escape(a.to_json) }
n = 0
curtir = lambda do |**kw|
  n += 1
  view.render(Ss::LikeButtonComponent.new(**kw)).to_s.gsub(/ss-like-[0-9a-f]{8}/, "ss-like-cat#{n}")
end
linha = ->(texto, botao) { %(<div style="display:flex;align-items:center;gap:.75rem;padding-left:1rem"><span style="flex:1">#{texto}</span>#{botao}</div>) }

estados = [
  ["vazio", "desmarcado", linha.call("Tênis de corrida", curtir.call(checked: false))],
  ["cheio", "marcado", linha.call("Tênis de corrida", curtir.call(checked: true))],
  ["meio", "no meio do enchimento (--ss-like-level: .5, com a onda)", curtir.call(checked: false, size: 64, style: "--ss-like-level: .5")],
  ["desabilitado", "disabled: true (vazio e cheio)", curtir.call(checked: false, disabled: true) + curtir.call(checked: true, disabled: true)],
  ["tamanhos", "size: 24, 32 e 48, marcados", curtir.call(checked: true) + curtir.call(checked: true, size: 32) + curtir.call(checked: true, size: 48)]
]

comportamentos = [
  "Marcar: o líquido sobe de baixo para cima com a borda ondulada andando de lado (~700 ms) e termina com um pulo leve (1,0 → 1,15 → 1,0, ~200 ms). Desmarcar: esvazia, sem pulo.",
  "O nível é --ss-like-level (0..1) com transição: trocar no meio volta do ponto atual, sem salto; style=\"--ss-like-level: .5\" fixa o meio.",
  "Cada troca dispara ss:like-change com detail { checked }; com name: mantém um <input type=hidden> \"1\"/\"0\".",
  "<button type=button aria-pressed> com rótulo fixo (label:, padrão \"Curtir\"); a onda é aria-hidden; Enter/Espaço; foco visível; alvo de 48 px.",
  "Cor cheia: o token --ss-heart (vermelho próprio, não o --danger) ou color:; contorno vazio no --muted; desabilitado com opacidade reduzida.",
  "Reduzir movimento: cheio ou vazio na hora, sem onda e sem pulo."
]

puts %(<section data-comp="ss-like-button" data-nome="Ss::LikeButtonComponent" data-descricao="#{attr.call('Botão de curtir/favoritar (v1.102.0, par do SsLikeButton): o coração enche como líquido com onda e dá um pulinho no fim.')}")
puts %(  data-comportamentos='#{json.call(comportamentos)}'>)
estados.each do |(slug, titulo, html)|
  puts %(  <div data-estado="#{slug}" data-titulo="#{attr.call(titulo)}" style="width:280px">#{html}</div>)
end
puts "</section>"
