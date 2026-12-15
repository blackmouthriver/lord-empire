class_name SaveDamagedPanel
extends ColorRect
## Aviso cuando ningún guardado sirve: ofrece empezar de nuevo sin cerrar el juego.

@onready var _title: Label = %Title
@onready var _message: Label = %Message
@onready var _new_game_button: Button = %NewGameButton


func _ready() -> void:
	hide()
	_title.text = tr("SAVE_DAMAGED_TITLE")
	_message.text = tr("SAVE_DAMAGED_MESSAGE")
	_new_game_button.text = tr("NEW_GAME")
	_new_game_button.pressed.connect(_on_new_game_pressed)


## Muestra el aviso encima de todo.
func open() -> void:
	show()


## Empieza de nuevo: el estado ya es de partida nueva; solo falta volver a guardar.
func _on_new_game_pressed() -> void:
	SaveGame.set_autosave(true)
	SaveGame.save_game()
	hide()
