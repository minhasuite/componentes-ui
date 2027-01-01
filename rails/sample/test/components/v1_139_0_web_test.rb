require "test_helper"
require_relative "../support/trava_espacamento"

# v1.139.0 · o cartão da guia/boleto a pagar (minhasuite/meu-contador#3): Ss::BoletoCardComponent, par do SsBoletoCard.
# Valor com os centavos menores, vencimento, composição com total, a linha digitável em blocos com o copiar (só os
# dígitos), o selo por estado (pago e expirado sem copiar), as ações do produto e os textos pt/en/es.
class V11390WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  TAILWIND = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  # DAS do MEI de R$ 80,90 (48 dígitos de arrecadação, DV conferido; o mesmo do catálogo e do teste do Flutter).
  DAS = "858700000006809003282028601201234560789012345675".freeze
  BANCO = "34191.09008 00012.345674 89012.345677 1 16560000012345".freeze

  test "versão 1.139.0; seção no README acima da v1.138.0, linha em Versões, paridade, doc, catálogo e CSS" do
    assert_equal "1.139.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.139.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.139.0: o cartão da guia/boleto a pagar"
    assert_includes readme, "- `v1.139.0` ("
    assert_includes readme, "minhasuite/meu-contador#3"
    assert_includes readme, "ref: v1.139.0"
    refute_includes readme, "ref: v1.138.0"
    assert_operator readme.index("## v1.139.0"), :<, readme.index("## v1.138.0")
    assert_includes REPO.join("paridade.yml").read, 'SsBoletoCard: "Ss::BoletoCardComponent"'
    assert_includes REPO.join("docs/v19/paridade_web.md").read, "`Ss::BoletoCardComponent(line:"
    cat = REPO.join("rails/catalogo/index.html").read[/<section data-comp="ss-boleto-card".*?\n<\/section>/m]
    assert cat, "seção ss-boleto-card no catálogo"
    %w[das-em-aberto vencido pago expirado boleto-bancario].each { |e| assert_includes cat, %(data-estado="#{e}") }
    assert_includes TAILWIND.join("engine.css").read, '@import "./v11390_boleto_card_web.css";'
  end

  test "o DAS de exemplo é uma linha de arrecadação válida de 48 dígitos" do
    b = ComponentesUi::Br.boleto(DAS)
    assert b.valid?, b.errors.inspect
    assert_equal :collection, b.kind
    assert_equal 8090, b.amount_cents
  end

  test "em aberto: título, selo de aviso, valor com centavos menores, vencimento, a linha em blocos e o copiar" do
    render_inline(Ss::BoletoCardComponent.new(line: DAS, amount_cents: 8090, due_on: Date.new(2026, 2, 20),
                                              title: "DAS de janeiro/2026", subtitle: "MEI", status: :open, css: "mt-4"))
    assert_selector "article.ss-card.ss-boleto-card.mt-4[data-state='open']"
    assert_selector ".ss-boleto-card-title", text: "DAS de janeiro/2026"
    assert_selector ".ss-boleto-card-sub", text: "MEI"
    assert_selector ".ss-badge.ss-badge-warn.ss-badge-dot", text: "Em aberto"
    assert_selector ".ss-boleto-card-amount .ss-sr", text: "Valor a pagar:"
    assert_selector ".ss-boleto-card-amount .ss-amount small", text: ",90"
    assert_selector ".ss-boleto-card-due", text: "Vencimento 20/02/2026"
    assert_selector ".ss-boleto-card-line > span", count: 4
    assert_selector ".ss-boleto-card-line > span", text: "85870000000-6"
    assert_selector ".ss-boleto-card-label", text: "Linha digitável"
    assert_selector %([data-controller="ss-copy"][data-ss-copy-text-value="#{DAS}"][data-ss-copy-done-value="Copiado"])
    assert_selector "button.ss-btn-primary.ss-boleto-card-copy[data-action='ss-copy#copy'][aria-live='polite'][aria-describedby]",
                    text: "Copiar código"
    id = page.find("button.ss-boleto-card-copy")["aria-describedby"]
    assert_selector "p.ss-boleto-card-line##{id}"
    assert_selector ".ss-boleto-card-hint", text: "No app do banco, escolha pagar boleto e cole o código."
  end

  test "boleto bancário com pontuação: copia os 47 dígitos; sem status, sem selo e com o título padrão" do
    render_inline(Ss::BoletoCardComponent.new(line: BANCO, amount_cents: 12_345))
    assert_selector "article.ss-boleto-card[data-state='none']"
    assert_no_selector ".ss-badge"
    assert_selector ".ss-boleto-card-title", text: "Boleto"
    assert_selector %([data-ss-copy-text-value="#{ComponentesUi::Br.digits(BANCO)}"])
    assert_equal 47, ComponentesUi::Br.digits(BANCO).length
  end

  test "código de barras de 44 vira a linha de 48" do
    barcode = "85870000000809003282026012012345678901234567"
    assert_equal DAS, ComponentesUi::Br.boleto_line_from_barcode(barcode)
    render_inline(Ss::BoletoCardComponent.new(line: barcode))
    assert_selector %([data-ss-copy-text-value="#{DAS}"])
  end

  test "pago: selo de sucesso, o valor fica, a linha e o copiar saem" do
    render_inline(Ss::BoletoCardComponent.new(line: DAS, amount_cents: 8090, status: :paid))
    assert_selector "[data-state='paid'] .ss-badge.ss-badge-success", text: "Pago"
    assert_selector ".ss-boleto-card-amount .ss-amount"
    assert_no_selector "[data-controller='ss-copy']"
    assert_no_selector ".ss-boleto-card-copy"
    assert_no_selector ".ss-boleto-card-line"
    assert_selector ".ss-boleto-card-hint", text: "Já está pago. Não precisa fazer mais nada."
  end

  test "vencido é perigo e copia; expirado é neutro e sem copiar; status_label troca o texto; status em texto" do
    render_inline(Ss::BoletoCardComponent.new(line: DAS, status: "overdue"))
    assert_selector ".ss-badge.ss-badge-danger", text: "Vencido"
    assert_selector ".ss-boleto-card-copy"
    render_inline(Ss::BoletoCardComponent.new(line: DAS, status: :expired, status_label: "Fora do prazo"))
    assert_selector ".ss-badge.ss-badge-muted", text: "Fora do prazo"
    assert_no_selector ".ss-boleto-card-copy"
    assert_selector ".ss-boleto-card-hint", text: "Passou do prazo para pagar este código. Gere outro."
    render_inline(Ss::BoletoCardComponent.new(line: DAS, status: :qualquer))
    assert_no_selector ".ss-badge"
  end

  test "composição: as linhas e o total em destaque; sem valor, sem total; total_label e due_label" do
    rows = [{ label: "Principal", amount_cents: 7590 }, { label: "Multa", amount_cents: 300 }, { "label" => "Juros", "amount_cents" => 200 }]
    render_inline(Ss::BoletoCardComponent.new(line: DAS, amount_cents: 8090, rows:, due_label: "Pagar até 20/02/2026",
                                              due_on: Date.new(2026, 2, 20)))
    assert_selector ".ss-boleto-card-rows > div", count: 4
    assert_selector ".ss-boleto-card-rows > div:first-child dt", text: "Principal"
    assert_selector ".ss-boleto-card-rows > div:first-child dd.num", text: "75,90"
    assert_selector ".ss-boleto-card-rows > div:nth-child(3) dt", text: "Juros"
    assert_selector ".ss-boleto-card-rows > .is-total dt", text: "Total"
    assert_selector ".ss-boleto-card-rows > .is-total dd", text: "80,90"
    assert_selector ".ss-boleto-card-due", text: "Pagar até 20/02/2026"
    refute_includes page.native.to_html, "Vencimento"

    render_inline(Ss::BoletoCardComponent.new(line: DAS, amount_cents: 8090, rows:, total_label: "Total com encargos"))
    assert_selector ".is-total dt", text: "Total com encargos"
    render_inline(Ss::BoletoCardComponent.new(line: DAS, rows:))
    assert_selector ".ss-boleto-card-rows > div", count: 3
    assert_no_selector ".is-total"
    assert_no_selector ".ss-boleto-card-amount"
  end

  test "ações do produto no pé; hint: false e \"\" tiram a dica; hint: próprio" do
    render_inline(Ss::BoletoCardComponent.new(line: DAS, hint: false)) do |c|
      c.with_action { '<a class="ss-btn ss-btn-ghost" href="/das/1">Ver detalhes</a>'.html_safe }
      c.with_action { '<a class="ss-btn ss-btn-ghost" href="/das/1/nova">Gerar outra guia</a>'.html_safe }
    end
    assert_selector ".ss-boleto-card-actions a.ss-btn", count: 2
    assert_selector ".ss-boleto-card-actions a[href='/das/1']", text: "Ver detalhes"
    assert_no_selector ".ss-boleto-card-hint"
    render_inline(Ss::BoletoCardComponent.new(line: DAS, hint: ""))
    assert_no_selector ".ss-boleto-card-hint"
    assert_no_selector ".ss-boleto-card-actions"
    render_inline(Ss::BoletoCardComponent.new(line: DAS, hint: "Pague até o dia 20 para não ter multa."))
    assert_selector ".ss-boleto-card-hint", text: "Pague até o dia 20 para não ter multa."
  end

  test "en e es: selo, copiar, vencimento e dica do idioma" do
    I18n.with_locale(:en) do
      render_inline(Ss::BoletoCardComponent.new(line: DAS, amount_cents: 8090, due_on: Date.new(2026, 2, 20), status: :overdue))
      assert_selector ".ss-badge", text: "Overdue"
      assert_selector ".ss-boleto-card-copy", text: "Copy code"
      assert_selector %([data-ss-copy-done-value="Copied"])
      assert_selector ".ss-boleto-card-due", text: "Due "
      assert_selector ".ss-boleto-card-label", text: "Boleto number"
    end
    I18n.with_locale(:es) do
      render_inline(Ss::BoletoCardComponent.new(line: DAS, status: :paid))
      assert_selector ".ss-badge", text: "Pagado"
      assert_selector ".ss-boleto-card-hint", text: "Ya está pagado. No hace falta nada más."
    end
  end

  test "textos iguais aos do SsBrStrings do Flutter" do
    dart = REPO.join("flutter/lib/src/v1120/strings.dart").read
    { "boleto_card_copy" => "boletoCardCopy", "boleto_card_copied" => "boletoCardCopied", "boleto_card_due" => "boletoCardDue",
      "boleto_card_hint" => "boletoCardHint", "boleto_card_paid_hint" => "boletoCardPaidHint",
      "boleto_card_expired_hint" => "boletoCardExpiredHint", "boleto_card_amount" => "boletoCardAmount" }.each do |k, d|
      { "pt-BR": "this.#{d} = '", en: "#{d}: '", es: "#{d}: '" }.each do |loc, prefix|
        text = I18n.t("componentes_ui.br.#{k}", locale: loc)
        assert_includes dart, "#{prefix}#{text}'", "#{loc} #{k}"
      end
    end
  end

  test "CSS só com tokens: sem cor literal, fonte pela escala e espaço na escala" do
    css = TAILWIND.join("v11390_boleto_card_web.css").read.gsub(%r{/\*.*?\*/}m, "")
    refute_match(/#[0-9a-f]{3,8}\b|rgba?\(/i, css)
    css.scan(/font-size:\s*([^;]+);/).flatten.each { |v| assert_match(/\Avar\(--ss-text-/, v) }
    erros = TravaEspacamento.conferir_texto(css, "v11390_boleto_card_web.css")
    assert_empty erros, erros.map(&:to_s).join("\n")
  end

  test "tabela: selectable_if deixa a caixa só nas linhas que podem entrar no lote" do
    rows = [{ id: 1, mes: "Janeiro", pago: true }, { id: 2, mes: "Fevereiro", pago: false }, { id: 3, mes: "Março", pago: false }]
    render_inline(Ss::DataTableComponent.new(rows:, id: "das", caption: "x", selectable: true, bulk_url: "/das/confirmar",
                                             selectable_if: ->(r) { !r[:pago] }, params: {})) do |t|
      t.column(:mes, "Competência")
      t.bulk_actions { "<button>Gerar</button>".html_safe }
    end
    assert_selector "tbody td.ss-dt-check", count: 3
    assert_selector "tbody input[type=checkbox][name='ids[]']", count: 2
    assert_no_selector "tbody input[type=checkbox][value='1']"
    assert_selector "tbody input[type=checkbox][value='2'][aria-label='Selecionar Fevereiro']"
    render_inline(Ss::DataTableComponent.new(rows:, id: "t", caption: "x", selectable: true, bulk_url: "/l", params: {})) { |t| t.column(:mes, "M") }
    assert_selector "tbody input[type=checkbox]", count: 3
  end
end
