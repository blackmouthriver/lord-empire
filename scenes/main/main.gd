extends Control
## Pantalla inicial de la Fase 0: muestra el título y el dinero para comprobar que todo enlaza.

@onready var _title_label: Label = %TitleLabel
@onready var _money_label: Label = %MoneyLabel


func _ready() -> void:
	_title_label.text = tr("GAME_TITLE")
	EventBus.money_changed.connect(_on_money_changed)
	_on_money_changed(GameState.money)


func _on_money_changed(new_total: BigNumber) -> void:
	_money_label.text = tr("MONEY_LABEL") % new_total.to_short_string()
