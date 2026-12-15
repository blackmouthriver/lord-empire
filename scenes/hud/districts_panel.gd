class_name DistrictsPanel
extends PanelContainer
## Panel de barrios (HU-35): quién controla cada barrio, viajes de cada uno y cuántos le faltan
## al jugador. "Ver en el mapa" pide pintar los barrios. Solo muestra; se arma en código.

signal map_requested

const PANEL_SIZE: Vector2 = Vector2(640.0, 0.0)
const BACKGROUND: Color = Color(0.08, 0.1, 0.16, 0.97)
const TITLE_SIZE: int = 36
const TEXT_SIZE: int = 24
const HINT_SIZE: int = 20
const BUTTON_HEIGHT: float = 72.0
const SWATCH_SIZE: Vector2 = Vector2(28.0, 28.0)
const MARGIN: int = 24
const MINE_COLOR: Color = Color(0.5, 1.0, 0.55)
## Cuánto se aclara el color de la empresa rival para el texto.
const RIVAL_TINT: float = 0.45
const FREE_COLOR: Color = Color(0.85, 0.85, 0.9)

var _rows: VBoxContainer


func _ready() -> void:
	hide()
	custom_minimum_size = PANEL_SIZE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.set_corner_radius_all(18)
	style.set_content_margin_all(MARGIN)
	add_theme_stylebox_override("panel", style)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	column.add_child(_label(tr("ZONES_TITLE"), TITLE_SIZE, Color.WHITE))
	column.add_child(_label(_hint_text(), HINT_SIZE, FREE_COLOR))
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 10)
	column.add_child(_rows)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	column.add_child(buttons)
	buttons.add_child(_button(tr("SHOW_ON_MAP"), func() -> void: map_requested.emit()))
	buttons.add_child(_button(tr("CLOSE"), hide))
	EventBus.zone_owner_changed.connect(
		func(_district: int, _owner: int, _previous: int) -> void: _refresh()
	)


## Muestra el panel con el marcador de cada barrio.
func open() -> void:
	_refresh()
	show()
	_fit()
	# Las filas nuevas recién tienen tamaño en el siguiente cuadro.
	_fit.call_deferred()


func _fit() -> void:
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)


func _refresh() -> void:
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	var board: ZoneBoard = Zones.board()
	for index: int in World.district_map.size():
		_rows.add_child(_row(World.district_map.district(index), index, board))


func _row(district: District, index: int, board: ZoneBoard) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var swatch: ColorRect = ColorRect.new()
	swatch.color = district.color
	swatch.custom_minimum_size = SWATCH_SIZE
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(swatch)
	var mine: int = board.player_trips(index)
	var theirs: int = board.rival_trips(index)
	var text: String = tr(district.name_key) + "  ·  "
	var color: Color = FREE_COLOR
	var owner: int = board.owner(index)
	var rival: RivalCompany = Rivals.company(ZoneBoard.rival_of(owner))
	if owner == ZoneBoard.Owner.PLAYER:
		text += tr("ZONE_MINE") % [mine, theirs]
		color = MINE_COLOR
	elif rival != null:
		# Cada empresa rival (HU-55) con su nombre y su color, aclarado para que se lea.
		var who: String = tr(rival.name_key)
		text += tr("ZONE_RIVAL") % [who, mine, theirs, board.trips_to_win(index)]
		color = rival.color.lerp(Color.WHITE, RIVAL_TINT)
	else:
		text += tr("ZONE_FREE") % [mine, theirs, board.trips_to_win(index)]
	var label: Label = _label(text, TEXT_SIZE, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size.x = _content_width() - SWATCH_SIZE.x - 12.0
	row.add_child(label)
	return row


func _hint_text() -> String:
	return (
		tr("ZONES_HINT")
		% [
			int(Config.get_float("zones", "window_days")),
			int(Config.get_float("zones", "income_per_minute"))
		]
	)


func _label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = _content_width()
	return label


func _button(text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", TEXT_SIZE)
	button.pressed.connect(action)
	return button


func _content_width() -> float:
	return PANEL_SIZE.x - 2.0 * MARGIN
