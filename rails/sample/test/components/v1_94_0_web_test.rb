require "test_helper"

# v1.94.0 · a lista que abre e fecha o espaço (Ss::AnimatedListComponent + Stimulus ss-animated-list + ss_collapse.js),
# par do SsAnimatedItem. O comportamento (entrar, sair, li/div/tr, sem salto, foco, Reduzir movimento, Chromium e
# Firefox) roda no navegador pelo rails/sample/test/js/ss_animated_list_check.mjs. Origem: minhasuite/issues#343.
class V1940WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  JS_DIR = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")
  LIST = JS_DIR.join("ss_animated_list_controller.js").read
  COLLAPSE = JS_DIR.join("ss_collapse.js").read
  UNDO = JS_DIR.join("ss_undoable_controller.js").read

  test "versão 1.113.0; seção no README, linha em Versões, catálogo, paridade e docs" do
    assert_equal "1.113.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.94.0: lista que abre e fecha o espaço"
    assert_includes readme, "- `v1.94.0` ("
    assert_includes readme, "ref: v1.113.0"
    assert_operator readme.index("## v1.94.0"), :<, readme.index("## v1.90.0")
    assert_includes readme, "`AnimatedListComponent` (`ss-animated-list`, v1.94)"
    assert_includes REPO.join("paridade.yml").read, 'SsAnimatedItem: ["Ss::AnimatedListComponent", "js:ss-animated-list"]'
    assert_includes REPO.join("docs/v19/movimento.md").read, "## 7. Item que entra e sai abrindo e fechando o espaço (v1.94.0)"
    cat = REPO.join("rails/catalogo/index.html").read[/<section data-comp="ss-animated-list".*?<\/section>/m]
    assert cat, "seção ss-animated-list no catálogo web"
    %w[lista entrando saindo tabela].each { |e| assert_includes cat, %(data-estado="#{e}") }
    assert_includes cat, '<tbody class="ss-animated-list" data-controller="ss-animated-list">'
  end

  test "componente: tag, classe e controller; soma o controller do chamador; recusa tag fora da lista" do
    render_inline(Ss::AnimatedListComponent.new(id: "itens", css: "grid gap-2")) { "<li>a</li>".html_safe }
    assert_selector 'ul#itens.ss-animated-list.grid.gap-2[data-controller="ss-animated-list"] > li', text: "a"
    render_inline(Ss::AnimatedListComponent.new(tag: :tbody, id: "linhas")) { "<tr><td>x</td></tr>".html_safe }
    assert_selector 'tbody#linhas.ss-animated-list[data-controller="ss-animated-list"]', visible: :all
    render_inline(Ss::AnimatedListComponent.new(tag: :div, data: { controller: "outro", foo: "1" })) { "" }
    assert_selector 'div.ss-animated-list[data-controller="outro ss-animated-list"][data-foo="1"]'
    render_inline(Ss::AnimatedListComponent.new(tag: :ol)) { "" }
    assert_selector "ol.ss-animated-list"
    assert_raises(ArgumentError) { Ss::AnimatedListComponent.new(tag: :table) }
  end

  test "controller: um ouvinte no document, filtra pelo alvo e só anima append/prepend/before/after/remove" do
    assert_includes LIST, 'import { grow, motionOff, shrink } from "componentes_ui/controllers/ss_collapse"'
    assert_includes LIST, 'document.addEventListener("turbo:before-stream-render", onStream)'
    assert_includes LIST, 'document.removeEventListener("turbo:before-stream-render", onStream)'
    assert_includes LIST, '["append", "prepend", "before", "after", "remove"].includes(action)'
    assert_includes LIST, "if (hits.length === 0) return"
    assert_includes LIST, "stream.targetElements"
    assert_includes LIST, 'stream.getAttribute("targets")'
    # O remove encolhe e só depois chama o render do Turbo; o item já encolhido pelo ss-undoable sai na hora.
    assert_includes LIST, "await Promise.all(hits.map(leave)); await render(s)"
    assert_includes LIST, 'if (el.classList.contains("is-removing") || el.hidden) return null'
    # Fora do Tab e do leitor enquanto sai; o foco vai ao vizinho; quem entra não ganha foco nem aria-live.
    assert_includes LIST, "el.inert = true"
    assert_includes LIST, 'el.setAttribute("aria-hidden", "true")'
    assert_includes LIST, '["nextElementSibling", "previousElementSibling"]'
    assert_not_includes LIST, "aria-live"
    assert_not_includes LIST.sub(/function passFocus.*?\n}\n/m, ""), ".focus("
  end

  test "ss_collapse: tokens, Reduzir movimento do sistema e da página, tr pelas células, vão do gap e limpeza" do
    assert_includes COLLAPSE, 'import { reduced } from "componentes_ui/controllers/ss_motion_controller"'
    assert_includes COLLAPSE, 'export const motionOff = () => reduced() || document.documentElement.classList.contains("ss-reduce-motion")'
    assert_includes COLLAPSE, 'easing(el, "--ss-ease-exit", "ease-in")'
    assert_includes COLLAPSE, 'easing(el, "--ss-ease-enter", "ease-out")'
    assert_includes COLLAPSE, 'transform: "scale(.94)"'
    assert_includes COLLAPSE, 'if (el.tagName === "TR")'
    assert_includes COLLAPSE, "box.dataset.ssCollapse"
    assert_includes COLLAPSE, "const g = rowGap(el)"
    assert_includes COLLAPSE, 'const prop = next ? "marginTop" : "marginBottom"'
    assert_includes COLLAPSE, "new MutationObserver"
    assert_match(/export function shrink\(el\)/, COLLAPSE)
    assert_match(/export function grow\(el\)/, COLLAPSE)
  end

  test "ss-undoable usa o encolher comum (e com ele o tr e o .ss-reduce-motion), com o desfazer e o commit iguais" do
    assert_includes UNDO, 'import { motionOff, shrink } from "componentes_ui/controllers/ss_collapse"'
    assert_includes UNDO, "this.anim = shrink(el)"
    assert_includes UNDO, "if (!this.anim) el.hidden = true"
    assert_includes UNDO, "a.reverse()"
    assert_includes UNDO, "this.form.requestSubmit(this.submitter)"
    assert_not_includes UNDO, "reduced()"
    assert_not_includes UNDO, "el.animate("
  end

  test "comportamento no navegador (Playwright no Chromium e no Firefox, Turbo e Stimulus) quando há os pacotes" do
    node = ENV.fetch("PATH", "").split(":").map { File.join(_1, "node") }.find { File.executable?(_1) }
    skip "sem node no PATH: rode rails/sample/test/js/ss_animated_list_check.mjs à mão (comando no arquivo)" unless node
    probe = "for (const m of ['playwright', '@hotwired/turbo/package.json', '@hotwired/stimulus/package.json']) require.resolve(m)"
    found = system(node, "-e", probe, out: File::NULL, err: File::NULL)
    skip "sem playwright/@hotwired: rode rails/sample/test/js/ss_animated_list_check.mjs à mão (comando no arquivo)" unless found
    out = IO.popen([node, Rails.root.join("test/js/ss_animated_list_check.mjs").to_s], err: %i[child out], &:read)
    assert $?.success?, out
  end
