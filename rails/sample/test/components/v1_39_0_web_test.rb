require "test_helper"

# v1.39.0 · aviso de alteração não salva nos cadastros: ss_form_with(dirty: true) (ss-dirty no próprio <form>, sem a
# barra), o form que voltou com erro nasce sujo, o Cancelar do Ss::FormActionsComponent descarta sem perguntar e o
# Ss::DialogComponent pergunta antes de fechar com o form sujo. Origem: minhasuite/issues#197.
class V1390WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")

  class Conta
    include ActiveModel::Model
    include ActiveModel::Attributes
    def self.model_name = ActiveModel::Name.new(self, nil, "Conta")
    attribute :nome, :string
    validates :nome, presence: true
  end

  def form(**opts)
    view = vc_test_controller.view_context
    Nokogiri::HTML.fragment(view.ss_form_with(url: "/contas", scope: :conta, **opts) { |f| f.ss_text_field(:nome) }).at("form")
  end

  test "versão 1.109.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.109.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.39.0: aviso de alteração não salva nos cadastros e no modal"
    assert_includes readme, "- `v1.39.0` ("
    assert_includes REPO.join("paridade.yml").read, "v1.39.0"
    catalogo = REPO.join("rails/catalogo/index.html").read
    assert_includes catalogo, 'data-estado="form-sujo"'
    assert_includes catalogo, "ss_form_with(dirty: true)"
  end

  test "dirty: padrão desligado" do
    f = form
    assert_equal "ss-validate", f["data-controller"]
    assert_nil f["data-ss-dirty-message-value"]
    f = form(validate: :native)
    assert_nil f["data-controller"]
  end

  test "dirty: true liga o ss-dirty no form, com a mensagem do idioma, sem a barra" do
    f = form(dirty: true)
    assert_equal "ss-validate ss-dirty", f["data-controller"]
    assert_equal "Há alterações não salvas. Sair mesmo assim?", f["data-ss-dirty-message-value"]
    assert_nil f["data-ss-dirty-start-value"]
    assert_nil f.at(".ss-sticky-bar")
    I18n.with_locale(:en) { assert_equal "You have unsaved changes. Leave anyway?", form(dirty: true)["data-ss-dirty-message-value"] }
  end

  test "dirty: true junta com o controller do produto, também com validate: :native" do
    f = form(dirty: true, data: { controller: "transaction-form trx-assist" })
    assert_equal "transaction-form trx-assist ss-validate ss-dirty", f["data-controller"]
    f = form(dirty: true, validate: :native, html: { data: { controller: "pedido", foo: "1" } })
    assert_equal "pedido ss-dirty", f["data-controller"]
    assert_equal "1", f["data-foo"]
    assert_nil f["data-ss-validate-required-value"]
  end

  test "form que voltou com erro (422) nasce sujo; sem erro, não" do
    conta = Conta.new
    view = vc_test_controller.view_context
    assert conta.invalid?
    html = view.ss_form_with(model: conta, url: "/contas", dirty: true) { |f| f.ss_text_field(:nome) }
    assert_equal "true", Nokogiri::HTML.fragment(html).at("form")["data-ss-dirty-start-value"]
    html = view.ss_form_with(model: [:web, conta], url: "/contas", dirty: true) { |f| f.ss_text_field(:nome) }
    assert_equal "true", Nokogiri::HTML.fragment(html).at("form")["data-ss-dirty-start-value"]
    html = view.ss_form_with(model: Conta.new(nome: "Carteira"), url: "/contas", dirty: true) { |f| f.ss_text_field(:nome) }
    assert_nil Nokogiri::HTML.fragment(html).at("form")["data-ss-dirty-start-value"]
    html = view.ss_form_with(model: conta, url: "/contas") { |f| f.ss_text_field(:nome) }
    assert_nil Nokogiri::HTML.fragment(html).at("form")["data-ss-dirty-start-value"]
  end

  test "Cancelar do FormActionsComponent marcado para descartar, no modal e na página" do
    render_inline Ss::FormActionsComponent.new
    assert_selector "button[data-ss-dialog-dismiss][data-ss-dirty-discard]", text: "Cancelar"
    render_inline Ss::FormActionsComponent.new(dialog: false, cancel_href: "/contas")
    assert_selector "a[href='/contas'][data-ss-dirty-discard]", text: "Cancelar"
    render_inline Ss::FormActionsComponent.new(dialog: false)
    assert_selector "button[data-ss-dirty-discard]:not([data-ss-dialog-dismiss])", text: "Cancelar"
  end

  test "DialogComponent leva os textos da pergunta de descartar pelo idioma" do
    render_inline Ss::DialogComponent.new(id: "d", title: "Nova conta", global: true)
    assert_selector "dialog[data-ss-dialog-discard-title-value='Descartar alterações?']" \
                    "[data-ss-dialog-discard-message-value='Há alterações não salvas. Descartar?']" \
                    "[data-ss-dialog-discard-ok-value='Descartar']", visible: :all
  end

  test "JS: sujo calculado na hora, snapshot depois dos scripts, start, descartar e a pergunta do diálogo" do
    dirty = JS.join("ss_dirty_controller.js").read
    assert_includes dirty, "requestAnimationFrame"
    assert_includes dirty, "start: { type: Boolean"
    assert_includes dirty, "[data-ss-dirty-discard]"
    assert_includes dirty, "this.form.ssDirty = this.api"
    dialog = JS.join("ss_dialog_controller.js").read
    assert_includes dialog, %(tone: "warn")
    assert_includes dialog, "window.confirm(msg)"
    assert_includes dialog, %(e.key !== "Escape")
  end

  test "vitrine: modal com formulário dirty: true" do
    vitrine = REPO.join("rails/sample/app/views/vitrine/retorno_dialogo.html.erb").read
    assert_includes vitrine, "dirty: true"
    assert_includes vitrine, "Ss::FormActionsComponent"
  end

  test "comportamento no navegador (Playwright + Stimulus) quando há os pacotes" do
    node = ENV.fetch("PATH", "").split(":").map { File.join(_1, "node") }.find { File.executable?(_1) }
    skip "sem node no PATH: rode rails/sample/test/js/ss_dirty_dialog_check.mjs à mão (comando no arquivo)" unless node
    found = system(node, "-e", "Promise.all([import('playwright'), import('@hotwired/stimulus')]).then(() => process.exit(0), () => process.exit(1))",
                   out: File::NULL, err: File::NULL)
    skip "sem os pacotes playwright e @hotwired/stimulus: rode rails/sample/test/js/ss_dirty_dialog_check.mjs à mão" unless found
    out = IO.popen([node, Rails.root.join("test/js/ss_dirty_dialog_check.mjs").to_s], err: %i[child out], &:read)
    assert $?.success?, out
  end
end
