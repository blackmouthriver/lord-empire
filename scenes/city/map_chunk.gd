class_name MapChunk
extends Node2D
## Un pedazo del mapa de la ciudad (HU-74). El mapa real es grande: se parte en pedazos para que
## Godot solo dibuje los que se ven. Cada pedazo llama a painter(canvas, area) una sola vez.
## Con batched, painter recibe un BatchCanvas y todo el pedazo sale en pocas llamadas de dibujo
## (miles de figuras sueltas cerraban el juego en celulares con GPU Adreno).

var area: Rect2 = Rect2()
var painter: Callable = Callable()
var batched: bool = true


func _init(p_area: Rect2, p_painter: Callable, p_batched: bool = true) -> void:
	area = p_area
	painter = p_painter
	batched = p_batched


func _draw() -> void:
	if not painter.is_valid():
		return
	if not batched:
		painter.call(self, area)
		return
	var batch: BatchCanvas = BatchCanvas.new()
	painter.call(batch, area)
	batch.flush(self)
