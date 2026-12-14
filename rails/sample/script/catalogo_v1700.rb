# Gera a <section> "ss-feedback-vote" do catálogo (rails/catalogo/index.html), v1.70.0: o voto "Útil / Não útil"
# num aviso da IA (minhasuite/meu-gestor#205).
#   bin/rails runner script/catalogo_v1700.rb > /tmp/v1700.html
# e troque a seção no index.html pelo que saiu (ou acrescente antes do </body>).
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/vitrine/x"); c.response = ActionDispatch::Response.new }
view = CTRL.view_context
clean = lambda do |html|
  html.to_s.gsub(/<!-- (BEGIN|END) [^>]*-->/, "").gsub(/<input type="hidden" name="authenticity_token"[^>]*>/, "")
      .gsub(/\n\s*/, " ").gsub(/ss-feedback-vote-\d+/, "ss-feedback-vote-cat")
end
attr = ->(s) { ERB::Util.html_escape(s) }
json = ->(a) { ERB::Util.html_escape(a.to_json) }
voto = ->(**o) { clean.call(view.render(Ss::FeedbackVoteComponent.new(url: "#", **o))) }

estados = [
  ["normal", "sem voto, com a pergunta", voto.call],
  ["marcado", "marcado em Útil (aria-pressed)", voto.call(value: "util")],
  ["enviando", "enviando Não útil: os dois travados, o tocado girando", voto.call(value: "util", sending: "nao_util")],
  ["erro", "erro ao enviar, com Tentar de novo", voto.call(value: "util", error: true, retry_value: "nao_util")],
  ["desligado", "disabled: true, com o voto marcado", voto.call(value: "nao_util", disabled: true)],
  ["sem-pergunta", "question: false (a pergunta fica só no aria-label)", voto.call(question: false)]
]

comportamentos = [
  "Dois botões lado a lado com polegar e rótulo em texto (nunca só ícone), dentro de um form POST para url: com name=value (padrão value) = util ou nao_util.",
  "value: o voto atual: o botão marcado tem aria-pressed=true, a cor da marca e o polegar preenchido, e é type=button (tocar de novo não envia).",
  "Tocar no outro troca o voto (envia o outro valor).",
  "Enviando: o ss-busy (o mesmo do Ss::ButtonComponent(busy:)) põe aria-busy no form e no botão; os outros travam e o tocado gira no lugar do polegar com Enviando…; erro de rede do Turbo devolve ao normal. sending: renderiza pelo servidor.",
  "error: a mensagem (true = a do idioma) com role=alert e Tentar de novo, que reenvia retry_value:.",
  "question: nil usa Este aviso ajudou?; false tira a visível, que fica no aria-label do grupo. useful_label:/not_useful_label: trocam os rótulos.",
  "disabled: true desliga todos (o voto marcado continua visível). Textos pt/en/es em componentes_ui.feedback_vote.*.",
  "Foco visível; alvo de 44 px no celular; cor só por token, claro e escuro."
]

puts %(<section data-comp="ss-feedback-vote" data-nome="Ss::FeedbackVoteComponent" data-descricao="#{attr.call('Voto "Útil / Não útil" num aviso da IA (v1.70.0, par do SsFeedbackVote): polegar e rótulo em texto, a pergunta opcional, marcado, enviando e erro com Tentar de novo.')}")
puts %(  data-comportamentos='#{json.call(comportamentos)}'>)
estados.each do |(slug, titulo, html)|
  puts %(  <div data-estado="#{slug}" data-titulo="#{attr.call(titulo)}" style="width:420px">#{html}</div>)
end
puts "</section>"
