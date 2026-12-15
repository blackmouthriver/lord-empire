"""PreToolUse: impide que Claude edite secretos, llaves de firma o plugins de terceros."""

import json
import re
import sys

PROTECTED = re.compile(
    r"(\.keystore|\.jks|\.env(\..*)?|export_credentials\.cfg)$|(^|[\\/])addons[\\/]|(^|[\\/])\.godot[\\/]"
)

payload = json.load(sys.stdin)
path = str(payload.get("tool_input", {}).get("file_path", ""))
if PROTECTED.search(path):
    print(f"Archivo protegido: {path}. Secretos, llaves y addons/ no se editan a mano.", file=sys.stderr)
    sys.exit(2)
sys.exit(0)
