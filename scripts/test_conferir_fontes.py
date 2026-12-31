#!/usr/bin/env python3
"""v1.131.0: o teste da trava de fontes (scripts/conferir-fontes.sh). Planta literais numa árvore temporária e
prova que o script falha; e confere que o repo de verdade passa. v1.133.0: o modo produto (--produto <raiz>), com
os nomes antigos do AppType. Uso: python3 scripts/test_conferir_fontes.py"""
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


def rodar_produto(raiz, cwd=None):
    """v1.133.0: o modo produto, como a CI do app roda (cwd = a raiz do app, fora deste repo)."""
    return subprocess.run([SCRIPT, "--produto", raiz], capture_output=True, text=True, cwd=cwd)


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
        ruins = [
            "TextStyle(fontSize: 13)", "copyWith(fontSize: 21.5)", "AppTheme.number(context, size: 22)",
            "TextStyle(fontSize: head ? 13 : 13.5)", "TextStyle(fontSize: d.font(15))",
            "TextStyle(fontSize: AppType.caption - 1)", "TextStyle(\n  color: c,\n  fontSize:\n    on ? 11 : AppType.body,\n)",
            "AppTheme.number(\n  context,\n  size: math.max(10, size * .22),\n  weight: w,\n)",
            "AppTheme.number(context, size: eSel ? 22 : 18, color: fg)",
        ]
        bons = [
            "TextStyle(fontSize: AppType.detail)", "TextStyle(fontSize: size * .4)",
            "AppTheme.number(context, size: AppType.title)", "Icon(Icons.add, size: 18)",
            "TextStyle(fontSize: d.font(AppType.body))", "TextStyle(fontSize: r > 40 ? AppType.detail : AppType.caption)",
            "AppTheme.number(\n  context,\n  size: math.max(AppType.caption, size * .22),\n)",
            "TextStyle(fontSize: AppType.body, height: 1.3, letterSpacing: -0.2)",
            "TextStyle(fontSize: AppType.body) // fontSize: 13 no comentário",
        ]
        for l in ruins:
            self.assertTrue(cf.problemas_dart(l), l)
        for l in bons:
            self.assertFalse(cf.problemas_dart(l), l)

    def test_dart_multilinha_plantado_reprova_e_marca_libera(self):
        ruim = "final s = TextStyle(\n  color: c,\n  fontSize: head ? 13 : 13.5,\n);\n"
        with ArvoreTemporaria({DART: ruim}) as raiz:
            r = rodar(raiz)
            self.assertEqual(r.returncode, 1)
            self.assertIn(":3:", r.stdout)
        ok = "final s = TextStyle(\n  color: c,\n  fontSize: 17, // ss-font: ok botão da Apple (HIG)\n);\n"
        with ArvoreTemporaria({DART: ok}) as raiz:
            self.assertEqual(rodar(raiz).returncode, 0)

    def test_view_classe_com_ponto(self):
        for l in ('<p class="text-[.75rem]">', '<p class="text-[13px]">', '<p class="text-lg">'):
            self.assertTrue(cf.VIEW_CLASSE.search(l), l)
        for l in ('<p class="text-[var(--ss-text-body)]">', '<p class="text-caption text-sm">'):
            self.assertFalse(cf.VIEW_CLASSE.search(l), l)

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



