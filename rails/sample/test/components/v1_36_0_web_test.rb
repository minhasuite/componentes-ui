require "test_helper"

# v1.36.0 · ss_percent: porcentagem no formato do idioma, sem espaço antes do %, com sign: e minus: como no
# ss_money. Origem: minhasuite/issues#194 (formatadores da gem nos web).
class V1360WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")

  include ComponentesUi::Helpers

  test "versão 1.116.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.119.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.36.0: porcentagem no formato do idioma (ss_percent)"
    assert_includes readme, "- `v1.36.0` ("
    assert_includes REPO.join("paridade.yml").read, "v1.36.0"
    assert_includes REPO.join("rails/catalogo/index.html").read, 'data-comp="ss-formats"'
  end

  test "ss_percent pelos YAML da gem em pt-BR, es e en" do
    assert_equal "12,5%", ss_percent(12.5, locale: :"pt-BR")
    assert_equal "12,5%", ss_percent(12.5, locale: :es)
    assert_equal "12.5%", ss_percent(12.5, locale: :en)
    assert_equal "1,234.5%", ss_percent(1234.5, locale: :en)
    I18n.with_locale(:en) { assert_equal "-0.5%", ss_percent(-0.5) }
  end

  test "ss_percent com sinal, minus, precisão e nil" do
    assert_equal "+12%", ss_percent(12.4, precision: 0, sign: true, locale: :"pt-BR")
    assert_equal "−3%", ss_percent(-3, precision: 0, sign: true, minus: "−", locale: :"pt-BR")
    assert_equal "0%", ss_percent(0, precision: 0, sign: true, locale: :"pt-BR")
    assert_equal "—", ss_percent(nil)
  end
end
