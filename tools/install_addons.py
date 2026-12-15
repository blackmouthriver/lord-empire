"""Instala o verifica los plugins de Godot fijados en addons.lock.json.

Uso:
    py tools/install_addons.py            instala lo que falte o esté en otra versión
    py tools/install_addons.py --check    solo verifica (lo usa el CI); falla si algo no coincide

Cada plugin se descarga con git en la etiqueta fijada y se comprueba que el commit
coincida con el del archivo de bloqueo. Así nadie puede cambiar un plugin en silencio.
"""

from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LOCK_FILE = ROOT / "addons.lock.json"
STAMP_NAME = ".lock-commit"


def run_git(*args: str, cwd: Path | None = None) -> str:
    result = subprocess.run(["git", *args], cwd=cwd, check=True, capture_output=True, text=True)
    return result.stdout.strip()


def installed_commit(target: Path) -> str | None:
    stamp = target / STAMP_NAME
    return stamp.read_text(encoding="utf-8").strip() if stamp.exists() else None


def install(addon: dict) -> None:
    target = ROOT / addon["source_dir"]
    with tempfile.TemporaryDirectory() as tmp:
        clone_dir = Path(tmp) / "src"
        run_git("clone", "--quiet", "--depth", "1", "--branch", addon["tag"], addon["repository"], str(clone_dir))
        commit = run_git("rev-parse", "HEAD", cwd=clone_dir)
        if commit != addon["commit"]:
            raise SystemExit(
                f"{addon['name']}: la etiqueta {addon['tag']} apunta a {commit}, "
                f"pero addons.lock.json espera {addon['commit']}. No se instala."
            )
        if target.exists():
            shutil.rmtree(target)
        shutil.copytree(clone_dir / addon["source_dir"], target)
        (target / STAMP_NAME).write_text(commit + "\n", encoding="utf-8")
    print(f"{addon['name']} {addon['tag']} instalado en {addon['source_dir']}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--check", action="store_true", help="solo verificar, sin instalar")
    args = parser.parse_args()

    addons = json.loads(LOCK_FILE.read_text(encoding="utf-8"))["addons"]
    problems: list[str] = []
    for addon in addons:
        target = ROOT / addon["source_dir"]
        if installed_commit(target) == addon["commit"]:
            print(f"{addon['name']} {addon['tag']} correcto")
            continue
        if args.check:
            problems.append(f"{addon['name']} no está instalado en la versión fijada ({addon['tag']})")
        else:
            install(addon)
    for problem in problems:
        print(problem, file=sys.stderr)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
