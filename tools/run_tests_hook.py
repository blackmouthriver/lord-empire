"""Hook pre-push: corre las pruebas unitarias con el Godot de la variable GODOT."""

import os
import subprocess
import sys

godot = os.environ.get("GODOT")
if not godot:
    print("Define la variable de entorno GODOT para correr las pruebas antes del push.", file=sys.stderr)
    sys.exit(1)

base = [godot, "--headless", "--path", "."]
subprocess.run([*base, "--import"], capture_output=True, check=False)
result = subprocess.run(
    [*base, "-s", "-d", "res://addons/gdUnit4/bin/GdUnitCmdTool.gd", "-a", "res://test/unit", "--ignoreHeadlessMode", "-c"],
    check=False,
)
sys.exit(result.returncode)
