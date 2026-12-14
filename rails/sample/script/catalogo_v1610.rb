# Gera as <section> "ss-ai-inbox", "ss-ai-inbox-badge" e "ss-approval-card" do catálogo (rails/catalogo/index.html),
# v1.61.0: a caixa da IA e o cartão de aprovação (minhasuite/issues#265).
#   bin/rails runner script/catalogo_v1610.rb > /tmp/v1610.html
# e troque as três seções no index.html pelo que saiu (ou acrescente antes do </body>).
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/vitrine/x"); c.response = ActionDispatch::Response.new }
view = CTRL.view_context
clean = ->(html) { html.to_s.gsub(/<!-- (BEGIN|END) [^>]*-->/, "").gsub(/\n\s*/, " ").gsub(/ss-approval-\d+/, "ss-approval-cat") }
attr = ->(s) { ERB::Util.html_escape(s) }
json = ->(a) { ERB::Util.html_escape(a.to_json) }

agora = Time.zone.local(2026, 12, 13, 10)
itens = [
  { id: 1, kind: :action, title: "Pedido de compra de laticínios", summary: "Laticínios Serra Azul, 3 itens, R$ 1.837,20",
    at: agora - 20.minutes, unread: true, href: "#", status: "Expira em 3 h", status_tone: :warn },
  { id: 2, kind: :suggestion, title: "Repor o estoque de café antes do feriado",
    summary: "As vendas de café sobem 40% na semana do Natal; hoje o estoque dura 6 dias.", at: agora - 2.hours, unread: true, href: "#" },
  { id: 3, kind: :report, title: "Fechamento da semana", summary: "Vendas, margem e as 5 perdas que mais pesaram.", at: agora - 1.day, href: "#" },
  { id: 4, kind: :action, title: "Ajuste de preço do pão francês", summary: "De R$ 16,90 para R$ 17,90 o quilo", at: agora - 3.days, href: "#",
    status: "Aprovado", status_tone: :success }
]
href = ->(slug) { "?tipo=#{slug}" }
caixa = ->(**o) { clean.call(view.render(Ss::AiInboxComponent.new(items: itens, now: agora, assistant: "Assistente", filter_href: href, **o))) }

estados_caixa = [
  ["com-itens", "todos, com novos (ponto e Novo) e lidos, selo de situação", caixa.call],
  ["acoes", "filtro Ações (2)", caixa.call(filter: :action)],
  ["sugestoes", "filtro Sugestões", caixa.call(filter: :suggestion)],
  ["relatorios", "filtro Relatórios", caixa.call(filter: :report)],
  ["vazio-filtro", "vazio do filtro, com Ver todos", clean.call(view.render(Ss::AiInboxComponent.new(items: itens.first(2), filter: :report, filter_href: href)))],
  ["vazio", "vazio geral, com o nome do assistente", clean.call(view.render(Ss::AiInboxComponent.new(items: [], assistant: "Assistente")))]
]

