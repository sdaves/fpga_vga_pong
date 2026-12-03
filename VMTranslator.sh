#!/usr/bin/env bash
# Translate Nand2Tetris VM code to Hack assembly using the bundled translator.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec python3 "$SCRIPT_DIR/tools/VMTranslator.py" "$@"
