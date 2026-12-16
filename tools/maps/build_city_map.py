"""Convierte calles reales (Overture Maps / OpenStreetMap) en el mapa del juego.

Uso: python tools/maps/build_city_map.py tools/maps/cities/cdmx.json carpeta_parquet salida.json

Pasos:
1. Proyecta lon/lat a metros alrededor del centro de la caja y recorta a la caja.
2. Arma el grafo con los conectores de Overture (cruces) y junta los que están a menos de
   merge_m (así las avenidas de doble sentido separadas no dejan dos cruces pegados).
3. Quita los cabos sueltos cortos, se queda con la parte conectada más grande y une los tramos
   sin cruce en una sola calle con su forma (puntos).
4. Calcula el peso de cada calle: largo / block_m × factor de su clase (las avenidas son más
   rápidas).
5. Agrega parques y agua, y los lotes de relleno (edificios decorativos) lejos de las calles.

Todo queda en píxeles del juego (px_per_m). Los datos son de OpenStreetMap (ODbL).
"""

import json
import math
import sys
from collections import defaultdict

import pyarrow.parquet as pq
from shapely import wkb
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union
from shapely.strtree import STRtree

from safe_paths import safe_path

PARK_CLASSES = {"park", "garden", "grass", "pitch", "playground", "zoo", "forest", "golf_course"}
MAX_PARK_M2 = 4_000_000
WATER_CLASSES = {"water", "pond", "lake", "river", "reservoir", "basin", "canal", "reflecting_pool"}
NAME_KEYS = ("primary",)
SIMPLIFY_M = 2.5
ATTRIBUTION = "© OpenStreetMap contributors, Overture Maps Foundation"


class Projector:
    """Lon/lat a metros (x al este, y al sur) alrededor del centro de la caja."""

    def __init__(self, bbox):
        xmin, ymin, xmax, ymax = bbox
        self.lon0 = xmin
        self.lat0 = ymax
        mid = math.radians((ymin + ymax) / 2.0)
        self.kx = math.cos(mid) * 111_320.0
        self.ky = 110_540.0
        self.width = (xmax - xmin) * self.kx
        self.height = (ymax - ymin) * self.ky

    def point(self, lon, lat):
        return ((lon - self.lon0) * self.kx, (self.lat0 - lat) * self.ky)

    def line(self, geometry):
        return LineString([self.point(x, y) for x, y in geometry.coords])

    def polygon(self, geometry):
        if geometry.geom_type == "Polygon":
            return Polygon([self.point(x, y) for x, y in geometry.exterior.coords])
        return unary_union([self.polygon(part) for part in geometry.geoms])


class UnionFind:
    def __init__(self):
        self.parent = {}

    def find(self, item):
        self.parent.setdefault(item, item)
        while self.parent[item] != item:
            self.parent[item] = self.parent[self.parent[item]]
            item = self.parent[item]
        return item

    def union(self, a, b):
        self.parent[self.find(a)] = self.find(b)


def _name(row):
    names = row.get("names") or {}
    return names.get("primary") or ""


def _one_way(row):
    """1 si solo se puede ir hacia adelante, -1 si solo hacia atrás, 0 si en ambos."""
    for rule in row.get("access_restrictions") or []:
        when = rule.get("when") or {}
        if rule.get("access_type") != "denied" or when.get("mode") or when.get("using"):
            continue
        if when.get("heading") == "backward":
            return 1
        if when.get("heading") == "forward":
            return -1
    return 0


def read_pieces(city, folder, projector):
    """Tramos de calle entre conectores: (conector_a, conector_b, puntos, clase, nombre, sentido)."""
    classes = city["classes"]
    area = box(0, 0, projector.width, projector.height)
    pieces = []
    positions = {}
    for row in pq.read_table(f"{folder}/segment.parquet").to_pylist():
        if row["subtype"] != "road" or row["class"] not in classes:
            continue
        geometry = wkb.loads(row["geometry"])
        stops = sorted((c["at"], c["connector_id"]) for c in row["connectors"] or [])
        for (start, a), (end, b) in zip(stops, stops[1:]):
            part = _substring(geometry, start, end)
            line = projector.line(part)
            if not area.contains(Point(line.coords[0])) or not area.contains(Point(line.coords[-1])):
                continue
            positions[a] = line.coords[0]
            positions[b] = line.coords[-1]
            pieces.append((a, b, list(line.coords), row["class"], _name(row), _one_way(row)))
    return pieces, positions


