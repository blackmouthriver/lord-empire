extends Control
## Pantalla inicial de la Fase 0: muestra el título y el dinero para comprobar que todo enlaza.

@onready var _title_label: Label = %TitleLabel
@onready var _money_label: Label = %MoneyLabel


func _ready() -> void:
	_title_label.text = tr("GAME_TITLE")
	EventBus.money_changed.connect(_on_money_changed)
	_on_money_changed(GameState.money)
	if OS.is_debug_build():
		_add_benchmark_button()


func _on_money_changed(new_total: BigNumber) -> void:
	_money_label.text = tr("MONEY_LABEL") % new_total.to_short_string()


## Solo en compilaciones de depuración: abre la prueba de rendimiento del Moto G22.
func _add_benchmark_button() -> void:
	var button: Button = Button.new()
	button.text = tr("DEBUG_BENCHMARK")
	button.custom_minimum_size = Vector2(0.0, 72.0)
	button.pressed.connect(
		func() -> void: get_tree().change_scene_to_file("res://spikes/rendimiento/benchmark.tscn")
	)
	%MoneyLabel.get_parent().add_child(button)
