class_name CollectionPanel
extends PanelContainer
## Garaje de colección (HU-45): cada colección con su avance y su premio, y la ficha de cada
## carro (o cómo se gana si todavía no está). Solo dibuja; se arma en código.

const PANEL_SIZE: Vector2 = Vector2(660.0, 0.0)
const LIST_HEIGHT: float = 760.0
const BACKGROUND: Color = Color(0.1, 0.1, 0.12, 0.97)
const TITLE_SIZE: int = 36
const SET_SIZE: int = 28
const TEXT_SIZE: int = 22
const BUTTON_HEIGHT: float = 64.0
const MARGIN: int = 24
const OWNED_COLOR: Color = Color(0.95, 0.85, 0.45)
const LOCKED_COLOR: Color = Color(0.6, 0.6, 0.65)
const DONE_COLOR: Color = Color(0.5, 1.0, 0.55)

var _rows: VBoxContainer

## Vuelve a armar el panel sin perder un toque (ver RefreshGate).
var _gate: RefreshGate


func _ready() -> void:
	_gate = RefreshGate.attach(self, _refresh)
	hide()
	custom_minimum_size = PANEL_SIZE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.set_corner_radius_all(18)
	style.set_content_margin_all(MARGIN)
	add_theme_stylebox_override("panel", style)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	column.add_child(_label(tr("COLLECTION_TITLE"), TITLE_SIZE, Color.WHITE))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0.0, LIST_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 10)
	scroll.add_child(_rows)
	var close: Button = Button.new()
	close.text = tr("CLOSE")
	close.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	close.add_theme_font_size_override("font_size", TEXT_SIZE)
	close.pressed.connect(hide)
	column.add_child(close)
	EventBus.collection_car_added.connect(func(_id: String) -> void: _refresh_if_open())


## Abre el garaje con lo ganado hasta ahora.
func open() -> void:
	_refresh()
	show()
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)


func _refresh_if_open() -> void:
	if visible:
		_gate.request()


func _refresh() -> void:
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	var catalog: CarCollection = Collection.catalog()
	for set_id: String in catalog.set_ids():
		_rows.add_child(_set_header(catalog, set_id))
		for entry: CarCollection.Entry in catalog.entries():
			if entry.set_id == set_id:
				_rows.add_child(_car_row(entry))


func _set_header(catalog: CarCollection, set_id: String) -> Label:
	var prize: Dictionary = catalog.set_reward(set_id)
	var money: String = BigNumber.from_float(prize["money"]).to_short_string()
	var text: String = (
		tr("COLLECTION_SET")
		% [
			tr("COLLECTION_SET_" + set_id.to_upper()),
			Collection.owned_in(set_id),
			catalog.ids_in(set_id).size(),
			money,
			prize["gold"],
		]
	)
	var done: bool = GameState.collection_sets.has(set_id)
	if done:
		text += " · " + tr("COLLECTION_SET_DONE")
	return _label(text, SET_SIZE, DONE_COLOR if done else Color.WHITE)


func _car_row(entry: CarCollection.Entry) -> Label:
	var key: String = entry.id.to_upper()
	if Collection.owns(entry.id):
		var text: String = (
			tr("COLLECTION_CAR")
			% [tr("COLLECTION_NAME_" + key), entry.year, tr("COLLECTION_INFO_" + key)]
		)
		return _label(text, TEXT_SIZE, OWNED_COLOR)
	var hint: String = tr("COLLECTION_HINT_" + entry.unlock.get_slice(":", 0).to_upper())
	return _label(tr("COLLECTION_LOCKED") % hint, TEXT_SIZE, LOCKED_COLOR)


func _label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = PANEL_SIZE.x - 2.0 * MARGIN
	return label
