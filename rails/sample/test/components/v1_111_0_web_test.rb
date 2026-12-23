require "test_helper"

# v1.111.0 · a escolha de plano em carrossel com profundidade (minhasuite/issues#379): o select: true do
# Ss::SnapCarouselComponent (o rádio do slide do meio marcado, o clique no vizinho só o traz para o meio) e o carrossel
# de um slide só sem setas nem bolinhas. O comportamento roda no navegador pelo
# rails/sample/test/js/ss_carousel_select_check.mjs, que este teste chama quando acha o node com os pacotes.
class V11110WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers/ss_carousel_controller.js").read

  def carrossel(n: 3, **opts)
    render_inline(Ss::SnapCarouselComponent.new(label: "Planos", depth: true, **opts)) do |c|
      %w[pro|mensal pro|anual max|mensal].first(n).each_with_index do |v, i|
        # O que o Ss::OptionCardComponent rende: um rádio por slide.
        c.with_slide { %(<label class="ss-option-card"><input type="radio" name="opcao" value="#{v}"#{' checked' if i.zero?}>#{v}</label>).html_safe }
      end
    end
  end

  test "versão 1.112.0; seção no README, linha em Versões, paridade e catálogo" do
    assert_equal "1.112.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.112.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.111.0: a escolha de plano em carrossel com profundidade"
    assert_includes readme, "- `v1.111.0` ("
    assert_includes readme, "ref: v1.112.0"
    assert_operator readme.index("## v1.111.0"), :<, readme.index("## v1.110.0")
    assert_includes REPO.join("paridade.yml").read, "v1.111.0: sem par novo"
    cat = REPO.join("rails/catalogo/index.html").read[/<section data-comp="ss-carousel".*?\n<\/section>/m]
    assert_includes cat, %(data-estado="escolha")
    assert_includes cat, %(data-ss-carousel-select-value="true")
    assert_includes cat, %(type="radio" name="plano")
  end

  test "select: true liga o valor e as ações de clique e troca na faixa" do
    carrossel(select: true)
    assert_selector "section.ss-carousel.ss-carousel--depth[data-ss-carousel-select-value=true]"
    assert_selector ".ss-carousel-track[data-action='scroll->ss-carousel#scrolled keydown->ss-carousel#key " \
                    "click->ss-carousel#pick change->ss-carousel#picked']"
    assert_selector ".ss-carousel-slide[data-current] input[type=radio][name=opcao][value='pro|mensal'][checked]"
    assert_selector ".ss-carousel-slide input[type=radio]", count: 3
    assert_selector ".ss-carousel-arrow", count: 2
  end

  test "sem select: o HTML é o de antes" do
    padrao = carrossel.to_html
    assert_equal padrao, carrossel(select: false).to_html
    refute_includes padrao, "select-value"
    refute_includes padrao, "ss-carousel#pick"
  end

  test "um slide só: sem setas nem bolinhas/contador, nos dois modos" do
    [ {}, { depth: false }, { indicator: :counter } ].each do |opts|
      carrossel(n: 1, **opts)
      assert_selector ".ss-carousel-slide", count: 1
      assert_no_selector ".ss-carousel-foot"
      assert_no_selector ".ss-carousel-arrow"
    end
  end

  test "o controller marca o rádio do meio, leva o clique do vizinho ao meio e segue o rádio marcado pelo teclado" do
    assert_includes JS, "static values = { index: Number, of: String, select: Boolean }"
    assert_includes JS, "if (this.selectValue) this.check(best)"
    assert_includes JS, 'querySelector(\'input[type="radio"]\')'
    assert_includes JS, "e.preventDefault()\n    this.go(i)"
  end

  test "comportamento no navegador (Playwright e Stimulus) quando há os pacotes" do
    node = ENV.fetch("PATH", "").split(":").map { File.join(_1, "node") }.find { File.executable?(_1) }
    skip "sem node no PATH: rode rails/sample/test/js/ss_carousel_select_check.mjs à mão (comando no arquivo)" unless node
    probe = "for (const m of ['playwright', '@hotwired/stimulus/package.json']) require.resolve(m)"
    found = system(node, "-e", probe, out: File::NULL, err: File::NULL)
    skip "sem playwright/@hotwired: rode rails/sample/test/js/ss_carousel_select_check.mjs à mão (comando no arquivo)" unless found

    out = IO.popen([node, Rails.root.join("test/js/ss_carousel_select_check.mjs").to_s], err: %i[child out], &:read)
    assert $?.success?, out
  end
end
