# Gera a <section data-comp="ss-signup-form"> do catálogo (rails/catalogo/index.html), v1.53.0: o formulário de criar
# conta do web (Ss::SignupFormComponent). minhasuite/issues#186.
#   bin/rails runner script/catalogo_v1530.rb > /tmp/v1530.html
require "action_dispatch/testing/test_request"
CTRL = ApplicationController.new.tap { |c| c.request = ActionDispatch::TestRequest.create("PATH_INFO" => "/vitrine/x"); c.response = ActionDispatch::Response.new }
def view = (@view ||= CTRL.view_context)
def clean(html) = html.to_s.gsub(/<!-- (BEGIN|END) [^>]*-->/, "").gsub(/\n\s*/, "").gsub(/ name="authenticity_token" value="[^"]*"/, ' name="authenticity_token" value=""')
def esc(s) = ERB::Util.h(s)

class CatalogoCadastro
  include ActiveModel::Model
  include ActiveModel::Attributes
  def self.model_name = ActiveModel::Name.new(self, nil, "User")
  attribute :name, :string
  attribute :email, :string
  attribute :password, :string
end

base = { url: "#", login_url: "#", terms_url: "#", privacy_url: "#" }
caixa = ->(html) { %(<div style="width:400px">#{html}</div>) }
render = ->(**opts, &blk) { caixa.call(clean(view.render(Ss::SignupFormComponent.new(**base, **opts), &blk))) }
google = clean(view.render(Ss::GoogleButtonComponent.new(href: "#", label: "Criar conta com Google")))
erro = CatalogoCadastro.new(name: "Ana Souza", email: "ana@exemplo", password: "")
erro.errors.add(:email, "não é válido")

estados = [
  ["simples", "sem empresa (Meu Financeiro)", render.call],
  ["google", "com o Google no slot", render.call { |c| c.with_google { google.html_safe } }],
  ["empresa", "com empresa (Minhas Vendas)", render.call(company: true)],
  ["convite-nao", "com convite, resposta Não (Meu Gestor)", render.call(invite: true)],
  ["convite-sim", "com convite, resposta Sim", render.call(invite: true, invite_checked: true, values: { invite_code: "K7MP4XQ2RD" })],
  ["erro", "voltou do servidor com erro no e-mail (o digitado volta, a senha não)", render.call(model: erro)]
]
comps = [
  "Ordem: slot google (com o divisor \"ou com e-mail\" só quando vem), Seu nome, E-mail, Senha, bloco da empresa, Criar conta, \"Já tem conta? Entrar\" e os termos por último.",
  "Senha com a ajuda \"Mínimo 8 caracteres\" (password_min:), minlength e new-password; sem confirmar senha: o mostrar senha faz o papel.",
  "company: true põe o Nome da empresa (opcional); invite: true põe \"Tem um código de convite?\" com o ss-reveal: Não mostra a empresa, Sim mostra o código (24).",
  "model:/scope:/id: vão para o ss_form_with: cada produto mantém os nomes de parâmetro. Com model, o erro sai embaixo do campo e o foco vai ao 1º errado.",
  "Envio pelo Turbo: o Criar conta trava e diz \"Criando…\"; o erro volta com 422. Textos em componentes_ui.signup.* (pt/en/es), trocáveis por labels:."
]
puts %(<section data-comp="ss-signup-form" data-nome="Ss::SignupFormComponent" data-descricao="#{esc('Formulário de criar conta do web (v1.53.0): o par do LoginForm, igual no meu-financeiro, no minhas-vendas e no meu-gestor.')}"\n  data-comportamentos='#{esc(comps.to_json)}'>)
estados.each { |(s, t, html)| puts %(  <div data-estado="#{s}" data-titulo="#{esc(t)}">#{html}</div>) }
puts "</section>"
