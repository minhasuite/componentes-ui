#!/usr/bin/env python3
"""v1.131.0: a trava da escala de fontes (6 degraus: 12, 14, 16, 20, 28, 34; skill ui-design §4).

    scripts/conferir-fontes.sh [raiz]              (modo pacote; raiz padrão: a do repo)
    scripts/conferir-fontes.sh --produto <raiz>    (v1.133.0, modo produto: <raiz>/lib de um app Flutter)

Sai com 1 se achar algo e com 2 se o uso estiver errado (no modo produto, <raiz>/lib que não existe).

Modo pacote: confere o que os produtos herdam (a vitrine rails/sample e os catálogos ficam de fora):

- flutter/lib/**/*.dart: número solto na expressão de `fontSize:`, de `d.font(...)` e do `size:` de
  `AppTheme.number(...)`, mesmo em várias linhas (multiplicar ou dividir outro tamanho passa). O tamanho vem do
  AppType (caption, detail, body, title, screenTitle, statNum), multiplicado pela densidade se for o caso.
- rails/app/assets/**/*.css: `font-size:` e o atalho `font:`. Só var(--ss-text-*) (também como limite de
  clamp/min/max), inherit/initial/unset/revert e 0. Número com unidade fixa (rem, px, em, pt, %, ex, ch), mesmo
  dentro de calc()/clamp(), reprova; unidade fluida (vw, vh, cqw, cqi...) no termo do meio passa. Outra var(),
  multiplicar ou dividir uma --ss-text-* e palavra de tamanho (small, larger...) reprovam.
- rails/app/**/*.{erb,rb,html}: `text-[<número>...]`, `text-lg` e `text-2xl` em diante (use text-caption …
  text-stat-num ou text-xs/sm/base/xl).

Exceção por linha, sempre com motivo: `// ss-font: ok <motivo>` (Dart), `/* ss-font: ok <motivo> */` (CSS) ou
`<%# ss-font: ok <motivo> %>` (view), no fim da linha ou sozinha na linha de cima. Hoje: Apple/Cupertino (HIG),
aspas decorativas, campo invisível do OTP, monograma/número pelo tamanho do componente, em relativo ao pai,
cartaz decorativo do login. Seção v1.131.0 do README.

Modo produto (v1.133.0, a CI de cada app; seção v1.133.0 do README): <raiz>/lib/**/*.dart com as mesmas regras
de Dart (sem os gerados *.g.dart, *.freezed.dart e *.mocks.dart) e, além delas, os 8 nomes antigos do AppType
(micro, label, meta, sub, set, md, lg, headerTitle) reprovam com o nome novo na mensagem, fora dos comentários;
`ss-font: ok` não libera nome antigo. No modo pacote essa regra não roda (o app_theme.dart declara os apelidos).
"""
import os
import re
import sys

MARCA = re.compile(r"ss-font:\s*ok\s+[^\s*%/][^*%]*")

# Dart: a expressão de `fontSize:` e do `size:` de `AppTheme.number(...)`, mesmo em várias linhas. Número solto
# na expressão (`13`, `head ? 13 : 13.5`, `d.font(15)`, `AppType.caption - 1`) reprova; número que só multiplica
# ou divide outro tamanho (`size * .4`, pelo tamanho do componente) ou que entra numa comparação (`r > 40`) passa.
DART_FONTSIZE = re.compile(r"\bfontSize\s*:")
DART_NUMBER = re.compile(r"\bnumber\(")
DART_SIZE = re.compile(r"\bsize\s*:")
DART_LITERAL = re.compile(r"(?<![\w$.])(?:\d+(?:\.\d+)?|\.\d+)(?![\w$.])")

# v1.133.0, modo produto: os apelidos @Deprecated do AppType (v1.131.0) e o nome novo de cada um (tabela da
# migração na seção v1.131.0 do README). Pega também com prefixo de import (`ui.AppType.label`).
APELIDOS = {
    "micro": "caption", "label": "caption", "meta": "caption",
    "sub": "detail", "set": "detail",
    "md": "body",
    "lg": "title", "headerTitle": "title",
}
DART_APELIDO = re.compile(r"\bAppType\.(" + "|".join(APELIDOS) + r")\b")
GERADOS = (".g.dart", ".freezed.dart", ".mocks.dart")

# CSS
CSS_DECL = re.compile(r"(?<![\w-])(font-size|font)\s*:\s*([^;{}]+)")
TEXT_VAR = re.compile(r"var\(\s*--ss-text-(?:caption|detail|body|title|screen-title|stat-num)\s*\)")
FAMILY_VAR = re.compile(r"var\(\s*--(?:ss-)?font-(?:sans|mono|display|serif)\s*\)")
FIXA = re.compile(r"(?<![\w.#-])\d*\.?\d+(rem|px|em|pt|%|ex|ch|pc|in|cm|mm|q)\b", re.I)
PALAVRAS = re.compile(r"\b(xx-small|x-small|small|medium|large|x-large|xx-large|xxx-large|smaller|larger)\b")
OK_SOZINHO = re.compile(r"^\s*(inherit|initial|unset|revert|revert-layer|0)\s*(!important)?\s*$")

