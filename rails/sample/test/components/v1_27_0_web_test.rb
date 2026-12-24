require "test_helper"

# v1.27.0 · Ss::NotificationListComponent (o miolo do sino web) com botões por item: items: [{ actions: [{ label:, href:,
# method: (:post), params:, variant: (:outline) }] }]. Até 3 botões pequenos dentro do <li>, depois da linha e fora do
# form/link dela. Sem actions: o HTML é o de antes. Origem: minhasuite/issues#128 (avaliar alerta da IA pelo sino).
class V1270WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = REPO.join("rails/app/assets/tailwind/componentes_ui")
  ITEMS = [
    { title: "Portão aberto", text: "Há 10 min", time: "há 2 min", href: "/avisos/1/lido", method: :patch, unread: true, icon: "bell", tone: :danger },
    { title: "Resumo", text: "3 automações", href: "/avisos/2", icon: "calendar", tone: :accent },
    { title: "Sem link", time: "ontem" }
  ].freeze
  # HTML da v1.26.0 para ITEMS (sem os comentários de anotação do ViewComponent).
  ANTES = <<~HTML.strip
    <turbo-frame id="ss-bell-list" target="_top"><ul class="ss-bell-list"><li><form class="contents" method="post" action="/avisos/1/lido"><input type="hidden" name="_method" value="patch" /><button class="ss-btn-bare ss-bell-item is-unread" type="submit"><span class="ss-icon-tile is-danger"><svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" class="ss-icon is-free" data-icon="bell" aria-hidden="true" focusable="false"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M15 17h5l-1.405-1.405A2.032 2.032 0 0118 14.158V11a6.002 6.002 0 00-4-5.659V5a2 2 0 10-4 0v.341C7.67 6.165 6 8.388 6 11v3.159c0 .538-.214 1.055-.595 1.436L4 17h5m6 0v1a3 3 0 11-6 0v-1m6 0H9"/></svg></span><span class="ss-bell-text"><span class="ss-bell-title">Portão aberto</span><span class="ss-bell-note">Há 10 min</span><span class="ss-bell-time">há 2 min</span></span><span class="ss-bell-dot"><span class="ss-sr">não lido</span></span></button></form></li><li><a class="ss-bell-item" href="/avisos/2"><span class="ss-icon-tile is-accent"><svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" class="ss-icon is-free" data-icon="calendar" aria-hidden="true" focusable="false"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M8 7V3m8 4V3m-9 8h10M5 21h14a2 2 0 002-2V7a2 2 0 00-2-2H5a2 2 0 00-2 2v12a2 2 0 002 2z"/></svg></span><span class="ss-bell-text"><span class="ss-bell-title">Resumo</span><span class="ss-bell-note">3 automações</span></span></a></li><li><div class="ss-bell-item"><span class="ss-bell-text"><span class="ss-bell-title">Sem link</span><span class="ss-bell-time">ontem</span></span></div></li></ul></turbo-frame>
  HTML

  def lista(items) = render_inline(Ss::NotificationListComponent.new(frame_id: "ss-bell-list", items: items))
  def html(items) = Ss::NotificationListComponent.new(frame_id: "ss-bell-list", items: items).then { render_inline(_1); rendered_content }
                                                     .to_s.gsub(/<!-- (BEGIN|END) [^>]*-->/, "")

  test "versão 1.27.0, seção no README, catálogo, CSS, vitrine e paridade" do
    assert_equal "1.115.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.27.0: botões no item da lista do sino"
    assert_includes readme, "- `v1.27.0` ("
    assert_includes REPO.join("rails/catalogo/index.html").read, 'data-estado="v1270-sino-acoes"'
    assert_includes REPO.join("rails/sample/app/views/vitrine/pecas_v025.html.erb").read, "actions:"
    assert_includes REPO.join("paridade.yml").read, "v1.27.0"
    assert_includes CSS.join("engine.css").read, '@import "./v1270_sino_acoes_web.css";'
    css = CSS.join("v1270_sino_acoes_web.css").read
    refute_match(/:\s*#[0-9a-f]{3,8}\b|rgb\(|hsl\(/i, css, "só tokens, nada de cor fixa")
  end

  test "item com actions: botões pequenos com POST e params escondidos, dentro do li e fora do form da linha" do
    lista([ITEMS[0].merge(actions: [
      { label: "Correto", href: "/alertas/7/avaliar", params: { veredito: "correto" }, variant: :primary },
      { label: "Falso alarme", href: "/alertas/7/avaliar", params: { veredito: "falso" } }
    ])])
    li = page.find("li.has-actions")
    assert li.has_xpath?("./form/button[contains(@class, 'ss-bell-item')]", text: "Portão aberto")
    grupo = li.find(:xpath, "./div[contains(@class, 'ss-bell-actions')]")
    assert_equal "group", grupo[:role]
    assert_includes grupo[:class].split, "has-icon"
    assert_equal "Ações: Portão aberto", grupo["aria-label"]
    forms = grupo.all("form")
    assert_equal 2, forms.size
    forms.each do |f|
      assert_equal "/alertas/7/avaliar", f[:action]
      assert_equal "post", f[:method]
      refute f.has_css?("input[name='_method']", visible: :all)
    end
    assert forms[0].has_css?("button.ss-btn.ss-btn-primary.ss-btn-sm", text: "Correto")
    assert forms[0].has_css?("input[type='hidden'][name='veredito'][value='correto']", visible: :all)
    assert forms[1].has_css?("button.ss-btn.ss-btn-outline.ss-btn-sm", text: "Falso alarme")
    assert forms[1].has_css?("input[type='hidden'][name='veredito'][value='falso']", visible: :all)
    assert_no_selector "form form", visible: :all
    assert_no_selector ".ss-bell-item .ss-bell-actions, .ss-bell-item form", visible: :all
  end

  test "method: :get vira link, :patch vai no _method; sem ícone não há recuo; no máximo 3 botões" do
    lista([{ title: "Sem ícone", href: "/a", actions: [
      { label: "Ver", href: "/v", method: :get },
      { label: "Arquivar", href: "/arq", method: :patch },
      { label: "Três", href: "/3" },
      { label: "Quatro", href: "/4" }
    ] }])
    grupo = page.find(".ss-bell-actions")
    refute grupo[:class].include?("has-icon")
    assert grupo.has_css?("a.ss-btn.ss-btn-outline.ss-btn-sm[href='/v']", text: "Ver")
    assert grupo.has_css?("form[action='/arq'] input[name='_method'][value='patch']", visible: :all)
    assert grupo.has_css?("form[action='/3']")
    refute grupo.has_css?("form[action='/4']")
    refute page.find("li > a.ss-bell-item[href='/a']").has_css?(".ss-btn")
  end

  test "sem actions: (ou lista vazia) o HTML é o da v1.26.0" do
    assert_equal ANTES, html(ITEMS)
    assert_equal ANTES, html(ITEMS.map { _1.merge(actions: []) })
    assert_no_selector ".ss-bell-actions", visible: :all
    assert_no_selector "li.has-actions", visible: :all
  end

  test "texto do grupo nas 3 línguas" do
    { "pt-BR": "Ações: X", en: "Actions: X", es: "Acciones: X" }.each do |loc, esperado|
      assert_equal esperado, I18n.t("componentes_ui.bell.actions", title: "X", locale: loc)
    end
  end
end
