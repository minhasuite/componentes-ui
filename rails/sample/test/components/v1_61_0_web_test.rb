require "test_helper"

# v1.61.0 · a caixa da IA (Ss::AiInboxComponent) e o cartão de aprovação (Ss::ApprovalCardComponent), pares do
# SsAiInbox e do SsApprovalCard. Origem: minhasuite/issues#265.
class V1610WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  LOCALES = Pathname(ComponentesUi::Engine.root).join("config/locales")
  AGORA = Time.zone.local(2026, 12, 13, 10)

  ITENS = [
    { id: 1, kind: :action, title: "Pedido de compra de laticínios", summary: "Laticínios Serra Azul, 3 itens, R$ 1.837,20",
      at: AGORA - 20.minutes, unread: true, href: "/caixa/1", status: "Expira em 3 h", status_tone: :warn },
    { id: 2, kind: :suggestion, title: "Repor o estoque de café", summary: "As vendas de café sobem no Natal.", at: AGORA - 2.hours, unread: true, href: "/caixa/2" },
    { id: 3, kind: :report, title: "Fechamento da semana", summary: "Vendas, margem e perdas.", at: AGORA - 1.day, href: "/caixa/3" },
    { id: 4, kind: "action", title: "Ajuste de preço do pão", at_text: "segunda", href: "/caixa/4", status: "Aprovado", status_tone: :success }
  ].freeze

  def caixa(**opts) = Ss::AiInboxComponent.new(items: ITENS, now: AGORA, filter_href: ->(slug) { "/caixa?tipo=#{slug}" }, **opts)

  def cartao(**opts)
    Ss::ApprovalCardComponent.new(id: "ap", ai: true, assistant: "Assistente", summary: "Criar pedido de compra: Laticínios Serra Azul, 3 itens, R$ 1.837,20",
                                  details: [["Fornecedor", "Laticínios Serra Azul"], ["Total", "R$ 1.837,20"]], reason: "O queijo acaba em 2 dias.",
                                  now: AGORA, approve_url: "/aprovar", reject_url: "/recusar", **opts)
  end

  test "versão 1.113.0; seção no README, linha em Versões, catálogo, paridade e CSS" do
    assert_equal "1.113.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.61.0: caixa da IA e cartão de aprovação"
    assert_includes readme, "- `v1.61.0` ("
    paridade = REPO.join("paridade.yml").read
    assert_includes paridade, 'SsAiInbox: "Ss::AiInboxComponent"'
    assert_includes paridade, 'SsApprovalCard: "Ss::ApprovalCardComponent"'
    catalogo = REPO.join("rails/catalogo/index.html").read
    %w[ss-ai-inbox ss-ai-inbox-badge ss-approval-card].each { |c| assert_includes catalogo, %(data-comp="#{c}") }
    %w[pendente humano enviando expirado expirado-sem-acao aprovado recusado vazio vazio-filtro acoes zero].each do |e|
      assert_includes catalogo, %(data-estado="#{e}")
    end
    assert_includes CSS.join("engine.css").read, '@import "./v1610_agent_web.css";'
  end

  test "textos nos três idiomas, com as mesmas chaves" do
    chaves = %w[pt-BR en es].map do |l|
      YAML.load_file(LOCALES.join("componentes_ui.#{l}.yml")).dig(l, "componentes_ui", "agent").keys.sort
    end
    assert_equal chaves[0], chaves[1]
    assert_equal chaves[0], chaves[2]
    assert_includes chaves[0], "approved_by"
  end

  test "caixa: filtro por tipo em links, com a contagem de cada um" do
    render_inline(caixa)
    assert_selector ".ss-ai-inbox .ss-seg.is-scroll[aria-label='Tipo'] a", count: 4
    assert_selector ".ss-seg a[href='/caixa?tipo=todos'][aria-current='true']", text: "Todos 4"
    assert_selector ".ss-seg a[href='/caixa?tipo=acoes']", text: "Ações 2"
    assert_selector ".ss-seg a[href='/caixa?tipo=sugestoes']", text: "Sugestões 1"
    assert_selector ".ss-seg a[href='/caixa?tipo=relatorios']", text: "Relatórios 1"
    assert_selector ".ss-seg a .ss-ai-inbox-count", text: "2"
    assert_selector ".ss-ai-inbox-list > li", count: 4

    render_inline(caixa(filter: "acoes"))
    assert_selector ".ss-seg a[href='/caixa?tipo=acoes'][aria-current='true']"
    assert_selector ".ss-ai-inbox-list > li", count: 2
    assert_selector ".ss-ai-inbox-list > li[data-kind='action']", count: 2
    assert_no_text "Fechamento da semana"

    render_inline(caixa(filter: :report))
    assert_selector ".ss-ai-inbox-list > li", count: 1, text: "Fechamento da semana"
  end

  test "caixa: cada item com o tipo em texto, título, resumo, data e o selo; href do produto" do
    render_inline(caixa)
    item = page.find("li#ss-ai-inbox-1")
    assert item.has_css?("a.ss-item[href='/caixa/1'] .ss-item-icon")
    assert item.has_css?(".ss-item-sub", text: "Ação preparada · Laticínios Serra Azul, 3 itens, R$ 1.837,20")
    assert item.has_css?(".ss-item-value time[datetime]", text: "há 20\u00A0min")
    assert item.has_css?(".ss-badge.ss-badge-warn", text: "Expira em 3 h")
    assert_selector "li#ss-ai-inbox-3 .ss-item-value", text: "ontem"
    assert_selector "li#ss-ai-inbox-4 .ss-item-value", text: "segunda"
    assert_selector "li#ss-ai-inbox-4 .ss-item-sub", text: "Ação preparada"
  end

  test "caixa: o novo tem a marca visível e 'Novo' antes do título no leitor de tela; o lido não" do
    render_inline(caixa)
    assert_selector "li.is-unread", count: 2
    assert_selector "li#ss-ai-inbox-1.is-unread .ss-item-main strong .ss-sr", text: "Novo."
    assert_selector "li#ss-ai-inbox-1 .ss-ai-inbox-new[aria-hidden='true']", text: "Novo"
    refute_selector "li#ss-ai-inbox-3.is-unread"
    refute_selector "li#ss-ai-inbox-3 .ss-sr"
    assert_equal 2, Ss::AiInboxComponent.unread(ITENS)
  end

  test "caixa: vazio geral (com o nome do assistente) × vazio do filtro (com Ver todos)" do
    render_inline(Ss::AiInboxComponent.new(items: [], assistant: "Eva"))
    assert_selector ".ss-empty-state h3", text: "Nada por aqui ainda"
    assert_text "relatórios de Eva"
    refute_selector ".ss-seg"

    render_inline(Ss::AiInboxComponent.new(items: ITENS.first(2), filter: :report))
    assert_selector ".ss-empty-state h3", text: "Nenhum relatório"
    assert_selector ".ss-empty-state a[href='?tipo=todos']", text: "Ver todos"
    assert_selector ".ss-seg"
    assert_no_text "Nada por aqui ainda"
    render_inline(Ss::AiInboxComponent.new(items: ITENS.last(1), filter: :suggestion))
    assert_selector ".ss-empty-state h3", text: "Nenhuma sugestão"
    render_inline(Ss::AiInboxComponent.new(items: ITENS[1..2], filter: :action))
    assert_selector ".ss-empty-state h3", text: "Nenhuma ação preparada"
  end

  test "caixa: o filtro aceita símbolo, slug e nada" do
    assert_equal :action, Ss::AiInboxComponent.filter_key("acoes")
    assert_equal :action, Ss::AiInboxComponent.filter_key("ações")
    assert_equal :report, Ss::AiInboxComponent.filter_key(:report)
    assert_equal :all, Ss::AiInboxComponent.filter_key(nil)
    assert_equal :all, Ss::AiInboxComponent.filter_key("qualquer")
  end

  test "caixa em inglês e espanhol" do
    I18n.with_locale(:en) { render_inline(caixa) }
    assert_selector ".ss-seg a", text: "Actions 2"
    assert_selector ".ss-item-sub", text: "Prepared action"
    I18n.with_locale(:es) { render_inline(caixa) }
    assert_selector ".ss-seg a", text: "Informes 1"
  end

  test "badge do menu: o badge: do item 'Caixa' no Ss::AppShellComponent, que some com 0" do
    nav = ->(n) { [{ title: "Principal", items: [{ label: "Caixa", href: "/caixa", icon: "inbox", badge: n }] }] }
    render_inline(Ss::AppShellComponent.new(brand: "Produto", nav: nav.call(Ss::AiInboxComponent.unread(ITENS)))) { "conteúdo" }
    assert_selector "a[href='/caixa'] .ss-nav-badge", text: "2", visible: :all
    render_inline(Ss::AppShellComponent.new(brand: "Produto", nav: nav.call(0))) { "conteúdo" }
    assert_selector "a[href='/caixa']", text: "Caixa", visible: :all
    refute_selector "a[href='/caixa'] .ss-nav-badge", visible: :all
  end

  test "cartão pendente: o que muda, os detalhes, o porquê, 'Vale até' e Aprovar/Editar/Recusar" do
    render_inline(cartao(expires_at: Time.zone.local(2026, 12, 15, 14), edit_href: "/editar", review_dialog: "previa"))
    assert_selector "article#ap.ss-approval.ss-card.is-pending[aria-labelledby='ap-t'][data-controller='ss-chat-action']"
    assert_selector ".ss-approval-head .ss-ai-badge", text: "Assistente"
    assert_selector ".ss-approval-head .ss-badge", text: "Pendente"
    assert_selector "h3#ap-t.ss-approval-summary", text: "Criar pedido de compra: Laticínios Serra Azul, 3 itens, R$ 1.837,20"
    assert_selector ".ss-approval-details dt", text: "Fornecedor"
    assert_selector ".ss-approval-details dd", text: "R$ 1.837,20"
    assert_selector ".ss-approval-reason .ss-approval-label", text: "Por quê"
    assert_selector ".ss-approval-validity:not(.is-near)", text: "Vale até 15/12 às 14h"
    assert_selector ".ss-approval-validity .ss-approval-num", text: "15/12"
    assert_selector "button.ss-approval-review[data-ss-dialog-open='previa']", text: "Ver alterações"
    assert_selector "form.ss-approval-form[action='/recusar'][method='post'] button.ss-btn-ghost", text: "Recusar"
    assert_selector "a.ss-btn.ss-btn-ghost[href='/editar']", text: "Editar"
    assert_selector "form.ss-approval-form[action='/aprovar'] button.ss-btn-primary[data-turbo-submits-with='Aprovando…']", text: "Aprovar"
    assert_selector "form.ss-approval-form[data-action='submit->ss-chat-action#busy']", count: 2
    refute_selector ".ss-btn-danger"
  end

  test "cartão: validade com fuso sai no Time.zone; faltando menos de 24 h, 'Expira em'" do
    utc = Time.zone.local(2026, 12, 15, 14).utc
    render_inline(cartao(expires_at: utc))
    assert_selector ".ss-approval-validity", text: "Vale até 15/12 às 14h"
    render_inline(cartao(expires_at: AGORA + 3.hours + 20.minutes))
    assert_selector ".ss-approval-validity.is-near", text: "Expira em 3\u00A0h"
    render_inline(cartao(expires_at: AGORA + 25.minutes))
    assert_selector ".ss-approval-validity.is-near", text: "Expira em 25\u00A0min"
  end

  test "cartão: Editar some sem edit_href; humano sem o selo de IA" do
    render_inline(Ss::ApprovalCardComponent.new(summary: "Desconto de 18% no pedido 4.512", kicker: "Alçada", approve_url: "/a", reject_url: "/r", now: AGORA))
    assert_no_text "Editar"
    refute_selector ".ss-ai-badge"
    assert_selector ".ss-approval-kicker", text: "Alçada"
    assert_selector "button", text: "Aprovar"
  end

  test "cartão expirado: sem Aprovar/Editar/Recusar, 'Expirou em' e Preparar de novo só com a URL" do
    render_inline(cartao(expires_at: AGORA - 2.hours, edit_href: "/e", prepare_again_url: "/de-novo"))
    assert_selector "article.is-expired .ss-badge", text: "Expirado"
    assert_no_text "Aprovar"
    assert_no_text "Recusar"
    assert_no_text "Editar"
    assert_selector ".ss-approval-result[role='status']", text: "Expirou em 13/12 às 8h"
    assert_selector "form[action='/de-novo'] button", text: "Preparar de novo"
    render_inline(cartao(state: :expired, expires_at: AGORA - 1.day))
    assert_no_text "Preparar de novo"
  end

  test "cartão executado: 'Aprovado por <nome> em <data>', sem botões" do
    render_inline(cartao(state: :approved, decided_by: "Ana Souza", decided_at: Time.zone.local(2026, 12, 13, 9, 30)))
    assert_selector "article.is-approved .ss-badge.ss-badge-success", text: "Aprovado"
    assert_selector ".ss-approval-result", text: "Aprovado por Ana Souza em 13/12 às 9h30"
    assert_selector ".ss-approval-result strong", text: "Ana Souza"
    refute_selector "button"
  end

  test "cartão recusado: 'Recusado por <nome> em <data>', sem botões" do
    render_inline(cartao(state: :rejected, decided_by: "Bruno Lima", decided_at: Time.zone.local(2026, 12, 13, 9)))
    assert_selector "article.is-rejected .ss-badge", text: "Recusado"
    assert_selector ".ss-approval-result", text: "Recusado por Bruno Lima em 13/12 às 9h"
    refute_selector "button"
  end

  test "cartão enviando: Aprovar carregando e Editar/Recusar travados" do
    render_inline(cartao(state: :sending, expires_at: AGORA + 3.hours, edit_href: "/e", review_dialog: "previa"))
    assert_selector "article.is-sending[aria-busy='true'] .ss-badge", text: "Enviando"
    assert_selector "button.ss-btn-primary[disabled][aria-busy='true']"
    assert_no_selector "button.ss-btn-primary .ss-spinner"
    assert_selector "button.ss-btn-primary", text: "Aprovando…"
    assert_selector "button.ss-btn-ghost[disabled]", text: "Recusar"
    assert_selector "button.ss-approval-review[disabled]"
    assert_selector "span.ss-btn.is-disabled[aria-disabled='true']", text: "Editar"
    refute_selector "a[href='/e']"
  end

  test "cartão em inglês" do
    I18n.with_locale(:en) { render_inline(cartao(expires_at: AGORA + 3.hours, edit_href: "/e")) }
    assert_selector ".ss-approval-validity", text: "Expires in 3\u00A0h"
    assert_selector "button", text: "Approve"
    assert_selector "button", text: "Decline"
  end

  test "CSS: só tokens, DM Mono nos números e o Editar travado no envio" do
    css = CSS.join("v1610_agent_web.css").read
    refute_match(/#[0-9a-fA-F]{3,8}\b/, css.gsub(%r{/\*.*?\*/}m, ""))
    assert_includes css, "var(--font-mono)"
    assert_includes css, '.ss-approval[aria-busy="true"] .ss-approval-actions a.ss-btn'
  end
end