# Views
VIEW_CLASSE = re.compile(r"\btext-(\[\s*\.?\d[^\]]*\]|lg|[2-9]xl)(?![\w-])")


def marcadas(linhas):
    """Linhas cobertas por uma marca: a da marca (com código) ou a de baixo (marca sozinha)."""
    cobertas = set()
    for i, l in enumerate(linhas, 1):
        if MARCA.search(l):
            resto = re.sub(r"/\*.*?\*/|<%#.*?%>|//.*$", "", l).strip()
            cobertas.add(i + 1 if not resto else i)
    return cobertas


def sem_comentarios_css(css):
    return re.sub(r"/\*.*?\*/", lambda m: re.sub(r"[^\n]", " ", m.group(0)), css, flags=re.S)


def problema_css(prop, valor):
    v = re.sub(r"!important", "", valor, flags=re.I).strip()
    if OK_SOZINHO.match(v):
        return None
    if prop == "font":
        if re.fullmatch(r"(inherit|initial|unset|revert|caption|icon|menu|message-box|small-caption|status-bar)", v):
            return None
        v = re.sub(r"/\s*[^\s,]+", " ", v)  # a entrelinha do atalho (font: 600 X/1.2 ...) não é tamanho
        v = FAMILY_VAR.sub(" ", v)
        v = re.sub(r"\"[^\"]*\"|'[^']*'", " ", v)  # família entre aspas
    if re.search(TEXT_VAR.pattern + r"\s*[*/]|[*/]\s*" + TEXT_VAR.pattern, v):
        return "degrau multiplicado ou dividido"
    v = TEXT_VAR.sub("T", v)
    if "var(" in v:
        return "var() que não é --ss-text-*"
    m = FIXA.search(v)
    if m:
        return f"{m.group(0)} literal"
    m = PALAVRAS.search(v)
    if m:
        return f"{m.group(0)} (palavra de tamanho)"
    if prop == "font-size" and "T" not in v and re.search(r"\d", v):
        return "número sem degrau"
    if prop == "font-size" and "T" not in v:
        return "sem var(--ss-text-*)"
    return None


def conferir_css(caminho, rel):
    texto = open(caminho, encoding="utf-8").read()
    cobertas = marcadas(texto.split("\n"))
    limpo = sem_comentarios_css(texto)
    achados = []
    for m in CSS_DECL.finditer(limpo):
        linha = limpo.count("\n", 0, m.start()) + 1
        if linha in cobertas:
            continue
        motivo = problema_css(m.group(1), m.group(2))
        if motivo:
            valor = " ".join(m.group(2).split())
            achados.append(f"{rel}:{linha}: {m.group(1)}: {valor} ({motivo})")
    return achados


def sem_comentarios_dart(texto):
    """Troca comentários // e /* */ por espaço, mantendo as posições (as aspas ficam como estão)."""
    def tira(m):
        return re.sub(r"[^\n]", " ", m.group(0))
    texto = re.sub(r"/\*.*?\*/", tira, texto, flags=re.S)
    return re.sub(r"(?<![:'\"])//[^\n]*", tira, texto)


def _expressao(texto, i):
    """A expressão que começa em i e vai até a vírgula, ')' ou ';' do mesmo nível."""
    nivel = 0
    for j in range(i, len(texto)):
        c = texto[j]
        if c in "([{":
            nivel += 1
        elif c in ")]}":
            if nivel == 0:
                return j
            nivel -= 1
        elif c in ",;" and nivel == 0:
            return j
    return len(texto)


def _numero_solto(expr):
    """O primeiro número da expressão que não está só multiplicando ou dividindo, ou None."""
    for m in DART_LITERAL.finditer(expr):
        antes = expr[: m.start()].rstrip()
        depois = expr[m.end():].lstrip()
        if antes.endswith(("*", "/")) or depois.startswith(("*", "/")):
            continue
        if antes.endswith(("<", ">", "=")) or depois.startswith(("<", ">", "=", "!")):
            continue
        return m.group(0)
    return None


def problemas_dart(texto):
    """[(posição, trecho)] de cada tamanho de fonte literal do código Dart (sem os comentários)."""
    limpo = sem_comentarios_dart(texto)
    achados = []
    for m in DART_FONTSIZE.finditer(limpo):
        fim = _expressao(limpo, m.end())
        if _numero_solto(limpo[m.end():fim]):
            achados.append((m.start(), limpo[m.start():fim]))
    for m in DART_NUMBER.finditer(limpo):
        fim = _expressao(limpo, m.end())
        while fim < len(limpo) and limpo[fim] == ",":
            fim = _expressao(limpo, fim + 1)
        for s in DART_SIZE.finditer(limpo, m.end(), fim):
            if _numero_solto(limpo[s.end():_expressao(limpo, s.end())]):
                achados.append((m.start(), limpo[m.start():fim + 1]))
                break
    return sorted(achados)


