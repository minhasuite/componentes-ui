require "test_helper"

# v1.135.0 · o ícone da MinhaSuite (a marca-mãe) na família (marca/icones), escolhido pelo usuário em 31/12/2026
# (minhasuite/issues#528): o ícone em contorno, o favicon em blocos cheios e o gerador que trata os dois.
class V11350WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  ICONES = REPO.join("marca/icones")
  CORES = %w[#8F80FF #FF8A5C #4FD08A #4FC8E0].freeze

  test "versão 1.135.0; seção no README acima da v1.134.0 e linha em Versões" do
    assert_equal "1.140.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.140.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.135.0: o ícone da MinhaSuite na família (marca/icones)"
    assert_includes readme, "- `v1.135.0` (31/12/2026): "
    assert_includes readme, "ref: v1.140.0"
    refute_includes readme, "ref: v1.134.0"
    assert_operator readme.index("## v1.135.0"), :<, readme.index("## v1.134.0")
  end

  test "minhasuite.svg: grade 2x2 nas quatro cores sobre a tinta, ponto da suíte e ids próprios" do
    svg = ICONES.join("minhasuite.svg").read
    assert_includes svg, 'viewBox="0 0 100 100"'
    assert_includes svg, "feDropShadow"
    assert_includes svg, '<circle cx="82" cy="18" r="3.2" fill="#B9ACFF"/>'
    CORES.each { |c| assert_includes svg, %(stroke="#{c}") }
    ids = svg.scan(/id="([^"]+)"/).flatten
    assert_equal %w[minhasuite-b minhasuite-s], ids.uniq.sort
    outros = (Dir[ICONES.join("*.svg")] - [ ICONES.join("minhasuite.svg").to_s ])
      .flat_map { |f| File.read(f).scan(/id="([^"]+)"/).flatten }
    assert_empty ids & outros, "id da marca-mãe repete o de outro ícone"
  end

  test "minhasuite-favicon.svg: blocos cheios sobre #1E1A38, sem sombra e sem ponto (16 a 48 px)" do
    svg = ICONES.join("minhasuite-favicon.svg").read
    assert_includes svg, 'viewBox="0 0 100 100"'
    assert_includes svg, 'fill="#1E1A38"'
    CORES.each { |c| assert_includes svg, %(fill="#{c}") }
    refute_includes svg, "feDropShadow"
    refute_includes svg, "<circle"
  end

  test "o gerador: favicon próprio, cor fixa, avatares de perfil, --todos sem o favicon e o .ico um tamanho por vez" do
    mjs = ICONES.join("gerar.mjs").read
    assert_includes mjs, "minhasuite: { cor: '#1E1A38', perfil: [512, 800], cabecalho: [4096, 2048] }"
    assert_includes mjs, "!f.endsWith('-favicon.svg')"
    assert_includes mjs, "-favicon.svg`"
    assert_includes mjs, "perfil/avatar-${size}.png"
    refute_includes mjs, "Promise.all", "o .ico saía com os 16 e 32 px recortados do 48 (capturas paralelas na mesma página)"
    assert_includes ICONES.join("gerar").read, "-favicon"
  end

  test "README dos ícones documenta a marca-mãe e o checklist dos perfis" do
    leia = ICONES.join("README.md").read
    assert_includes leia, "| `minhasuite.svg` |"
    assert_includes leia, "| `minhasuite-favicon.svg` |"
    assert_includes leia, "perfil/avatar-512.png"
    assert_includes leia, "perfil/avatar-800.png"
    assert_includes leia, "perfil/play-cabecalho-4096x2048.jpg"
    assert_includes leia, "#1E1A38"
    assert_includes leia, "## Marca-mãe (MinhaSuite)"
  end
end
