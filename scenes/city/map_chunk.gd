class_name MapChunk
extends Node2D
## Un pedazo del mapa de la ciudad (HU-74). El mapa real es grande: se parte en pedazos para que
## Godot solo dibuje los que se ven. Cada pedazo llama a painter(canvas, area) una sola vez.

var area: Rect2 = Rect2()
var painter: Callable = Callable()


func _init(p_area: Rect2, p_painter: Callable) -> void:
	area = p_area
	painter = p_painter


func _draw() -> void:
	if painter.is_valid():
		painter.call(self, area)
