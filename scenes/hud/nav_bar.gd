class_name NavBar
extends PanelContainer
## Barra de navegación fija abajo de la pantalla: una fila con las vistas del mapa (rutas,
## negocios, barrios) y otra con las secciones (taxi, flotilla, casa, rival, perfil, ajustes).
## No tapa el mapa: la cámara deja ese espacio libre (HudLayout). Solo emite señales.

signal taxi_requested
signal fleet_requested
signal home_requested
signal rival_requested
signal profile_requested
signal settings_requested

const MAP_ROW_HEIGHT: float = 58.0
const MAIN_ROW_HEIGHT: float = 74.0
const MAP_FONT_SIZE: int = 22
const MAIN_FONT_SIZE: int = 24
const SEPARATION: int = 6
## Color de los botones de vista del mapa, para distinguirlos de las secciones.
const MAP_BUTTON_COLOR: Color = Color(0.55, 0.85, 1.0)

## "Rutas": muestra u oculta las rutas de todos los taxis (se queda apretado).
var routes_button: Button
## "Negocios": abre la lista de negocios.
var shops_button: Button
## "Barrios": abre la lista de barrios o los oculta del mapa.
var districts_button: Button

var _map_row: HBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	offset_top = -HudLayout.NAV_HEIGHT
	add_theme_stylebox_override("panel", HudLayout.bar_style())
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", SEPARATION)
	add_child(column)
	_map_row = _row(column)
	routes_button = _map_button(tr("ROUTES"))
	routes_button.toggle_mode = true
	shops_button = _map_button(tr("SHOPS"))
	districts_button = _map_button(tr("DISTRICTS"))
	var main_row: HBoxContainer = _row(column)
	_main_button(main_row, tr("TAXI"), taxi_requested)
	_main_button(main_row, tr("FLEET"), fleet_requested)
	_main_button(main_row, tr("HOME"), home_requested)
	_main_button(main_row, tr("RIVAL"), rival_requested)
	_main_button(main_row, tr("PROFILE"), profile_requested)
	_main_button(main_row, tr("SETTINGS"), settings_requested)


## Agrega un botón extra a la fila de vistas del mapa (por ejemplo, el de depuración).
func add_map_button(button: Button) -> void:
	button.custom_minimum_size = Vector2(0.0, MAP_ROW_HEIGHT)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", MAP_FONT_SIZE)
	_map_row.add_child(button)


func _row(column: VBoxContainer) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", SEPARATION)
	column.add_child(row)
	return row


func _map_button(text: String) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.add_theme_color_override("font_color", MAP_BUTTON_COLOR)
	add_map_button(button)
	return button


func _main_button(row: HBoxContainer, text: String, requested: Signal) -> void:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0.0, MAIN_ROW_HEIGHT)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.clip_text = true
	button.add_theme_font_size_override("font_size", MAIN_FONT_SIZE)
	button.pressed.connect(func() -> void: requested.emit())
	row.add_child(button)
