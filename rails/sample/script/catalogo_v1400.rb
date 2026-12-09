# Gera a <section data-comp="ss-submit-wait"> do catálogo (rails/catalogo/index.html), v1.40.0: o texto de espera pelo
# verbo do botão (ss_submitting_text no f.ss_submit, Ss::FormActionsComponent e Ss::ButtonComponent(busy: true)) e o
# aviso de erro de rede do Turbo (ss_net_controller.js, o modelo do Ss::ToastStackComponent). minhasuite/issues#201.
#   bin/rails runner script/catalogo_v1400.rb > /tmp/v1400.html
include ComponentesUi::Helpers
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/vitrine/x"); c.response = ActionDispatch::Response.new }
def view = (@view ||= CTRL.view_context)
def clean(html) = html.to_s.gsub(/<!-- (BEGIN|END) [^>]*-->/, "").gsub(/\n\s*/, "")
def esc(s) = ERB::Util.h(s)

# O botão como o ss-busy deixa ao enviar: aria-busy, aria-disabled, disabled e o texto de espera no <span>.
def enviando(label, variant: :primary)
  html = clean(view.render(Ss::ButtonComponent.new(label:, type: :submit, variant:, busy: true)))
  wait = html[/data-ss-busy-label-value="([^"]+)"/, 1]
  html.sub("<button ", %(<button aria-busy="true" aria-disabled="true" disabled )).sub(">#{esc(label)}</span>", ">#{wait}</span>")
end

def parado(label, variant: :primary) = clean(view.render(Ss::ButtonComponent.new(label:, type: :submit, variant:, busy: true)))

linha = ->(*btns) { %(<div style="display:flex;flex-wrap:wrap;gap:8px;align-items:center">#{btns.join}</div>) }
form = ->(inner) { %(<form aria-busy="true" style="display:flex;flex-wrap:wrap;gap:8px;align-items:center">#{inner}</form>) }
stack = clean(view.render(Ss::ToastStackComponent.new))
net = stack[%r{<template data-ss-net-toast="">(.*)</template>}m, 1]
toast = ->(w) { %(<div style="width:#{w}px"><div class="ss-toasts is-inline">#{net}</div></div>) }

estados = [
  ["parado", "antes de enviar: Ler arquivo e conferir · Gerar · Enviar link · Salvar",
   linha.call(parado("Ler arquivo e conferir", variant: :outline), parado("Gerar"), parado("Enviar link", variant: :outline), parado("Salvar"))],
  ["enviando", "enviando: o texto segue o verbo (Lendo… · Gerando… · Enviando… · Salvando…)",
   linha.call(form.call(enviando("Ler arquivo e conferir", variant: :outline)), form.call(enviando("Gerar")),
              form.call(enviando("Enviar link", variant: :outline)), form.call(enviando("Salvar")))],
  ["desconhecido", "verbo fora da tabela (Pedido) cai em Salvando…", linha.call(form.call(enviando("Pedido novo")))],
  ["sem-conexao", "erro de rede no Turbo: Sem conexão com Tentar de novo (um aviso só, fica até fechar)", toast.call(460)],
  ["sem-conexao-celular", "erro de rede no celular (390 px)", toast.call(358)]
]
comps = [
  "Texto de espera pelo 1º verbo do rótulo (ss_submitting_text, tabela submitting_verbs em pt/en/es): Ler → Lendo…, Gerar → Gerando…, Enviar → Enviando…; fora da tabela, Salvando….",
  "Vale no f.ss_submit, no Ss::FormActionsComponent e no Ss::ButtonComponent com submitting: true ou busy: true; texto explícito ganha, submitting: false tira.",
  "Enviando: o botão gira, fica aria-busy/aria-disabled e o form inteiro trava (sem envio duplo).",
  "Erro de rede numa requisição do Turbo (form ou frame): aviso de erro na pilha com Sem conexão e Tentar de novo; um só por vez, sem empilhar.",
  "Tentar de novo reenvia o mesmo form pelo mesmo botão (ou recarrega o frame) só no clique; o × só fecha; some na próxima resposta boa.",
  "O botão que enviou volta ao normal (texto, aria-busy, disabled); evento já tratado no lugar (ssNetHandled) não mostra o aviso.",
  "ssToast(mensagem, { tone: \"bad\" }) põe o mesmo aviso de erro pela JS, no lugar do alert() do navegador.",
  "confirm: num form fora do Turbo liga o ss-submit-confirm: a mesma caixa de confirmação da suíte, window.confirm só de reserva."
]
puts %(<section data-comp="ss-submit-wait" data-nome="Espera pelo verbo · aviso de rede (v1.40.0)" data-descricao="#{esc('v1.40.0: o texto de espera segue o verbo do botão e o erro de rede no Turbo mostra Sem conexão com Tentar de novo (ss_net_controller.js, ligado pela gem).')}"\n  data-comportamentos='#{esc(comps.to_json)}'>)
estados.each { |(s, t, html)| puts %(  <div data-estado="#{s}" data-titulo="#{esc(t)}">#{html}</div>) }
puts "</section>"
