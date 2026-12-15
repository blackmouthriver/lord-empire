class_name MapPaths
extends RefCounted
## Pasa rutas del grafo a puntos del mapa para dibujar taxis que se mueven solos (conductores
## y rivales).


## Punto del mapa de una intersección.
static func node_position(graph: CityGraph, layout: CityLayout, node_id: int) -> Vector2:
	return layout.grid_to_world(graph.node_grid_position(node_id))


## Recorrido para dibujar un taxi que sigue path (lista de intersecciones).
static func build_walker(graph: CityGraph, layout: CityLayout, path: Array[int]) -> RouteWalker:
	var points: PackedVector2Array = []
	var costs: Array[float] = []
	for i: int in path.size():
		points.append(node_position(graph, layout, path[i]))
		if i > 0:
			costs.append(graph.edge_weight(path[i - 1], path[i]))
	return RouteWalker.new(points, costs)
