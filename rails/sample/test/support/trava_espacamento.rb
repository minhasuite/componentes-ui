# v1.128.0: a trava da escala de espaçamento no CSS da gem (o par do conferir_espacamento do Flutter).
# Ruby puro (sem Rails), para rodar também fora do teste:
#   ruby -r ./test/support/trava_espacamento -e 'puts TravaEspacamento.conferir(TravaEspacamento.arquivos("../app/assets/tailwind/componentes_ui"))'
#
# Confere padding/margin (e os -*), gap, row-gap, column-gap e scroll-padding*, também dentro de @media e @keyframes.
# Passam: 0, auto, inherit/initial/unset; 4, 8, 12, 16, 24, 32, 48 px (ou o mesmo em rem, base 16); acima de 48,
# múltiplos de 8; o negativo desses; %, vw, vh, dvh, svh; env(...); var(...). Em calc/min/max/clamp cada literal com
# unidade segue a regra, e multiplicador ou divisor não inteiro num token de respiro (--ss-gap, --ss-pad-x, --ss-pad-y,
# --ss-row-py, --ss-card-pad) reprova. Exceção: /* ss-space: ok <motivo> */ no fim da linha ou sozinha na de cima.
require "set"

module TravaEspacamento
  ESCALA = [0, 4, 8, 12, 16, 24, 32, 48].freeze
  PROPRIEDADES = /(?<![\w-])((?:padding|margin|scroll-padding)(?:-(?:top|right|bottom|left|inline|block)(?:-(?:start|end))?)?|gap|row-gap|column-gap)\s*:\s*([^;{}]+)/m
  MARCA = %r{/\*\s*ss-space:\s*ok\s+[^\s*][^*]*\*/}
  TOKENS = /var\(\s*--ss-(?:gap|pad-x|pad-y|row-py|card-pad)\s*\)/
  NUMERO = /(?<![\w.#-])(-?)(\d*\.?\d+)([a-z%]*)/i
  FLUIDAS = %w[% vw vh dvh svh lvh vmin vmax].freeze

  Achado = Struct.new(:arquivo, :linha, :propriedade, :valor, :motivo) do
    def to_s = "#{arquivo}:#{linha}:#{propriedade}: #{valor} (#{motivo})"
  end

  module_function

  # Os CSS de uma pasta (todos os *.css, sem lista de inclusão): o que o teste bloqueante confere (v1.141.0).
  def arquivos(pasta)
    Dir[File.join(pasta.to_s, "*.css")].sort
  end

  def conferir(arquivos)
    arquivos.flat_map { |a| conferir_texto(File.read(a), File.basename(a)) }
  end

  # Achados de um CSS. Os comentários saem antes (trocados por espaços, a numeração das linhas fica igual).
  def conferir_texto(css, nome = "css")
    linhas = css.lines
    marcadas = linhas_marcadas(linhas)
    limpo = css.gsub(%r{/\*.*?\*/}m) { |c| c.gsub(/[^\n]/, " ") }
    achados = []
    limpo.scan(PROPRIEDADES) do
      m = Regexp.last_match
      linha = limpo[0...m.begin(0)].count("\n") + 1
      next if marcadas.include?(linha)

      prop = m[1]
      valor = m[2].sub(/!important/i, "").strip.gsub(/\s+/, " ")
      problemas(valor).each { |motivo| achados << Achado.new(nome, linha, prop, valor, motivo) }
    end
    achados
  end

  # A marca vale para a linha dela (com código) ou para a de baixo (quando está sozinha). Sem motivo não vale.
  def linhas_marcadas(linhas)
    linhas.each_with_index.each_with_object(Set.new) do |(l, i), set|
      next unless l.match?(MARCA)

      sozinha = l.gsub(%r{/\*.*?\*/}, "").strip.empty?
      set << (sozinha ? i + 2 : i + 1)
    end
  end

  def problemas(valor)
    erros = []
    valor.scan(/(#{TOKENS.source})\s*[*\/]\s*(-?\d*\.?\d+)|(-?\d*\.?\d+)\s*\*\s*(#{TOKENS.source})/) do
      n = Regexp.last_match[2] || Regexp.last_match[3]
      erros << "multiplicador #{n} num token de respiro" unless n.to_f == n.to_f.round
    end
    resto = sem_funcoes_opacas(valor)
    resto.scan(NUMERO) do
      _, num, unidade = Regexp.last_match.captures
      erros << "#{num}#{unidade} fora da escala" unless literal_ok?(num.to_f, unidade.downcase, resto, Regexp.last_match)
    end
    erros
  end

  # var(...) e env(...) não se conferem por dentro (env é a área segura; var é token).
  def sem_funcoes_opacas(valor)
    v = valor.dup
    loop do
      novo = v.gsub(/\b(?:var|env)\((?:[^()]|\([^()]*\))*\)/, "T")
      break if novo == v

      v = novo
    end
    v
  end

  def literal_ok?(num, unidade, _resto, _m)
    return true if num.zero?
    return true if FLUIDAS.include?(unidade)
    return true if unidade.empty? # número puro: multiplicador/divisor de calc (o de token já foi conferido)

    px = case unidade
         when "px" then num
         when "rem" then num * 16
         else return false
         end
    px = px.abs.round(4)
    return true if ESCALA.include?(px)

    px > 48 && (px % 8).zero?
  end

  # Contagem por arquivo, para o relatório dos CSS que ainda não estão na escala.
  def contagem(achados)
    achados.group_by(&:arquivo).transform_values(&:size).sort_by { |a, n| [-n, a] }
  end
end
