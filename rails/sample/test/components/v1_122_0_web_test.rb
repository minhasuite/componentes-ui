require "test_helper"

# v1.122.0 · a família de ícones (marca/icones) e o ss_app_icons_tag (minhasuite/issues#431).
# A conta dos caminhos e do escape fica em rails/test/helpers_test.rb; aqui, o helper no view, a pasta e a documentação.
class V11220WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  PRODUTOS = %w[meu-financeiro minhas-vendas meu-gestor minha-eva meu-personal minha-automacao meu-cultivo
                minhas-compras minhas-viagens meu-tempo meu-contador].freeze
  MARCA_MAE = %w[minhasuite minhasuite-favicon].freeze # v1.135.0 (minhasuite/issues#528)

  test "versão 1.122.0; seção no README, linha em Versões, tabela de helpers e paridade" do
    assert_equal "1.139.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.122.0: a família de ícones da suíte (marca/icones) e os ícones do produto no head (ss_app_icons_tag)"
    assert_includes readme, "- `v1.122.0` ("
    assert_includes readme, "| Ícones do produto no head (aba, `.ico`, iPhone, PWA) |"
    assert_operator readme.index("## v1.122.0"), :<, readme.index("## v1.121.0")
    assert_includes REPO.join("paridade.yml").read, "v1.122.0: sem par novo, só o helper ss_app_icons_tag"
  end

  test "a família mora em marca/icones com os 11 SVGs (mais os 2 da marca-mãe), a prévia, o gerador e o README; os PNG gerados ficam fora do git" do
    pasta = REPO.join("marca/icones")
    PRODUTOS.each do |p|
      svg = pasta.join("#{p}.svg").read
      assert_includes svg, 'viewBox="0 0 100 100"', p
      assert_includes svg, "feDropShadow", p
      assert_includes svg, '<circle cx="82" cy="18" r="3.2"', p
    end
    assert_equal (PRODUTOS + MARCA_MAE).sort, Dir[pasta.join("*.svg")].map { |f| File.basename(f, ".svg") }.sort
    assert pasta.join("familia.png").file?
    assert pasta.join("gerar").executable?
    assert pasta.join("gerar.mjs").file?
    assert_includes pasta.join(".gitignore").read, "saida/"
    leia = pasta.join("README.md").read
    %w[icon_fg.png icon_bg.png icon_mono.png splash.png icon-512.png favicon.ico apple-touch-icon.png icon-maskable-512.png cores.json].each do |a|
      assert_includes leia, a
    end
    assert_includes leia, "mcr.microsoft.com/playwright:v1.56.1-noble"
  end

  test "o helper responde no view com os 4 links e o ss_favicon_tag segue igual" do
    view = vc_test_controller.view_context
    html = view.ss_app_icons_tag
    assert_includes html, '<link rel="icon" href="/icon.svg" type="image/svg+xml">'
    assert_includes html, '<link rel="icon" href="/favicon.ico" sizes="any">'
    assert_includes html, '<link rel="apple-touch-icon" href="/apple-touch-icon.png" sizes="180x180">'
    assert_includes html, '<link rel="manifest" href="/manifest.webmanifest">'
    refute_includes view.ss_app_icons_tag(manifest: nil), "manifest"
    assert_equal '<link rel="icon" href="/icon.svg" type="image/svg+xml">', view.ss_favicon_tag
  end
end
