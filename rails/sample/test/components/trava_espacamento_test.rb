require "test_helper"
require_relative "../support/trava_espacamento"
require "tmpdir"

# v1.128.0 · a trava do CSS (minhasuite/issues#451, parte 5a da #447): padding, margin, gap e scroll-padding dos CSS da
# gem só com a escala SsSpace (4, 8, 12, 16, 24, 32, 48; acima de 48, múltiplos de 8), igual ao conferir_espacamento do
# Flutter. Desde a v1.142.0 (parte 5c, minhasuite/issues#482) reprova todos os CSS da pasta, inclusive arquivo novo, sem
# lista de migrados (SS_SPACE_RELATORIO=1 lista tudo o que conferiu).
# Exceção na linha: /* ss-space: ok <motivo> */ no fim dela ou sozinha na linha de cima.
class TravaEspacamentoTest < ActiveSupport::TestCase
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  EXCECOES_MAX = 20

  def achados(css) = TravaEspacamento.conferir_texto(css, "t.css")
  def valores(css) = achados(css).map { |a| [a.linha, a.propriedade] }

  def mensagem(erros)
    "Fora da escala (arquivo:linha:valor). Use o passo mais perto da escala, um token " \
      "(var(--ss-gap|--ss-pad-x|--ss-pad-y|--ss-row-py|--ss-card-pad)) ou marque a linha com " \
      "/* ss-space: ok <motivo> */:\n#{erros.map(&:to_s).join("\n")}"
  end

  test "nenhum CSS da gem tem padding, margin nem gap fora da escala" do
    arquivos = TravaEspacamento.arquivos(CSS)
    refute_empty arquivos
    erros = TravaEspacamento.conferir(arquivos)
    puts "\ntrava do CSS (relatório): #{arquivos.size} CSS, #{erros.size} fora da escala\n#{erros.map(&:to_s).join("\n")}" if ENV["SS_SPACE_RELATORIO"].present?
    assert_empty erros, mensagem(erros)
  end

  test "a trava lê todos os CSS da pasta, sem lista de inclusão" do
    assert_equal Dir[CSS.join("*.css")].size, TravaEspacamento.arquivos(CSS).size
    assert_equal Dir[CSS.join("*.css")].sort, TravaEspacamento.arquivos(CSS)
  end

  test "um CSS novo fora da escala quebra a trava; um certo na mesma pasta não" do
    Dir.mktmpdir do |pasta|
      File.write(File.join(pasta, "v9999_novo_web.css"), "@layer components {\n  .ss-novo { padding: 10px; }\n}\n")
      File.write(File.join(pasta, "v9998_certo_web.css"), "@layer components {\n  .ss-certo { padding: 8px var(--ss-pad-x); }\n}\n")
      arquivos = TravaEspacamento.arquivos(pasta)
      assert_equal Dir[File.join(pasta, "*.css")].size, arquivos.size
      erros = TravaEspacamento.conferir(arquivos)
      assert_equal ["v9999_novo_web.css:2:padding: 10px (10px fora da escala)"], erros.map(&:to_s)
      assert_empty erros.select { |e| e.arquivo == "v9998_certo_web.css" }
    end
  end

  test "no máximo #{EXCECOES_MAX} exceções em todos os CSS da gem, todas com motivo" do
    marcas = TravaEspacamento.arquivos(CSS).flat_map { |a| File.read(a).scan(%r{/\*\s*ss-space:\s*ok\b[^*]*\*/}) }
    assert_operator marcas.size, :<=, EXCECOES_MAX, marcas.join("\n")
    marcas.each { |m| assert_match(/ok\s+\S{3,}/, m, "marca sem motivo: #{m}") }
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
