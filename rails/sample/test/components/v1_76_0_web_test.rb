require "test_helper"

# v1.76.0 · Formulário de criar conta do web (Ss::SignupFormComponent): o par do Ss::LoginFormComponent, igual no
# meu-financeiro, no minhas-vendas e no meu-gestor. Origem: minhasuite/issues#186.
class V1760WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")

  class Cadastro
    include ActiveModel::Model
    include ActiveModel::Attributes
    def self.model_name = ActiveModel::Name.new(self, nil, "User")
    attribute :name, :string
    attribute :email, :string
    attribute :password, :string
    attribute :company_name, :string
    attribute :invite_code, :string
    attribute :with_invite
  end

  def form(**opts, &block)
    render_inline(Ss::SignupFormComponent.new(url: "/criar-conta", login_url: "/entrar", terms_url: "/termos",
                                              privacy_url: "/privacidade", **opts), &block)
  end

  def nomes = page.all("form input:not([type=hidden])", visible: :all).map { _1[:name] }

  test "versão 1.103.0; seção no README, linha em Versões, catálogo, paridade e CSS no engine" do
    assert_equal "1.103.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.76.0: criar conta igual nos produtos (Ss::SignupFormComponent)"
    assert_includes readme, "- `v1.76.0` ("
    assert_includes REPO.join("paridade.yml").read, "Ss::SignupFormComponent:"
    catalogo = REPO.join("rails/catalogo/index.html").read
    assert_includes catalogo, 'data-nome="Ss::SignupFormComponent"'
    %w[simples empresa convite-nao convite-sim erro].each { |e| assert_includes catalogo, %(data-estado="#{e}") }
    css = REPO.join("rails/app/assets/tailwind/componentes_ui/v1760_signup_web.css").read
    refute_match(/#[0-9a-fA-F]{3,8}\b|rgb\(/, css)
    assert_includes REPO.join("rails/app/assets/tailwind/componentes_ui/engine.css").read, '@import "./v1760_signup_web.css";'
  end

  test "sem empresa: nome, e-mail e senha, Criar conta, Já tem conta? Entrar e os termos por último; sem Google, sem divisor" do
    form
    assert_selector ".ss-signup > form.ss-signup-form[action='/criar-conta'][method='post']"
    refute_selector ".ss-divider"
    refute_selector ".ss-login-google"
    assert_equal %w[name email password commit], nomes
    assert_selector "label[for=name]", text: "Seu nome"
    assert_selector "input[type=text][name=name][autocomplete=name][required][autofocus]"
    assert_selector "input[type=email][name=email][autocomplete=email][placeholder='seu@email.com'][required]"
    assert_selector "label[for=password]", text: "Senha"
    assert_selector "input[type=password][name=password][autocomplete=new-password][minlength='8'][required][aria-describedby~=password_help]"
    refute_selector "input[type=password][placeholder]"
    assert_selector "small#password_help.ss-field-help", text: "Mínimo 8 caracteres"
    refute_selector "input[name=password_confirmation]", visible: :all
    refute_selector "input[name=company_name]", visible: :all
    assert_selector "input[type=submit].ss-btn-primary.ss-signup-submit[value='Criar conta'][data-turbo-submits-with='Criando…']"
    assert_selector ".ss-signup > form + p.ss-signup-foot", text: "Já tem conta? Entrar"
    assert_selector "p.ss-signup-foot a.ss-link[href='/entrar']", text: "Entrar"
    assert_selector ".ss-signup-foot + p.ss-terms-notice.ss-signup-terms:last-child",
                    text: /\AAo criar a conta, você concorda com os Termos de uso.* e a Política de privacidade.*\.\z/
    assert_selector "p.ss-terms-notice a[href='/termos'][target=_blank]", text: "Termos de uso"
    assert_selector "p.ss-terms-notice a[href='/privacidade']", text: "Política de privacidade"
  end

  test "com empresa: Nome da empresa opcional depois da senha; values volta o digitado" do
    form(company: true, values: { name: "Ana", email: "ana@x.com", company_name: "Bom Preço" })
    assert_equal %w[name email password company_name commit], nomes
    assert_selector "input[name=company_name][autocomplete=organization][placeholder='Ex.: Mercado Bom Preço'][value='Bom Preço']"
    refute_selector "input[name=company_name][required]"
    refute_selector "label[for=company_name] abbr.ss-req"
    assert_selector "input[name=name][value='Ana']"
    assert_selector "input[name=email][value='ana@x.com']"
    refute_selector "input[name=password][value]"
    refute_selector "input[name=with_invite]", visible: :all
  end

  test "com convite, ramo não: a pergunta, Nome da empresa à vista e o código escondido" do
    form(invite: true, id: "signup-form")
    assert_selector "form#signup-form"
    assert_selector ".ss-signup-company[data-controller='ss-reveal'] fieldset legend", text: "Tem um código de convite?"
    assert_selector "input[type=radio][name=with_invite][value=nao][checked][data-ss-reveal-target=source]"
    assert_selector "input[type=radio][name=with_invite][value=sim]:not([checked])"
    assert_selector "label", text: "Não, vou criar a minha empresa"
    assert_selector "[data-ss-reveal-for=nao]:not([hidden]) input[name=company_name]"
    assert_selector "[data-ss-reveal-for=sim][hidden] input[name=invite_code][maxlength='24']", visible: :all
    assert_equal %w[name email password with_invite with_invite company_name invite_code commit], nomes
  end

  test "com convite, ramo sim: o código à vista com a ajuda e o valor; a empresa escondida" do
    form(invite: true, invite_checked: true, values: { invite_code: "K7MP4XQ2RD" })
    assert_selector "input[type=radio][name=with_invite][value=sim][checked]"
    assert_selector "[data-ss-reveal-for=nao][hidden]", visible: :all
    assert_selector "[data-ss-reveal-for=sim]:not([hidden]) input[name=invite_code][value='K7MP4XQ2RD'][autocomplete=off]"
    assert_selector "small#invite_code_help", text: "Quem gerencia a equipe manda o código. Com ele você entra direto na empresa."
  end

  test "slot do Google em cima com o divisor" do
    form { |c| c.with_google { "<a class='g'>G</a>".html_safe } }
    assert_selector ".ss-signup > .ss-login-google:first-child a.g"
    assert_selector ".ss-login-google + .ss-divider", text: "ou com e-mail"
    assert_selector ".ss-divider + form"
  end

  test "erro no campo: model com escopo, mensagem embaixo do campo, foco no 1º errado, senha só por values" do
    user = Cadastro.new(name: "Ana", email: "ana@x", password: "123")
    user.errors.add(:password, "é muito curta")
    user.errors.add(:email, "não é válido")
    form(model: user)
    assert_selector "input[name='user[name]'][value='Ana']:not([autofocus])"
    assert_selector ".ss-field.is-invalid input[name='user[email]'][value='ana@x'][autofocus]"
    assert_selector "small#user_email_error", text: "Não é válido"
    assert_selector "small#user_password_error", text: "É muito curta"
    refute_selector "input[name='user[password]'][value]"
    assert_selector "small#user_password_help", text: "Mínimo 8 caracteres"
  end

  test "erro no convite: sem escopo (scope: ''), o código com o erro e sem a ajuda; Google mantém o slot" do
    cad = Cadastro.new(name: "Ana", password: "segredo123", invite_code: "XX", with_invite: true)
    cad.errors.add(:invite_code, "Convite não encontrado.")
    form(model: cad, scope: "", invite: true, invite_checked: true, values: { password: cad.password })
    assert_selector "input[name=invite_code][value=XX][autofocus]"
    assert_selector "small#invite_code_error", text: "Convite não encontrado."
    refute_selector "small#invite_code_help"
    assert_selector "input[name=password][value=segredo123]"
    assert_selector "input[name=name][value=Ana]"
  end

  test "password_min, labels e inglês" do
    form(password_min: 10, labels: { name: "Nome" })
    assert_selector "input[name=password][minlength='10']"
    assert_selector "small#password_help", text: "Mínimo 10 caracteres"
    assert_selector "label[for=name]", text: "Nome"
    I18n.with_locale(:en) { form(company: true) }
    assert_selector "input[type=submit][value='Create account'][data-turbo-submits-with='Creating…']"
    assert_selector "label[for=company_name]", text: "Company name"
    assert_selector "p.ss-terms-notice", text: "By creating the account, you agree to the"
  end

  test "f.ss_password_field(reveal: true): o olho no fim do campo; sem reveal, igual a antes" do
    view = vc_test_controller.view_context
    sem = Capybara.string(view.ss_form_with(url: "/x") { |f| f.ss_password_field(:senha, label: "Senha") })
    assert sem.has_selector?(".ss-field > input[type=password].ss-input")
    refute sem.has_selector?(".ss-password")
    com = Capybara.string(view.ss_form_with(url: "/x") { |f| f.ss_password_field(:senha, label: "Senha", reveal: true, help: "Ajuda") })
    assert com.has_selector?(".ss-field > .ss-password[data-controller='ss-password'][data-ss-password-show-value='Mostrar senha'][data-ss-password-hide-value='Ocultar senha']")
    assert com.has_selector?(".ss-password > input[type=password].ss-input[data-ss-password-target=input][aria-describedby~=senha_help]")
    assert com.has_selector?(".ss-password > input + button[type=button].ss-password-toggle[aria-label='Mostrar senha'][aria-pressed=false][aria-controls=senha][data-action='ss-password#toggle']")
    assert com.has_selector?("button.ss-password-toggle [data-ss-password-target=show] svg")
    assert com.has_selector?("button.ss-password-toggle [data-ss-password-target=hide][hidden]", visible: :all)
    assert com.has_selector?(".ss-field > .ss-password + small#senha_help")
    assert REPO.join("rails/app/javascript/componentes_ui/controllers/ss_password_controller.js").exist?
  end

  test "o SignupForm usa o mostrar senha no lugar da confirmação" do
    form
    assert_selector ".ss-password input[name=password] + button.ss-password-toggle", visible: :all
  end
end
