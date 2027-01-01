require "test_helper"
require_relative "../support/trava_espacamento"

# v1.128.0 · a trava do CSS (minhasuite/issues#451, parte 5a da #447): padding, margin, gap e scroll-padding dos CSS da
# gem só com a escala SsSpace (4, 8, 12, 16, 24, 32, 48; acima de 48, múltiplos de 8), igual ao conferir_espacamento do
# Flutter. Os arquivos de MIGRADOS reprovam; os demais só relatam a contagem (SS_SPACE_RELATORIO=1 lista tudo).
# Exceção na linha: /* ss-space: ok <motivo> */ no fim dela ou sozinha na linha de cima.
class TravaEspacamentoTest < ActiveSupport::TestCase
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")

  # Parte 5a (v1.128.0) e 5b (v1.140.0, minhasuite/issues#481) de minhasuite/issues#447 feitas; falta a 5c (v14_* a v28_*,
  # v120/v121, v140–v180, v19_*, v1370 em diante e v11010+), que aumenta esta lista até ela cobrir todos os CSS da gem.
  MIGRADOS = %w[
    engine.css v09_fundacao.css v09_layout.css v09_dados.css v09_cards.css v09_forms.css v09_feedback.css
    v09_acabamento.css safe_area_web.css
    v10_controles.css v10_dados.css v10_casa.css v10_estrutura.css v10_web.css v10_1_web.css v10_2_web.css
    v10_3_web.css v11_densidade.css v12_web.css v13_web.css
    v1100_web.css v1110_web.css v1120_web.css v1130_web.css v1140_web.css v1141_web.css v1142_web.css v1147_web.css
    v1160_novidades_web.css v1170_menu_botao_web.css v1180_campos_web.css v1200_login_web.css v1210_vazio_web.css
    v1220_escala_web.css v1240_filtros_web.css v1250_painel_web.css v1260_escala_pessoa_web.css
    v1270_sino_acoes_web.css v1330_filtros_web.css v1340_erro_web.css
  ].freeze
  EXCECOES_MAX = 20

  def achados(css) = TravaEspacamento.conferir_texto(css, "t.css")
  def valores(css) = achados(css).map { |a| [a.linha, a.propriedade] }

  test "os CSS migrados não têm padding, margin nem gap fora da escala" do
    MIGRADOS.each { |a| assert CSS.join(a).exist?, "#{a} existe" }
    erros = TravaEspacamento.conferir(MIGRADOS.map { |a| CSS.join(a).to_s })
    assert_empty erros, "Fora da escala (arquivo:linha:valor). Use o passo mais perto da escala, um token " \
                        "(var(--ss-gap|--ss-pad-x|--ss-pad-y|--ss-row-py|--ss-card-pad)) ou marque a linha com " \
                        "/* ss-space: ok <motivo> */:\n#{erros.map(&:to_s).join("\n")}"
  end

  test "no máximo #{EXCECOES_MAX} exceções nos CSS migrados, todas com motivo" do
    marcas = MIGRADOS.flat_map { |a| CSS.join(a).read.scan(%r{/\*\s*ss-space:\s*ok\b[^*]*\*/}) }
    assert_operator marcas.size, :<=, EXCECOES_MAX, marcas.join("\n")
    marcas.each { |m| assert_match(/ok\s+\S{3,}/, m, "marca sem motivo: #{m}") }
  end

  test "os outros CSS da gem ficam em modo relatório (contagem por arquivo)" do
    outros = Dir[CSS.join("*.css")].reject { |a| MIGRADOS.include?(File.basename(a)) }.sort
    refute_empty outros
    todos = TravaEspacamento.conferir(outros)
    contagem = TravaEspacamento.contagem(todos)
    linhas = contagem.map { |a, n| format("  %-36s %d", a, n) }
    if ENV["SS_SPACE_RELATORIO"].present?
      puts "\ntrava do CSS (relatório): #{todos.size} fora da escala\n#{todos.map(&:to_s).join("\n")}"
    else
      puts "\ntrava do CSS: #{todos.size} fora da escala em #{contagem.size} arquivos ainda não migrados " \
           "(SS_SPACE_RELATORIO=1 lista arquivo:linha:valor)\n#{linhas.first(10).join("\n")}"
    end
    assert_kind_of Integer, todos.size
  end

  test "propriedades conferidas e as que ficam de fora" do
    css = <<~CSS
      .a { padding: 10px; margin-top: .35rem; gap: .6rem; row-gap: 3px; column-gap: 5px; }
      .b { padding-inline: 10px; margin-block-start: 10px; scroll-padding-top: 10px; padding-left: 10px; }
      .c { top: 3px; inset: -40% -10%; left: 10px; --ss-x: .35rem; width: 10px; height: 10px; border-radius: 10px; font-size: 10px; }
    CSS
    props = achados(css).map(&:propriedade)
    assert_equal %w[padding margin-top gap row-gap column-gap padding-inline margin-block-start scroll-padding-top padding-left], props
  end

  test "comentário não conta e @media/@keyframes contam" do
    css = <<~CSS
      /* padding: 10px; */
      .a { color: red; } /* gap: 3px */
      @media (min-width: 640px) { .b { padding: 10px; } }
      @keyframes k { from { margin-left: 6px; } to { margin-left: 0; } }
    CSS
    assert_equal [[3, "padding"], [4, "margin-left"]], valores(css)
  end

  test "valores que passam" do
    ok = [
      "0", "auto", "inherit", "initial", "unset", "0 auto", "4px 8px 12px 16px", "24px 32px 48px", "56px", "64px 80px",
      ".25rem .5rem .75rem 1rem", "1.5rem 2rem 3rem", "3.5rem 4rem 5rem", "-8px", "-.5rem", "-3.5rem", "50%", "2vw 3vh",
      "10dvh 5svh", "env(safe-area-inset-bottom)", "var(--ss-pad-x)", "var(--qualquer, 10px)",
      "calc(1rem + env(safe-area-inset-top, 0px))", "max(1rem, env(safe-area-inset-left))", "clamp(1rem, 3vw, 2rem)",
      "calc(5rem + env(safe-area-inset-bottom, 0px))", "calc(var(--ss-gap) * 2)", "calc(var(--ss-pad-x) / 2)",
      "calc(-1 * var(--ss-gap))", "calc(100% - 2rem)", "0 !important"
    ]
    ok.each { |v| assert_empty achados(".x { padding: #{v}; }"), v }
  end

  test "valores que reprovam" do
    ruins = [
      "10px", ".35rem", "1.1rem", "2.6rem", "52px", "3.25rem", "-6px", "1px", "2px", ".5em", "4mm",
      "calc(var(--ss-pad-x) * .85)", "calc(var(--ss-card-pad) * 1.2)", "calc(.9 * var(--ss-gap))",
      "calc(var(--ss-row-py) / 1.5)", "calc(100% - 10px)", "max(.7rem, env(safe-area-inset-left))", "clamp(.9rem, 3vw, 2rem)",
      "calc(var(--s) / 2 + .35rem)"
    ]
    ruins.each { |v| refute_empty achados(".x { padding: #{v}; }"), v }
  end

  test "a mensagem diz arquivo, linha e valor" do
    a = TravaEspacamento.conferir_texto(".a { color: red; }\n.b { margin: 0 .35rem; }\n", "engine.css").first
    assert_equal "engine.css:2:margin: 0 .35rem (.35rem fora da escala)", a.to_s
  end

  test "marca de exceção no fim da linha ou sozinha na de cima; sem motivo não vale" do
    assert_empty achados(".a { padding: 1.5px; } /* ss-space: ok borda em degradê */")
    assert_empty achados("/* ss-space: ok fresta da malha */\n.a { gap: 3px; }")
    refute_empty achados(".a { padding: 1.5px; } /* ss-space: ok */")
    refute_empty achados("/* ss-space: ok fresta */\n\n.a { gap: 3px; }")
    assert_equal [[2, "gap"]], valores(".a { gap: 3px; } /* ss-space: ok fresta */\n.b { gap: 3px; }")
  end
end
