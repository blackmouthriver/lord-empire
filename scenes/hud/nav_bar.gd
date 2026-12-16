class_name NavBar
extends PanelContainer
## Barra de navegación fija abajo de la pantalla, con 5 pestañas con ícono: Mapa, Taxi, Empresa,
## Vida y Ajustes. Encima de las pestañas va la fila de la pestaña elegida: en Mapa, las capas
## (rutas, negocios y barrios) que se prenden o apagan; en las demás, sus secciones. No tapa el
## mapa: la cámara deja ese espacio libre (HudLayout). Solo emite señales.

## Se tocó una pestaña (aunque ya estuviera elegida).
signal tab_pressed(tab: String)
## Se tocó una sección de la fila de la pestaña elegida.
signal item_pressed(item: String)
## Se prendió o apagó una capa del mapa.
signal layer_toggled(layer: String, on: bool)

const MAP_TAB: String = "map"
const TABS: Array[String] = ["map", "taxi", "company", "life", "settings"]
const TAB_KEYS: Dictionary[String, String] = {
	"map": "NAV_MAP",
	"taxi": "TAXI",
	"company": "NAV_COMPANY",
	"life": "NAV_LIFE",
	"settings": "SETTINGS",
}
const ICON_PATH: String = "res://assets/art/ui/icons/nav_%s.svg"
## Secciones de cada pestaña. Las de Mapa son capas que se prenden o apagan.
const ITEMS: Dictionary[String, Array] = {
	"map": ["routes", "shops", "districts"],
	"taxi": ["car", "upgrades", "agency", "gold"],
	"company": ["fleet", "shops", "districts", "rival", "hq"],
	"life": ["home", "profile", "family", "rewards", "goals"],
	"settings": [],
}
const ITEM_KEYS: Dictionary[String, String] = {
	"routes": "ROUTES",
	"shops": "SHOPS",
	"districts": "DISTRICTS",
	"car": "NAV_CAR",
	"upgrades": "NAV_UPGRADES",
	"agency": "NAV_AGENCY",
	"gold": "NAV_GOLD",
	"fleet": "FLEET",
	"rival": "RIVAL",
	"hq": "NAV_HQ",
	"home": "HOME",
	"profile": "PROFILE",
	"family": "NAV_FAMILY",
	"rewards": "NAV_REWARDS",
	"goals": "NAV_GOALS",
}
## Capas prendidas al empezar: los negocios se ven; las rutas y los barrios, no.
const LAYERS_ON: Array[String] = ["shops"]
const ITEM_ROW_HEIGHT: float = 58.0
const TAB_HEIGHT: float = 84.0
const TAB_FONT_SIZE: int = 20
const ITEM_FONT_SIZE: int = 22
const ICON_SIZE: int = 40
const SEPARATION: int = 6
## Color de la pestaña elegida y de las capas prendidas.
const ACCENT_COLOR: Color = Color(1.0, 0.8, 0.25)
const IDLE_COLOR: Color = Color(0.82, 0.84, 0.9)

var _tabs: Dictionary[String, Button] = {}
var _rows: Dictionary[String, HBoxContainer] = {}
var _items: Dictionary[String, Button] = {}
var _layers: Dictionary[String, Button] = {}
## Secciones con algo por reclamar: llevan "(!)" y también su pestaña.
var _alerts: Dictionary[String, bool] = {}
var _current: String = MAP_TAB


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	offset_top = -HudLayout.NAV_HEIGHT
	add_theme_stylebox_override("panel", HudLayout.bar_style())
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", SEPARATION)
	add_child(column)
	var rows: Control = Control.new()
	rows.custom_minimum_size = Vector2(0.0, ITEM_ROW_HEIGHT)
	column.add_child(rows)
	for tab: String in TABS:
		rows.add_child(_item_row(tab))
	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", SEPARATION)
	column.add_child(tab_row)
	var group: ButtonGroup = ButtonGroup.new()
	for tab: String in TABS:
		tab_row.add_child(_tab_button(tab, group))
	select_tab(MAP_TAB)


