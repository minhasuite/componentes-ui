#!/usr/bin/env python3
"""v1.134.1: o teste da trava de ids dos SVGs da família (scripts/conferir-ids-svg.py; minhasuite/issues#522).
Planta SVGs numa pasta temporária e prova que cada um dos 4 casos reprova e o caso limpo passa; e confere que
marca/icones de verdade passa. Uso: python3 scripts/test_conferir_ids_svg.py"""
import os
import subprocess
import sys
import tempfile
import unittest

AQUI = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join(AQUI, "conferir-ids-svg.py")


def rodar(pasta=None):
    args = [sys.executable, SCRIPT] + ([pasta] if pasta else [])
    return subprocess.run(args, capture_output=True, text=True)


def svg(defs, corpo):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100"><defs>{defs}</defs>{corpo}</svg>'


def grad(i):
    return f'<linearGradient id="{i}"><stop offset="0" stop-color="#000"/></linearGradient>'


# Limpo: ids com prefixo, referências por url(#), href e xlink:href, e um degradê '-2' sem uso (permitido).
LIMPO_VENDAS = svg(
    grad("minhasvendas-b") + grad("minhasvendas-b-2")
    + '<filter id="minhasvendas-s"><feDropShadow dx="0" dy="3"/></filter>'
    + '<path id="minhasvendas-p" d="M0 0 H10"/>',
    '<rect width="100" height="100" fill="url(#minhasvendas-b)"/>'
    + '<g filter="url(#minhasvendas-s)"><use href="#minhasvendas-p"/><use xlink:href="#minhasvendas-p"/></g>',
)
LIMPO_PERSONAL = svg(
    grad("meupersonal-b") + '<mask id="meupersonal-m"><rect width="100" height="100" fill="#fff"/></mask>',
    '<rect width="100" height="100" fill="url(#meupersonal-b)"/><g mask="url(#meupersonal-m)"/>',
)


class Pasta:
    def __init__(self, arquivos):
        self.arquivos = arquivos

    def __enter__(self):
        self.tmp = tempfile.TemporaryDirectory()
        for nome, texto in self.arquivos.items():
            with open(os.path.join(self.tmp.name, nome), "w", encoding="utf-8") as f:
                f.write(texto)
        return self.tmp.name

    def __exit__(self, *_):
        self.tmp.cleanup()


class TravaIds(unittest.TestCase):
    def test_marca_icones_de_verdade_passa(self):
        r = rodar()
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn("conferir-ids-svg: ok (10 SVGs)", r.stdout)

    def test_caso_limpo_passa(self):
        with Pasta({"minhas-vendas.svg": LIMPO_VENDAS, "meu-personal.svg": LIMPO_PERSONAL}) as p:
            r = rodar(p)
            self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
            self.assertIn("ok (2 SVGs)", r.stdout)

    def test_id_repetido_no_arquivo_reprova(self):
        texto = svg(grad("minhasvendas-b") + grad("minhasvendas-b"), '<rect fill="url(#minhasvendas-b)"/>')
        with Pasta({"minhas-vendas.svg": texto}) as p:
            r = rodar(p)
            self.assertEqual(r.returncode, 1)
            self.assertIn("minhas-vendas.svg: id repetido no arquivo: minhasvendas-b", r.stdout)

    def test_mesmo_id_em_dois_arquivos_reprova(self):
        # o id tem o prefixo do primeiro: no segundo também reprova pelo prefixo, mas a colisão é dita à parte
        outro = svg(grad("minhasvendas-b"), '<rect fill="url(#minhasvendas-b)"/>')
        with Pasta({"minhas-vendas.svg": LIMPO_VENDAS, "meu-personal.svg": outro}) as p:
            r = rodar(p)
            self.assertEqual(r.returncode, 1)
            self.assertIn(
                "meu-personal.svg, minhas-vendas.svg: o mesmo id em mais de um arquivo: minhasvendas-b", r.stdout)

    def test_mesmo_id_em_dois_arquivos_sem_outro_erro_reprova(self):
        # meux.svg e meu-x.svg têm o mesmo prefixo (meux-): o id é válido nos dois e só a colisão reprova
        a = svg(grad("meux-b"), '<rect fill="url(#meux-b)"/>')
        with Pasta({"meux.svg": a, "meu-x.svg": a}) as p:
            r = rodar(p)
            self.assertEqual(r.returncode, 1)
            self.assertEqual(r.stdout.count("\n"), 2, r.stdout)
            self.assertIn("meu-x.svg, meux.svg: o mesmo id em mais de um arquivo: meux-b", r.stdout)

    def test_referencia_orfa_reprova(self):
        for corpo, ref in [
            ('<rect fill="url(#minhasvendas-x)"/>', "#minhasvendas-x"),
            ('<g filter="url(\'#minhasvendas-y\')"/>', "#minhasvendas-y"),
            ('<use href="#minhasvendas-z"/>', "#minhasvendas-z"),
            ('<use xlink:href="#minhasvendas-w"/>', "#minhasvendas-w"),
        ]:
            with self.subTest(ref=ref), Pasta({"minhas-vendas.svg": svg(grad("minhasvendas-b"), corpo)}) as p:
                r = rodar(p)
                self.assertEqual(r.returncode, 1)
                self.assertIn(f"minhas-vendas.svg: referência a id que não existe no arquivo: {ref}", r.stdout)

    def test_id_sem_prefixo_reprova(self):
        texto = svg(grad("b204"), '<rect fill="url(#b204)"/>')
        with Pasta({"meu-personal.svg": texto}) as p:
            r = rodar(p)
            self.assertEqual(r.returncode, 1)
            self.assertIn("meu-personal.svg: id sem o prefixo do produto (meupersonal-): b204", r.stdout)

    def test_id_sem_uso_nao_reprova(self):
        texto = svg(grad("meupersonal-b") + grad("meupersonal-b-2"), '<rect fill="url(#meupersonal-b)"/>')
        with Pasta({"meu-personal.svg": texto}) as p:
            self.assertEqual(rodar(p).returncode, 0)

    def test_pasta_inexistente_ou_vazia_sai_com_2(self):
        self.assertEqual(rodar("/nao/existe/mesmo").returncode, 2)
        with Pasta({}) as p:
            self.assertEqual(rodar(p).returncode, 2)


if __name__ == "__main__":
    unittest.main(verbosity=2)
