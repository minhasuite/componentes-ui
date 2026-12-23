require "test_helper"

# v1.104.0 · o arrastar com ações da v1.85.0 na tabela (minhasuite/issues#359): Ss::DataTableComponent#actions(swipe:
# true) liga o Stimulus ss-row-swipe na célula das ações; no navegador ele só marca o tr com a tabela em cartão
# (celular, sem stack: false) e no toque. .ss-row-swipe-only/.ss-row-swipe-hide escolhem o que aparece com o gesto e o
# menu ⋮ vira botão dele. O comportamento roda pelo rails/sample/test/js/ss_row_swipe_table_check.mjs.
class V11040WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  TW = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")
  Row = Struct.new(:id, :nome, :valor, keyword_init: true)
  ROWS = [Row.new(id: 1, nome: "Mercado", valor: 10), Row.new(id: 2, nome: "Luz", valor: 20)].freeze

  def tabela(swipe: nil, **opts)
    render_inline(Ss::DataTableComponent.new(rows: ROWS, id: "t", caption: "Lançamentos", tools: false, **opts)) do |t|
      t.column :nome, "Descrição"
      t.column :valor, "Valor", align: :right
      args = swipe.nil? ? {} : { swipe: }
      t.actions(**args) do |r|
        safe = ActiveSupport::SafeBuffer.new
        safe << %(<a class="ss-icon-btn is-sm" aria-label="Editar" href="/t/#{r.id}/edit">✎<span class="ss-row-swipe-label" aria-hidden="true">Editar</span></a>).html_safe
        safe << %(<form class="ss-row-swipe-only" action="/t/#{r.id}" method="post"><button type="submit" class="is-danger">Remover</button></form>).html_safe
        safe
      end
    end
  end

  test "versão 1.112.2; seção no README, linha em Versões, catálogo e CSS importado" do
    assert_equal "1.112.2", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.112.2"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.104.0: arrastar com ações na tabela em cartão (Ss::DataTableComponent#actions(swipe: true))"
    assert_operator readme.index("## v1.104.0"), :<, readme.index("## v1.102.0")
    assert_includes readme, "- `v1.104.0` ("
    assert_includes readme, "ref: v1.112.2"
    cat = REPO.join("rails/catalogo/index.html").read
    assert_includes cat, 'data-estado="v11040-tabela-fechada"'
    assert_includes cat, 'data-estado="v11040-tabela-aberta"'
    assert_includes TW.join("engine.css").read, %(@import "./v11040_row_swipe_table_web.css";)
  end

  test "sem swipe: o HTML da tabela é o mesmo de antes" do
    sem = tabela.to_html
    com_false = tabela(swipe: false).to_html
    assert_equal sem, com_false
    refute_includes sem, "ss-row-swipe\""
    refute_includes sem, "is-swipe"
    assert_equal 2, Nokogiri::HTML.fragment(sem).css("td.ss-dt-actions > div.ss-row-actions.is-reveal:not([data-controller])").size
  end

  test "swipe: true: o controller e a classe is-swipe na célula das ações, o resto igual" do
    html = tabela(swipe: true).to_html
    doc = Nokogiri::HTML.fragment(html)
    acoes = doc.css("td.ss-dt-actions > div.ss-row-actions.is-reveal.is-swipe[data-controller='ss-row-swipe']")
    assert_equal 2, acoes.size
    assert_selector "td.ss-dt-actions .is-swipe a.ss-icon-btn[aria-label=Editar][href='/t/1/edit'] span.ss-row-swipe-label[aria-hidden=true]"
    assert_selector "td.ss-dt-actions .is-swipe form.ss-row-swipe-only[action='/t/2'] button.is-danger", text: "Remover"
    # Só a célula das ações muda: tirando o controller e a classe, o HTML é o de antes.
    assert_equal tabela.to_html, html.gsub(" is-swipe", "").gsub(' data-controller="ss-row-swipe"', "")
    # reveal: false continua valendo junto.
    render_inline(Ss::DataTableComponent.new(rows: ROWS, id: "t2", caption: "X", tools: false)) do |t|
      t.column :nome, "Descrição"
      t.actions(reveal: false, swipe: true) { "<button>Ok</button>".html_safe }
    end
    assert_selector "div.ss-row-actions.is-swipe[data-controller='ss-row-swipe']:not(.is-reveal)"
  end

  test "Ss::IconButtonComponent: o bloco entra depois do ícone; sem bloco, igual" do
    sem = render_inline(Ss::IconButtonComponent.new(icon: "pencil", label: "Editar", href: "/e", size: :sm)).to_html
    refute_includes sem, "ss-row-swipe-label"
    com = render_inline(Ss::IconButtonComponent.new(icon: "pencil", label: "Editar", href: "/e", size: :sm)) do
      '<span class="ss-row-swipe-label" aria-hidden="true">Editar</span>'.html_safe
    end.to_html
    assert_equal sem.sub("</svg></a>", '</svg><span class="ss-row-swipe-label" aria-hidden="true">Editar</span></a>'), com
    assert_selector "a.ss-icon-btn[aria-label=Editar] > svg + span.ss-row-swipe-label"
  end

  test "CSS: só no toque, célula fora do fluxo no cartão, só/sem gesto e o menu ⋮ como botão" do
    css = TW.join("v11040_row_swipe_table_web.css").read
    assert_includes css, ".ss-row-actions.is-swipe .ss-row-swipe-only { display: none; }"
    assert_includes css, "@media (hover: none), (pointer: coarse)"
    assert_includes css, "[data-ss-swipe-row] .ss-row-actions.is-swipe > .ss-row-swipe-only { display: flex; }"
    assert_includes css, "[data-ss-swipe-row] .ss-row-actions.is-swipe > .ss-row-swipe-hide { display: none; }"
    assert_includes css, ".ss-dt .ss-table tr[data-ss-swipe-row] > td.ss-dt-actions { display: contents; }"
    assert_includes css, ".ss-popover-host > button"
    assert_includes css, "[data-ss-swipe-row] .ss-row-actions.is-swipe > :is(a, button) { flex: 1 1 var(--ss-swipe-btn); width: auto;"
    assert_includes css, "background: var(--accent-solid); color: #fff;"
    refute_match(/#[0-9a-f]{3,8}\b/i, css.gsub(%r{/\*.*?\*/}m, "").gsub("#fff", ""))
    # O cartão da tabela continua no mesmo corte do v09_dados.css que o controller usa.
    assert_includes TW.join("v09_dados.css").read, "@media (max-width: 639px)"
  end

  test "JS: no tr só na tabela em cartão (sem is-scroll), abaixo de 640 px e contando os botões do gesto" do
    js = JS.join("ss_row_swipe_controller.js").read
    assert_includes js, 'const CARD = "(max-width: 639px)"'
    assert_includes js, 'const dt = tr.closest(".ss-dt")'
    assert_includes js, 'if (!dt || dt.classList.contains("is-scroll")) return'
    assert_includes js, "this.touch.matches && (!this.card || this.card.matches)"
    assert_includes js, '!c.classList.contains("ss-row-swipe-hide")'
    assert_includes js, 'this.row.style.setProperty("--ss-swipe-n", String(this.count))'
    assert_includes js, '!btn.matches("[popovertarget]") && !btn.closest("[popover]")'
  end

  test "comportamento no navegador (Playwright e Stimulus) quando há os pacotes" do
    node = ENV.fetch("PATH", "").split(":").map { File.join(_1, "node") }.find { File.executable?(_1) }
    skip "sem node no PATH: rode rails/sample/test/js/ss_row_swipe_table_check.mjs à mão (comando no arquivo)" unless node
    probe = "for (const m of ['playwright', '@hotwired/stimulus/package.json']) require.resolve(m)"
    found = system(node, "-e", probe, out: File::NULL, err: File::NULL)
    skip "sem playwright/@hotwired: rode rails/sample/test/js/ss_row_swipe_table_check.mjs à mão (comando no arquivo)" unless found

    out = IO.popen([node, Rails.root.join("test/js/ss_row_swipe_table_check.mjs").to_s], err: %i[child out], &:read)
    assert $?.success?, out
  end
end
