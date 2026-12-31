#!/usr/bin/env bash
# v1.131.0: a trava da escala de fontes (6 degraus) no Flutter e no CSS/views da gem. Sai com 1 se achar tamanho
# literal. Uso: scripts/conferir-fontes.sh [raiz]. Regras e exceções em scripts/conferir_fontes.py e na seção
# v1.131.0 do README. O teste da trava: python3 scripts/test_conferir_fontes.py
set -euo pipefail
exec python3 "$(dirname "$0")/conferir_fontes.py" "$@"
