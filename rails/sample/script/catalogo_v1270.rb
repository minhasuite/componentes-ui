# Gera o estado "v1270-sino-acoes" da <section data-comp="ss-bell"> do catálogo (rails/catalogo/index.html), v1.27.0:
# botões por item na lista do sino (Ss::NotificationListComponent, items: [{ actions: }]), minhasuite/issues#128.
#   bin/rails runner script/catalogo_v1270.rb > /tmp/v1270.html
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/vitrine/x"); c.response = ActionDispatch::Response.new }
view = CTRL.view_context
clean = ->(html) { html.to_s.gsub(/<!-- (BEGIN|END) [^>]*-->/, "").gsub(/\n\s*/, "") }
items = [
  { title: "Pessoa no portão (IA)", text: "Câmera da frente, 92% de certeza", time: "há 2 min", href: "#", unread: true,
    icon: "exclamation-circle", tone: :danger,
    actions: [{ label: "Correto", href: "#", params: { veredito: "correto" } },
              { label: "Falso alarme", href: "#", params: { veredito: "falso_alarme" } }] },
  { title: "Movimento na varanda (IA)", text: "Avaliado: falso alarme", time: "há 1 h", href: "#", icon: "bell", tone: :accent },
  { title: "Resumo do dia", text: "3 automações rodaram", time: "ontem", href: "#", icon: "calendar", tone: :accent }
]
html = clean.call(view.render(Ss::NotificationListComponent.new(items: items)))
puts %(  <div data-estado="v1270-sino-acoes" data-titulo="v1.27: botões no item (Correto / Falso alarme) e o resultado no texto, popover de 390 px"><div style="width:390px"><div class="ss-popover ss-bell-panel" style="position:static;opacity:1;scale:1;translate:0 0;display:block"><div class="ss-bell-head"><p class="ss-popover-title">Avisos</p></div><div class="ss-bell-body">#{html}</div><a class="ss-bell-foot" href="#">Ver todos os avisos</a></div></div></div>)
