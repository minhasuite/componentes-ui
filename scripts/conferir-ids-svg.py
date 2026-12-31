#!/usr/bin/env python3
"""v1.134.1: a trava dos ids dos SVGs da família de ícones (marca/icones/*.svg; minhasuite/issues#522).

Dois ícones inline na mesma página dividem o espaço de ids do documento: se repetem um id (sombra, degradê,
máscara), um pega a cor ou a sombra do outro. Reprova (sai com 1), dizendo arquivo e id:
  1. id repetido no mesmo arquivo;
  2. o mesmo id em dois arquivos;
  3. referência (url(#x) em qualquer atributo, href="#x", xlink:href="#x") sem o id x no próprio arquivo;
  4. id sem o prefixo do produto (o nome do arquivo sem hífen + '-': minhas-vendas.svg -> minhasvendas-).
Id definido e não usado é permitido. Só biblioteca padrão.

Uso: python3 scripts/conferir-ids-svg.py [pasta]     (padrão: marca/icones, relativo à raiz do repo)
"""
import os
import re
import sys
from collections import defaultdict

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PADRAO = os.path.join(RAIZ, "marca", "icones")

ID = re.compile(r"""\sid\s*=\s*["']([^"']*)["']""")
URL = re.compile(r"""url\(\s*["']?#([^)"'\s]+)["']?\s*\)""")
HREF = re.compile(r"""\s(?:xlink:)?href\s*=\s*["']#([^"']*)["']""")


def prefixo(nome):
    return os.path.splitext(nome)[0].replace("-", "") + "-"


def conferir(pasta):
    """Devolve a lista de erros (texto), vazia se tudo está certo."""
    erros = []
    donos = defaultdict(list)  # id -> arquivos que o definem
    arquivos = sorted(f for f in os.listdir(pasta) if f.endswith(".svg"))
    for nome in arquivos:
        with open(os.path.join(pasta, nome), encoding="utf-8") as f:
            texto = f.read()
        ids = ID.findall(texto)
        vistos = set()
        pre = prefixo(nome)
        for i in ids:
            if i in vistos:
                erros.append(f"{nome}: id repetido no arquivo: {i}")
                continue
            vistos.add(i)
            donos[i].append(nome)
            if not i.startswith(pre):
                erros.append(f"{nome}: id sem o prefixo do produto ({pre}): {i}")
        for ref in sorted(set(URL.findall(texto)) | set(HREF.findall(texto))):
            if ref not in vistos:
                erros.append(f"{nome}: referência a id que não existe no arquivo: #{ref}")
    for i, nomes in sorted(donos.items()):
        if len(nomes) > 1:
            erros.append(f"{', '.join(nomes)}: o mesmo id em mais de um arquivo: {i}")
    return erros, len(arquivos)


def main(argv):
    pasta = argv[1] if len(argv) > 1 else PADRAO
    if not os.path.isdir(pasta):
        print(f"conferir-ids-svg: pasta não existe: {pasta}", file=sys.stderr)
        return 2
    erros, n = conferir(pasta)
    if n == 0:
        print(f"conferir-ids-svg: nenhum SVG em {pasta}", file=sys.stderr)
        return 2
    for e in erros:
        print(e)
    if erros:
        print(f"conferir-ids-svg: {len(erros)} problema(s) nos ids (seção v1.134.1 do README)")
        return 1
    print(f"conferir-ids-svg: ok ({n} SVGs)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