class ModoProduto(unittest.TestCase):
    """v1.133.0: scripts/conferir-fontes.sh --produto <raiz> confere <raiz>/lib de um app Flutter."""

    def produto(self, texto, nome="lib/a.dart"):
        with ArvoreTemporaria({nome: texto}) as raiz:
            return rodar_produto(raiz)

    def test_literal_no_app_reprova(self):
        r = self.produto("final s = TextStyle(fontSize: 13);\n")
        self.assertEqual(r.returncode, 1, r.stdout)
        self.assertIn("lib/a.dart:1: fontSize: 13", r.stdout)

    def test_nome_antigo_reprova_com_o_novo(self):
        r = self.produto("final a = 1;\nfinal s = TextStyle(fontSize: AppType.label);\n")
        self.assertEqual(r.returncode, 1, r.stdout)
        self.assertIn("lib/a.dart:2: AppType.label", r.stdout)
        self.assertIn("AppType.caption", r.stdout)
        r = self.produto("final s = TextStyle(fontSize: AppType.headerTitle);\n")
        self.assertEqual(r.returncode, 1, r.stdout)
        self.assertIn("AppType.headerTitle", r.stdout)
        self.assertIn("AppType.title", r.stdout)

    def test_todos_os_apelidos_e_o_prefixo_de_import(self):
        esperado = {"micro": "caption", "label": "caption", "meta": "caption", "sub": "detail", "set": "detail",
                    "md": "body", "lg": "title", "headerTitle": "title"}
        for antigo, novo in esperado.items():
            r = self.produto(f"final x = ui.AppType.{antigo};\n")
            self.assertEqual(r.returncode, 1, antigo)
            self.assertIn(f"AppType.{antigo} é nome antigo: use AppType.{novo}", r.stdout)

    def test_nomes_novos_e_parecidos_passam(self):
        texto = ("final a = TextStyle(fontSize: AppType.caption);\nfinal b = AppType.mdX;\n"
                 "final c = AppType.settings;\nfinal d = TextStyle(fontSize: AppType.body);\n")
        r = self.produto(texto)
        self.assertEqual(r.returncode, 0, r.stdout)
        self.assertIn("conferir-fontes: ok (produto: lib)", r.stdout)

    def test_nome_antigo_so_em_comentario_passa(self):
        r = self.produto("// era AppType.label\n/* AppType.md\n   AppType.lg */\nfinal a = AppType.body;\n")
        self.assertEqual(r.returncode, 0, r.stdout)

    def test_marca_nao_libera_nome_antigo(self):
        r = self.produto("final s = AppType.label; // ss-font: ok motivo\n")
        self.assertEqual(r.returncode, 1, r.stdout)
        # o literal com a marca continua liberado
        r = self.produto("final s = TextStyle(fontSize: 17); // ss-font: ok botão da Apple (HIG)\n")
        self.assertEqual(r.returncode, 0, r.stdout)

    def test_gerados_ficam_de_fora(self):
        for nome in ("lib/x.g.dart", "lib/x.freezed.dart", "lib/x.mocks.dart"):
            r = self.produto("final s = TextStyle(fontSize: 11);\nfinal a = AppType.label;\n", nome)
            self.assertEqual(r.returncode, 0, nome + r.stdout)

    def test_fora_de_lib_nao_conta(self):
        with ArvoreTemporaria({"lib/a.dart": "final a = 1;\n", "test/a_test.dart": "final s = AppType.label;\n"}) as raiz:
            self.assertEqual(rodar_produto(raiz).returncode, 0)

    def test_raiz_sem_lib_sai_com_2(self):
        with ArvoreTemporaria({"pubspec.yaml": "name: x\n"}) as raiz:
            r = rodar_produto(raiz)
            self.assertEqual(r.returncode, 2, r.stdout + r.stderr)
            self.assertIn("não existe", r.stderr)
        r = subprocess.run([SCRIPT, "--produto"], capture_output=True, text=True)
        self.assertEqual(r.returncode, 2)

    def test_cwd_fora_do_repo_como_na_ci_do_app(self):
        with ArvoreTemporaria({"lib/a.dart": "final s = AppType.sub;\n"}) as raiz:
            r = rodar_produto(".", cwd=raiz)
            self.assertEqual(r.returncode, 1, r.stdout + r.stderr)
            self.assertIn("lib/a.dart:1: AppType.sub é nome antigo: use AppType.detail", r.stdout)
        with ArvoreTemporaria({"lib/a.dart": "final s = AppType.detail;\n"}) as raiz:
            r = rodar_produto(".", cwd=raiz)
            self.assertEqual(r.returncode, 0, r.stdout + r.stderr)

    def test_modo_pacote_nao_procura_nome_antigo(self):
        with ArvoreTemporaria({DART: "final s = TextStyle(fontSize: AppType.label);\n"}) as raiz:
            r = rodar(raiz)
            self.assertEqual(r.returncode, 0, r.stdout)
            self.assertEqual(r.stdout.strip(), "conferir-fontes: ok (flutter/lib, rails/app)")


if __name__ == "__main__":
    unittest.main()
