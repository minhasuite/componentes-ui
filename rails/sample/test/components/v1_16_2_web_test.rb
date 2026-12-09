require "test_helper"

# v1.16.2 · A caixa de marcar dentro do repetidor com cabeçalho (rótulos só para o leitor de tela em tela larga) não some:
# a regra do is-labels-hidden pula o label.ss-check, que é o próprio controle.
class V1162WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = REPO.join("rails/app/assets/tailwind/componentes_ui/v20_web.css")

  test "a seção da versão está no README" do
    assert_includes REPO.join("README.md").read, "## v1.16.2"
  end

  test "a regra dos rótulos escondidos não pega a caixa de marcar" do
    css = CSS.read
    assert_includes css, ".ss-repeater.is-labels-hidden .ss-repeater-fields :is(.ss-field > label:not(.ss-check, .ss-file-drop-zone), .ss-field > legend, .ss-label)" # v1.38.0: nem a zona do ss_file_field
    refute_match(/:is\(\.ss-field > label, /, css)
  end

  test "a caixa de marcar na linha vem num label.ss-check dentro do .ss-field" do
    render_inline(Ss::RepeaterComponent.new(header: [ "Tarefa", "Prova" ])) do |r|
      r.row { "<div class='ss-field'><label class='ss-check'><input type='checkbox'> Pedir foto</label></div>".html_safe }
    end
    assert_selector ".ss-repeater.is-labels-hidden.has-header .ss-repeater-row .ss-field > label.ss-check input[type=checkbox]", visible: :all
  end
end
