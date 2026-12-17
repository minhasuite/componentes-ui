# Gera a <section> "ss-chat-approval" do catálogo (rails/catalogo/index.html), v1.78.0: o cartão de aprovação da
# Minha Eva no Ss::ChatActionComponent (Editar, produto, validade, Venceu e Substituído; minhasuite/minha-eva#1).
#   bin/rails runner script/catalogo_v1780.rb > /tmp/v1780.html
# e troque a seção no index.html pelo que saiu (ou acrescente antes do </body>).
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/vitrine/x"); c.response = ActionDispatch::Response.new }
view = CTRL.view_context
clean = lambda do |html|
  html.to_s.gsub(/<!-- (BEGIN|END) [^>]*-->/, "").gsub(/<input type="hidden" name="authenticity_token"[^>]*>/, "").gsub(/\n\s*/, " ")
end
attr = ->(s) { ERB::Util.html_escape(s) }
json = ->(a) { ERB::Util.html_escape(a.to_json) }
cartao = lambda do |id, **o|
  clean.call(view.render(Ss::ChatActionComponent.new(id: id, title: "Criar pedido de compra: Laticínios Serra Azul, 3 itens, R$ 1.837,20",
    icon: view.ss_icon("shopping-cart", size: nil), source: "Meu Gestor", expires_label: "Vale até 19/12, 14:30",
    rows: [["Fornecedor", "Laticínios Serra Azul"], ["Itens", "3"], ["Total", "R$ 1.837,20"]],
    confirm_url: "#", edit_url: "#", cancel_url: "#", **o)))
end

estados = [
  ["pendente", "com Editar, produto e validade", cartao.call("cat-apr1")],
  ["vencido", "venceu · substituído", %(<div style="display:grid;gap:10px">#{cartao.call("cat-apr2", state: :expired)}#{cartao.call("cat-apr3", state: :replaced)}</div>)]
]

comportamentos = [
  "edit_url: Editar (link) entre Cancelar e Confirmar; os três dividem a largura.",
  "source: o nome do produto junto do rótulo de cima (AÇÃO PROPOSTA · MEU GESTOR).",
  "expires_label: a validade no pendente, com o relógio, já formatada pelo produto.",
  "Enviando (ss-chat-action#busy), os botões travam (aria-busy) para não confirmar duas vezes.",
  "state: :expired (Venceu, âmbar) e :replaced (Substituído, apagado), sem botões, em role=status.",
  "Textos pt/en/es em componentes_ui.chat_approval.*; edit_label: e result: trocam."
]

puts %(<section data-comp="ss-chat-approval" data-nome="Ss::ChatActionComponent(edit_url:, source:, expires_label:)" data-descricao="#{attr.call("Cartão de aprovação no chat (v1.78.0, par do SsChatActionCard(onEdit:, source:, expiresLabel:)): a ação que um produto propõe pela assistente, com Confirmar, Editar e Cancelar, a validade e o nome do produto.")}")
puts %(  data-comportamentos='#{json.call(comportamentos)}'>)
estados.each do |(slug, titulo, html)|
  puts %(  <div data-estado="#{slug}" data-titulo="#{attr.call(titulo)}" style="width:420px">#{html}</div>)
end
puts "</section>"
