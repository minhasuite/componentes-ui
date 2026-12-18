# Gera a <section> "ss-notification-footer" do catálogo (rails/catalogo/index.html), v1.79.0: o footer: do item do
# Ss::NotificationCenterComponent, com o voto "Útil / Não útil" embaixo do aviso (minhasuite/minha-eva#9).
#   bin/rails runner script/catalogo_v1790.rb > /tmp/v1790.html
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
agora = Time.zone.parse("2026-12-18 12:00")
central = lambda do |id, voto|
  footer = view.render(Ss::FeedbackVoteComponent.new(url: "#", value: voto, question: false))
  items = [
    { id: 1, title: "Conta de luz vence amanhã", text: "R$ 230,00 · Meu Financeiro", at: agora - 1.hour, unread: true,
      tone: :warn, href: "#", footer: footer },
    { id: 2, title: "Treino de hoje liberado", text: "Peito e tríceps · Meu Personal", at: agora - 3.hours, href: "#" }
  ]
  clean.call(view.render(Ss::NotificationCenterComponent.new(id: id, items: items, now: agora)))
end

estados = [
  ["sem-voto", "aviso com o voto sem escolha", central.call("ss-ncenter-cat1", nil)],
  ["marcado", "voto marcado em Útil", central.call("ss-ncenter-cat2", "util")]
]

comportamentos = [
  "footer: (HTML) no hash do item sai num .ss-ncenter-footer dentro do .ss-ncenter-extra, alinhado ao texto, depois da foto e dos botões.",
  "Fora do link/form de abrir o aviso: o form do voto não fica aninhado, e votar não abre o aviso.",
  "Sem footer:, o aviso fica igual ao de antes."
]

puts %(<section data-comp="ss-notification-footer" data-nome="Ss::NotificationCenterComponent (footer:)" data-descricao="#{attr.call('Rodapé do aviso da central de notificações (v1.79.0, par do SsNotificationItem(footer:)): o que vai embaixo do aviso, fora do link, como o voto Útil / Não útil da Minha Eva.')}")
puts %(  data-comportamentos='#{json.call(comportamentos)}'>)
estados.each do |(slug, titulo, html)|
  puts %(  <div data-estado="#{slug}" data-titulo="#{attr.call(titulo)}" style="width:480px">#{html}</div>)
end
puts "</section>"
