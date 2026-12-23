require "test_helper"

# v1.37.0 · f.ss_money_field (dinheiro no FormBuilder, par do SsMoneyField) e o número decimal à direita no
# f.ss_number_field. Origem: minhasuite/issues#193 (campo de dinheiro único na suíte).
class V1370WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")

  class Conta
    include ActiveModel::Model
    include ActiveModel::Attributes
    include ActiveModel::Validations
    def self.model_name = ActiveModel::Name.new(self, nil, "Conta")
    def self.human_attribute_name(attr, *) = { "saldo" => "Saldo", "limite_cents" => "Limite", "meta" => "Meta" }.fetch(attr.to_s, attr.to_s)
    attribute :saldo, :decimal
    attribute :limite_cents, :integer
    attribute :meta, :decimal
    validates :saldo, presence: true
  end

  def form(model, &block)
    view = vc_test_controller.view_context
    Capybara.string(view.ss_form_with(model:, url: "/contas", &block))
  end

  test "versão 1.112.2; seção no README, linha em Versões, catálogo, vitrine e paridade" do
    assert_equal "1.112.2", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.37.0: dinheiro no formulário (f.ss_money_field)"
    assert_includes readme, "- `v1.37.0` ("
    assert_includes REPO.join("paridade.yml").read, "v1.37.0"
    assert_includes REPO.join("rails/catalogo/index.html").read, "v1.37.0: f.ss_money_field"
    assert_includes REPO.join("rails/sample/app/views/vitrine/formularios_dinheiro.html.erb").read, "f.ss_money_field"
    assert_includes CSS.join("engine.css").read, '@import "./v1370_dinheiro_web.css";'
  end

  test "coluna decimal (padrão): o hidden manda 1234.56 com o name; o visível mostra R$ 1.234,56, sem name, à direita" do
    f = form(Conta.new(saldo: BigDecimal("1234.56"))) { |b| b.ss_money_field(:saldo) }
    box = f.find(".ss-field.ss-money-input.is-sized[data-controller='ss-money'][data-ss-money-unit-value='decimal']")
    assert_equal "false", box["data-ss-money-signed-value"]
    assert_equal "BRL", box["data-ss-money-currency-value"]
    hidden = f.find("input[type=hidden][name='conta[saldo]']", visible: :all)
    assert_equal "1234.56", hidden.value
    assert_equal "hidden", hidden["data-ss-money-target"]
    input = f.find("input#conta_saldo.ss-input.ss-money[type=text][inputmode=numeric]")
    assert_nil input["name"]
    assert_equal "R$ 1.234,56", input.value
    assert_equal "input", input["data-ss-money-target"]
    assert_includes input["data-action"], "input->ss-money#format"
    assert f.has_css?("label[for='conta_saldo']", text: "Saldo")
    assert f.has_css?(".ss-money-box .ss-money-view .ss-amount small", text: ",56")
  end

  test "coluna em centavos (cents: true): o hidden manda 123456; valor do model com sinal quando signed" do
    f = form(Conta.new(limite_cents: 123_456)) { |b| b.ss_money_field(:limite_cents, cents: true) }
    assert_equal "123456", f.find("input[type=hidden][name='conta[limite_cents]']", visible: :all).value
    assert f.has_css?("[data-ss-money-unit-value='cents']")
    f = form(Conta.new(saldo: BigDecimal("-12.5"))) { |b| b.ss_money_field(:saldo, signed: true) }
    assert_equal "-12.50", f.find("input[type=hidden][name='conta[saldo]']", visible: :all).value
    assert_equal "-R$ 12,50", f.find("input#conta_saldo").value
    assert f.has_css?("[data-ss-money-signed-value='true']")
  end

  test "vazio: nil gera hidden vazio (não 0) e o visível vazio com o R$ 0,00 de dica" do
    f = form(Conta.new) { |b| b.ss_money_field(:meta) }
    assert_equal "", f.find("input[type=hidden][name='conta[meta]']", visible: :all).value
    input = f.find("input#conta_meta")
    assert_equal "", input.value.to_s
    assert_equal "R$ 0,00", input["placeholder"]
    assert_no_selector_in f, ".ss-money-view .ss-amount"
  end

  test "zero: o model com 0 mostra R$ 0,00 e manda 0.00; o controller trata digitar 0 como zero (zero-value)" do
    f = form(Conta.new(saldo: BigDecimal("0"))) { |b| b.ss_money_field(:saldo) }
    assert_equal "0.00", f.find("input[type=hidden][name='conta[saldo]']", visible: :all).value
    assert_equal "R$ 0,00", f.find("input#conta_saldo").value
    assert f.has_css?(".ss-money-input[data-ss-money-zero-value='true']")
  end

  test "value: sobrepõe o model (form sem model) e id: muda o alvo do rótulo" do
    view = vc_test_controller.view_context
    f = Capybara.string(view.ss_form_with(url: "/pagar", scope: :pagamento) { |b| b.ss_money_field(:valor, value: "80.5", id: "pg", label: "Valor pago", max: BigDecimal("80.5")) })
    assert_equal "80.50", f.find("input[type=hidden][name='pagamento[valor]']", visible: :all).value
    assert f.has_css?("label[for='pg']", text: "Valor pago")
    assert f.has_css?("input#pg[value='R$ 80,50']")
    box = f.find(".ss-money-input")
    assert_equal "80.5", box["data-ss-money-max-value"]
    assert_equal "O valor máximo é %{value}", box["data-ss-money-max-text-value"]
    assert_nil box["data-ss-money-min-value"]
  end

  test "erro do model: .is-invalid, a mensagem embaixo e aria-invalid/aria-describedby no input visível" do
    conta = Conta.new
    conta.validate
    f = form(conta) { |b| b.ss_money_field(:saldo, help: "Quanto tem hoje") }
    assert f.has_css?(".ss-field.ss-money-input.is-invalid")
    assert f.has_css?(".ss-field-error#conta_saldo_error", text: /Can.t be blank|não pode ficar em branco/i)
    input = f.find("input#conta_saldo")
    assert_equal "true", input["aria-invalid"]
    assert_equal "conta_saldo_help conta_saldo_error", input["aria-describedby"]
  end

  test "obrigatório: validates presence gera o * e o required no visível; required: false tira o required" do
    f = form(Conta.new) { |b| b.ss_money_field(:saldo) + b.ss_money_field(:meta) }
    assert f.has_css?("label[for='conta_saldo'] abbr.ss-req", text: "*")
    assert f.has_css?("input#conta_saldo[required]")
    assert f.has_css?("label[for='conta_meta']", text: "Meta")
    assert_no_selector_in f, "label[for='conta_meta'] abbr.ss-req"
    assert_no_selector_in f, "input#conta_meta[required]"
    f = form(Conta.new) { |b| b.ss_money_field(:saldo, required: false, hide_label: true, wrapper_class: "ss-span") }
    assert_no_selector_in f, "input#conta_saldo[required]"
    assert f.has_css?(".ss-field.ss-span label.ss-sr[for='conta_saldo']")
  end

  test "expression: e data: vão ao controller e ao input visível" do
    f = form(Conta.new) { |b| b.ss_money_field(:meta, expression: true, data: { foo: "1", action: "change->x#y" }) }
    assert f.has_css?(".ss-money-input.is-expression[data-ss-money-expression-value='true']")
    input = f.find("input#conta_meta[inputmode=decimal][data-foo='1']")
    assert_includes input["data-action"], "change->x#y"
    assert_includes input["data-action"], "blur->ss-money#settle"
    assert_includes input["aria-describedby"], "conta_meta-result"
    assert f.has_css?("small.ss-money-result#conta_meta-result")
  end

  test "ss_number_field: step decimal ou any alinha à direita sozinho; inteiro, sem step ou align: :start não" do
    f = form(Conta.new) do |b|
      b.ss_number_field(:meta, step: 0.01, id: "a") + b.ss_number_field(:meta, step: "0.001", id: "b") +
        b.ss_number_field(:meta, step: "any", id: "c") + b.ss_number_field(:meta, step: 0.5, id: "d") +
        b.ss_number_field(:meta, step: 1, id: "e") + b.ss_number_field(:meta, id: "f") +
        b.ss_number_field(:meta, step: 0.01, align: :start, id: "g") + b.ss_number_field(:meta, step: "1.0", id: "h")
    end
    %w[a b c d].each { |id| assert f.has_css?("input##{id}.ss-input.ss-input-end"), "#{id} à direita" }
    %w[e f g h].each { |id| assert f.has_css?("input##{id}.ss-input:not(.ss-input-end)"), "#{id} sem alinhamento" }
  end

  test "CSS: o campo do FormBuilder com largura pelo valor" do
    assert_match(/\.ss-money-input\.is-sized \.ss-money-box \{[^}]*max-width: 14rem/, CSS.join("v1370_dinheiro_web.css").read)
  end

  test "JS: modo decimal do ss-money (node)" do
    node = ENV.fetch("PATH", "").split(File::PATH_SEPARATOR).map { |d| File.join(d, "node") }.find { |p| File.executable?(p) }
    skip "sem node no PATH: rode rails/sample/test/js/ss_money_check.mjs à mão" unless node
    out = IO.popen([node, Rails.root.join("test/js/ss_money_check.mjs").to_s], err: %i[child out], &:read)
    assert $?.success?, out
    assert_includes out, "ss-money: 0 erros"
  end

  private

  def assert_no_selector_in(node, css)
    assert node.has_no_css?(css), "não devia ter #{css}"
  end
end
