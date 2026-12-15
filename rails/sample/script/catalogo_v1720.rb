# Gera a <section> "ss-ai-inbox-footer" do catálogo (rails/catalogo/index.html), v1.72.0: o footer: do item do
# Ss::AiInboxComponent, com o voto "Útil / Não útil" embaixo da linha (minhasuite/meu-financeiro#172).
#   bin/rails runner script/catalogo_v1720.rb > /tmp/v1720.html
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
agora = Time.zone.parse("2026-12-15 12:00")
caixa = lambda do |voto|
  footer = view.render(Ss::FeedbackVoteComponent.new(url: "#", value: voto, question: false))
  items = [
    { id: 1, kind: :suggestion, title: "Orçamento de Mercado em 85%", summary: "R$ 850,00 de R$ 1.000,00 em dezembro",
      at: agora - 1.hour, unread: true, href: "#", footer: footer },
    { id: 2, kind: :action, title: "Conta de luz · R$ 230,00", summary: "Marcar como pago · vence hoje", at: agora - 5.hours,
      href: "#", status: "Pendente", status_tone: :accent }
  ]
  clean.call(view.render(Ss::AiInboxComponent.new(items: items, assistant: "Eva", now: agora)))
end

estados = [
  ["sem-voto", "item com o voto sem escolha", caixa.call(nil)],
  ["marcado", "voto marcado em Útil", caixa.call("util")]
]

comportamentos = [
  "footer: (HTML) no hash do item sai embaixo da linha, dentro do <li> e fora do link: form e botões não ficam aninhados no <a>.",
  "Alinhado ao título (depois da coluna do ícone), com o respiro da linha embaixo.",
  "Sem footer:, a linha fica igual à da v1.61.0."
]

puts %(<section data-comp="ss-ai-inbox-footer" data-nome="Ss::AiInboxComponent (footer:)" data-descricao="#{attr.call('Rodapé do item da caixa da IA (v1.72.0, par do SsAiInboxItem(footer:)): o que vai embaixo da linha, fora do link, como o voto Útil / Não útil.')}")
puts %(  data-comportamentos='#{json.call(comportamentos)}'>)
estados.each do |(slug, titulo, html)|
  puts %(  <div data-estado="#{slug}" data-titulo="#{attr.call(titulo)}" style="width:480px">#{html}</div>)
end
puts "</section>"