end

# A vitrine responde Duplicar e Excluir por Turbo Stream de verdade, na lista e na tabela.
class V1940VitrineTest < ActionDispatch::IntegrationTest
  TS = "text/vnd.turbo-stream.html".freeze

  test "a página mostra a lista e a tabela animadas" do
    get "/vitrine/movimento_v190"
    assert_response :success
    assert_select 'ul#lista-itens.ss-animated-list[data-controller="ss-animated-list"] > li#lista-item-arroz'
    assert_select 'table.ss-table tbody#tabela-linhas[data-controller="ss-animated-list"] > tr#lista-linha-leite'
    assert_select "#lista-item-cafe form[action='/demo/lista/cafe/duplicar']"
  end

  test "Duplicar põe a cópia logo depois do original; Excluir tira; os dois avisam na pilha" do
    post "/demo/lista/arroz/duplicar", params: { nome: "Arroz integral", qtd: "5 kg", tipo: "item" }, headers: { "Accept" => TS }
    assert_response :success
    assert_equal TS, response.media_type
    assert_includes response.body, '<turbo-stream action="after" target="lista-item-arroz">'
    assert_match(/<li id="lista-item-arroz-[0-9a-f]{6}"/, response.body)
    assert_includes response.body, "Arroz integral (cópia)"
    assert_includes response.body, '<turbo-stream action="append" target="ss-toasts">'

    delete "/demo/lista/leite", params: { nome: "Leite integral", tipo: "linha" }, headers: { "Accept" => TS }
    assert_includes response.body, '<turbo-stream action="remove" target="lista-linha-leite">'
    assert_includes response.body, "Leite integral excluído"

    post "/demo/lista/pao/duplicar", params: { nome: "Pão francês", qtd: "6 un", tipo: "linha" }, headers: { "Accept" => TS }
    assert_includes response.body, '<turbo-stream action="after" target="lista-linha-pao">'
    assert_match(/<tr id="lista-linha-pao-[0-9a-f]{6}"/, response.body)
  end
end
