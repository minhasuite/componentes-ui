module Ss
  # Formulário de entrar do web (v1.20.0, pedido de nivelar o login do meu-financeiro, do meu-gestor e do minhas-vendas):
  # a disposição do meu-financeiro, igual nos produtos. Vai dentro do Ss::AuthLayoutComponent (o título e os avisos são
  # do layout).
  #
  #   render(Ss::LoginFormComponent.new(url: login_path, forgot_url: forgot_password_path, signup_url: signup_path,
  #                                     email: params[:email], return_to: params[:return_to],
  #                                     remember: params[:remember_me] == "1")) do |c|
  #     c.with_google { render Ss::GoogleButtonComponent.new(href: "/users/auth/google_oauth2") } if ENV["GOOGLE_CLIENT_ID"].present?
  #   end
  #
  # Ordem: o slot google (com o divisor "ou com e-mail" embaixo, só quando o slot vem), E-mail, Senha, a linha com
  # "Lembrar-me" (f.ss_check_box :remember_me, valor "1") à esquerda e "Esqueci minha senha" à direita, "Entrar" em
  # largura inteira e, embaixo, "Não tem conta? Criar conta grátis". Envia email, password, remember_me ("1"/"0") e
  # return_to (hidden só quando vem). Com email:, o foco vai para a senha; sem ele, para o e-mail.
  # O envio é pelo Turbo: o botão trava e diz "Entrando…" (data-turbo-submits-with), sem JS do produto. A resposta de
  # erro precisa vir com status 422 (o Turbo só troca a página com 4xx/5xx) e o sucesso com redirect 303.
  # O slot google pode trazer, além do botão, o que o modo GIS pede (o formulário oculto do credential e o callback):
  # fica antes do formulário, fora dele. signup_url: nil tira a linha de criar conta; forgot_url: nil tira o link.
  # Textos: componentes_ui.login.* (pt/en/es); os rótulos podem ser trocados por labels: { email:, password:,
  # remember:, forgot:, submit:, submitting:, no_account:, signup:, or_email: }.
  class LoginFormComponent < BaseComponent
    include ComponentesUi::FormHelpers

    renders_one :google

    TEXTS = { email: "E-mail", password: "Senha", remember: "Lembrar-me", forgot: "Esqueci minha senha", submit: "Entrar",
              submitting: "Entrando…", no_account: "Não tem conta?", signup: "Criar conta grátis", or_email: "ou com e-mail",
              email_placeholder: "seu@email.com", password_placeholder: "••••••••" }.freeze

    attr_reader :url, :forgot_url, :signup_url, :email, :return_to

    def initialize(url:, forgot_url: nil, signup_url: nil, email: nil, return_to: nil, remember: false, labels: {}, **rest)
      super(**rest)
      @url, @forgot_url, @signup_url = url, forgot_url, signup_url
      @email, @return_to, @remember = email.presence, return_to.presence, remember ? true : false
      @labels = labels.to_h.transform_keys(&:to_sym)
    end

    def remember? = @remember

    def text(key) = @labels[key] || ss_t("login.#{key}", default: TEXTS.fetch(key))
  end
end
