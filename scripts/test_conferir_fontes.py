#!/usr/bin/env python3
"""v1.131.0: o teste da trava de fontes (scripts/conferir-fontes.sh). Planta literais numa árvore temporária e
prova que o script falha; e confere que o repo de verdade passa. Uso: python3 scripts/test_conferir_fontes.py"""
import os
import subprocess
import sys
import tempfile
import unittest

AQUI = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join(AQUI, "conferir-fontes.sh")
sys.dont_write_bytecode = True
sys.path.insert(0, AQUI)
import conferir_fontes as cf  # noqa: E402


def rodar(raiz=None):
    args = [SCRIPT] + ([raiz] if raiz else [])
    return subprocess.run(args, capture_output=True, text=True)


class ArvoreTemporaria:
    def __init__(self, arquivos):
        self.arquivos = arquivos

    def __enter__(self):
        self.tmp = tempfile.TemporaryDirectory()
        for rel, texto in self.arquivos.items():
            p = os.path.join(self.tmp.name, rel)
            os.makedirs(os.path.dirname(p), exist_ok=True)
            with open(p, "w", encoding="utf-8") as f:
                f.write(texto)
        return self.tmp.name

    def __exit__(self, *_):
        self.tmp.cleanup()


CSS = "rails/app/assets/tailwind/componentes_ui/x.css"
DART = "flutter/lib/src/x.dart"
VIEW = "rails/app/components/ss/x_component.html.erb"


class TravaFontes(unittest.TestCase):
    def test_repo_de_verdade_passa(self):
        r = rodar()
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)

    def test_literal_plantado_no_dart_reprova(self):
        with ArvoreTemporaria({DART: "final s = TextStyle(fontSize: 13);\n"}) as raiz:
            r = rodar(raiz)
            self.assertEqual(r.returncode, 1)
            self.assertIn("flutter/lib/src/x.dart:1: fontSize: 1", r.stdout)

    def test_literal_plantado_no_css_reprova(self):
        with ArvoreTemporaria({CSS: ".a { color: red; }\n.b { font-size: .72rem; }\n"}) as raiz:
            r = rodar(raiz)
            self.assertEqual(r.returncode, 1)
            self.assertIn("x.css:2: font-size: .72rem (.72rem literal)", r.stdout)

    def test_literal_plantado_na_view_reprova(self):
        with ArvoreTemporaria({VIEW: '<p class="text-lg">oi</p>\n'}) as raiz:
            self.assertEqual(rodar(raiz).returncode, 1)

    def test_arvore_limpa_passa(self):
        arquivos = {
            DART: "final s = TextStyle(fontSize: AppType.body);\n// fontSize: 13 num comentário\n"
                  "final a = TextStyle(fontSize: 17); // ss-font: ok botão da Apple (HIG)\n",
            CSS: ".a { font-size: var(--ss-text-body); }\n/* font-size: 3px */\n",
            VIEW: '<p class="text-caption text-sm">oi</p>\n',
        }
        with ArvoreTemporaria(arquivos) as raiz:
            r = rodar(raiz)
            self.assertEqual(r.returncode, 0, r.stdout)

    def test_dart(self):
        ruins = ["TextStyle(fontSize: 13)", "copyWith(fontSize: 21.5)", "AppTheme.number(context, size: 22)"]
        bons = ["TextStyle(fontSize: AppType.detail)", "TextStyle(fontSize: size * .4)",
                "AppTheme.number(context, size: AppType.title)", "Icon(Icons.add, size: 18)"]
        for l in ruins:
            self.assertTrue(any(p.search(l) for p in (cf.DART_FONTSIZE, cf.DART_NUMBER)), l)
        for l in bons:
            self.assertFalse(any(p.search(l) for p in (cf.DART_FONTSIZE, cf.DART_NUMBER)), l)

    def test_css_valores(self):
        bons = [
            ("font-size", "var(--ss-text-caption)"), ("font-size", "var(--ss-text-stat-num) !important"),
            ("font-size", "inherit"), ("font-size", "0"),
            ("font-size", "clamp(var(--ss-text-screen-title), 4.6vw, var(--ss-text-stat-num))"),
            ("font-size", "max(var(--ss-text-caption), 13cqi)"),
            ("font", "inherit"), ("font", "700 var(--ss-text-caption)/1.25rem \"DM Mono\", monospace"),
            ("font", "500 var(--ss-text-body) var(--font-mono)"),
        ]
        ruins = [
            ("font-size", ".72rem"), ("font-size", "12px"), ("font-size", ".8em"), ("font-size", "90%"),
            ("font-size", "9pt"), ("font-size", "calc(.85rem * var(--ss-font-scale))"),
            ("font-size", "clamp(.6rem, 3cqw, .82rem)"), ("font-size", "clamp(var(--ss-text-caption), 3vw, 3rem)"),
            ("font-size", "var(--outro)"), ("font-size", "calc(var(--ss-text-body) * 1.1)"), ("font-size", "larger"),
            ("font", "600 .8rem/1.2 var(--font-sans)"), ("font", ".88em var(--font-mono)"),
            ("font", "500 calc(var(--s) * .32) var(--font-mono)"),
        ]
        for p, v in bons:
            self.assertIsNone(cf.problema_css(p, v), f"{p}: {v}")
        for p, v in ruins:
            self.assertIsNotNone(cf.problema_css(p, v), f"{p}: {v}")

    def test_marca_na_linha_ou_na_de_cima_e_sem_motivo_nao_vale(self):
        casos = {
            ".a { font-size: .5em; } /* ss-font: ok relativo ao pai */\n": 0,
            "/* ss-font: ok relativo ao pai */\n.a { font-size: .5em; }\n": 0,
            ".a { font-size: .5em; } /* ss-font: ok */\n": 1,
            "/* ss-font: ok relativo */\n\n.a { font-size: .5em; }\n": 1,
        }
        for css, esperado in casos.items():
            with ArvoreTemporaria({CSS: css}) as raiz:
                self.assertEqual(rodar(raiz).returncode, esperado, css)

    def test_vitrine_e_catalogo_ficam_de_fora(self):
        arquivos = {
            "rails/sample/app/assets/x.css": ".a { font-size: 11px; }\n",
            "rails/catalogo/index.html": '<p style="font-size: 11px" class="text-lg">x</p>\n',
            "flutter/test/catalogo.dart": "final s = TextStyle(fontSize: 11);\n",
        }
        with ArvoreTemporaria(arquivos) as raiz:
            self.assertEqual(rodar(raiz).returncode, 0)


if __name__ == "__main__":
    unittest.main()
