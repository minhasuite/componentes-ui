# Gera a <section> "ss-morph-barra" do catálogo (rails/catalogo/index.html), v1.97.0: o botão que vira barra
# (Ss::MorphButtonComponent(variant: :bar)), par do SsMorphButton(variant: SsMorphVariant.bar), minhasuite/issues#349.
#   bin/rails runner script/catalogo_v1970.rb > /tmp/v1970.html
# e ponha a seção logo depois da "ss-morph" no index.html.
# O catálogo não roda o controller: cada estado é o markup do componente com o data-state fixo (e o --v no rodando com
# progresso), que é o que o ss-morph põe no botão.
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/vitrine/x"); c.response = ActionDispatch::Response.new }
view = CTRL.view_context
attr = ->(s) { ERB::Util.html_escape(s) }
json = ->(a) { ERB::Util.html_escape(a.to_json) }
botao = lambda do |estado, label: "Importar planilha", extra: "", **kw|
  html = view.render(Ss::MorphButtonComponent.new(label:, icon: "arrow-up-tray", type: :button, variant: :bar, **kw)).to_s
             .gsub(/<!--.*?-->/m, "").gsub(/\n\s*/, " ").strip
  out = html.sub('data-state="idle"', %(data-state="#{estado}"#{extra}))
  raise "estado não aplicou" if estado != "idle" && out == html
  out
end
caixa = "width:320px"

estados = [
  ["ocioso", "pílula com o rótulo", botao.call("idle")],
  ["rodando", "barra fina enchendo (60%)", botao.call("running", extra: ' style="--v:0.600" aria-busy="true" aria-disabled="true"')
                                             .sub('class="ss-morph is-bar"', 'class="ss-morph is-bar is-determinate"')],
  ["rodando-indeterminado", "barra fina com a faixa que corre (sem progresso)",
   botao.call("running", label: "Sincronizar", extra: ' aria-busy="true" aria-disabled="true"')],
  ["pronto", "botão verde \"Pronto\" com o ✓", botao.call("ok", extra: ' aria-disabled="true"')],
  ["erro", "botão vermelho com ✗ e \"Não deu certo\"", botao.call("error", extra: ' aria-disabled="true"')]
]

comportamentos = [
  "variant: :bar (v1.97.0). Clique: a pílula encolhe na altura até uma barra de 5px na largura toda (block: false: na largura medida); o texto e o ícone somem. O bloco .ss-morph-wrap.is-bar guarda a altura do botão (o layout não pula; alvo de 44px).",
  "Progresso real (ss-morph:progress { value }, direct-upload:progress ou el.ssMorph.progress(v)): a barra enche da esquerda na cor da marca (--accent) sobre o trilho --accent-soft; sem ele, uma faixa de 35% corre (só no estado running).",
  "Fim ok (turbo:submit-end com sucesso, promessa do waitUntil resolvida ou el.ssMorph.succeed()): volta à altura do botão em verde com o ✓ que se desenha e \"Pronto\" (done_label: troca), com a vibração de sucesso e o gancho sound:.",
  "Erro (turbo:submit-end sem sucesso, promessa rejeitada ou el.ssMorph.fail()): vermelho com ✗ e \"Não deu certo\" (failed_label: troca), com a vibração de erro. Volta ao rótulo em 1,6 s.",
  "Texto em var(--surface) sobre --success/--danger: AA no claro, escuro e OLED.",
  "Leitor de tela: \"Importar planilha: carregando\", \"concluído\" e \"falhou\" no span role=status; aria-busy e aria-disabled enquanto roda; clique em running/ok/error é ignorado.",
  "Reduzir movimento: troca sem animar a altura; a faixa vira meia barra parada e o ✓ aparece pronto.",
  "Sem variant (ou :ring): o anel de sempre, sem mudar nada."
]

puts %(<section data-comp="ss-morph-barra" data-nome="Ss::MorphButtonComponent(variant: :bar)" data-descricao="#{attr.call('Botão que vira barra (v1.97.0, par do SsMorphButton(variant: SsMorphVariant.bar)): a pílula encolhe numa barra fina que enche e termina em botão verde "Pronto ✓" ou vermelho com ✗. Para operação longa com progresso (importação, sincronização, backup, exportação); o anel é para envio curto.')}")
puts %(  data-comportamentos='#{json.call(comportamentos)}'>)
estados.each do |(slug, titulo, html)|
  puts %(  <div data-estado="#{slug}" data-titulo="#{attr.call(titulo)}"><div style="#{caixa}">#{html}</div></div>)
end
puts "</section>"
