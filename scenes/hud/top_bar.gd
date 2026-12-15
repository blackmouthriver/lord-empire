class_name TopBar
extends PanelContainer
## Barra de arriba: dinero, reputación y gasolina, cada uno con su ícono en vez de una palabra
## para que quepa en 720 px de ancho. Texto blanco con contorno. Solo escucha el EventBus.

const ICON_PATH: String = "res://assets/art/ui/icons/top_%s.svg"
const ICON_SIZE: Vector2 = Vector2(40.0, 40.0)
const FONT_SIZE: int = 30
const SEPARATION: int = 8

var _money: Label
var _reputation: Label
var _fuel: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_bottom = HudLayout.TOP_BAR_HEIGHT
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", HudLayout.bar_style())
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_money = _stat(row, "money")
	_reputation = _stat(row, "reputation")
	_fuel = _stat(row, "fuel")
	EventBus.money_changed.connect(_on_money_changed)
	EventBus.reputation_changed.connect(_on_reputation_changed)
	EventBus.fuel_changed.connect(_on_fuel_changed)
	_on_money_changed(GameState.money)
	_on_reputation_changed(GameState.reputation)
	_on_fuel_changed(GameState.fuel)


## Texto que muestra cada dato (para las pruebas).
func texts() -> PackedStringArray:
	return PackedStringArray([_money.text, _reputation.text, _fuel.text])


func _stat(row: HBoxContainer, icon: String) -> Label:
	var box: HBoxContainer = HBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", SEPARATION)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(box)
	var picture: TextureRect = TextureRect.new()
	picture.texture = load(ICON_PATH % icon) as Texture2D
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = ICON_SIZE
	box.add_child(picture)
	var label: Label = Label.new()
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	HudLayout.style_label(label)
	box.add_child(label)
	return label


func _on_money_changed(total: BigNumber) -> void:
	_money.text = tr("MONEY_LABEL") % total.to_short_string()


func _on_reputation_changed(value: int) -> void:
	_reputation.text = tr("REPUTATION_LABEL") % value


func _on_fuel_changed(liters: float) -> void:
	_fuel.text = tr("FUEL_LABEL") % liters
