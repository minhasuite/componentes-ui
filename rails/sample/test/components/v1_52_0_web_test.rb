require "test_helper"

# v1.52.0 · foco no erro do servidor (ss-validate) e asterisco pelo required: (FormBuilder), opt-in.
# Origem: minhasuite/issues#196 (formulários do minhas-vendas e do meu-gestor que perdiam o digitado).
class V1520WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  JS = REPO.join("rails/app/javascript/componentes_ui/controllers/ss_validate_controller.js")

  class Loja
    include ActiveModel::Model
    include ActiveModel::Attributes
    def self.model_name = ActiveModel::Name.new(self, nil, "Loja")
    attribute :nome, :string
    attribute :cidade, :string
    validates :nome, presence: true
  end

  test "versão 1.109.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.109.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.52.0: foco no erro do servidor e asterisco pelo required:"
    assert_includes readme, "- `v1.52.0` ("
    assert_includes REPO.join("paridade.yml").read, "v1.52.0"
    catalogo = REPO.join("rails/catalogo/index.html").read
    assert_includes catalogo, %(data-estado="required-sem-model")
    assert_includes catalogo, %(data-estado="erro-servidor")
  end

  def html(**opts, &block)
    Capybara.string(vc_test_controller.view_context.ss_form_with(**opts, &block))
  end

  test "ss_form_with url: com required: true mostra o * e a mensagem do vazio; sem required, nada" do
    page = html(url: "/conectar", scope: :conexao) do |f|
      f.ss_url_field(:url, label: "Endereço", required: true) + f.ss_password_field(:chave, label: "Chave") +
        f.ss_text_field(:apelido, label: "Apelido", required: false)
    end
    assert page.has_selector?("label[for=conexao_url] abbr.ss-req", text: "*")
    assert page.has_selector?("input#conexao_url[required][aria-describedby=conexao_url_error]")
    assert page.has_selector?("small#conexao_url_error", text: "Preencha este campo.")
    refute page.has_selector?("label[for=conexao_chave] abbr.ss-req")
    refute page.has_selector?("label[for=conexao_apelido] abbr.ss-req")
  end

  test "required: false tira o * do campo que o model valida; o erro do servidor continua aparecendo" do
    loja = Loja.new(nome: "")
    loja.valid?
    page = html(model: loja, url: "/lojas") { |f| f.ss_text_field(:nome, label: "Nome", required: false) }
    refute page.has_selector?("label[for=loja_nome] abbr.ss-req")
    assert page.has_selector?(".ss-field.is-invalid input#loja_nome[aria-invalid=true]")
    assert page.has_selector?("small#loja_nome_error", text: "Não pode ficar em branco")
  end

  test "JS: foco no 1º erro do servidor só sem foco e só no 1º form, tocados e details aberto" do
    js = JS.read
    assert_includes js, %(const SERVER_INVALID = ".ss-field.is-invalid, [aria-invalid=true]")
    assert_includes js, "this.serverErrors()"
    assert_includes js, "active !== document.body"
    assert_includes js, "if (first?.form !== this.element) return"
    assert_includes js, "[...this.element.elements].filter" # inclui o campo de fora ligado por form=
    assert_includes js, "bad.forEach((f) => { this.touched.add(f); this.server.add(f) })"
    assert_includes js, %(f.scrollIntoView?.({ block: "center" }))
    assert_includes js, "if (!e.isTrusted) return" # a máscara que formata ao conectar não apaga o erro do servidor
    assert_includes js, "requestAnimationFrame(() => setTimeout(rolar, 0))" # depois do scroll ao topo do Turbo
  end

  test "comportamento no navegador (Playwright) quando há o pacote" do
    node = ENV.fetch("PATH", "").split(":").map { File.join(_1, "node") }.find { File.executable?(_1) }
    skip "sem node no PATH: rode rails/sample/test/js/ss_validate_check.mjs à mão (comando no arquivo)" unless node
    found = system(node, "-e", "import('playwright').then(() => process.exit(0), () => process.exit(1))", out: File::NULL, err: File::NULL)
    skip "sem o pacote playwright: rode rails/sample/test/js/ss_validate_check.mjs à mão (comando no arquivo)" unless found
    out = IO.popen([node, Rails.root.join("test/js/ss_validate_check.mjs").to_s], err: %i[child out], &:read)
    assert $?.success?, out
  end
end
