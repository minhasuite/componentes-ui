require "test_helper"
require_relative "../support/trava_espacamento"

# v1.140.0 · os CSS v10 a v13 e v1100 a v1340 da gem na escala de espaçamento (minhasuite/issues#481, parte 5b da #447):
# os 31 arquivos na lista MIGRADOS da trava (trava_espacamento_test.rb), sem multiplicador quebrado, e a seção no README.
class V11400WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  PARTE_5B = %w[
    v10_controles v10_dados v10_casa v10_estrutura v10_web v10_1_web v10_2_web v10_3_web v11_densidade v12_web v13_web
    v1100_web v1110_web v1120_web v1130_web v1140_web v1141_web v1142_web v1147_web v1160_novidades_web
    v1170_menu_botao_web v1180_campos_web v1200_login_web v1210_vazio_web v1220_escala_web v1240_filtros_web
    v1250_painel_web v1260_escala_pessoa_web v1270_sino_acoes_web v1330_filtros_web v1340_erro_web
  ].map { |a| "#{a}.css" }.freeze

  test "versão 1.140.0; seção no README acima da v1.139.0 e linha em Versões" do
    assert_equal "1.140.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.140.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.140.0: os CSS v10 a v13 e v1100 a v1340 da gem na escala de espaçamento"
    assert_includes readme, "- `v1.140.0` ("
    assert_includes readme, "ref: v1.140.0"
    assert_operator readme.index("## v1.140.0"), :<, readme.index("## v1.139.0")
    secao = readme[/## v1\.140\.0.*?(?=\n## v1\.139\.0)/m]
    ["minhasuite/issues#447", "minhasuite/issues#481", "SS_SPACE_RELATORIO=1", "ss-space: ok", "MIGRADOS"].each do |t|
      assert_includes secao, t
    end
    PARTE_5B.each { |a| assert_includes secao, "`#{a}`" }
  end

  test "os 31 CSS da parte 5b estão na lista MIGRADOS da trava" do
    assert_equal 31, PARTE_5B.size
    migrados = Pathname(__dir__).join("trava_espacamento_test.rb").read[/MIGRADOS = %w\[(.*?)\]/m, 1].split
    PARTE_5B.each do |a|
      assert CSS.join(a).exist?, "#{a} existe"
      assert_includes migrados, a
    end
  end

  test "multiplicador quebrado de densidade saiu do respiro dos 31 CSS" do
    achados = TravaEspacamento.conferir(PARTE_5B.map { |a| CSS.join(a).to_s })
    assert_empty achados.select { |a| a.motivo.start_with?("multiplicador") }.map(&:to_s)
  end

  test "peças que mudaram de jeito: cursor por translate, recuo da agenda pelas larguras e o sino alinhado" do
    dados = CSS.join("v10_dados.css").read
    assert_match(/\.ss-tc-cursor \{[^}]*translate: -50% 0;/m, dados)
    assert_match(/\.ss-agl-empty \{[^}]*var\(--ss-agl-tw, 3\.2rem\) \+ \.75rem \+ var\(--ss-agl-bw\) \+ \.75rem/m, dados)
    assert_match(/\.ss-bell-item \{[^}]*gap: \.75rem;[^}]*padding: \.5rem \.75rem;/m, CSS.join("v152_sino_web.css").read)
    assert_match(/\.ss-bell-actions\.has-icon \{ padding-left: calc\(\.75rem \+ var\(--ss-icon-tile\) \+ \.75rem\); \}/,
                 CSS.join("v1270_sino_acoes_web.css").read)
  end
end
