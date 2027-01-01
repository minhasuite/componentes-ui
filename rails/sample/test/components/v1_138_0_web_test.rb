require "test_helper"

# v1.138.0 · o que o web do Meu Financeiro pediu na hierarquia da seção 4b (minhasuite/meu-financeiro#219): id:/data:
# no item e aria:/submitting:/confirm nas ações do Ss::AttentionLineComponent, o contraste do herói e dois ajustes de
# celular (valor do KPI no degrau de título e a seleção do cartão sem cobrir a data).
class V11380WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  TAILWIND = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")

  test "versão 1.138.0; seção no README acima da v1.137.0 e linha em Versões" do
    assert_equal "1.139.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.139.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.138.0: a linha de avisos com id e data no item"
    assert_includes readme, "- `v1.138.0` (31/12/2026): "
    assert_includes readme, "minhasuite/meu-financeiro#219"
    assert_includes readme, "ref: v1.139.0"
    refute_includes readme, "ref: v1.137.0"
    assert_operator readme.index("## v1.138.0"), :<, readme.index("## v1.137.0")
  end

  test "item com id: e data: no <li>; ação com aria:, submitting: e confirm:" do
    items = [{ title: "Padaria: −R$ 12,00", tone: :info, id: "sugestao_7", data: { testid: "bank-suggestion" },
               actions: [{ label: "Lançar", href: "/sugestoes/7/aceitar", method: :post, primary: true,
                           submitting: "Lançando…", aria: { label: "Lançar Padaria" } }] },
             { title: "Gasto fora do padrão", tone: :warn, href: "/l/1",
               actions: [{ label: "Dispensar", href: "/alertas/1", method: :patch, confirm: "Dispensar o alerta?" }] }]
    render_inline(Ss::AttentionLineComponent.new(id: "avisos", items:))
    assert_selector 'dialog#avisos li.ss-attention-item#sugestao_7[data-testid="bank-suggestion"]', visible: :all
    assert_selector 'li#sugestao_7 form[action="/sugestoes/7/aceitar"] button[aria-label="Lançar Padaria"]', visible: :all
    assert_includes page.native.to_html, "Lançando…"
    assert_includes page.native.to_html, "Dispensar o alerta?"
  end

  test "drawer: true abre a lista num Ss::DrawerComponent com alturas no celular" do
    items = [{ title: "a", href: "/a" }, { title: "b", tone: :warn, actions: [{ label: "Dispensar", href: "/b", method: :patch }] }]
    render_inline(Ss::AttentionLineComponent.new(id: "avisos", items:, footer: [{ label: "Ver todas", href: "/t" }], drawer: true))
    assert_selector 'button.ss-attention[data-ss-drawer-open="avisos"][aria-controls="avisos"]'
    assert_no_selector "button.ss-attention[data-ss-dialog-open]"
    assert_selector "dialog#avisos.ss-drawer.has-detents.ss-attention-dialog[data-ss-drawer-detents-value]", visible: :all
    assert_selector "dialog#avisos .ss-drawer-handle", visible: :all
    assert_selector "dialog#avisos ul.ss-attention-list li.ss-attention-item", count: 2, visible: :all
    assert_selector "dialog#avisos .ss-attention-footer a[href='/t']", visible: :all
    assert_no_selector "dialog.ss-dialog", visible: :all
  end

  test "sem drawer: continua o diálogo da v1.136.0" do
    render_inline(Ss::AttentionLineComponent.new(id: "avisos", items: [{ title: "a", href: "/a" }, { title: "b", href: "/b" }]))
    assert_selector 'button.ss-attention[data-ss-dialog-open="avisos"]'
    assert_no_selector "dialog.ss-drawer", visible: :all
  end

  test "item sem id:/data: continua como antes" do
    render_inline(Ss::AttentionLineComponent.new(items: [{ title: "a", href: "/a" }, { title: "b", href: "/b" }]))
    assert_selector "li.ss-attention-item:not([id])", count: 2, visible: :all
  end

  test "contraste do herói: rótulo a 92% e o vidro do herói como véu escuro, só dentro do herói" do
    engine = TAILWIND.join("engine.css").read
    assert_includes engine, ".ss-hero .ss-kicker { color: rgba(255, 255, 255, .92); }"
    refute_includes engine, ".ss-hero .ss-kicker { color: rgba(255, 255, 255, .8); }"
    assert_includes engine, ".ss-hero .ss-glass { background: rgba(15, 10, 40, .22); border-color: rgba(255, 255, 255, .16); }"
    assert_includes engine, ".ss-glass { background: rgba(255, 255, 255, .12);"
    assert_operator engine.index(".ss-hero .ss-glass {"), :>, engine.index(".ss-glass { background")
  end

  test "celular: valor do KPI no degrau de título e a primeira linha do cartão abre espaço para a seleção" do
    dados = TAILWIND.join("v09_dados.css").read
    celular = dados[/@media \(max-width: 639px\) \{\n    \.ss-kpis \{.*?\n  \}/m]
    assert celular, "bloco de celular da faixa de KPIs"
    assert_includes celular, ".ss-kpi-value, .ss-kpi-value .ss-amount { font-size: var(--ss-text-title); }"
    assert_includes dados, ".ss-dt:where(:not(.is-scroll)) .ss-table td.ss-dt-check + td { padding-right: 3rem; }"
  end
end
