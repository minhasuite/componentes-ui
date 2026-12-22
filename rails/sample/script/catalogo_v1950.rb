# Gera a <section> "ss-skeleton-reveal" do catálogo (rails/catalogo/index.html), v1.95.0: o esqueleto que se revela
# com varredura (o frame do Ss::SkeletonComponent com o ss-skeleton e a classe solta .ss-skel-reveal, par do
# SsSkeletonSwitch(reveal: SsSkeletonReveal.sweep)), minhasuite/issues#348. O catálogo é HTML estático (não roda o controller):
# o meio da varredura sai parado, com a máscara na metade do caminho (a mesma imagem dos keyframes do
# v19_movimento.css). A demo viva com "Recarregar" fica na vitrine (movimento_v190).
#   bin/rails runner script/catalogo_v1950.rb > /tmp/v1950.html
# e troque a seção no index.html pelo que saiu (ou acrescente depois da seção ss-skel-in).
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/vitrine/x"); c.response = ActionDispatch::Response.new }
view = CTRL.view_context
attr = ->(s) { ERB::Util.html_escape(s) }
json = ->(a) { ERB::Util.html_escape(a.to_json) }
limpa = ->(html) { html.to_s.gsub(/\n\s*/, " ").strip }

esqueleto = limpa.call(view.render(Ss::SkeletonComponent.new(shape: :card, lines: 2)))
# O recheio que o frame recebe (o mesmo da vitrine), sem o <turbo-frame> nem o Recarregar.
cartao = limpa.call(view.render(partial: "vitrine/cartao", locals: { frame: "x" }))[%r{<article.*</article>}m]
raise "cartão não achado" unless cartao
capa = "<style>[data-comp=\"ss-skeleton-reveal\"] .ss-v195-capa { display: grid; place-items: center; height: 8.75rem; " \
       "background: var(--accent-soft); color: var(--accent); } [data-comp=\"ss-skeleton-reveal\"] .ss-v195-capa-ico " \
       "{ width: 3rem; height: 3rem; }</style>"
# Meio da varredura: a borda suave no meio do cartão; por cima, a cópia do esqueleto com a máscara ao contrário e
# meio apagada (o .ss-skel-ghost.is-sweep do controller).
mascara = ->(lado) { "-webkit-mask-image:linear-gradient(to right, #{lado});mask-image:linear-gradient(to right, #{lado});" \
                     "-webkit-mask-size:250% 100%;mask-size:250% 100%;-webkit-mask-repeat:no-repeat;mask-repeat:no-repeat;" \
                     "-webkit-mask-position:50% 0;mask-position:50% 0" }
fantasma = esqueleto.sub('class="ss-skel is-card"', %(class="ss-skel is-card ss-skel-ghost is-sweep" aria-hidden="true" style="position:absolute;inset:0;margin:0;opacity:.55;animation:none;#{mascara.call('transparent 40%, black 60%')}"))
                    .sub(' role="status" aria-busy="true"', "")
raise "fantasma não aplicou" if fantasma == esqueleto
meio = %(<div style="position:relative"><div style="#{mascara.call('black 40%, transparent 60%')}">#{cartao}</div>#{fantasma}</div>)
caixa = "max-width:22.5rem"

estados = [
  ["esqueleto", "carregando: o esqueleto do cartão no frame", esqueleto],
  ["varrendo", "o dado chegou: meio da varredura (o conteúdo entra pela esquerda e o esqueleto sai no mesmo ritmo)", meio],
  ["dado", "dado: o cartão pronto, sem máscara nem classe", cartao],
  ["reduzido", "Reduzir movimento: o cartão direto, sem varredura", cartao]
]

comportamentos = [
  "O Ss::SkeletonComponent(frame:) liga data-controller=\"ss-skeleton\" no turbo-frame; quando o conteúdo chega, ele entra com .ss-skel-reveal: uma máscara em linear-gradient (só black/transparent, sem cor) que anda da esquerda para a direita em --ss-dur-medium com --ss-ease-enter.",
  "A cópia do esqueleto (.ss-skel-ghost.is-sweep, aria-hidden) fica por cima com a máscara ao contrário e esmaecendo: sai no mesmo ritmo, sem ser anunciada de novo.",
  "RTL ([dir=rtl] ou :dir(rtl)): a varredura entra pela direita (ss-skel-reveal-rtl).",
  "No fim: a classe sai no animationend do próprio filho e um setTimeout de segurança tira a cópia, o is-ss-revealing e a classe. A máscara só existe dentro da animação: não sobra, e o conteúdo fica clicável e selecionável.",
  "data-ss-skeleton-reveal-value=\"fade\" (frame: { data: { ss_skeleton_reveal_value: \"fade\" } }) volta ao crossfade de antes (.ss-skel-in).",
  "Turbo Stream: .ss-skel-reveal solta no conteúdo novo faz a mesma varredura; .ss-skel-in segue como crossfade.",
  "A falha com \"Tentar de novo\" e a navegação dentro do frame depois da 1ª carga não animam.",
  "Reduzir movimento (prefers-reduced-motion ou .ss-reduce-motion no <html>): o controller não liga nada e o CSS tira a animação e a máscara da .ss-skel-reveal; o conteúdo aparece direto."
]

puts capa
puts %(<section data-comp="ss-skeleton-reveal" data-nome="ss-skeleton · .ss-skel-reveal (varredura)" data-descricao="#{attr.call('Esqueleto que se revela com varredura (v1.95.0, par do SsSkeletonSwitch(reveal: SsSkeletonReveal.sweep)): o conteúdo que chega no frame aparece por uma varredura da esquerda para a direita. Demo viva com Recarregar na vitrine movimento_v190.')}")
puts %(  data-comportamentos='#{json.call(comportamentos)}'>)
estados.each do |(slug, titulo, html)|
  puts %(  <div data-estado="#{slug}" data-titulo="#{attr.call(titulo)}"><div style="#{caixa}">#{html}</div></div>)
end
puts "</section>"
