require "test_helper"

# v1.72.1 · dica do olho de valores igual nos produtos: privacy.hide pt-BR "Esconder valores" e a dica padrão do
# Ss::PrivacyToggleComponent sempre o privacy.hide com a tecla, mesmo com label: próprio.
# Origem: minhasuite/issues#174.
class V1721WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")

  test "versão 1.116.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.116.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.72.1: dica do olho de valores igual nos produtos"
    assert_includes readme, "- `v1.72.1` ("
    assert_includes REPO.join("paridade.yml").read, "v1.72.1"
    catalogo = REPO.join("rails/catalogo/index.html").read
    assert_includes catalogo, %(title="Esconder valores (P)" aria-label="Esconder valores")
    refute_includes catalogo, "Ocultar valores"
  end

  test "privacy.hide: Esconder valores em pt-BR (igual ao SsStrings do Flutter), es e en sem mudança" do
    I18n.with_locale(:"pt-BR") { assert_equal "Esconder valores", I18n.t("componentes_ui.privacy.hide") }
    I18n.with_locale(:es) { assert_equal "Ocultar valores", I18n.t("componentes_ui.privacy.hide") }
    I18n.with_locale(:en) { assert_equal "Hide values", I18n.t("componentes_ui.privacy.hide") }
    assert_includes REPO.join("flutter/lib/src/ss_strings.dart").read, "hideValues: 'Esconder valores'"
  end

  test "o rodapé lateral dos produtos (label: Valores, sem hint:) dá a dica Esconder valores (P)" do
    render_inline(Ss::PrivacyToggleComponent.new(label: "Valores", text: true, css: "is-on-grad px-1 text-xs"))
    assert_selector "button.ss-btn.ss-privacy-toggle.is-on-grad[aria-label='Valores'][title='Esconder valores (P)'] > span", text: "Valores"
  end
end
