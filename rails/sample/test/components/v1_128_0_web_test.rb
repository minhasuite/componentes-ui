require "test_helper"

# v1.128.0 · o CSS da gem na escala de espaçamento (minhasuite/issues#451, parte 5a da #447): engine.css, os v09_* e o
# safe_area_web.css sem respiro fora da escala, a trava do CSS (trava_espacamento_test.rb) e a seção no README.
class V11280WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")

  test "versão 1.128.0; seção no README acima da anterior e linha em Versões" do
    assert_equal "1.139.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.139.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.128.0: o CSS da gem na escala de espaçamento e a trava do CSS"
    assert_includes readme, "- `v1.128.0` ("
    assert_operator readme.index("## v1.128.0"), :<, readme.index("## v1.127.0")
    secao = readme[/## v1\.128\.0.*?(?=\n## v1\.127\.0)/m]
    ["SS_SPACE_RELATORIO=1", "ss-space: ok", "trava_espacamento_test.rb", "minhasuite/issues#447"].each do |t|
      assert_includes secao, t
    end
  end

  test "multiplicador quebrado de densidade saiu dos CSS migrados" do
    %w[engine.css v09_layout.css v09_dados.css v09_cards.css v09_forms.css v09_feedback.css safe_area_web.css].each do |a|
      refute_match(/var\(--ss-(gap|pad-x|pad-y|row-py|card-pad)\)\s*\*\s*\.\d/, CSS.join(a).read, a)
    end
  end

  test "peças que mudaram: marcador centralizado por translate, campo e escolha nos tokens" do
    engine = CSS.join("engine.css").read
    assert_match(/\.ss-progress::after \{[^}]*translate: -50% 0;/m, engine)
    assert_match(/\.ss-compare::after \{[^}]*translate: -50% 0;/m, engine)
    assert_match(/\.ss-input \{[^}]*padding: var\(--ss-pad-y\) var\(--ss-pad-x\);/m, engine)
    assert_match(/\.ss-choice \{[^}]*padding: var\(--ss-pad-y\) 3rem var\(--ss-pad-y\) var\(--ss-pad-x\);/m, engine)
    assert_match(/\.ss-wizard-steps li\[data-wz\]::after \{[^}]*translate: -50% -50%;/m, CSS.join("v09_forms.css").read)
  end
end
