"""Rutas de archivo seguras para las herramientas de mapas.

Solo acepta archivos dentro del repositorio o de la carpeta temporal, para que un argumento
mal escrito no lea ni pise archivos de otro lado.
"""

import os
import tempfile

ROOTS = (
    os.path.realpath(os.path.join(os.path.dirname(__file__), "..", "..")),
    os.path.realpath(tempfile.gettempdir()),
)


def safe_path(argument: str) -> str:
    """Ruta absoluta de argument si queda dentro del repositorio o de la carpeta temporal."""
    path = os.path.realpath(argument)
    for root in ROOTS:
        if path == root or path.startswith(root + os.sep):
            return path
    raise ValueError("Ruta fuera del repositorio y de la carpeta temporal: " + argument)
