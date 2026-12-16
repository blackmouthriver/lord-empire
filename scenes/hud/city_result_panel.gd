class_name CityResultPanel
extends PanelContainer
## Pantalla de victoria o derrota de la ciudad (HU-78): sale al ganar todos los barrios o al
## perder la ciudad contra un rival, con el resumen de la empresa. Solo muestra datos de
## CityRace; se arma en código.

const PANEL_WIDTH: float = 620.0
const MARGIN: int = 26
## Ancho de los textos: el del panel menos sus márgenes.
const TEXT_WIDTH: float = PANEL_WIDTH - 2.0 * MARGIN
const TITLE_SIZE: int = 40
const TEXT_SIZE: int = 24
const WIN_COLOR: Color = Color(1.0, 0.82, 0.35)
const LOSE_COLOR: Color = Color(1.0, 0.45, 0.4)
const HINT_COLOR: Color = Color(0.75, 0.77, 0.85)

var _column: VBoxContainer


func _ready() -> void:
	hide()
	custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	add_theme_stylebox_override("panel", UiKit.panel_style(MARGIN))
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 14)
	add_child(_column)
	EventBus.city_won.connect(func() -> void: open(true))
	EventBus.city_lost.connect(func() -> void: open(false))


## Muestra la victoria (won) o la derrota con el resumen de la empresa.
func open(won: bool) -> void:
	for child: Node in _column.get_children():
		_column.remove_child(child)
		child.queue_free()
	var key: String = "CITY_RESULT_WON" if won else "CITY_RESULT_LOST"
	_column.add_child(
		UiKit.centered(tr(key), TITLE_SIZE, WIN_COLOR if won else LOSE_COLOR, TEXT_WIDTH)
	)
	_column.add_child(UiKit.centered(tr(key + "_TEXT"), TEXT_SIZE, HINT_COLOR, TEXT_WIDTH))
	var data: Dictionary = CityRace.summary()
	_column.add_child(
		UiKit.centered(Founding.company_name(), TEXT_SIZE + 4, Color.WHITE, TEXT_WIDTH)
	)
	var lines: Array[String] = [
		tr("CITY_RESULT_DISTRICTS") % data["districts"],
		tr("CITY_RESULT_SHOPS") % data["shops"],
		tr("CITY_RESULT_CARS") % data["cars"],
		tr("CITY_RESULT_RIVALS") % data["rivals_out"],
		tr("CITY_RESULT_VALUE") % BigNumber.from_float(data["value"]).to_short_string(),
	]
	for line: String in lines:
		_column.add_child(UiKit.centered(line, TEXT_SIZE, Color.WHITE, TEXT_WIDTH))
	_column.add_child(UiKit.button(tr("NAME_CONTINUE"), hide))
	show()
	_center.call_deferred()


## Ajusta el alto al contenido nuevo y lo centra (después de que se arman las filas).
func _center() -> void:
	size = Vector2.ZERO
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
