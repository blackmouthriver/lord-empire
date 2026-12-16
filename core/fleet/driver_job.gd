class_name DriverJob
extends RefCounted
## Un trabajo del conductor: maneja el recorrido, entrega al pasajero y descansa un rato.
##
## El descanso hace que el conductor rinda [driver.efficiency] frente a manejar sin parar.
## Solo cuenta tiempo: el gestor convierte el avance en posición en el mapa.

var order: Order
## Intersecciones del recorrido (recoger + llevar).
var path: Array[int]
## Cuadras reales del recorrido (para la gasolina); si es -1 se cuentan los cruces.
var blocks: int = -1
var drive_s: float
var rest_s: float
var elapsed: float = 0.0
## Segundos de manejo hasta recoger al pasajero (HU-47); 0 si ya lo tiene desde el inicio.
var pickup_s: float = 0.0
## true cuando ya recogió al pasajero.
var picked: bool = true
var _delivered: bool = false


func _init(p_order: Order, p_path: Array[int], p_drive_s: float, p_rest_s: float) -> void:
	order = p_order
	path = p_path
	drive_s = p_drive_s
	rest_s = p_rest_s


## Cuadras del recorrido: las reales si se conocen, si no un tramo por cruce.
func path_blocks() -> int:
	return blocks if blocks >= 0 else maxi(path.size() - 1, 0)


## Descanso para que el rendimiento sea efficiency (0 a 1) frente a manejar sin parar.
static func rest_for(drive_seconds: float, efficiency: float) -> float:
	if efficiency <= 0.0 or efficiency >= 1.0:
		return 0.0
	return drive_seconds * (1.0 / efficiency - 1.0)


## Avanza seconds. Devuelve true solo en el avance en que entrega al pasajero.
func advance(seconds: float) -> bool:
	elapsed += seconds
	if not _delivered and elapsed >= drive_s:
		_delivered = true
		return true
	return false


## Marca que todavía falta recoger al pasajero, a pickup_seconds de manejo (HU-47).
func wait_pickup(pickup_seconds: float) -> void:
	pickup_s = clampf(pickup_seconds, 0.0, drive_s)
	picked = false


## true si ya llegó a recoger y falta confirmar que el pasajero sigue ahí.
func needs_pickup() -> bool:
	return not picked and elapsed >= pickup_s


## true mientras va manejando (antes de entregar).
func is_driving() -> bool:
	return not _delivered


## Segundos manejados, sin pasar del total de manejo.
func driven_seconds() -> float:
	return minf(elapsed, drive_s)


## true cuando ya entregó y terminó de descansar.
func is_finished() -> bool:
	return _delivered and elapsed >= drive_s + rest_s


## Dónde queda el conductor al terminar.
func end_node() -> int:
	return path.back()


## true si el recorrido completo tarda más que el tiempo límite del pedido.
func is_late() -> bool:
	return drive_s > order.time_limit_s
