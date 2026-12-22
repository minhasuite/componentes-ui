require "test_helper"

# v1.20.0 · Formulário de entrar do web (Ss::LoginFormComponent): a disposição do login do meu-financeiro, igual no
# meu-gestor e no minhas-vendas. E o botão do Google (GIS) na largura do contêiner: GoogleButtonComponent(width: :fill).
class V1200WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")

  def form(**opts, &block)
    render_inline(Ss::LoginFormComponent.new(url: "/entrar", forgot_url: "/esqueci", signup_url: "/criar-conta", **opts), &block)
  end

  test "versão 1.20.0, seção no README e a peça no paridade.yml (só web)" do
    assert_equal "1.100.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.20.0: formulário de entrar igual nos produtos"
    assert_includes readme, "- `v1.20.0` ("
    assert_includes REPO.join("paridade.yml").read, "Ss::LoginFormComponent:"
    assert_includes REPO.join("rails/catalogo/index.html").read, 'data-nome="Ss::LoginFormComponent"'
  end

  test "ordem: e-mail, senha, linha lembrar-me | esqueci, entrar e o pé de criar conta; sem o slot, sem divisor" do
    form
    assert_selector ".ss-login > form.ss-login-form[action='/entrar'][method='post']"
    refute_selector ".ss-divider"
    refute_selector ".ss-login-google"
    assert_selector "form .ss-field:nth-child(n) label", text: "E-mail"
    assert_selector "input[type=email][name=email][autocomplete=email][placeholder='seu@email.com'][required][autofocus]"
    assert_selector "input[type=password][name=password][autocomplete=current-password][placeholder='••••••••'][required]"
    refute_selector "input[type=password][autofocus]"
    assert_selector ".ss-login-row > .ss-field > label.ss-check", text: "Lembrar-me"
    assert_selector ".ss-login-row label.ss-check input[type=checkbox][name=remember_me][value='1']"
    refute_selector "input[type=checkbox][checked]"
    assert_selector ".ss-login-row > .ss-field + a.ss-login-forgot[href='/esqueci']", text: "Esqueci minha senha"
    assert_selector "input[type=submit].ss-btn.ss-btn-primary.ss-login-submit[value='Entrar'][data-turbo-submits-with='Entrando…']"
    assert_selector ".ss-login > form + p.ss-login-foot", text: "Não tem conta? Criar conta grátis"
    assert_selector "p.ss-login-foot a.ss-link[href='/criar-conta']", text: "Criar conta grátis"
    refute_selector "input[name=return_to]", visible: :all
    # ordem dos campos no DOM
    names = page.all("form input:not([type=hidden])", visible: :all).map { _1[:name] }
    assert_equal %w[email password remember_me commit], names
  end

  test "com e-mail: pré-preenchido e o foco na senha; return_to vira hidden; remember marca a caixa" do
    form(email: "ana@x.com", return_to: "/pedidos", remember: true)
    assert_selector "input[type=email][value='ana@x.com']"
    refute_selector "input[type=email][autofocus]"
    assert_selector "input[type=password][autofocus]"
    assert_selector "input[type=hidden][name=return_to][value='/pedidos']", visible: :all
    assert_selector "input[type=checkbox][name=remember_me][checked]"
  end

  test "slot do Google em cima com o divisor; sem os links opcionais" do
    render_inline(Ss::LoginFormComponent.new(url: "/entrar")) { |c| c.with_google { "<a class='g'>G</a>".html_safe } }
    assert_selector ".ss-login > .ss-login-google:first-child a.g"
    assert_selector ".ss-login-google + .ss-divider", text: "ou com e-mail"
    assert_selector ".ss-divider + form"
    refute_selector "a.ss-login-forgot"
    refute_selector "p.ss-login-foot"
  end

  test "textos trocáveis e em inglês" do
    form(labels: { submit: "Acessar" })
    assert_selector "input[type=submit][value='Acessar']"
    I18n.with_locale(:en) { form }
    assert_selector "input[type=submit][value='Sign in'][data-turbo-submits-with='Signing in…']"
    assert_selector "label.ss-check", text: "Remember me"
    assert_selector "a.ss-login-forgot", text: "Forgot my password"
  end

  test "GoogleButtonComponent(mode: :gis): controller do Turbo em todos; width: :fill mede o contêiner; largura fixa continua" do
    render_inline(Ss::GoogleButtonComponent.new(mode: :gis, client_id: "abc.apps", callback: "msGoogleLogin", width: :fill))
    assert_selector ".ss-google-gis.is-fill[data-controller='ss-google-gis'][data-ss-google-gis-fill-value='true'] .g_id_signin[data-width='400'][data-theme='outline'][data-text='signin_with']"
    assert_selector "#g_id_onload[data-callback='msGoogleLogin']"
    render_inline(Ss::GoogleButtonComponent.new(mode: :gis, client_id: "abc.apps", callback: "f", width: 320))
    assert_selector ".ss-google-gis:not(.is-fill) .g_id_signin[data-width='320']"
    # o controller vai em todo botão GIS (desenha na página que chega pelo Turbo), sem medir quando a largura é fixa
    assert_selector ".ss-google-gis[data-controller='ss-google-gis'][data-ss-google-gis-fill-value='false']"
    assert REPO.join("rails/app/javascript/componentes_ui/controllers/ss_google_gis_controller.js").exist?
  end

  test "CSS: só tokens, importado no engine" do
    css = REPO.join("rails/app/assets/tailwind/componentes_ui/v1200_login_web.css").read
    refute_match(/#[0-9a-fA-F]{3,8}\b|rgb\(/, css)
    assert_includes REPO.join("rails/app/assets/tailwind/componentes_ui/engine.css").read, '@import "./v1200_login_web.css";'
  end
end
