require "test_helper"

# v1.34.0 · Ss::ErrorPageComponent (404 e 500 com a marca do produto, sobre o Ss::EmptyStateComponent) e o layout
# componentes_ui/error da engine. Origem: minhasuite/issues#185 (meu-financeiro, meu-gestor e minhas-vendas).
class V1340WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  LAYOUT = Pathname(ComponentesUi::Engine.root).join("app/views/layouts/componentes_ui/error.html.erb")

  test "versão 1.101.0; seção no README, linha em Versões, catálogo, paridade e CSS importado" do
    assert_equal "1.101.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.34.0: página de erro do produto (404 e 500)"
    assert_includes readme, "- `v1.34.0` ("
    assert_operator readme.index("## v1.34.0"), :<, readme.index("## v1.33.0")
    catalogo = REPO.join("rails/catalogo/index.html").read
    assert_includes catalogo, 'data-comp="ss-error-page"'
    assert_includes catalogo, 'data-estado="404"'
    assert_includes catalogo, 'data-estado="500"'
    assert_includes REPO.join("paridade.yml").read, "Ss::ErrorPageComponent:"
    assert_includes REPO.join("rails/app/assets/tailwind/componentes_ui/engine.css").read, '@import "./v1340_erro_web.css";'
  end

  test "404: marca, ilustração sem resultado, textos em pt-BR e Ir para o Painel" do
    render_inline(Ss::ErrorPageComponent.new(product: "Meu Gestor", status: 404, home_url: "/painel", icon: "clipboard-document-check"))
    assert_selector "main.ss-error-page#conteudo[data-status='404']"
    assert_selector "a.ss-error-brand[href='/painel']", text: "Meu Gestor"
    assert_selector ".ss-error-mark svg"
    assert_selector ".ss-error-code", text: "Erro 404"
    assert_selector ".ss-empty-state[data-illustration='no_results']:not([role])"
    assert_selector ".ss-empty-state h3", text: "Página não encontrada"
    assert_selector ".ss-empty-state p", text: "O endereço não existe ou mudou."
    assert_selector ".ss-empty-actions a.ss-btn-primary[href='/painel']", text: "Ir para o Painel"
  end

  test "500 (e qualquer outro status): ilustração de erro com role=alert e o texto de que já fomos avisados" do
    [500, 503, "x"].each do |status|
      render_inline(Ss::ErrorPageComponent.new(product: "Minhas Vendas", status:, home_url: "/"))
      assert_selector "main[data-status='500']"
      assert_selector ".ss-empty-state[data-illustration='error'][role='alert']"
      assert_selector "h3", text: "Algo deu errado do nosso lado"
      assert_selector "p", text: "Já fomos avisados. Tente de novo em instantes."
      assert_selector ".ss-error-code", text: "Erro 500"
    end
  end

  test "sem ícone: a inicial do produto (sem o Meu/Minhas); home_label, id e css do app" do
    render_inline(Ss::ErrorPageComponent.new(product: "Meu Financeiro", status: 404, home_url: "/entrar", home_label: "Entrar", id: "erro", css: "x"))
    assert_selector ".ss-error-mark", text: "F"
    assert_selector "main#erro.ss-error-page.x"
    assert_selector ".ss-btn-primary[href='/entrar']", text: "Entrar"
  end

  test "textos em en e es" do
    I18n.with_locale(:en) do
      render_inline(Ss::ErrorPageComponent.new(product: "X", status: 404))
      assert_selector "h3", text: "Page not found"
      assert_selector ".ss-btn-primary", text: "Go to the Dashboard"
    end
    I18n.with_locale(:es) do
      render_inline(Ss::ErrorPageComponent.new(product: "X", status: 500))
      assert_selector "h3", text: "Algo salió mal de nuestro lado"
    end
  end

  test "não depende de banco, sessão nem usuário (só parâmetros)" do
    src = Pathname(ComponentesUi::Engine.root).join("app/components/ss/error_page_component.rb").read
    refute_match(/current_user|session|ActiveRecord|current_tenant|ActsAsTenant/, src.lines.reject { _1.strip.start_with?("#") }.join)
  end

  test "layout: tema, densidade, CSS do produto, sem menu logado nem importmap" do
    layout = LAYOUT.read
    %w[ss_density_attrs ss_theme_color_tag(dark:\ true) ss_theme_head ss_density_head stylesheet_link_tag\ "tailwind"].each { assert_includes layout, _1 }
    refute_includes layout, "javascript_importmap_tags"
    refute_includes layout, "current_user"
    refute_includes layout, "AppShell"
  end
end

class V1340ErroPageTest < ActionDispatch::IntegrationTest
  test "a página de tela cheia sai no layout componentes_ui/error" do
    get "/erro/404"
    assert_response :ok
    assert_includes response.body, %(<html lang="pt-BR")
    assert_includes response.body, "<title>Página não encontrada — Meu Produto</title>"
    assert_includes response.body, %(media="(prefers-color-scheme: dark)")
    assert_includes response.body, "data-ss-theme-head"
    assert_match(%r{<link[^>]+tailwind}, response.body)
    assert_includes response.body, %(class="ss-error-page")
    get "/erro/500"
    assert_includes response.body, "Algo deu errado do nosso lado"
  end
end
