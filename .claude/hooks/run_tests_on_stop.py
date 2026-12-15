"""Stop: antes de que Claude termine, corre las pruebas si cambió algún .gd.

Si no hay variable GODOT, no hace nada. Si las pruebas fallan, Claude sigue trabajando.
"""

import json
import os
import subprocess
import sys

payload = json.load(sys.stdin)
if payload.get("stop_hook_active"):
    sys.exit(0)
godot = os.environ.get("GODOT")
if not godot:
    sys.exit(0)

changed = subprocess.run(["git", "status", "--porcelain"], capture_output=True, text=True, check=False).stdout
if ".gd" not in changed:
    sys.exit(0)

base = [godot, "--headless", "--path", "."]
subprocess.run([*base, "--import"], capture_output=True, check=False)
result = subprocess.run(
    [*base, "-s", "-d", "res://addons/gdUnit4/bin/GdUnitCmdTool.gd", "-a", "res://test", "--ignoreHeadlessMode", "-c"],
    capture_output=True,
    text=True,
    check=False,
)
if result.returncode != 0:
    print("Las pruebas fallan; corrígelas antes de terminar:\n" + result.stdout[-4000:], file=sys.stderr)
    sys.exit(2)
sys.exit(0)
