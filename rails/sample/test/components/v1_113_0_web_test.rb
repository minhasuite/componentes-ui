require "test_helper"

# v1.113.0 · o item marcado entra ao carregar a página (minhasuite/issues#383): a marca data-ss-animated-list-enter num
# filho direto da lista ss-animated-list (par do SsAnimatedItem(animateIn:)). O comportamento (li/div/tr, sem marca,
# marca que some, Reduzir movimento, prévia e restauração do cache, morph, sem estilo inline, Chromium e Firefox) roda
# no navegador pelo rails/sample/test/js/ss_animated_list_check.mjs, que o v1_94_0_web_test.rb chama quando acha o
# node com os pacotes.
class V11130WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  LIST = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers/ss_animated_list_controller.js").read

  test "versão 1.114.0; seção no README, linha em Versões, paridade, catálogo e doc" do
    assert_equal "1.114.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.114.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.113.0: o item marcado entra ao carregar a página"
    assert_includes readme, "- `v1.113.0` ("
    assert_includes readme, "ref: v1.114.0"
    assert_operator readme.index("## v1.113.0"), :<, readme.index("## v1.111.0")
    paridade = REPO.join("paridade.yml").read
    assert_includes paridade, "v1.113.0: sem par novo"
    assert_includes paridade, 'SsAnimatedItem: ["Ss::AnimatedListComponent", "js:ss-animated-list"]'
    doc = REPO.join("docs/v19/movimento.md").read
    assert_includes doc, "**Entrada ao carregar (v1.113.0), o par do `animateIn`:**"
    assert_includes doc, "data-ss-animated-list-enter"
    cat = REPO.join("rails/catalogo/index.html").read[/<section data-comp="ss-animated-list".*?\n<\/section>/m]
    assert_includes cat, %(data-estado="ao-carregar")
    assert_includes cat, "data-ss-animated-list-enter"
  end

  test "a marca no item sai no HTML pela chave ENTER; nil não marca" do
    assert_equal :ss_animated_list_enter, Ss::AnimatedListComponent::ENTER
    h = ActionController::Base.helpers
    render_inline(Ss::AnimatedListComponent.new(id: "itens")) do
      h.safe_join([
        h.tag.li("velho", id: "i1", data: { Ss::AnimatedListComponent::ENTER => nil }),
        h.tag.li("novo", id: "i2", data: { Ss::AnimatedListComponent::ENTER => true })
      ])
    end
    assert_selector 'ul#itens.ss-animated-list[data-controller="ss-animated-list"] > li#i2[data-ss-animated-list-enter]', text: "novo"
    assert_selector "ul#itens > li#i1:not([data-ss-animated-list-enter])", text: "velho"
    render_inline(Ss::AnimatedListComponent.new(tag: :tbody, id: "linhas")) do
      h.tag.tr(h.tag.td("x"), id: "r1", data: { Ss::AnimatedListComponent::ENTER => true })
    end
    assert_selector "tbody#linhas > tr#r1[data-ss-animated-list-enter]", visible: :all
  end

  test "controller: só filho direto marcado, a marca sai, prévia não anima, morph e frame, limpeza antes do cache" do
    assert_includes LIST, 'const ENTER = "data-ss-animated-list-enter"'
    assert_includes LIST, "box.querySelectorAll(`:scope > [${ENTER}]`)"
    assert_includes LIST, "el.removeAttribute(ENTER)\n    track(grow(el))"
    assert_includes LIST, 'document.documentElement.hasAttribute("data-turbo-preview")'
    assert_includes LIST, "if (previewing()) return"
    assert_includes LIST, 'document.addEventListener("turbo:morph", onMorph)'
    assert_includes LIST, 'document.addEventListener("turbo:frame-render", onMorph)'
    assert_includes LIST, 'document.addEventListener("turbo:before-cache", onBeforeCache)'
    assert_includes LIST, 'document.removeEventListener("turbo:before-cache", onBeforeCache)'
    assert_includes LIST, "enterMarked(this.element)"
    # A entrada por stream tira a marca de carga também (não anima duas vezes); quem entra não pega foco nem aria-live.
    assert_includes LIST, "el.removeAttribute(ENTER) // a marca de carga"
    assert_not_includes LIST, "aria-live"
  end
end

# A vitrine recarrega a lista e a tabela com um item marcado.
class V11130VitrineTest < ActionDispatch::IntegrationTest
  test "sem novo=1 nada vem marcado; com ele, um item na lista e uma linha na tabela" do
    get "/vitrine/movimento_v190"
    assert_response :success
    assert_select "[data-ss-animated-list-enter]", 0
    assert_select "a#lista-recarregar[href='/vitrine/movimento_v190?novo=1#lista-animada']", text: "Recarregar com um item novo"

    get "/vitrine/movimento_v190", params: { novo: 1 }
    assert_select "ul#lista-itens > li#lista-item-macarrao[data-ss-animated-list-enter]", 1
    assert_select "tbody#tabela-linhas > tr#lista-linha-sal[data-ss-animated-list-enter]", 1
    assert_select "[data-ss-animated-list-enter]", 2
  end
end
