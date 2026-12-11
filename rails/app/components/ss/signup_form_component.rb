module Ss
  # Formulário de criar conta do web (v1.53.0, minhasuite/issues#186): o par do Ss::LoginFormComponent, igual no
  # meu-financeiro, no minhas-vendas e no meu-gestor. Vai dentro do Ss::AuthLayoutComponent (título e avisos são do
  # layout).
  #
  #   render(Ss::SignupFormComponent.new(url: signup_path, login_url: login_path, terms_url: terms_path,
  #                                      privacy_url: privacy_path, company: true,
  #                                      values: params.permit(:name, :email, :company_name))) do |c|
  #     c.with_google { render "google", text: "signup_with", divider: false } if ENV["GOOGLE_CLIENT_ID"].present?
  #   end
  #
  # Ordem: o slot google (com o divisor "ou com e-mail" embaixo, só quando o slot vem), Seu nome, E-mail, Senha (ajuda
  # "Mínimo 8 caracteres", minlength, new-password; o "mostrar senha" faz o papel da confirmação), o bloco da empresa,
  # "Criar conta" em largura inteira ("Criando…" pelo data-turbo-submits-with), "Já tem conta? Entrar" e, por último, o
  # Ss::TermsNoticeComponent ("Ao criar a conta, você concorda com os Termos de uso e a Política de privacidade.").
  #
  # Bloco da empresa:
  # - company: true põe "Nome da empresa" (company_name, opcional, autocomplete organization);
  # - invite: true põe "Tem um código de convite?" (with_invite: nao/sim) com o ss-reveal: "nao" mostra o Nome da
  #   empresa e "sim" mostra "Código do convite" (invite_code, maxlength 24). invite_checked: true abre no "Sim".
  #
  # model:/scope:/id: vão para o ss_form_with, para o produto manter os nomes de parâmetro dele (model: @user →
  # user[name]; model: @signup, scope: "" → name; sem model → name). Com model, os campos leem dele (e o erro sai
  # embaixo do campo); values: { name:, email:, company_name:, invite_code:, password: } força o valor (sem model, é
  # o que volta no erro; a senha só volta se vier em values). O foco vai ao 1º campo com erro do model (na ordem da
  # tela); sem erro, ao nome. password_min: (padrão 8) muda o minlength e a ajuda.
  # Textos: componentes_ui.signup.* (pt/en/es); troque por labels: { name:, email:, password:, password_help:, company:,
  # company_placeholder:, has_invite:, invite_no:, invite_yes:, invite_code:, invite_placeholder:, invite_help:, submit:,
  # submitting:, have_account:, login:, or_email:, terms: } (terms usa %{terms} e %{privacy}).
  class SignupFormComponent < BaseComponent
    include ComponentesUi::FormHelpers

    renders_one :google

    TEXTS = { name: "Seu nome", email: "E-mail", email_placeholder: "seu@email.com", password: "Senha",
              password_help: "Mínimo %{count} caracteres", company: "Nome da empresa",
              company_placeholder: "Ex.: Mercado Bom Preço", has_invite: "Tem um código de convite?",
              invite_no: "Não, vou criar a minha empresa", invite_yes: "Sim", invite_code: "Código do convite",
              invite_placeholder: "Ex.: K7MP4XQ2RD",
              invite_help: "Quem gerencia a equipe manda o código. Com ele você entra direto na empresa.",
              submit: "Criar conta", submitting: "Criando…", have_account: "Já tem conta?", login: "Entrar",
              or_email: "ou com e-mail",
              terms: "Ao criar a conta, você concorda com os %{terms} e a %{privacy}." }.freeze
    FIELDS = %i[name email password company_name invite_code].freeze

    attr_reader :url, :login_url, :terms_url, :privacy_url, :model, :password_min

    def initialize(url:, login_url:, terms_url:, privacy_url:, model: nil, scope: nil, id: nil, company: false,
                   invite: false, invite_checked: false, password_min: 8, values: {}, labels: {}, **rest)
      super(**rest)
      @url, @login_url, @terms_url, @privacy_url = url, login_url, terms_url, privacy_url
      @model, @scope, @form_id = model, scope, id
      @company, @invite, @invite_checked = company ? true : false, invite ? true : false, invite_checked ? true : false
      @password_min = password_min.to_i
      @values = values.to_h.transform_keys(&:to_sym)
      @labels = labels.to_h.transform_keys(&:to_sym)
    end

    def company? = @company || @invite
    def invite? = @invite
    def invite_checked? = @invite_checked

    # O que vai ao ss_form_with: scope: "" (sem escopo com model) precisa passar mesmo vazio.
    def form_options
      opts = { url:, class: "ss-signup-form" }
      opts[:model] = model if model
      opts[:scope] = @scope unless @scope.nil?
      opts[:id] = @form_id if @form_id
      opts
    end

    # value: só quando o produto mandou (com model, value: nil apagaria o que o model tem).
    def value_for(key) = @values.key?(key) ? { value: @values[key] } : {}

    def errors_on?(key) = model.respond_to?(:errors) && model.errors[key].any?

    def focus
      @focus ||= FIELDS.find { |f| errors_on?(f) } || :name
    end

    def autofocus?(key) = focus == key

    def invite_help = (text(:invite_help) unless errors_on?(:invite_code))

    def text(key) = @labels[key] || ss_t("signup.#{key}", default: TEXTS.fetch(key))

    def password_help = text(:password_help).gsub("%{count}", password_min.to_s)
  end
end
