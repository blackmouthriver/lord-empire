class_name DriverPick
extends RefCounted
## Pedido elegido por un conductor, con las dos rutas (a recoger y al destino) y su puntaje.

var order: Order
var pickup: Route
var trip: Route
## Ganancia neta por unidad de costo de ruta; mayor es mejor.
var score: float


func _init(p_order: Order, p_pickup: Route, p_trip: Route, p_score: float) -> void:
	order = p_order
	pickup = p_pickup
	trip = p_trip
	score = p_score


## Costo total de manejar: recoger más llevar.
func total_cost() -> float:
	return pickup.cost + trip.cost


## Cuadras recorridas en total sobre graph (para la gasolina).
func total_blocks(graph: CityGraph) -> int:
	return graph.path_blocks(pickup.nodes) + graph.path_blocks(trip.nodes)


## Intersecciones de todo el recorrido, sin repetir el origen del pedido.
func path() -> Array[int]:
	var nodes: Array[int] = pickup.nodes.duplicate()
	for i: int in range(1, trip.nodes.size()):
		nodes.append(trip.nodes[i])
	return nodes
