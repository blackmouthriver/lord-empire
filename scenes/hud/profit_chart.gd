class_name ProfitChart
extends Control
## Gráfico simple de ganancia por día de un negocio (HU-80): una barra por día, verde si ganó
## y roja si perdió; la última es la de hoy (más clara porque el día no ha terminado).

const HEIGHT: float = 110.0
const BAR_GAP: float = 6.0
const GAIN_COLOR: Color = Color(0.45, 0.85, 0.45)
const LOSS_COLOR: Color = Color(1.0, 0.45, 0.4)
const AXIS_COLOR: Color = Color(1.0, 1.0, 1.0, 0.35)
## Transparencia de la barra de hoy.
const TODAY_ALPHA: float = 0.55

var _values: Array[float] = []


func _init(values: Array[float]) -> void:
	_values = values
	custom_minimum_size = Vector2(0.0, HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if _values.is_empty():
		return
	var top: float = 0.0
	var bottom: float = 0.0
	for value: float in _values:
		top = maxf(top, value)
		bottom = minf(bottom, value)
	var span: float = maxf(top - bottom, 1.0)
	var zero_y: float = size.y * top / span
	draw_line(Vector2(0.0, zero_y), Vector2(size.x, zero_y), AXIS_COLOR, 2.0)
	var width: float = size.x / _values.size()
	for index: int in _values.size():
		var value: float = _values[index]
		var bar_height: float = size.y * absf(value) / span
		var y: float = zero_y - bar_height if value >= 0.0 else zero_y
		var color: Color = GAIN_COLOR if value >= 0.0 else LOSS_COLOR
		if index == _values.size() - 1:
			color.a = TODAY_ALPHA
		var rect: Rect2 = Rect2(index * width + BAR_GAP / 2.0, y, width - BAR_GAP, bar_height)
		draw_rect(rect, color)
