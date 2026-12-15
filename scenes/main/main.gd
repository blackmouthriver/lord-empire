extends Node
## Pantalla principal: el barrio, la barra superior (dinero, reputación y gasolina), el detalle
## de pedidos y los avisos cortos.

const DEBUG_BUTTON_MIN_SIZE: Vector2 = Vector2(0.0, 72.0)
## Segundos que se ve un aviso corto.
const TOAST_SECONDS: float = 2.0

@onready var _money_label: Label = %MoneyLabel
@onready var _top_row: HBoxContainer = %Row
@onready var _toast: Label = %Toast
@onready var _reputation_label: Label = %ReputationLabel
@onready var _fuel_label: Label = %FuelLabel


func _ready() -> void:
	EventBus.money_changed.connect(_on_money_changed)
	_on_money_changed(GameState.money)
	EventBus.route_not_found.connect(_on_route_not_found)
	EventBus.reputation_changed.connect(_on_reputation_changed)
	_on_reputation_changed(GameState.reputation)
	EventBus.fuel_changed.connect(_on_fuel_changed)
	EventBus.player_named.connect(_on_player_named)
	var level_bar: LevelBar = %LevelBar
	var profile: ProfilePanel = %ProfilePanel
	level_bar.profile_requested.connect(profile.open)
	_on_fuel_changed(GameState.fuel)
	if OS.is_debug_build():
		_add_benchmark_button()


func _on_money_changed(new_total: BigNumber) -> void:
	_money_label.text = tr("MONEY_LABEL") % new_total.to_short_string()


func _on_reputation_changed(new_value: int) -> void:
	_reputation_label.text = tr("REPUTATION_LABEL") % new_value


func _on_fuel_changed(liters: float) -> void:
	_fuel_label.text = tr("FUEL_LABEL") % liters


func _on_route_not_found(_node_id: int) -> void:
	_show_toast(tr("NO_ROUTE"))


func _on_player_named(player_name: String) -> void:
	_show_toast(tr("WELCOME") % player_name)


func _show_toast(text: String) -> void:
	_toast.text = text
	_toast.show()
	get_tree().create_timer(TOAST_SECONDS).timeout.connect(_toast.hide)


## Solo en compilaciones de depuración: abre la prueba de rendimiento del Moto G22.
func _add_benchmark_button() -> void:
	var button: Button = Button.new()
	button.text = tr("DEBUG_BENCHMARK")
	button.custom_minimum_size = DEBUG_BUTTON_MIN_SIZE
	button.pressed.connect(
		func() -> void: get_tree().change_scene_to_file("res://spikes/rendimiento/benchmark.tscn")
	)
	_top_row.add_child(button)
