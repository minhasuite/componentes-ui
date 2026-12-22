require "test_helper"

# v1.44.0 · Ss::ComboboxComponent(multiple: true): chips com ×, hidden name[] e o hidden vazio; o modo de um item
# fica com o HTML de antes (travado contra test/fixtures/files/combobox_um_item_*.html, gravados na v1.41.0).
# Origem: minhasuite/issues#205.
class V1440WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")
  FIX = Pathname(__dir__).join("../fixtures/files")
  PESSOAS = [{ id: 1, label: "Ana Souza" }, { id: 2, label: "Bruno Lima" }, { id: 3, label: "Carla Dias", hint: "Loja Centro" }].freeze

  def normal(html) = html.to_s.gsub(/>\s+</, "><").strip

  test "versão 1.102.0 (a seção da v1.44.0 continua); seção no README, linha em Versões, catálogo, paridade e CSS importado" do
    assert_equal "1.102.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.44.0: combobox com vários escolhidos (chips)"
    assert_includes readme, "- `v1.44.0` ("
    assert_includes REPO.join("paridade.yml").read, "v1.44.0: sem par novo, só o multiple: do Ss::ComboboxComponent"
    catalogo = REPO.join("rails/catalogo/index.html").read
    assert_includes catalogo, 'data-comp="ss-combobox-multiple"'
    %w[nenhum um varios aberto].each { |e| assert_includes catalogo, %(data-estado="#{e}" data-titulo=) }
    assert_includes CSS.join("engine.css").read, '@import "./v1440_combobox_multiplo_web.css";'
    # a lista aberta não é cortada pelo recolhível
    assert_includes CSS.join("v1440_combobox_multiplo_web.css").read, ":is(.ss-collapse, .ss-blk-d)[open]:has(.ss-combobox-list:not([hidden]))::details-content { overflow: visible; }"
  end

  test "modo de um item: o HTML é o mesmo de antes (local com create e help; url)" do
    html = render_inline(Ss::ComboboxComponent.new(name: "p[cliente_id]", label: "Cliente", id: "cb", options: [{ id: 1, label: "Ana", hint: "SP" }],
                                                   value: 1, text: "Ana", help: "Ajuda", create: true, create_name: "p[novo]")).to_html
    assert_equal normal(FIX.join("combobox_um_item_local.html").read), normal(html)
    html = render_inline(Ss::ComboboxComponent.new(name: "c", label: "Cliente", id: "cb2", url: "/c.json")).to_html
    assert_equal normal(FIX.join("combobox_um_item_url.html").read), normal(html)
  end

  test "modo múltiplo: chips dos escolhidos na ordem do value, hidden [] e o hidden vazio" do
    render_inline Ss::ComboboxComponent.new(name: "target[user_ids]", label: "Pessoas", id: "pp", multiple: true,
                                            options: PESSOAS, value: [3, "1", "", 99])
    assert_selector ".ss-combobox.is-multiple[data-ss-combobox-multiple-value=true][data-ss-combobox-remove-label-value='Remover %{label}']"
    assert_selector "input[type=hidden][name='target[user_ids][]'][value='']", count: 1, visible: false
    assert_selector "ul.ss-tags-list[aria-label='Pessoas: escolhidos'] li.ss-tag", count: 2
    assert_equal %w[3 1], page.all("li.ss-tag").map { _1["data-value"] }
    assert_selector "li.ss-tag[data-value='3'] > span", text: "Carla Dias"
    assert_selector "li.ss-tag[data-value='3'] button[type=button][aria-label='Remover Carla Dias'][data-action='ss-combobox#remove']", text: "×"
    assert_selector "li.ss-tag[data-value='1'] input[type=hidden][name='target[user_ids][]'][value='1']", visible: false
    assert_selector "input#pp[role=combobox][aria-controls=pp-list][aria-expanded=false]:not(.ss-input)"
    assert_no_selector "input#pp[value]"
    assert_selector "ul#pp-list[role=listbox][aria-label=Pessoas]", visible: false
    # sem o lead do campo nem o hidden de um item
    assert_no_selector ".ss-combobox-lead", visible: false
    assert_no_selector "input[name='target[user_ids]']", visible: false
  end

  test "modo múltiplo sem escolhidos: só o hidden vazio; name com [] não dobra" do
    render_inline Ss::ComboboxComponent.new(name: "ids[]", label: "Pessoas", multiple: true, options: PESSOAS)
    assert_no_selector "li.ss-tag"
    assert_selector "input[type=hidden][name='ids[]']", count: 1, visible: false
    assert_no_selector "input[name='ids[][]']", visible: false
  end

  test "controller: multiple, chips, Backspace e a escolhida fora da lista" do
    js = JS.join("ss_combobox_controller.js").read
    assert_includes js, "multiple: Boolean"
    assert_includes js, '"chips"'
    assert_includes js, 'e.key === "Backspace" && this.multipleValue && !this.inputTarget.value'
    assert_includes js, "!taken.has("
    assert_includes js, 'this.inputTarget.value = ""'
  end

  test "textos em pt, en e es" do
    I18n.with_locale(:en) do
      render_inline Ss::ComboboxComponent.new(name: "x", label: "People", multiple: true, options: PESSOAS, value: [2])
      assert_selector "button[aria-label='Remove Bruno Lima']"
      assert_selector "ul[aria-label='People: selected']"
    end
    I18n.with_locale(:es) do
      render_inline Ss::ComboboxComponent.new(name: "x", label: "Personas", multiple: true, options: PESSOAS, value: [2])
      assert_selector "button[aria-label='Quitar Bruno Lima']"
    end
  end
end
