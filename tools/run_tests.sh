#!/usr/bin/env bash
# Corre todas las pruebas de gdUnit4 sin abrir el editor.
# Uso: GODOT=/ruta/a/godot tools/run_tests.sh [carpeta-de-pruebas]
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
TESTS="${1:-res://test}"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . -s -d res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
  -a "$TESTS" --ignoreHeadlessMode -c
