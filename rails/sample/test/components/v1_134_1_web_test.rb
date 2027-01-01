require "test_helper"

# v1.134.1 · ids únicos nos SVGs da família de ícones (marca/icones) e a trava na CI (minhasuite/issues#431, #522).
# O comportamento da trava é provado em scripts/test_conferir_ids_svg.py; aqui, a versão, a documentação e a CI.
class V11341WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")

  test "versão 1.135.0; seção v1.134.1 no README acima da v1.134.0 e linha em Versões com os dois cards" do
    assert_equal "1.140.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.134.1: ids únicos nos SVGs da família de ícones (marca/icones) e a trava na CI"
    assert_operator readme.index("## v1.134.1"), :<, readme.index("## v1.134.0")
    linha = readme.lines.find { |l| l.start_with?("- `v1.134.1` (") }
    assert linha, "linha da v1.134.1 em Versões"
    assert_includes linha, "minhasuite/issues#431"
    assert_includes linha, "minhasuite/issues#522"
  end

  test "a regra dos ids está no README dos ícones e a trava roda no job gerados da CI" do
    leia = REPO.join("marca/icones/README.md").read
    assert_includes leia, "**Ids únicos com o prefixo do produto**"
    assert_includes leia, "scripts/conferir-ids-svg.py"
    ci = REPO.join(".github/workflows/ci.yml").read
    gerados = ci[/^  gerados:.*?(?=^  \S|\z)/m]
    assert_includes gerados, "python3 scripts/conferir-ids-svg.py"
    assert_includes gerados, "python3 scripts/test_conferir_ids_svg.py"
  end

  test "todo id dos SVGs da família tem o prefixo do produto e nenhum se repete" do
    vistos = {}
    Dir[REPO.join("marca/icones/*.svg")].each do |f|
      prefixo = "#{File.basename(f, '.svg').delete('-')}-"
      File.read(f).scan(/\sid="([^"]+)"/).flatten.each do |id|
        assert id.start_with?(prefixo), "#{File.basename(f)}: #{id}"
        assert_nil vistos[id], "#{id} em #{vistos[id]} e #{File.basename(f)}"
        vistos[id] = File.basename(f)
      end
    end
    assert_operator vistos.size, :>=, 30
  end
end
