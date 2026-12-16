class_name PrestigeBox
extends VBoxContainer
## Parte de la sede para el prestigio (HU-62): la Influencia que se tiene y, con la ciudad
## ganada, vender o delegar con lo que da cada opción. Cada botón pide un segundo toque para
## confirmar. Solo muestra y manda comandos a Prestige. Con Influencia, un botón abre los bonos
## (HU-63).

## Se pidió abrir los bonos de Influencia.
signal bonuses_requested

const TEXT_SIZE: int = 22
const BUTTON_HEIGHT: float = 72.0
const INFLUENCE_COLOR: Color = Color(0.75, 0.6, 1.0)
const CONFIRM_COLOR: Color = Color(1.0, 0.75, 0.45)
## Ancho del texto dentro de la sede; un texto con salto de línea sin ancho se estira hacia
## abajo sin fin.
const WIDTH: float = 580.0

var _info: Label
var _sell: Button
var _delegate: Button
var _bonuses: Button
## Opción que espera el segundo toque: "sell", "delegate" o vacío.
var _confirming: String = ""


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", TEXT_SIZE)
	_info.add_theme_color_override("font_color", INFLUENCE_COLOR)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size.x = WIDTH
	add_child(_info)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	_sell = _button(func() -> void: _on_pressed("sell"))
	_delegate = _button(func() -> void: _on_pressed("delegate"))
	row.add_child(_sell)
	row.add_child(_delegate)
	_bonuses = _button(func() -> void: bonuses_requested.emit())
	_bonuses.text = tr("PRESTIGE_BONUS_OPEN")
	add_child(_bonuses)


## Vuelve a mostrar los datos; olvida una confirmación a medias.
func refresh() -> void:
	_confirming = ""
	_update()


func _update() -> void:
	var won: bool = GameState.city_won
	_info.text = tr("PRESTIGE_INFLUENCE") % GameState.influence
	if won:
		_info.text += "\n" + tr("PRESTIGE_CITY_WON")
	_bonuses.visible = GameState.influence > 0 or not GameState.prestige_bonuses.is_empty()
	_sell.get_parent().visible = won
	if not won:
		return
	var income: int = roundi(Prestige.delegate_income_offer())
	_sell.text = _text("sell", tr("PRESTIGE_SELL") % Prestige.sale_offer())
	_delegate.text = _text(
		"delegate", tr("PRESTIGE_DELEGATE") % [Prestige.delegate_offer(), income]
	)
	_sell.disabled = not Prestige.can_leave()
	_delegate.disabled = _sell.disabled


func _text(option: String, normal: String) -> String:
	return tr("PRESTIGE_CONFIRM") if _confirming == option else normal


func _on_pressed(option: String) -> void:
	if _confirming != option:
		_confirming = option
		_update()
		return
	_confirming = ""
	if option == "sell":
		Prestige.sell()
	else:
		Prestige.delegate()


func _button(action: Callable) -> Button:
	var button: Button = Button.new()
	button.custom_minimum_size = Vector2(WIDTH / 2.0 - 6.0, BUTTON_HEIGHT)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_font_size_override("font_size", TEXT_SIZE)
	button.add_theme_color_override("font_color", CONFIRM_COLOR)
	button.pressed.connect(action)
	return button
