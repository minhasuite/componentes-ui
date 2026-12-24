require "test_helper"

# v1.32.0 · título da aba nas configurações em áreas: Ss::SettingsLayoutComponent(tab_title: true) grava
# "<title> › <área atual>" com content_for(:title, flush: true), e Ss::SettingsLayoutComponent.tab_title expõe a regra.
# Opt-in. Origem: minhasuite/issues#172 (Configurações iguais no Meu Financeiro, Minhas Vendas e Meu Gestor).
class V1320WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")

  test "versão 1.114.0; seção no README, linha em Versões e paridade" do
    assert_equal "1.114.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.32.0: título da aba nas configurações em áreas"
    assert_includes readme, "- `v1.32.0` ("
    assert_includes REPO.join("paridade.yml").read, "v1.32.0"
  end

  test "tab_title: a regra do texto" do
    assert_equal "Configurações › Empresa", Ss::SettingsLayoutComponent.tab_title("Configurações", "Empresa")
    assert_equal "Minha conta", Ss::SettingsLayoutComponent.tab_title(nil, "Minha conta")
    assert_nil Ss::SettingsLayoutComponent.tab_title("Configurações", nil)
  end

  test "tab_title: true troca o título que a view gravou pelo da área atual" do
    view = vc_test_controller.view_context
    view.content_for(:title, "Empresa")
    view.render(Ss::SettingsLayoutComponent.new(title: "Configurações", tab_title: true)) do |s|
      s.with_section(id: "empresa", title: "Empresa", href: "/config/empresa")
      s.with_section(id: "conta", title: "Minha conta", href: "/config/conta", current: true) { "Campos" }
    end
    assert_equal "Configurações › Minha conta", view.content_for(:title)
  end

  test "sem tab_title (o de antes) ou sem área atual o título fica" do
    view = vc_test_controller.view_context
    view.content_for(:title, "Empresa")
    view.render(Ss::SettingsLayoutComponent.new(title: "Configurações")) do |s|
      s.with_section(id: "conta", title: "Minha conta", href: "/config/conta", current: true) { "Campos" }
    end
    assert_equal "Empresa", view.content_for(:title)
    view.render(Ss::SettingsLayoutComponent.new(title: "Configurações", tab_title: true)) do |s|
      s.with_section(id: "conta", title: "Minha conta") { "Campos" }
    end
    assert_equal "Empresa", view.content_for(:title)
  end
end