shell = lambda do |n|
  nav = [{ title: "Principal", items: [{ label: "Hoje", href: "#", icon: view.ss_icon("home", size: nil) },
                                       { label: "Caixa", href: "#", icon: view.ss_icon("inbox", size: nil), badge: n, current: true },
                                       { label: "Pedidos", href: "#", icon: view.ss_icon("clipboard-list", size: nil) }] }]
  html = view.render(Ss::AppShellComponent.new(brand: "Produto", nav:, search: false)) { "<p style='padding:1rem'>Caixa</p>".html_safe }
  %(<div style="width:1100px"><div style="transform:translateZ(0);height:260px;overflow:hidden;border-radius:16px">#{clean.call(html)}</div></div>)
end

resumo = "Criar pedido de compra: Laticínios Serra Azul, 3 itens, R$ 1.837,20"
porque = "O queijo muçarela acaba em 2 dias pelo ritmo das últimas 4 semanas, e o fornecedor entrega em 3 dias úteis."
detalhes = [["Fornecedor", "Laticínios Serra Azul"], ["Itens", "3"], ["Total", "R$ 1.837,20"]]
cartao = lambda do |**o|
  base = { ai: true, assistant: "Assistente", summary: resumo, reason: porque, now: agora, approve_url: "#", reject_url: "#", edit_href: "#" }
  clean.call(view.render(Ss::ApprovalCardComponent.new(**base, **o)))
end
alcada = { ai: false, kicker: "Alçada", summary: "Desconto de 18% no pedido 4.512 (Mercado Boa Vista)", edit_href: nil,
           reason: "Cliente fecha o pedido do mês se o desconto passar de 15%." }

estados_cartao = [
  ["pendente", "pendente da IA: detalhes, porquê, Expira em, Ver alterações", cartao.call(details: detalhes, expires_at: agora + 3.hours, review_dialog: "previa")],
  ["pendente-simples", "pendente, Vale até (mais de 24 h)",
   cartao.call(summary: "Mover 12 cards atrasados de “Conferência” para “Separação”", reason: "A conferência foi feita na doca e os cards ficaram parados.",
               expires_at: agora + 52.hours)],
  ["humano", "aprovação humana (alçada), sem selo de IA nem Editar",
   cartao.call(**alcada, details: [["Desconto", "18%"], ["Limite da alçada", "10%"]], expires_at: agora + 26.hours)],
  ["enviando", "enviando: Aprovar carregando, resto travado", cartao.call(state: :sending, expires_at: agora + 3.hours, review_dialog: "previa")],
  ["expirado", "expirado com Preparar de novo", cartao.call(expires_at: agora - 2.hours, prepare_again_url: "#")],
  ["expirado-sem-acao", "expirado sem Preparar de novo", cartao.call(state: :expired, reason: nil, expires_at: agora - 1.day)],
  ["aprovado", "executado, com quem aprovou", cartao.call(state: :approved, details: detalhes, decided_by: "Ana Souza", decided_at: agora - 30.minutes)],
  ["recusado", "recusado", cartao.call(**alcada, state: :rejected, decided_by: "Bruno Lima", decided_at: agora - 1.hour)],
  # v1.62.0 (meu-gestor#198)
  ["falhou", "falhou (v1.62.0): a mensagem, sem Aprovar, Editar abre a origem",
   cartao.call(state: :failed, failure_message: "Produto não está mais na cópia do Minhas Vendas.", approve_url: nil, reject_url: nil, edit_href: "#")],
  ["aviso-mudanca", "pendente com aviso de mudança (v1.62.0)",
   cartao.call(notice: "Itens: de 3 para 4. Total: de R$ 1.837,20 para R$ 2.104,90.", notice_title: "Mudou desde que preparei", expires_at: agora + 30.hours)]
]

comp_caixa = [
  "Recebe a lista inteira e filtra sozinha pelo filter: (símbolo ou slug da URL); o filtro é o Ss::SegmentedComponent com links, sem JS.",
  "A contagem de cada tipo sai da lista e vai no texto do filtro (Ações 2), em DM Mono.",
  "Cada item é o Ss::ListItemComponent: ícone e nome do tipo em texto, título, resumo numa linha (…), data relativa no Time.zone em DM Mono.",
  "Novo: o ponto na cor da marca e Novo em texto; o leitor de tela ouve Novo antes do título.",
  "Selo opcional de situação (Ss::BadgeComponent): Expira em 3 h, Aprovado.",
  "Vazio geral com o nome do assistente; vazio do filtro (Nenhuma ação preparada) com Ver todos.",
  "A página chega pronta do servidor: sem carregando nem erro (no app, SsSkeleton e SsErrorView)."
]
comp_badge = ["badge: do item Caixa no Ss::AppShellComponent: a contagem de não lidos (Ss::AiInboxComponent.unread(itens)).", "0 ou vazio: o badge não aparece."]
comp_cartao = [
  "O cartão não executa nada: Aprovar e Recusar são forms (button_to, post) para as URLs do produto; Editar é link e some sem edit_href:.",
  "Aprovar é o principal; Recusar é secundário e não é vermelho.",
  "Validade no Time.zone: Vale até 15/12 às 14h; faltando menos de 24 h, Expira em 3 h. Pendente vencido vira expirado.",
  "review_dialog: põe Ver alterações, que abre o Ss::AiActionPreviewComponent no Ss::DialogComponent (sem redesenhar o antes/depois).",
  "Enviando: o servidor renderiza o Aprovar carregando e o resto travado; ao enviar, o ss-chat-action#busy trava os botões e o data-turbo-submits-with troca o texto.",
  "Expirado: Expirou em …, sem botões; Preparar de novo só com prepare_again_url:.",
  "Executado/recusado: Aprovado por <nome> em <data> / Recusado por …, sem botões.",
  "O nome do estado em texto no selo do topo (a cor nunca é o único sinal); ai: true põe o .ss-ai-badge com o nome do assistente.",
  "Falhou (v1.62.0): Não deu para executar e o failure_message:, sem Aprovar nem Recusar; Editar fica com edit_href:.",
  "notice: (v1.62.0): o aviso de que o dado mudou, só no pendente, título padrão O dado mudou (notice_title:)."
]

secao = lambda do |comp, nome, descricao, comportamentos, estados, largura = nil|
  puts %(<section data-comp="#{comp}" data-nome="#{attr.call(nome)}" data-descricao="#{attr.call(descricao)}")
  puts %(  data-comportamentos='#{json.call(comportamentos)}'>)
  estados.each do |(slug, titulo, html)|
    estilo = largura ? %( style="width:#{largura}") : ""
    puts %(  <div data-estado="#{slug}" data-titulo="#{attr.call(titulo)}"#{estilo}>#{html}</div>)
  end
  puts "</section>"
  puts
end

secao.call("ss-ai-inbox", "Ss::AiInboxComponent", "Caixa da IA (v1.61.0, par do SsAiInbox): o que o assistente produziu (sugestão, ação preparada, relatório), com o filtro por tipo e a contagem, o novo marcado, o selo de situação e os vazios.",
           comp_caixa, estados_caixa, "560px")
secao.call("ss-ai-inbox-badge", "Ss::AppShellComponent badge: (Caixa)", "O badge do menu com os itens novos da caixa da IA (v1.61.0): o badge: que o item do menu já tem; 0 não aparece.",
           comp_badge, [["com-novos", "Caixa com 2 novos", shell.call(2)], ["zero", "Caixa sem novos (some)", shell.call(0)]], "1148px")
secao.call("ss-approval-card", "Ss::ApprovalCardComponent", "Cartão de aprovação (v1.61.0, par do SsApprovalCard): o que muda, os detalhes, o porquê, a validade e Aprovar/Editar/Recusar, para a ação da IA ou a aprovação humana.",
           comp_cartao, estados_cartao, "560px")
