require "test_helper"

# v1.109.0 · a linha sem nenhuma ação não arrasta (minhasuite/minhas-vendas#189): o Stimulus ss-row-swipe só liga o
# gesto quando há botão contado (filho sem .ss-row-swipe-hide). O comportamento roda no navegador pelo
# rails/sample/test/js/ss_row_swipe_table_check.mjs (caso 6), que o v1_104_0_web_test.rb chama quando acha o node.
class V11090WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CTRL = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")

  test "versão 1.112.1; seção no README, linha em Versões e na paridade" do
    assert_equal "1.112.1", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.112.1"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.109.0: a linha sem nenhuma ação não arrasta"
    assert_includes readme, "- `v1.109.0` ("
    assert_includes readme, "ref: v1.112.1"
    assert_operator readme.index("## v1.109.0"), :<, readme.index("## v1.108.0")
    assert_includes REPO.join("paridade.yml").read, "v1.109.0: sem par novo"
  end

  test "o controller só liga o gesto com botão contado" do
    js = CTRL.join("ss_row_swipe_controller.js").read
    assert_includes js, "this.count > 0 ? this.enable() : this.disable()"
    assert_includes REPO.join("rails/sample/test/js/ss_row_swipe_table_check.mjs").read, "6. v1.109.0"
  end

  test "o balão na linha do arrastar: base de 80 px e posição pela conta do fixed" do
    assert_includes CTRL.join("ss_popover_controller.js").read, 'closest("[data-ss-swipe-row]")'
    css = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui/v11040_row_swipe_table_web.css").read
    assert_includes css, ".ss-popover-host { display: flex; flex: 1 1 var(--ss-swipe-btn);"
  end

  test "ações vazias com swipe: true seguem com o controller (quem decide é o navegador)" do
    render_inline(Ss::RowActionsComponent.new(swipe: true))
    assert_selector "div.ss-row-actions.is-swipe[data-controller='ss-row-swipe']", visible: :all
  end
end
