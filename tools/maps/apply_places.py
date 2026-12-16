"""Copia a config/balance.json los cruces de los lugares del juego que eligió build_city_map.py.

Uso: python tools/maps/apply_places.py data/maps/cdmx.json config/balance.json

Hay que correrlo cada vez que se vuelve a generar el mapa, porque los números de los cruces
cambian. Las claves son rutas como "businesses.shops[3].node".
"""

import json
import re
import sys

from safe_paths import safe_path

STEP = re.compile(r"([a-z_]+)(?:\[(\d+)\])?")


def apply(places, config):
    for path, node in places.items():
        target = config
        steps = path.split(".")
        for index, step in enumerate(steps):
            name, position = STEP.fullmatch(step).groups()
            last = index == len(steps) - 1
            if last and position is None:
                target[name] = node
            elif last:
                target[name][int(position)] = node
            else:
                target = target[name] if position is None else target[name][int(position)]
    return config


if __name__ == "__main__":
    with open(safe_path(sys.argv[1]), encoding="utf-8") as handle:
        city = json.load(handle)
    with open(safe_path(sys.argv[2]), encoding="utf-8") as handle:
        balance = json.load(handle)
    apply(city["places"], balance)
    with open(safe_path(sys.argv[2]), "w", encoding="utf-8") as handle:
        handle.write(json.dumps(balance, indent=2, ensure_ascii=False) + "\n")