def _substring(geometry, start, end):
    from shapely.ops import substring

    return substring(geometry, start, end, normalized=True)


def merge_close(pieces, positions, merge_m):
    """Junta los conectores a menos de merge_m y devuelve id nuevo por conector y su posición."""
    finder = UnionFind()
    ids = list(positions)
    tree = STRtree([Point(positions[i]) for i in ids])
    for index, connector in enumerate(ids):
        for other in tree.query(Point(positions[connector]).buffer(merge_m)):
            finder.union(connector, ids[other])
    groups = defaultdict(list)
    for connector in ids:
        groups[finder.find(connector)].append(connector)
    merged = {}
    for root, members in groups.items():
        xs = [positions[m][0] for m in members]
        ys = [positions[m][1] for m in members]
        merged[root] = (sum(xs) / len(xs), sum(ys) / len(ys))
    return {c: finder.find(c) for c in ids}, merged


def build_edges(pieces, owner, merged):
    """Aristas entre cruces juntados, sin repetidas ni de un cruce a sí mismo."""
    edges = {}
    for a, b, points, kind, name, way in pieces:
        start, end = owner[a], owner[b]
        if start == end:
            continue
        key = (start, end) if start < end else (end, start)
        if way != 0 and start > end:
            way = -way
        shape = [merged[start]] + points[1:-1] + [merged[end]]
        if start > end:
            shape.reverse()
        old = edges.get(key)
        if old is None or LineString(shape).length < LineString(old["points"]).length:
            # Si dos tramos unen los mismos cruces (calzadas separadas), queda uno de doble sentido.
            two_way = old is not None and old["one_way"] != way
            edges[key] = {"points": shape, "kind": kind, "name": name, "one_way": 0 if two_way else way}
        elif old["one_way"] != way:
            old["one_way"] = 0
    return edges


def prune(edges, stub_m):
    """Quita cabos sueltos cortos y deja solo la parte conectada más grande."""
    changed = True
    while changed:
        changed = False
        degree = defaultdict(int)
        for a, b in edges:
            degree[a] += 1
            degree[b] += 1
        for key in list(edges):
            a, b = key
            if (degree[a] == 1 or degree[b] == 1) and LineString(edges[key]["points"]).length < stub_m:
                del edges[key]
                changed = True
    neighbors = defaultdict(set)
    for a, b in edges:
        neighbors[a].add(b)
        neighbors[b].add(a)
    best = set()
    seen = set()
    for start in neighbors:
        if start in seen:
            continue
        group = {start}
        stack = [start]
        while stack:
            node = stack.pop()
            for other in neighbors[node]:
                if other not in group:
                    group.add(other)
                    stack.append(other)
        seen |= group
        if len(group) > len(best):
            best = group
    return {k: v for k, v in edges.items() if k[0] in best and k[1] in best}


def strongly_connected(edges):
    """Deja solo la parte más grande donde se puede ir de cualquier cruce a cualquier otro
    respetando los sentidos (si no, un taxi podría quedar atrapado)."""
    forward = defaultdict(list)
    backward = defaultdict(list)
    for (a, b), info in edges.items():
        if info["one_way"] >= 0:
            forward[a].append(b)
            backward[b].append(a)
        if info["one_way"] <= 0:
            forward[b].append(a)
            backward[a].append(b)
    nodes = set(forward) | set(backward)
    order = []
    seen = set()
    for start in nodes:
        if start in seen:
            continue
        seen.add(start)
        stack = [(start, iter(forward[start]))]
        while stack:
            node, children = stack[-1]
            child = next(children, None)
            if child is None:
                stack.pop()
                order.append(node)
            elif child not in seen:
                seen.add(child)
                stack.append((child, iter(forward[child])))
    best = set()
    assigned = set()
    for start in reversed(order):
        if start in assigned:
            continue
        group = {start}
        assigned.add(start)
        stack = [start]
        while stack:
            node = stack.pop()
            for other in backward[node]:
                if other not in assigned:
                    assigned.add(other)
                    group.add(other)
                    stack.append(other)
        if len(group) > len(best):
            best = group
    return {k: v for k, v in edges.items() if k[0] in best and k[1] in best}


