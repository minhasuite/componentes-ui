require "test_helper"

# v1.124.0 · a escala de espaçamento (minhasuite/issues#447): a densidade do web nos mesmos px do SsDensity do Flutter
# e só com valores da escala (o teste dos valores fica no v11_densidade_test), a régua e as três densidades no
# catálogo (seção ss-space) e a seção no README.
class V11240WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")

  test "versão 1.124.0; seção no README, linha em Versões e catálogo" do
    assert_equal "1.135.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.135.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.124.0: escala de espaçamento (SsSpace)"
    assert_includes readme, "- `v1.124.0` ("
    assert_operator readme.index("## v1.124.0"), :<, readme.index("## v1.123.0")
    cat = REPO.join("rails/catalogo/index.html").read
    assert_includes cat, %(data-comp="ss-space")
    %w[regua compacta padrao confortavel].each do |e|
      assert_match(/data-comp="ss-space".*?data-estado="#{e}"/m, cat)
    end
    %w[p-1 p-2 p-3 p-4 p-6 p-8 p-12].each { |c| assert_match(/data-comp="ss-space".*?>#{c} · /m, cat) }
  end

  test "tabela de equivalência web e app no topo do CSS da densidade" do
    css = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui/v11_densidade.css").read
    topo = css[%r{\A/\*.*?\*/}m]
    %w[--ss-gap --ss-row-py --ss-pad-x --ss-card-pad --ss-pad-y gap rowPadV padX cardPad].each do |t|
      assert_includes topo, t
    end
  end
end
