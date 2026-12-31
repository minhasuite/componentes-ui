#!/usr/bin/env bash
# v1.131.0: a trava da escala de fontes (6 degraus) no Flutter e no CSS/views da gem. Sai com 1 se achar tamanho
# literal. Uso: scripts/conferir-fontes.sh [raiz]. Regras e exceções em scripts/conferir_fontes.py e na seção
# v1.131.0 do README. O teste da trava: python3 scripts/test_conferir_fontes.py
# v1.133.0, modo produto (a CI de um app): scripts/conferir-fontes.sh --produto <raiz do app> confere <raiz>/lib
# e também reprova os nomes antigos do AppType; sai com 2 se <raiz>/lib não existir. Seção v1.133.0 do README.
set -euo pipefail
exec python3 "$(dirname "$0")/conferir_fontes.py" "$@"