def contract(edges):
    """Une los tramos que pasan por un punto sin cruce (grado 2) en una sola calle."""
    blocked = set()
    while True:
        around = defaultdict(list)
        for key in edges:
            around[key[0]].append(key)
            around[key[1]].append(key)
        target = None
        for node, keys in around.items():
            if len(keys) != 2 or node in blocked:
                continue
            first, second = (edges[k] for k in keys)
            if first["kind"] == second["kind"] and first["one_way"] == 0 and second["one_way"] == 0:
                target = (node, keys)
                break
        if target is None:
            return edges
        node, (k1, k2) = target
        other1 = k1[0] if k1[1] == node else k1[1]
        other2 = k2[0] if k2[1] == node else k2[1]
        if other1 == other2 or (min(other1, other2), max(other1, other2)) in edges:
            blocked.add(node)
            continue
        p1 = _oriented(edges[k1]["points"], k1, node, ending=True)
        p2 = _oriented(edges[k2]["points"], k2, node, ending=False)
        shape = p1 + p2[1:]
        info = dict(edges[k1])
        info["name"] = info["name"] or edges[k2]["name"]
        del edges[k1]
        del edges[k2]
        if other1 > other2:
            shape.reverse()
        info["points"] = shape
        edges[(min(other1, other2), max(other1, other2))] = info


def _oriented(points, key, node, ending):
    """Puntos de la arista key ordenados para que terminen (ending) o empiecen en node."""
    ends_at_node = key[1] == node
    if ending:
        return list(points) if ends_at_node else list(reversed(points))
    return list(points) if not ends_at_node else list(reversed(points))


def read_areas(folder, projector, classes, file_name, max_m2):
    area = box(0, 0, projector.width, projector.height)
    shapes = []
    for row in pq.read_table(f"{folder}/{file_name}.parquet").to_pylist():
        if row["class"] not in classes:
            continue
        geometry = wkb.loads(row["geometry"])
        if geometry.geom_type not in ("Polygon", "MultiPolygon"):
            continue
        shape = projector.polygon(geometry).intersection(area)
        if shape.is_empty or shape.area > max_m2 or shape.area < 1500:
            continue
        parts = [shape] if shape.geom_type == "Polygon" else list(getattr(shape, "geoms", []))
        for part in parts:
            if part.geom_type == "Polygon" and part.area >= 1500:
                shapes.append(part.simplify(4.0))
    return shapes


def make_lots(city, projector, edge_lines, kinds, parks, water):
    """Puntos de relleno (casas, edificios, árboles) lejos de las calles, en una malla."""
    spacing = city["lot_spacing_m"]
    clearance = city["lot_clearance_m"]
    roads = STRtree(edge_lines)
    big = [i for i, kind in enumerate(kinds) if kind in ("motorway", "trunk", "primary")]
    big_tree = STRtree([edge_lines[i] for i in big])
    park_union = unary_union(parks) if parks else Polygon()
    water_union = unary_union(water) if water else Polygon()
    lots = []
    y = spacing / 2.0
    row = 0
    while y < projector.height:
        x = spacing / 2.0 + (spacing / 2.0 if row % 2 else 0.0)
        while x < projector.width:
            spot = Point(x, y)
            nearest = edge_lines[roads.nearest(spot)]
            if nearest.distance(spot) >= clearance and not water_union.contains(spot):
                if park_union.contains(spot):
                    kind = "tree"
                else:
                    near_big = big_tree.geometries[big_tree.nearest(spot)].distance(spot) < 160
                    seed = (int(x) * 73856093 ^ int(y) * 19349663) & 0xFFFF
                    kind = _lot_kind(seed, near_big)
                lots.append((x, y, kind))
            x += spacing
        y += spacing * 0.87
        row += 1
    return lots


def _lot_kind(seed, near_big):
    roll = seed % 100
    if near_big:
        return "tower" if roll < 35 else "midrise" if roll < 80 else "houses"
    return "houses" if roll < 55 else "midrise" if roll < 85 else "park" if roll < 93 else "tower"