## Elige una pestaña y muestra su fila, sin emitir tab_pressed.
func select_tab(tab: String) -> void:
	_current = tab
	for key: String in TABS:
		_tabs[key].set_pressed_no_signal(key == tab)
		_rows[key].visible = key == tab


## Pestaña elegida.
func current_tab() -> String:
	return _current


## Prende o apaga una capa del mapa (emite layer_toggled si cambia).
func set_layer(layer: String, on: bool) -> void:
	_layers[layer].button_pressed = on


## true si la capa está prendida.
func is_layer_on(layer: String) -> bool:
	return _layers[layer].button_pressed


## Marca con "(!)" una sección y su pestaña (por ejemplo, premios sin reclamar).
func set_alert(item: String, on: bool) -> void:
	_alerts[item] = on
	for tab: String in TABS:
		if not ITEMS[tab].has(item):
			continue
		_set_text(_items[tab + "/" + item], ITEM_KEYS[item], on)
		var tab_alert: bool = ITEMS[tab].any(
			func(id: String) -> bool: return _alerts.get(id, false)
		)
		_set_text(_tabs[tab], TAB_KEYS[tab], tab_alert)


## Texto de un botón de sección o pestaña: "Sección (!)" si tiene aviso.
func button_text(path: String) -> String:
	return _items[path].text if _items.has(path) else _tabs[path].text


func _set_text(button: Button, key: String, alert: bool) -> void:
	button.text = tr("NAV_ALERT") % tr(key) if alert else tr(key)


func _tab_button(tab: String, group: ButtonGroup) -> Button:
	var button: Button = Button.new()
	button.text = tr(TAB_KEYS[tab])
	button.icon = load(ICON_PATH % tab) as Texture2D
	button.toggle_mode = true
	button.button_group = group
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.add_theme_constant_override("icon_max_width", ICON_SIZE)
	button.custom_minimum_size = Vector2(0.0, TAB_HEIGHT)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.clip_text = true
	button.add_theme_font_size_override("font_size", TAB_FONT_SIZE)
	_color_button(button)
	button.pressed.connect(
		func() -> void:
			select_tab(tab)
			tab_pressed.emit(tab)
	)
	_tabs[tab] = button
	return button


func _item_row(tab: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", SEPARATION)
	if tab == MAP_TAB:
		var label: Label = Label.new()
		label.text = tr("NAV_LAYERS")
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", ITEM_FONT_SIZE)
		HudLayout.style_label(label)
		row.add_child(label)
	for item: String in ITEMS[tab]:
		row.add_child(_item_button(tab, item))
	_rows[tab] = row
	return row


func _item_button(tab: String, item: String) -> Button:
	var button: Button = Button.new()
	button.text = tr(ITEM_KEYS[item])
	button.custom_minimum_size = Vector2(0.0, ITEM_ROW_HEIGHT)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.clip_text = true
	button.add_theme_font_size_override("font_size", ITEM_FONT_SIZE)
	_items[tab + "/" + item] = button
	if tab == MAP_TAB:
		button.toggle_mode = true
		button.button_pressed = LAYERS_ON.has(item)
		_color_button(button)
		button.toggled.connect(func(on: bool) -> void: layer_toggled.emit(item, on))
		_layers[item] = button
	else:
		button.pressed.connect(func() -> void: item_pressed.emit(item))
	return button


func _color_button(button: Button) -> void:
	button.add_theme_color_override("font_color", IDLE_COLOR)
	button.add_theme_color_override("font_pressed_color", ACCENT_COLOR)
	button.add_theme_color_override("font_hover_pressed_color", ACCENT_COLOR)
	button.add_theme_color_override("icon_pressed_color", ACCENT_COLOR)
	button.add_theme_color_override("icon_hover_pressed_color", ACCENT_COLOR)
