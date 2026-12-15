"""PostToolUse: formatea y revisa con gdlint cada archivo .gd que Claude edita."""

import json
import subprocess
import sys

payload = json.load(sys.stdin)
path = str(payload.get("tool_input", {}).get("file_path", ""))
if not path.endswith(".gd"):
    sys.exit(0)

subprocess.run(["gdformat", path], capture_output=True, check=False)
lint = subprocess.run(["gdlint", path], capture_output=True, text=True, check=False)
if lint.returncode != 0:
    print(f"gdlint encontró problemas en {path}:\n{lint.stdout}{lint.stderr}", file=sys.stderr)
    sys.exit(2)
sys.exit(0)
