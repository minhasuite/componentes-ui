require "test_helper"
require_relative "../support/trava_espacamento"

# v1.142.0 · os CSS v14 em diante da gem na escala de espaçamento e a trava do CSS bloqueante para todos
# (minhasuite/issues#482, parte 5c da #447): nenhum CSS da gem com achado, sem multiplicador quebrado, as peças que
# mudaram de jeito e a seção no README.
class V11420WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")

  test "versão 1.142.0; seção no README acima da v1.141.0 e linha em Versões" do
    assert_equal "1.142.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.142.0"
    assert_includes REPO.join("flutter/lib/src/version.dart").read, "'1.142.0'"
    assert_includes Rails.root.join("Gemfile.lock").read, "componentes_ui (1.142.0)"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.142.0: os CSS v14 em diante na escala de espaçamento e a trava do CSS bloqueante para todos"
    assert_includes readme, "- `v1.142.0` ("
    assert_includes readme, "ref: v1.142.0"
    assert_operator readme.index("## v1.142.0"), :<, readme.index("## v1.141.0")
    secao = readme[/## v1\.142\.0.*?(?=\n## v1\.141\.0)/m]
    ["minhasuite/issues#447", "minhasuite/issues#482", "ss-space: ok", "mais de 4 px", "Nenhum produto precisa subir"].each do |t|
      assert_includes secao, t
    end
  end

  test "a seção da trava na v1.128.0 diz que reprova todos os CSS e lista as exceções" do
    trava = REPO.join("README.md").read[/### A trava do CSS.*?(?=\n## )/m]
    assert_includes trava, "Reprova todos os CSS da gem"
    refute_includes trava, "modo relatório"
    %w[.ss-heat .ss-proportion .ss-allot-bar .ss-ai-card .ss-agenda-event .ss-gantt-bar .ss-notice.is-unread .ss-prose].each do |c|
      assert_includes trava, "`#{c}"
    end
  end

  test "nenhum CSS da gem tem achado (nem multiplicador quebrado de densidade no respiro)" do
    achados = TravaEspacamento.conferir(TravaEspacamento.arquivos(CSS))
    assert_empty achados.map(&:to_s)
    assert_empty achados.select { |a| a.motivo.start_with?("multiplicador") }
  end

  test "peças que mudaram de jeito: furo por translate, listra e polegar acompanham, recuos pela largura do ícone" do
    v22 = CSS.join("v22_web.css").read
    assert_match(/\.ss-auth-sheet::before \{[^}]*top: -24px;[^}]*translate: -50% 0;/m, v22)
    refute_match(/\.ss-auth-sheet::before \{[^}]*margin-left/m, v22)
    assert_match(/\.ss-card\.has-stripe::before \{[^}]*width: 4px;/m, CSS.join("v19_2_web.css").read)
    assert_match(/\.ss-card\.has-stripe\.ss-card-pad \{ padding-left: calc\(var\(--ss-card-pad\) \+ 4px\); \}/,
                 CSS.join("v19_2_web.css").read)
    assert_match(/::-webkit-slider-thumb \{[^}]*width: 24px; height: 24px; margin-top: -8px;/m,
                 CSS.join("v19_paridade_web.css").read)
    assert_includes CSS.join("v19_produto.css").read, "calc(var(--ss-gap) + var(--ss-icon-tile) + .75rem)"
    assert_includes CSS.join("v1720_ai_inbox_footer_web.css").read,
                    "calc(var(--ss-item-icon-w) + var(--ss-gap) + .25rem)"
    assert_match(/\.ss-auth-poster \{[^}]*gap: 48px;/m, CSS.join("v170_cartaz_web.css").read)
    assert_includes CSS.join("v18_web.css").read, ".ss-combobox-box.has-lead > .ss-input { padding-left: 3rem; }"
  end
end