def build(city, folder):
    projector = Projector(city["bbox"])
    pieces, positions = read_pieces(city, folder, projector)
    owner, merged = merge_close(pieces, positions, city["merge_m"])
    edges = build_edges(pieces, owner, merged)
    edges = strongly_connected(prune(edges, city["stub_m"]))
    edges = contract(edges)
    edges = strongly_connected(prune(edges, city["stub_m"]))
    scale = city["px_per_m"]
    node_ids = {}
    for a, b in sorted(edges):
        for node in (a, b):
            if node not in node_ids:
                node_ids[node] = len(node_ids)
    nodes = [None] * len(node_ids)
    for node, index in node_ids.items():
        x, y = merged[node]
        nodes[index] = {"id": index, "x": round(x * scale, 1), "y": round(y * scale, 1)}
    out_edges = []
    lines = []
    kinds = []
    for (a, b), info in sorted(edges.items(), key=lambda item: (node_ids[item[0][0]], node_ids[item[0][1]])):
        line = LineString(info["points"]).simplify(SIMPLIFY_M)
        length_m = line.length
        weight = round(max(length_m / city["block_m"], 0.05) * city["classes"][info["kind"]], 3)
        points = [[round(x * scale, 1), round(y * scale, 1)] for x, y in line.coords]
        out_edges.append(
            {
                "from": node_ids[a],
                "to": node_ids[b],
                "weight": weight,
                "one_way": info["one_way"] != 0,
                "kind": info["kind"],
                "name": info["name"],
                "points": points if info["one_way"] >= 0 else list(reversed(points)),
            }
        )
        if info["one_way"] < 0:
            out_edges[-1]["from"], out_edges[-1]["to"] = node_ids[b], node_ids[a]
        lines.append(line)
        kinds.append(info["kind"])
    parks = read_areas(folder, projector, PARK_CLASSES, "land_use", MAX_PARK_M2)
    water = read_areas(folder, projector, WATER_CLASSES, "water", MAX_PARK_M2)
    lots = make_lots(city, projector, lines, kinds, parks, water)
    landmarks = [_landmark(item, projector, scale) for item in city.get("landmarks", [])]
    glorietas = [_landmark(item, projector, scale) for item in city.get("glorietas", [])]
    # Sin relleno debajo de los lugares famosos.
    lots = [
        lot for lot in lots
        if all(math.dist((lot[0] * scale, lot[1] * scale), mark["at"]) > mark["size"] * 0.6 for mark in landmarks)
    ]
    places = _places(city, projector, nodes, scale)

    def polygon_px(shape):
        return [[round(x * scale, 1), round(y * scale, 1)] for x, y in shape.exterior.coords]

    return {
        "schema_version": 2,
        "id": city["id"],
        "attribution": ATTRIBUTION,
        "size": [round(projector.width * scale, 1), round(projector.height * scale, 1)],
        "px_per_m": scale,
        "block_px": round(city["block_m"] * scale, 1),
        "taxi_start": places.pop("map.taxi_start"),
        "gas_stations": [places.pop(k) for k in sorted(k for k in list(places) if k.startswith("map.gas_stations"))],
        "districts": [_district(item, projector, scale) for item in city.get("districts", [])],
        "landmarks": landmarks,
        "glorietas": glorietas,
        "places": places,
        "nodes": nodes,
        "edges": out_edges,
        "parks": [polygon_px(p) for p in parks],
        "water": [polygon_px(w) for w in water],
        "lots": [[round(x * scale, 1), round(y * scale, 1), kind] for x, y, kind in lots],
    }


def _landmark(item, projector, scale):
    x, y = projector.point(*item["at"])
    return {
        "id": item["id"],
        "name_key": item["name_key"],
        "texture": item["texture"],
        "at": [round(x * scale, 1), round(y * scale, 1)],
        "size": round(item["size_m"] * scale, 1),
    }


def _district(item, projector, scale):
    x, y = projector.point(*item["center"])
    return {
        "id": item["id"],
        "name_key": item["name_key"],
        "color": item["color"],
        "center": [round(x * scale, 1), round(y * scale, 1)],
    }


def _places(city, projector, nodes, scale):
    """Cruce más cercano a cada lugar del juego (sede, negocios, casas…), sin repetir cruces."""
    used = set()
    result = {}
    for key, (lon, lat) in city.get("places", {}).items():
        x, y = projector.point(lon, lat)
        target = (x * scale, y * scale)
        best = min(
            (node for node in nodes if node["id"] not in used),
            key=lambda node: math.dist((node["x"], node["y"]), target),
        )
        used.add(best["id"])
        result[key] = best["id"]
    return result


if __name__ == "__main__":
    with open(safe_path(sys.argv[1]), encoding="utf-8") as handle:
        config = json.load(handle)
    result = build(config, safe_path(sys.argv[2]))
    with open(safe_path(sys.argv[3]), "w", encoding="utf-8") as handle:
        json.dump(result, handle, ensure_ascii=False, separators=(",", ":"))
        handle.write("\n")
    print("cruces", len(result["nodes"]), "calles", len(result["edges"]), "lotes", len(result["lots"]))
