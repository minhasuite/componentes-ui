require "test_helper"

# v1.38.0 · f.ss_file_field vira a área de arrastar do Ss::FileDropComponent (sem o "Choose File" do navegador),
# com compact: true para listas e o aviso de tipo recusado. Origem: minhasuite/issues#200.
class V1380WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")

  test "versão 1.104.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.104.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.38.0: campo de arquivo na área de arrastar (f.ss_file_field)"
    assert_includes readme, "- `v1.38.0` ("
    assert_includes REPO.join("paridade.yml").read, "v1.38.0"
    catalogo = REPO.join("rails/catalogo/index.html").read
    assert_includes catalogo, 'data-estado="compacto"'
    assert_includes catalogo, "ss-file-drop-zone is-compact"
  end

  test "tipos do accept em texto de gente" do
    assert_equal "Tipos: JPG, PNG, WEBP, PDF", ComponentesUi::FileTypes.text("image/jpeg,image/png,image/webp,application/pdf")
    assert_equal "Tipos: XML", ComponentesUi::FileTypes.text(".xml,text/xml,application/xml")
    assert_equal "Tipos: imagens, PDF", ComponentesUi::FileTypes.text("image/*,application/pdf")
    assert_equal "Tipos: PFX, P12", ComponentesUi::FileTypes.text(".pfx,.p12")
    assert_equal "Tipos: CSV, XLSX", ComponentesUi::FileTypes.text(".csv,application/vnd.openxmlformats-officedocument.spreadsheetml.sheet")
    assert_equal "Qualquer tipo de arquivo", ComponentesUi::FileTypes.text(nil)
    I18n.with_locale(:en) { assert_equal "Types: images", ComponentesUi::FileTypes.text("image/*") }
  end

  test "FileDropComponent: aviso de tipo recusado e tipos em texto de gente" do
    render_inline Ss::FileDropComponent.new(name: "anexos[]", accept: "image/*,.pdf", id: "d1")
    assert_selector ".ss-file-drop[data-ss-file-drop-rejected-label-value='Tipo não aceito: %{names}']"
    assert_selector "small.ss-file-drop-warn[role=status][hidden][data-ss-file-drop-target=warn]", visible: :all
    assert_selector ".ss-file-drop-zone small", text: "Tipos: imagens, PDF"
  end

  test "controller ss-file-drop recusa o tipo errado no arrastar e no seletor, com aviso" do
    js = JS.join("ss_file_drop_controller.js").read
    ['"warn"', "rejectedLabel", "sift()", "this.warn()", "this.current", "if (!incoming.length) return this.warn()"].each { |k| assert_includes js, k }
  end

  test "CSS: zona no .ss-field, erro na zona, aviso e modo compacto" do
    css = CSS.join("v09_forms.css").read
    [".ss-field.ss-file-drop { grid-template-columns: minmax(0, 1fr); }", ".ss-field > .ss-file-drop-zone", ".ss-field.is-invalid > .ss-file-drop-zone", ".ss-file-drop-warn[hidden]",
     ".ss-file-drop-zone.is-compact {", "min-height: var(--ss-field-h)", ".ss-file-drop-zone:has(:focus-visible)",
     ".ss-field.is-invalid > .ss-file-drop-zone:has(:focus)"].each { |k| assert_includes css, k }
    assert_includes CSS.join("v20_web.css").read, "label:not(.ss-check, .ss-file-drop-zone)"
  end

  test "textos novos nos três idiomas" do
    { "pt-BR": "Tipo não aceito: x.docx", en: "File type not accepted: x.docx", es: "Tipo no aceptado: x.docx" }.each do |loc, txt|
      assert_equal txt, I18n.t("componentes_ui.file_drop.rejected", locale: loc, names: "x.docx")
      assert I18n.exists?("componentes_ui.file_drop.image_any", loc)
    end
  end
end
