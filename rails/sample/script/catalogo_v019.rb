# Gera as <section> do catálogo (rails/catalogo/index.html) para as peças da v0.19.
#   bin/rails runner script/catalogo_v019.rb > /tmp/v019.html
include ComponentesUi::Helpers
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/vitrine/x"); c.response = ActionDispatch::Response.new }
def view = (@view ||= CTRL.view_context)
def r(c, &blk) = view.render(c, &blk).to_s.gsub(/<!-- (BEGIN|END) [^>]*-->/, "").gsub(/\n\s*/, "")
def esc(s) = ERB::Util.h(s)
def section(slug, nome, desc, comps, estados)
  out = +%(<section data-comp="#{slug}" data-nome="#{esc(nome)}" data-descricao="#{esc(desc)}"\n  data-comportamentos='#{esc(comps.to_json)}'>\n)
  estados.each { |(s, t, html)| out << %(  <div data-estado="#{s}" data-titulo="#{esc(t)}">#{html}</div>\n) }
  out << "</section>\n"
end
row = ->(*cs) { %(<div style="display:flex;flex-wrap:wrap;gap:8px;align-items:center">#{cs.join}</div>) }
out = +""
out << section("ss-button", "Ss::ButtonComponent", "O .ss-btn como componente (v0.19, par do SsButton): link, botão do JS, envio do formulário e button_to.",
  ["href: vira <a>; sem href, <button type=button> (ação pelo data-action) ou type: :submit com name/value/formaction.", "method: :post/:patch/:delete vira button_to (form com o token); confirm: abre a confirmação da suíte (data-turbo-confirm, confirm_tone:, confirm_button:).",
   "Variantes: primary, outline, ghost, danger, on_grad (sobre o gradiente), chip (ficha) e item (linha de menu; tone: :danger).", "submitting: põe data-turbo-submits-with (texto enquanto envia); block: true = largura toda."],
  [["variantes", "primary · outline · ghost · danger", row.(r(Ss::ButtonComponent.new(label: "Novo", icon: "plus", href: "#")), r(Ss::ButtonComponent.new(label: "Ler", variant: :outline)), r(Ss::ButtonComponent.new(label: "Cancelar", variant: :ghost)), r(Ss::ButtonComponent.new(label: "Remover", icon: "trash", variant: :danger, size: :sm)))],
   ["fichas", "chip · item de menu", row.(r(Ss::ButtonComponent.new(label: "Hoje", variant: :chip)), r(Ss::ButtonComponent.new(label: "Ontem", variant: :chip)), %(<div class="ss-card" style="width:220px;padding:4px">#{r(Ss::ButtonComponent.new(label: "Editar", variant: :item))}#{r(Ss::ButtonComponent.new(label: "Remover", variant: :item, tone: :danger))}</div>))],
   ["sobre-grad", "sobre o gradiente", %(<div class="bg-grad" style="padding:16px;border-radius:16px;width:280px">#{r(Ss::ButtonComponent.new(label: "Novo lançamento", icon: "plus", variant: :on_grad, size: :sm))}</div>)]])
out << section("ss-google-btn", "Ss::GoogleButtonComponent", "Entrar com o Google (v0.19, par do SsGoogleButton): o G de quatro cores e o POST sem Turbo para o OmniAuth.",
  ["POST com o token (omniauth-rails_csrf_protection); method: :get vira link.", "data-turbo=false: o OmniAuth redireciona para fora.", "Largura toda; as cores do G são da marca Google e ficam no SVG da gem."],
  [["padrao", "padrão", %(<div style="width:340px">#{r(Ss::GoogleButtonComponent.new(href: "#", method: :get))}</div>)]])
out << section("ss-wallet-card", "Ss::WalletCardComponent", "Cartão físico (v0.19, par do SsWalletCard): chip, bandeira, final, nome e valor no gradiente.",
  ["Inclina até ~6° seguindo o mouse e o brilho acompanha (ss-tilt); nada no toque nem com reduzir movimento.", "colors: as cores do cartão/bandeira (dado, inline como variável); sem ele, o gradiente da marca.",
   "href: o cartão vira link; o valor é borrado no modo privacidade."],
  [["marca", "cores da marca", %(<div style="width:300px">#{r(Ss::WalletCardComponent.new(amount: "R$ 1.234,56", label: "Fatura", holder: "Nubank Roxinho", number: "4086", network: "visa", tilt: false))}</div>)],
   ["cores", "cores do cartão", %(<div style="width:300px">#{r(Ss::WalletCardComponent.new(amount: "R$ 89,90", label: "Fatura", holder: "Inter", number: "1123", network: "elo", colors: ["#1f1b2e", "#eb5e28"], tilt: false))}</div>)]])
# v1.38.0: o arquivo é a área de arrastar do Ss::FileDropComponent dentro do .ss-field.
flat = ->(html) { html.to_s.gsub(/\n\s*/, "") }
form = flat.(view.ss_form_with(url: "#", scope: :cat19) { |f| f.ss_file_field(:arquivo, label: "Extrato (CSV, OFX)", accept: ".csv,.ofx", help: "Até 10 MB.") + f.ss_color_field(:cor, label: "Cor", value: "#0ea5e9") })
item = %(<li class="ss-file"><span class="ss-file-thumb" aria-hidden="true">CSV</span><span class="ss-file-main"><b>extrato-novembro.csv</b><small class="num">18 KB</small><span class="ss-progress ss-file-progress"><span class="ss-progress-bar" style="width:0%"></span></span></span><button type="button" class="ss-file-remove" aria-label="Remover extrato-novembro.csv">×</button></li>)
com_arquivo = flat.(view.ss_form_with(url: "#", scope: :cat19b) { |f| f.ss_file_field(:arquivo, label: "Extrato (CSV, OFX)", accept: ".csv,.ofx") }).sub(%(aria-live="polite"></ul>), %(aria-live="polite">#{item}</ul>))
erro = flat.(view.ss_form_with(url: "#", scope: :cat19c) { |f| f.ss_file_field(:logo, label: "Imagem da logo", accept: "image/png,image/jpeg", required: true) })
       .sub('class="ss-field ss-file-drop"', 'class="ss-field ss-file-drop is-invalid"')
       .sub(%(<ul class="ss-file-list"), %(<small class="ss-field-error">Preencha este campo.</small><ul class="ss-file-list"))
recusado = flat.(view.ss_form_with(url: "#", scope: :cat19d) { |f| f.ss_file_field(:xml, label: "XML da NF-e", accept: ".xml,text/xml") })
           .sub(%(<small class="ss-file-drop-warn" hidden="hidden" role="status" data-ss-file-drop-target="warn"></small>), %(<small class="ss-file-drop-warn" role="status" data-ss-file-drop-target="warn">Tipo não aceito: nota.pdf</small>))
compacto = flat.(view.ss_form_with(url: "#", scope: :cat19e) { |f| f.ss_file_field(:fotos, label: "Foto da prova", multiple: true, accept: "image/*", capture: "environment", compact: true) })
out << section("ss-file-color", "f.ss_file_field · f.ss_color_field", "Arquivo na área de arrastar do Ss::FileDropComponent dentro do .ss-field (v1.38.0) e cor no ss_form_with (v0.19).",
  ["v1.38.0: a zona tem o rótulo, o * do obrigatório, a ajuda e o erro do .ss-field; o input fica na zona com .ss-sr (Tab foca, Enter ou espaço abre o seletor) e o texto do navegador (\"Choose File\") não aparece.",
   "Escolher ou arrastar mostra a prévia (miniatura da imagem, ou a extensão), o nome e o tamanho; × tira o arquivo; sem multiple:, a nova escolha troca a anterior.",
   "Arquivo fora do accept: (arrastado ou em \"Todos os arquivos\") não entra e a área avisa \"Tipo não aceito: x.docx\"; fica o que já estava escolhido.",
   "Obrigatório vazio: \"Preencha este campo.\" embaixo e a zona com a borda de erro (ss-validate), sem o balão do navegador.",
   "compact: true: altura de um campo, ícone pequeno e texto numa linha, para o campo repetido numa lista; capture: \"environment\" abre a câmera no celular.",
   "A cor abre o seletor do navegador e mostra a amostra arredondada no desenho do campo."],
  [["campos", "vazio e cor", %(<div style="width:360px" class="ss-card ss-card-pad">#{form}</div>)],
   ["com-arquivo", "com arquivo", %(<div style="width:360px" class="ss-card ss-card-pad">#{com_arquivo}</div>)],
   ["erro", "obrigatório vazio", %(<div style="width:360px" class="ss-card ss-card-pad">#{erro}</div>)],
   ["recusado", "tipo recusado", %(<div style="width:360px" class="ss-card ss-card-pad">#{recusado}</div>)],
   ["compacto", "compacto (lista)", %(<div style="width:360px" class="ss-card ss-card-pad">#{compacto}</div>)]])
dias = (1..30).map(&:to_s)
rec = Array.new(30) { |i| [5, 18].include?(i) ? 4200 : (i % 7).zero? ? 300 : 0 }
des = Array.new(30) { |i| -[120, 0, 80, 0, 260, 40, 0][i % 7] }
acc = rec.zip(des).each_with_object([]) { |(r, d), a| a << (a.last || 0) + r + d }
out << section("ss-barc-width", "Ss::BarChartComponent(width:, label_every:)", "Barras num card largo (v0.19): a largura do desenho e os rótulos do eixo X de N em N quando não cabem.",
  ["width: é a largura do viewBox (padrão 560): num card largo, a largura de verdade evita o texto gigante; no celular, outro com o padrão.", "Com muitos grupos, os rótulos saem de N em N (automático; o ativo sempre aparece); label_every: força o N."],
  [["mes", "30 dias com o saldo acumulado", %(<div style="width:560px">#{r(Ss::BarChartComponent.new(title: "Fluxo do mês", labels: dias, series: [{ name: "Receitas", values: rec, tone: :success }, { name: "Despesas", values: des, tone: :danger }], line: { name: "Saldo acumulado", values: acc, tone: :accent }, active: 9))}</div>)]])
print out
