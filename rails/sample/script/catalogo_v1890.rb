# Gera a <section> "ss-scramble-text" do catálogo (rails/catalogo/index.html), v1.89.0: o texto que se decifra
# (Ss::ScrambleTextComponent, par do SsScrambleText), minhasuite/issues#336.
#   bin/rails runner script/catalogo_v1890.rb > /tmp/v1890.html
# e troque a seção no index.html pelo que saiu (ou acrescente antes do </body>).
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/vitrine/x"); c.response = ActionDispatch::Response.new }
view = CTRL.view_context
attr = ->(s) { ERB::Util.html_escape(s) }
json = ->(a) { ERB::Util.html_escape(a.to_json) }
peca = ->(**kw) { view.render(Ss::ScrambleTextComponent.new(**kw)).to_s.gsub(/\n\s*/, " ") }
# Meio da resolução, parado (o real anima no navegador): o começo resolvido, o resto em glifos com o tom.
meio = %(<span class="ss-scramble" style="--ss-scramble-ch:21"><span class="ss-sr">Detalhe faz o produto</span><span class="ss-scramble-out" aria-hidden="true">Detalhe faz<span class="ss-scramble-c is-t0">X</span> <span class="ss-scramble-c is-t1">e</span><span class="ss-scramble-c is-t2">7</span><span class="ss-scramble-c is-t3">R</span><span class="ss-scramble-c is-t0">V</span><span class="ss-scramble-c is-t1">Q</span><span class="ss-scramble-c is-t2">#</span><span class="ss-scramble-c is-t3">9</span></span></span>)
grande = "font-size:1.6rem;max-width:640px"

estados = [
  ["frase-unica", "frase única (HTML do servidor: a frase final)", peca.call(text: "Detalhe faz o produto")],
  ["decifrando", "no meio da resolução (parado para o catálogo)", meio],
  ["ciclo", "duas frases em ciclo: largura da mais longa reservada", peca.call(phrases: ["Detalhe faz o produto", "Cuidado vira hábito"])]
]

comportamentos = [
  "O HTML do servidor já traz a frase (sem JS, busca e leitor de tela leem a frase); a animação começa quando entra na tela (inView).",
  "Resolve da esquerda para a direita: o 1º quarto do duration (1200 ms) é só embaralhado; letra resolvida não muda mais; espaço fica espaço.",
  "Glifos aleatórios (letras, dígitos, #%&*@$!?<>/=+) trocam a cada 60 ms, nos tons .is-t0..t3: var(--accent), var(--success), var(--warn), var(--danger).",
  "phrases: várias frases; depois do pause: (2400 ms) embaralha a próxima; loop: false para na última.",
  "Largura da frase mais longa reservada (min-width em ch, DM Mono pela var(--font-mono)): o texto não pula.",
  "Reduzir movimento: a frase aparece direto e, com várias, troca direto depois da pausa.",
  "Leitor de tela: a frase atual num .ss-sr, sem aria-live (a troca não é anunciada sozinha); a camada animada é aria-hidden.",
  "Timers, quadro de animação e inView limpos no disconnect (Turbo); a frase volta inteira para o cache."
]

puts %(<section data-comp="ss-scramble-text" data-nome="Ss::ScrambleTextComponent" data-descricao="#{attr.call('Texto que se decifra (v1.89.0, par do SsScrambleText): a frase em DM Mono começa em caracteres aleatórios coloridos e se resolve letra a letra; com várias frases, embaralha de novo e passa para a próxima.')}")
puts %(  data-comportamentos='#{json.call(comportamentos)}'>)
estados.each do |(slug, titulo, html)|
  puts %(  <div data-estado="#{slug}" data-titulo="#{attr.call(titulo)}" style="#{grande}">#{html}</div>)
end
puts "</section>"
