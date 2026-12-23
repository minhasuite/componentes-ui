require "test_helper"

# v1.66.0 · ss_favicon_tag: o <link rel="icon"> único da aba do navegador (minhasuite/issues#167).
# A conta do type fica em rails/test/helpers_test.rb; aqui, o helper no view e a documentação.
class V1660WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")

  test "versão 1.110.0; seção no README, linha em Versões, tabela de helpers e paridade" do
    assert_equal "1.110.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.66.0: ícone da aba do navegador (ss_favicon_tag)"
    assert_includes readme, "- `v1.66.0` ("
    assert_includes readme, "| Ícone da aba do navegador |"
    assert_operator readme.index("## v1.66.0"), :<, readme.index("## v1.65.0")
    assert_includes REPO.join("paridade.yml").read, "v1.66.0: sem par novo, só o helper ss_favicon_tag"
  end

  test "o helper responde no view e sai um link só" do
    html = vc_test_controller.view_context.ss_favicon_tag
    assert_equal '<link rel="icon" href="/icon.svg" type="image/svg+xml">', html
    logo = vc_test_controller.view_context.ss_favicon_tag("/rails/active_storage/representations/x/logo", type: "image/png")
    assert_equal 1, logo.scan("rel=\"icon\"").size
    assert_includes logo, 'type="image/png"'
  end
end
