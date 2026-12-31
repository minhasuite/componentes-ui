require "test_helper"

# v1.136.0 · a linha de avisos no web (minhasuite/meu-gestor#257, ui-design 4b): Ss::AttentionLineComponent, par do
# SsAttentionLine. Sem item nada; um item de link vira a linha com o link; dois ou mais viram o botão que abre a lista
# num Ss::DialogComponent; uma cor só, a do tom mais grave, pelo token; textos pt/en/es.
class V11360WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui/v11360_attention_line_web.css").read

  test "versão 1.136.0; seção no README, linha em Versões, paridade, doc e catálogo" do
    assert_equal "1.137.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.137.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.136.0: a linha de avisos no web"
    assert_includes readme, "- `v1.136.0` ("
    assert_includes readme, "minhasuite/meu-gestor#257"
    assert_includes readme, "ref: v1.137.0"
    assert_operator readme.index("## v1.136.0"), :<, readme.index("## v1.135.0")
    paridade = REPO.join("paridade.yml").read
    assert_includes paridade, 'SsAttentionLine: "Ss::AttentionLineComponent"'
    refute_match(/^  SsAttentionLine: "a linha/, paridade)
    assert_includes REPO.join("docs/v19/paridade_web.md").read, "`Ss::AttentionLineComponent(items:"
    cat = REPO.join("rails/catalogo/index.html").read[/<section data-comp="ss-attention".*?\n<\/section>/m]
    assert cat, "seção ss-attention no catálogo"
    %w[um-aviso varios lista].each { |e| assert_includes cat, %(data-estado="#{e}") }
    assert_includes Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui/engine.css").read,
                    '@import "./v11360_attention_line_web.css";'
  end

  test "sem item não renderiza nada" do
    render_inline(Ss::AttentionLineComponent.new(items: []))
    assert_no_selector ".ss-attention"
    render_inline(Ss::AttentionLineComponent.new(items: [{ title: "" }]))
    assert_no_selector ".ss-attention"
  end

  test "um item de link: a linha é o título com o link, sem diálogo" do
    render_inline(Ss::AttentionLineComponent.new(items: [{ title: "1 mudança de preço deu errado", tone: :warning, href: "/alertas" }], css: "mt-4"))
    assert_selector 'a.ss-attention.mt-4[href="/alertas"][data-tone="warn"] .ss-attention-text', text: "1 mudança de preço deu errado"
    assert_no_selector "dialog"
    assert_no_selector "button.ss-attention"
  end

  test "dois ou mais: botão com rótulo que abre a lista no diálogo, no tom mais grave" do
    items = [{ title: "2 provas para conferir", subtitle: "fotos da amostra", tone: :accent, icon: "camera", href: "/provas" },
             { title: "1 mudança de preço deu errado", tone: :warn, href: "/precos",
               actions: [{ label: "Voltar o preço", href: "/precos/voltar", method: :post, primary: true }] },
             { title: "3 alertas urgentes", tone: :danger, href: "/alertas" }]
    render_inline(Ss::AttentionLineComponent.new(id: "avisos", items:, footer: [{ label: "Ver todos os alertas", href: "/alertas" }]))
    assert_selector 'button.ss-attention[type="button"][data-tone="danger"][data-ss-dialog-open="avisos"][aria-haspopup="dialog"]' \
                    '[aria-label="3 coisas pedem atenção. Abre a lista de avisos"]', text: "3 coisas pedem atenção"
    assert_selector 'dialog#avisos[data-controller~="ss-dialog"]', visible: :all
    assert_selector "dialog#avisos .ss-attention-item", count: 3, visible: :all
    assert_selector 'dialog#avisos a.ss-attention-item-link[href="/provas"] .ss-attention-sub', text: "fotos da amostra", visible: :all
    assert_selector 'dialog#avisos .ss-attention-tile[data-tone="accent"]', visible: :all
    assert_selector 'dialog#avisos .ss-attention-actions form[action="/precos/voltar"] button', text: "Voltar o preço", visible: :all
    assert_selector 'dialog#avisos .ss-attention-footer a.ss-link[href="/alertas"]', text: "Ver todos os alertas", visible: :all
  end

  test "um item com ações também vira o botão; empate fica com o primeiro" do
    render_inline(Ss::AttentionLineComponent.new(items: [{ title: "Parece o pagamento de Rebeca", tone: :success,
                                                           actions: [{ label: "Marcar", href: "/x" }] }]))
    assert_selector 'button.ss-attention[data-tone="success"]', text: "Parece o pagamento de Rebeca"
    assert_equal :warn, Ss::AttentionLineComponent.tone_of([{ tone: :info }, { tone: :warn }, { tone: :success }])
    assert_equal :accent, Ss::AttentionLineComponent.tone_of([{ tone: :accent }, { tone: :info }])
    assert_equal :info, Ss::AttentionLineComponent.tone_of([{ tone: :roxo }])
  end

  test "textos em en e es" do
    items = [{ title: "a", href: "/a" }, { title: "b", href: "/b" }]
    I18n.with_locale(:en) do
      render_inline(Ss::AttentionLineComponent.new(items:))
      assert_selector "button.ss-attention", text: "2 things need attention"
      assert_selector "dialog", text: "Needs attention", visible: :all
    end
    I18n.with_locale(:es) do
      render_inline(Ss::AttentionLineComponent.new(items:))
      assert_selector "button.ss-attention", text: "2 cosas requieren atención"
    end
  end

  test "CSS: cor pelos tokens, 2 linhas com reticências e alvo de 44 px" do
    %w[--danger --warn --success --accent].each { |t| assert_includes CSS, "var(#{t})" }
    refute_match(/#[0-9a-f]{3,8}\b/i, CSS.gsub(%r{/\*.*?\*/}m, ""))
    assert_includes CSS, "-webkit-line-clamp: 2"
    assert_includes CSS, "min-height: 2.75rem"
    assert_includes CSS, "font-size: var(--ss-text-body)"
    assert_includes CSS, ".ss-kpi-card-foot small { font-size: inherit; }" # a dica do KPI não cai abaixo de 12
  end

  test "celular: valor do KPI no degrau de título e a primeira linha do cartão abre espaço para a seleção" do
    dados = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui/v09_dados.css").read
    celular = dados[/@media \(max-width: 639px\) \{\n    \.ss-kpis \{.*?\n  \}/m]
    assert celular, "bloco de celular da faixa de KPIs"
    assert_includes celular, ".ss-kpi-value, .ss-kpi-value .ss-amount { font-size: var(--ss-text-title); }"
    assert_includes dados, ".ss-dt:where(:not(.is-scroll)) .ss-table td.ss-dt-check + td { padding-right: 3rem; }"
  end
end
