class_name CameraLimits
extends RefCounted
## Reglas puras de la cámara del mapa: zoom con tope y vista siempre dentro del mapa.
##
## El zoom sigue la convención de Camera2D: 2.0 acerca (se ve la mitad), 0.5 aleja.


## Limita el zoom entre zoom_min y zoom_max.
static func clamp_zoom(zoom: float, zoom_min: float, zoom_max: float) -> float:
	return clampf(zoom, zoom_min, zoom_max)


## Zoom mínimo con el que la vista todavía cabe dentro del mapa en ambos ejes.
static func min_zoom_to_fit(viewport_size: Vector2, map_size: Vector2) -> float:
	return maxf(viewport_size.x / map_size.x, viewport_size.y / map_size.y)


## Rectángulo del mundo que se ve con la cámara centrada en center.
static func visible_rect(center: Vector2, viewport_size: Vector2, zoom: float) -> Rect2:
	var size: Vector2 = viewport_size / zoom
	return Rect2(center - size / 2.0, size)


## Mueve el centro para que la vista no salga del mapa; si la vista es más grande
## que el mapa en un eje, centra la cámara en ese eje.
static func clamp_center(
	center: Vector2, viewport_size: Vector2, zoom: float, map_rect: Rect2
) -> Vector2:
	var half: Vector2 = viewport_size / zoom / 2.0
	return Vector2(
		_clamp_axis(center.x, half.x, map_rect.position.x, map_rect.end.x),
		_clamp_axis(center.y, half.y, map_rect.position.y, map_rect.end.y)
	)


## Tamaño de la parte de la pantalla donde se ve el mapa: sin las barras fijas de arriba
## (top) y de abajo (bottom), en píxeles de pantalla.
static func usable_size(viewport_size: Vector2, top: float, bottom: float) -> Vector2:
	return Vector2(viewport_size.x, maxf(viewport_size.y - top - bottom, 1.0))


## Desplazamiento (Camera2D.offset) para que el centro de la cámara quede en medio de la parte
## visible del mapa y no en medio de la pantalla, cuando las barras de arriba y abajo miden
## distinto.
static func inset_offset(top: float, bottom: float, zoom: float) -> Vector2:
	return Vector2(0.0, (bottom - top) / 2.0 / zoom)


## Zoom nuevo al pellizcar: cambia en proporción a la distancia entre los dedos.
static func pinch_zoom(start_zoom: float, start_distance: float, current_distance: float) -> float:
	if start_distance <= 0.0:
		return start_zoom
	return start_zoom * current_distance / start_distance


static func _clamp_axis(value: float, half: float, low: float, high: float) -> float:
	if high - low <= half * 2.0:
		return (low + high) / 2.0
	return clampf(value, low + half, high - half)


## Paso suave de la cámara hacia target: avanza una parte del camino que depende de delta
## (igual a 30 o 90 cuadros por segundo) y nunca se pasa.
static func follow_step(
	current: Vector2, target: Vector2, delta: float, sharpness: float
) -> Vector2:
	var weight: float = 1.0 - exp(-sharpness * delta)
	return current.lerp(target, weight)
