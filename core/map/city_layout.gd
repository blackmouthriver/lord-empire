class_name CityLayout
extends RefCounted
## Medidas del mapa de la ciudad (HU-74): tamaño en píxeles del mundo, cuántos píxeles mide una
## "cuadra" (la unidad del juego para gasolina, distancias y pagos) y píxeles por metro real.
##
## Las posiciones de los cruces y la forma de las calles están en CityGraph.

var size: Vector2 = Vector2.ZERO
var block_px: float = 1.0
var px_per_m: float = 1.0


func _init(p_size: Vector2, p_block_px: float, p_px_per_m: float) -> void:
	size = p_size
	block_px = maxf(p_block_px, 1.0)
	px_per_m = maxf(p_px_per_m, 0.001)


## Crea las medidas desde los datos del mapa ("size", "block_px", "px_per_m").
static func from_dict(data: Dictionary) -> CityLayout:
	var raw_size: Array = data.get("size", [0.0, 0.0])
	var p_size: Vector2 = Vector2(float(raw_size[0]), float(raw_size[1]))
	return CityLayout.new(
		p_size, float(data.get("block_px", 1.0)), float(data.get("px_per_m", 1.0))
	)


## Tamaño total del mapa en píxeles del mundo.
func map_size() -> Vector2:
	return size


## Rectángulo del mapa, con origen en (0, 0).
func map_rect() -> Rect2:
	return Rect2(Vector2.ZERO, size)


## Cuadras que mide una distancia en píxeles del mapa.
func blocks(distance_px: float) -> float:
	return distance_px / block_px
