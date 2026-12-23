require "test_helper"

# v1.110.0 · o arrastar com ações na central de notificações (minhasuite/issues#373): Ss::NotificationCenterComponent(swipe:
# true) põe as ações do aviso na faixa do gesto da v1.85.0 (.ss-row-actions.is-swipe + Stimulus ss-row-swipe): Lida (só não
# lido), Silenciar (só com mute:, .ss-row-swipe-only; com options:, o balão) e Arquivar na borda; nas arquivadas, o
# Desarquivar. Sem swipe:, o HTML é o de antes. O comportamento no navegador roda pelo
# rails/sample/test/js/ss_ncenter_swipe_check.mjs, sobre o HTML deste componente (fixtures/ncenter_swipe.html, que o
# teste abaixo confere e regrava com ATUALIZAR_FIXTURE=1).
class V11100WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  TW = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  FIXTURE = Pathname(__dir__).join("../js/fixtures/ncenter_swipe.html")
  AT = Time.utc(2026, 12, 23, 14, 0)

  def itens(mute: :options)
    m = case mute
        when :options then { label: "Silenciar a origem", options: [1, 8].map { |h| { label: "Por #{h} h", href: "/n/1/silenciar?horas=#{h}" } } }
        when :href then { href: "/n/1/silenciar" }
        end
    [
      { id: 1, title: "Porta da frente aberta", text: "Entrada", at: AT, unread: true, href: "/n/1/ler", method: :patch,
        read_href: "/n/1/lida", archive_href: "/n/1/arquivar", archive_method: :post, unarchive_href: "/n/1/desarquivar", mute: m },
      { id: 2, title: "Lâmpada da sala ligada", at: AT, unread: false, href: "/n/2/ler", method: :patch,
        archive_href: "/n/2/arquivar", unarchive_href: "/n/2/desarquivar" }
    ]
  end

  def central(swipe: nil, archived: false, mute: :options)
    args = swipe.nil? ? {} : { swipe: }
    render_inline(Ss::NotificationCenterComponent.new(id: "nc", items: itens(mute:), now: AT, archive_undo: true, archived:,
                                                      archived_url: "/n?arquivadas=1", inbox_url: "/n", **args))
  end

  test "versão 1.113.0; seção no README, linha em Versões, paridade, catálogo e CSS importado" do
    assert_equal "1.113.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.113.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.110.0: o arrastar com ações na central de notificações"
    assert_includes readme, "- `v1.110.0` ("
    assert_includes readme, "ref: v1.113.0"
    assert_operator readme.index("## v1.110.0"), :<, readme.index("## v1.109.0")
    assert_includes REPO.join("paridade.yml").read, "v1.110.0: sem par novo"
    cat = REPO.join("rails/catalogo/index.html").read
    assert_includes cat, 'data-estado="v11100-central-fechada"'
    assert_includes cat, 'data-estado="v11100-central-aberta"'
    assert_includes TW.join("engine.css").read, %(@import "./v11100_ncenter_swipe_web.css";)
    assert_includes REPO.join("rails/sample/app/views/vitrine/pecas_v19_produto.html.erb").read, 'id: "vit-avisos-swipe", now: agora, swipe: true'
  end

  test "sem swipe: o HTML é o mesmo de antes (caixa de entrada e arquivadas)" do
    [false, true].each do |arq|
      sem = central(archived: arq).to_html
      assert_equal sem, central(swipe: false, archived: arq).to_html
      refute_includes sem, "is-swipe"
      refute_includes sem, "ss-row-swipe"
    end
    # O Silenciar de baixo do aviso segue o menu de sempre.
    assert_selector "li .ss-ncenter-extra details.ss-ncenter-mute"
  end

  test "swipe: true: Lida, Silenciar (balão) e Arquivar, nessa ordem, na faixa do gesto" do
    html = central(swipe: true).to_html
    doc = Nokogiri::HTML.fragment(html)
    faixa = doc.at_css("li#nc-item-1 > div.ss-ncenter-actions.ss-row-actions.is-swipe[data-controller='ss-row-swipe']")
    assert faixa
    filhos = faixa.element_children
    assert_equal 3, filhos.size
    assert_equal "/n/1/lida", filhos[0]["action"]
    assert_equal "Lida", filhos[0].at_css("button[aria-label='Marcar como lida'] span.ss-row-swipe-label[aria-hidden=true]").text
    assert_includes filhos[1]["class"], "ss-row-swipe-only"
    trig = filhos[1].at_css(".ss-popover-host > button.ss-icon-btn[popovertarget='nc-mute-1'][aria-label='Silenciar a origem']")
    assert trig
    assert_equal "Silenciar a origem", trig.at_css("span.ss-row-swipe-label").text
    opcoes = filhos[1].css("#nc-mute-1[popover] .ss-ncenter-mute-list form").map { _1["action"] }
    assert_equal ["/n/1/silenciar?horas=1", "/n/1/silenciar?horas=8"], opcoes
    assert_equal "/n/1/arquivar", filhos[2]["action"]
    assert filhos[2].at_css("button[aria-label=Arquivar] span.ss-row-swipe-label")
    # O arquivar continua com o desfazer do ss-undoable.
    assert_equal "ss-undoable", doc.at_css("li#nc-item-1")["data-controller"]
    assert_equal UNDO_KEYS.sort, (UNDO_KEYS & filhos[2].keys).sort
    # O Silenciar de baixo do aviso fica onde está.
    assert doc.at_css("li#nc-item-1 .ss-ncenter-extra details.ss-ncenter-mute")
    # Aviso lido e sem mute: só o Arquivar.
    faixa2 = doc.at_css("li#nc-item-2 > div.ss-ncenter-actions.is-swipe")
    assert_equal ["/n/2/arquivar"], faixa2.element_children.map { _1["action"] }
  end

  test "swipe: true: tirando o gesto (controller, classes, rótulos e o Silenciar do gesto), o HTML é o de antes" do
    com = Nokogiri::HTML.fragment(central(swipe: true).to_html)
    com.css(".ss-row-swipe-only, .ss-row-swipe-label").each(&:remove)
    com.css("form.ss-row-actions-form").each { _1["class"] = "contents" }
    com.css(".ss-ncenter-actions").each do |d|
      d["class"] = "ss-ncenter-actions"
      d.remove_attribute("data-controller")
    end
    sem = Nokogiri::HTML.fragment(central.to_html)
    assert_equal sem.to_html.gsub(/>\s+</, "><"), com.to_html.gsub(/>\s+</, "><")
  end

  test "mute com href: o Silenciar do gesto silencia direto (form, sem balão)" do
    doc = Nokogiri::HTML.fragment(central(swipe: true, mute: :href).to_html)
    calar = doc.at_css("li#nc-item-1 .ss-ncenter-actions > form.ss-row-swipe-only")
    assert_equal "/n/1/silenciar", calar["action"]
    assert_equal "patch", calar.at_css("input[name=_method]")["value"]
    assert_equal "Silenciar", calar.at_css("span.ss-row-swipe-label").text
    assert_nil doc.at_css("li#nc-item-1 .ss-ncenter-actions [popover]")
  end

  test "read_swipe_only: o Lida só no gesto (.ss-row-swipe-only); sem swipe:, sem o Lida" do
    item = { id: 9, title: "Aviso", at: AT, unread: true, read_href: "/n/9/lida", read_swipe_only: true, archive_href: "/n/9/arquivar" }
    render_inline(Ss::NotificationCenterComponent.new(id: "r", items: [item], now: AT, swipe: true))
    assert_selector "li#r-item-9 .ss-ncenter-actions > form.ss-row-actions-form.ss-row-swipe-only[action='/n/9/lida']"
    assert_selector "li#r-item-9 .ss-ncenter-actions > form.ss-row-actions-form:not(.ss-row-swipe-only)[action='/n/9/arquivar']"
    render_inline(Ss::NotificationCenterComponent.new(id: "r", items: [item], now: AT))
    assert_no_selector "form[action='/n/9/lida']"
    assert_selector "form[action='/n/9/arquivar']"
  end

  test "arquivadas com swipe: o Desarquivar na faixa do gesto" do
    doc = Nokogiri::HTML.fragment(central(swipe: true, archived: true).to_html)
    faixa = doc.at_css("li#nc-item-1 > div.ss-ncenter-actions.ss-row-actions.is-swipe[data-controller='ss-row-swipe']")
    assert_equal ["/n/1/desarquivar"], faixa.element_children.map { _1["action"] }
    assert_equal "Desarquivar", faixa.at_css("button[aria-label=Desarquivar] span.ss-row-swipe-label").text
  end

  test "rótulo Lida nos três idiomas" do
    { "pt-BR" => "Lida", en: "Read", es: "Leída" }.each do |loc, txt|
      I18n.with_locale(loc) { assert_equal txt, I18n.t("componentes_ui.notification_center.swipe_read") }
    end
  end

  test "CSS: com o mouse o vão de antes; no gesto a faixa sai do fluxo" do
    css = TW.join("v11100_ncenter_swipe_web.css").read
    assert_includes css, ".ss-ncenter-actions.is-swipe { gap: .1rem; }"
    assert_includes css, "@media (hover: none), (pointer: coarse)"
    assert_includes css, "[data-ss-swipe-row] .ss-ncenter-actions.is-swipe { margin: 0; padding: 0; gap: 0; justify-content: normal; }"
  end

  test "o HTML do teste no navegador é o deste componente" do
    html = central(swipe: true).to_html
    if ENV["ATUALIZAR_FIXTURE"]
      FIXTURE.dirname.mkpath
      FIXTURE.write("#{html}\n")
    end
    assert_equal "#{html}\n", FIXTURE.read
  end

  test "swipe: true com mute: { href:, params: } repassa os parâmetros ao Silenciar do gesto" do
    itens = [{ id: 1, title: "Porta", at: AT, unread: false, archive_href: "/n/1/arquivar",
               mute: { href: "/n/1/silenciar", params: { horas: 8 } } }]
    render_inline(Ss::NotificationCenterComponent.new(id: "nc", items: itens, now: AT, swipe: true))
    assert_selector "form.ss-row-swipe-only[action='/n/1/silenciar'] input[type=hidden][name=horas][value='8']", visible: :all
  end

  test "comportamento no navegador (Playwright e Stimulus) quando há os pacotes" do
    node = ENV.fetch("PATH", "").split(":").map { File.join(_1, "node") }.find { File.executable?(_1) }
    skip "sem node no PATH: rode rails/sample/test/js/ss_ncenter_swipe_check.mjs à mão (comando no arquivo)" unless node
    probe = "for (const m of ['playwright', '@hotwired/stimulus/package.json']) require.resolve(m)"
    found = system(node, "-e", probe, out: File::NULL, err: File::NULL)
    skip "sem playwright/@hotwired: rode rails/sample/test/js/ss_ncenter_swipe_check.mjs à mão (comando no arquivo)" unless found

    out = IO.popen([node, Rails.root.join("test/js/ss_ncenter_swipe_check.mjs").to_s], err: %i[child out], &:read)
    assert $?.success?, out
  end

  UNDO_KEYS = Ss::UndoableRemovalComponent::FORM_DATA.keys.map { "data-#{_1.to_s.tr('_', '-')}" }
end