def conferir_dart(caminho, rel):
    texto = open(caminho, encoding="utf-8").read()
    cobertas = marcadas(texto.split("\n"))
    achados = []
    for pos, trecho in problemas_dart(texto):
        inicio = texto.count("\n", 0, pos) + 1
        fim = inicio + trecho.count("\n")
        if any(l in cobertas for l in range(inicio, fim + 1)):
            continue
        achados.append(f"{rel}:{inicio}: {' '.join(trecho.split())}")
    return achados


def conferir_apelidos(caminho, rel):
    """Cada nome antigo do AppType fora dos comentários (a marca ss-font: ok não libera)."""
    limpo = sem_comentarios_dart(open(caminho, encoding="utf-8").read())
    achados = []
    for m in DART_APELIDO.finditer(limpo):
        linha = limpo.count("\n", 0, m.start()) + 1
        antigo, novo = m.group(1), APELIDOS[m.group(1)]
        achados.append(f"{rel}:{linha}: AppType.{antigo} é nome antigo: use AppType.{novo}")
    return achados


def conferir_linhas(caminho, rel, padroes, comentario):
    linhas = open(caminho, encoding="utf-8").read().split("\n")
    cobertas = marcadas(linhas)
    achados = []
    for i, l in enumerate(linhas, 1):
        if i in cobertas or (comentario and l.lstrip().startswith(comentario)):
            continue
        for p in padroes:
            m = p.search(l)
            if m:
                achados.append(f"{rel}:{i}: {m.group(0).strip()}")
                break
    return achados


def arquivos(base, extensoes):
    for raiz, dirs, nomes in os.walk(base):
        dirs[:] = sorted(d for d in dirs if d not in ("builds", "node_modules"))
        for n in sorted(nomes):
            if n.endswith(extensoes):
                yield os.path.join(raiz, n)


def conferir(raiz):
    achados = []
    lib = os.path.join(raiz, "flutter", "lib")
    for a in arquivos(lib, (".dart",)):
        achados += conferir_dart(a, os.path.relpath(a, raiz))
    assets = os.path.join(raiz, "rails", "app", "assets")
    for a in arquivos(assets, (".css",)):
        achados += conferir_css(a, os.path.relpath(a, raiz))
    app = os.path.join(raiz, "rails", "app")
    for a in arquivos(app, (".erb", ".rb", ".html")):
        achados += conferir_linhas(a, os.path.relpath(a, raiz), [VIEW_CLASSE], None)
    return achados


def conferir_produto(raiz):
    """v1.133.0: <raiz>/lib de um app Flutter (literal de fonte e nome antigo do AppType)."""
    achados = []
    for a in arquivos(os.path.join(raiz, "lib"), (".dart",)):
        if a.endswith(GERADOS):
            continue
        rel = os.path.relpath(a, raiz)
        achados += conferir_dart(a, rel) + conferir_apelidos(a, rel)
    return achados


def main(argv):
    args = argv[1:]
    if args and args[0] == "--produto":
        if len(args) != 2:
            print("uso: conferir-fontes.sh --produto <raiz do app Flutter>", file=sys.stderr)
            return 2
        raiz = args[1]
        lib = os.path.join(raiz, "lib")
        if not os.path.isdir(lib):
            print(f"conferir-fontes: {os.path.abspath(lib)} não existe; --produto recebe a raiz do app Flutter "
                  "(a pasta do pubspec.yaml, com lib/ dentro)", file=sys.stderr)
            return 2
        achados = conferir_produto(raiz)
        if achados:
            print(f"Fonte fora da escala ou nome antigo do AppType ({len(achados)}). Use AppType.caption/detail/body/"
                  "title/screenTitle/statNum (nome antigo → novo: seção v1.131.0 do README do componentes-ui), ou "
                  "marque o literal com ss-font: ok <motivo>:")
            print("\n".join(achados))
            return 1
        print("conferir-fontes: ok (produto: lib)")
        return 0
    raiz = args[0] if args else os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    achados = conferir(raiz)
    if achados:
        print(f"Fonte fora da escala ({len(achados)}). Use AppType.caption/detail/body/title/screenTitle/statNum no "
              "app e var(--ss-text-caption|detail|body|title|screen-title|stat-num) ou text-caption … text-stat-num "
              "no web, ou marque a linha com ss-font: ok <motivo>:")
        print("\n".join(achados))
        return 1
    print("conferir-fontes: ok (flutter/lib, rails/app)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
