# Gera a <section> "ss-scramble-title" do catálogo (rails/catalogo/index.html), v1.103.0: o título que se decifra na
# tela de entrada (Ss::AuthLayoutComponent(scramble_title:), as 4 variantes) e no onboarding do web (.ss-onboarding com o
# Ss::ScrambleTextComponent(mono: false, tag: :h2)), par do SsAuthLayout(scrambleTitle:) e do SsOnboarding(scrambleTitles:).
# minhasuite/issues#354.
#   bin/rails runner script/catalogo_v11030.rb > /tmp/v11030.html
# e troque a seção no index.html pelo que saiu (ou acrescente antes do </body>).
include ComponentesUi::Helpers
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/vitrine/x"); c.response = ActionDispatch::Response.new }
def view = (@view ||= CTRL.view_context)
def r(c, &blk) = view.render(c, &blk).to_s.gsub(/<!-- (BEGIN|END) [^>]*-->/, "").gsub(/\n\s*/, "")
def esc(s) = ERB::Util.h(s)

GLIFOS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789#%&*@$!?<>/=+".freeze

# O meio da resolução, parado (o real anima no navegador): as primeiras letras resolvidas e o resto já com o glifo
# sorteado no tom. No navegador, o texto final fica transparente no fluxo e a camada por cima desenha as letras
# (mono: false); a figura estática põe o glifo direto no lugar da letra.
TONS = %w[--accent --success --warn --danger].freeze
def meio(texto, resolvidas)
  i = 0
  texto.each_char.map do |ch|
    i += 1
    next ERB::Util.h(ch) if ch.strip.empty? || i <= resolvidas
    g = GLIFOS[(i * 37 + 11) % GLIFOS.size]
    %(<span style="color:var(#{TONS[i % 4]})">#{ERB::Util.h(g)}</span>)
  end.join
end

def decifrando(html, texto, resolvidas)
  html.sub(%r{(<span class="ss-scramble-out"[^>]*>)#{Regexp.escape(ERB::Util.h(texto))}</span>}) { "#{$1}#{meio(texto, resolvidas)}</span>" }
end

FORM = (%(<div class="ss-field"><label class="ss-label">E-mail</label><input class="ss-input" placeholder="voce@exemplo.com"></div>) +
        %(<div class="ss-field" style="margin-top:12px"><label class="ss-label">Senha</label><input class="ss-input" type="password"></div>) +
        %(<button class="ss-btn ss-btn-primary" style="width:100%;margin-top:16px">Entrar</button>)).freeze
DIA = Date.new(2026, 12, 22)

def entrada(variant, **o)
  r(Ss::AuthLayoutComponent.new(product: "Meu Gestor", tagline: "A loja em dia, sem planilha.", title: "Entrar", subtitle: "no Meu Gestor",
                                variant:, date: DIA, style: "min-height:0", **o)) { FORM.html_safe }
end

def caixa(largura, html) = %(<div style="width:#{largura}px;border-radius:16px;overflow:hidden">#{html}</div>)

ONB_TITULO = "Venda na rua, mesmo sem sinal".freeze
def onboarding(h2)
  %(<div class="ss-onboarding"><div class="ss-empty ss-card" style="width:100%;padding:1.5rem 1rem .5rem"></div>#{h2}) +
    %(<p>O pedido fica na fila e sobe quando a conexão voltar.</p><div class="ss-dots"><span></span><span aria-current="step"></span><span></span></div>) +
    %(<button class="ss-btn ss-btn-primary" style="width:100%">Continuar</button></div>)
end
onb_h2 = r(Ss::ScrambleTextComponent.new(text: ONB_TITULO, mono: false, tag: :h2))

estados = [
  ["sheet-decifrando", "sheet: o título no meio da resolução (parado para o catálogo)", caixa(520, decifrando(entrada(:sheet), "Entrar", 2))],
  ["sheet", "sheet: o título pronto (HTML do servidor, igual ao fim da animação)", caixa(520, entrada(:sheet))],
  ["wall-decifrando", "wall: no meio da resolução", caixa(1100, decifrando(entrada(:wall), "Entrar", 3))],
  ["pad-decifrando", "pad: no meio da resolução", caixa(520, decifrando(entrada(:pad, title: "Confira seu e-mail"), "Confira seu e-mail", 6))],
  ["cartaz-decifrando", "cartaz: no meio da resolução, no papel", caixa(1100, decifrando(entrada(:cartaz, word: "gestor", facts: %w[Web App]), "Entrar", 1))],
  ["desligado", "scramble_title: false: o h1 só com o texto, como antes", caixa(520, entrada(:sheet, scramble_title: false))],
  ["onboarding-decifrando", "onboarding do web: .ss-onboarding com o h2 que se decifra, no meio", caixa(420, onboarding(decifrando(onb_h2, ONB_TITULO, 9)))],
  ["onboarding", "onboarding do web: o h2 pronto", caixa(420, onboarding(onb_h2))]
]

comportamentos = [
  "Ss::AuthLayoutComponent: o h1.ss-auth-title leva o Ss::ScrambleTextComponent(mono: false, once: true) nas 4 variantes (:sheet, :wall, :pad, :cartaz); scramble_title: false devolve o h1 só com o texto.",
  "mono: false herda a fonte, o tamanho e a cor do pai (--ss-font-display, 900): nada de DM Mono nem de largura em ch.",
  "Durante a animação o texto final fica intacto no fluxo, transparente (a cópia invisível), e uma camada fora do fluxo desenha cada letra, resolvida ou sorteada, na caixa dela (medida com Range): a linha quebra onde a frase final quebra, o kerning é o mesmo e nada pula.",
  "Toca uma vez ao abrir. once: true: depois de enviar o formulário, o 422 do login com a senha errada mostra o título pronto. Não mexe no foco do e-mail nem no envio; a queda da folhinha (:wall, motion: true) segue igual.",
  "O HTML do servidor já traz o título (sem JS, busca); o leitor de tela lê o .ss-sr uma vez, como cabeçalho, e a camada animada é aria-hidden.",
  "Reduzir movimento: o título aparece pronto. Ao sair da página (cache do Turbo), fica o texto final.",
  "Onboarding do web: o .ss-onboarding é só CSS; o produto põe o título com Ss::ScrambleTextComponent.new(text:, mono: false, tag: :h2), que pega a fonte do .ss-onboarding h2."
]

print %(<section data-comp="ss-scramble-title" data-nome="Ss::AuthLayoutComponent(scramble_title:) · .ss-onboarding h2" data-descricao="#{esc('Título que se decifra na entrada e no onboarding (v1.103.0, par do SsAuthLayout(scrambleTitle:) e do SsOnboarding(scrambleTitles:)): mesma fonte, tamanho e cor do título, só a animação é nova.')}"\n)
print %(  data-comportamentos='#{esc(comportamentos.to_json)}'>\n)
estados.each { |(slug, titulo, html)| print %(  <div data-estado="#{slug}" data-titulo="#{esc(titulo)}">#{html}</div>\n) }
print "</section>\n"
