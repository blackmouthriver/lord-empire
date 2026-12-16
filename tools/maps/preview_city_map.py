"""Dibuja una vista previa (PNG) de un mapa de ciudad del juego, para revisarlo sin Godot.

Uso: python tools/maps/preview_city_map.py data/maps/cdmx.json salida.png [escala]
"""

import json
import sys

from PIL import Image, ImageDraw

from safe_paths import safe_path

GROUND = (110, 165, 90)
PARK = (86, 160, 70)
WATER = (80, 160, 220)
ROAD = {"motorway": (250, 190, 90), "trunk": (250, 205, 110), "primary": (245, 230, 150)}
ROAD_DEFAULT = (240, 240, 240)
WIDTH_M = {"motorway": 26, "trunk": 24, "primary": 20, "secondary": 15, "tertiary": 12}
LOT = {"houses": (230, 120, 90), "midrise": (230, 215, 190), "tower": (150, 190, 230), "park": (95, 170, 80), "tree": (60, 130, 55)}


def render(data, scale):
    width, height = (int(v * scale) for v in data["size"])
    image = Image.new("RGB", (width, height), GROUND)
    draw = ImageDraw.Draw(image)
    for park in data["parks"]:
        draw.polygon([(x * scale, y * scale) for x, y in park], fill=PARK)
    for water in data["water"]:
        draw.polygon([(x * scale, y * scale) for x, y in water], fill=WATER)
    lot = 40 * data["px_per_m"] * scale
    for x, y, kind in data["lots"]:
        x, y = x * scale, y * scale
        draw.rectangle([x - lot / 2, y - lot / 2, x + lot / 2, y + lot / 2], fill=LOT[kind])
    for edge in sorted(data["edges"], key=lambda e: -WIDTH_M.get(e["kind"], 10)):
        points = [(x * scale, y * scale) for x, y in edge["points"]]
        line_width = max(1, int(WIDTH_M.get(edge["kind"], 10) * data["px_per_m"] * scale))
        draw.line(points, fill=(70, 72, 80), width=line_width + 2)
    for edge in data["edges"]:
        points = [(x * scale, y * scale) for x, y in edge["points"]]
        line_width = max(1, int(WIDTH_M.get(edge["kind"], 10) * data["px_per_m"] * scale))
        draw.line(points, fill=ROAD.get(edge["kind"], ROAD_DEFAULT), width=line_width)
    return image


if __name__ == "__main__":
    with open(safe_path(sys.argv[1]), encoding="utf-8") as handle:
        city = json.load(handle)
    render(city, float(sys.argv[3]) if len(sys.argv) > 3 else 0.2).save(safe_path(sys.argv[2]))
