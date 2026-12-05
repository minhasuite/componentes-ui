# Gera a <section> do catálogo (rails/catalogo/index.html) da v1.21.0: o vazio da tabela com título e ação
# (Ss::DataTableComponent(empty: Hash) e o slot t.empty { … }).
#   bin/rails runner script/catalogo_v1210.rb > /tmp/v1210.html
include ComponentesUi::Helpers
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/clientes", "QUERY_STRING" => "q=zzz&sort=nome&dir=asc"); c.response = ActionDispatch::Response.new }
def view = (@view ||= CTRL.view_context)
def clean(html) = html.to_s.gsub(/<!-- (BEGIN|END) [^>]*-->/, "").gsub(/\n\s*/, "").gsub(/ss-[a-z]+-\d{4,}/) { |m| m.sub(/\d+\z/, "cat") }
def r(c, &blk) = clean(view.render(c, &blk))
def esc(s) = ERB::Util.h(s)
def section(slug, nome, desc, comps, estados)
  out = +%(<section data-comp="#{slug}" data-nome="#{esc(nome)}" data-descricao="#{esc(desc)}"\n  data-comportamentos='#{esc(comps.to_json)}'>\n)
  estados.each { |(s, t, html)| out << %(  <div data-estado="#{s}" data-titulo="#{esc(t)}">#{html}</div>\n) }
  out << "</section>\n"
end
def box(w, html, style = "") = %(<div style="width:#{w}px;#{style}">#{html}</div>)

def tabela(id, **opts)
  r(Ss::DataTableComponent.new(rows: [], id:, caption: "Clientes", tools: false, **opts)) do |t|
    t.column :nome, "Nome", sortable: true
    t.column :cidade, "Cidade"
    t.column :total, "Comprado", format: :money
  end
end

acao = { title: "Nenhum cliente ainda", text: "Cadastre o primeiro cliente para fazer orçamentos e pedidos.",
         primary: { label: "Novo cliente", url: "#" } }
print section("ss-data-table-empty", "DataTableComponent(empty: Hash)", "Vazio da tabela com título e ação (v1.21): o Ss::EmptyStateComponent dentro da célula, no lugar da frase. A frase (empty: String) continua igual.",
  ["empty: { title:, text:, variant: :nada | :busca, primary: { label:, url: }, secondary: } desenha o EmptyState no <td colspan>; a tr segue .ss-dt-empty (mais .is-state).",
   "variant: :busca: lupa, \"Nada encontrado\", \"Confira a busca ou tire os filtros.\" e \"Limpar filtros\" para o request.path mantendo só sort e dir. Quem diz que há filtro é o app.",
   "primary: { url: } troca só a URL do Limpar filtros; primary: false tira o botão; sem primary no :nada, sem botão (quem não pode criar).",
   "Slot t.empty(title:, text:, variant:) { … }: o bloco entra em .ss-empty-actions (form, botão próprio).",
   "empty_art: false: EmptyState(art: false, compact: true). Com Hash ou slot a célula não usa .ss-empty (a arte não sai dobrada).",
   "Abaixo de 640 px: não vira cartão de linha (cards) nem linha de lista (compact); no stack: false fica na parte visível da rolagem."],
  [["acao", "lista vazia com Novo cliente", box(720, tabela("cat-vazio-acao", empty: acao))],
   ["busca", "busca sem resultado", box(720, tabela("cat-vazio-busca", empty: { variant: :busca }, sort: "nome", dir: "asc"))],
   ["celular", "lista vazia no celular (compact)", box(360, tabela("cat-vazio-cel", empty: acao, mobile: :compact))],
   ["sem-arte", "sem arte (empty_art: false)", box(520, tabela("cat-vazio-plain", empty: acao, empty_art: false, flat: true))]])
