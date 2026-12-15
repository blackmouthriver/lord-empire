class_name PrologueScreen
extends ColorRect
## Prólogo en viñetas (HU-09): tocar la pantalla pasa a la siguiente, Saltar termina. En la
## última viñeta aparece el botón para empezar. Avisa con finished al cerrarse.

signal finished

## Marca del nombre del personaje dentro de los textos.
const NAME_TAG: String = "{name}"

var _index: int = 0
var _sequence: StorySequence = null


func _ready() -> void:
	hide()
	%Skip.text = tr("PROLOGUE_SKIP")
	%Skip.pressed.connect(_finish)
	%Hint.text = tr("PROLOGUE_NEXT")
	%Next.text = tr("PROLOGUE_START")
	%Next.pressed.connect(_finish)


## Muestra el prólogo desde la primera viñeta.
func open() -> void:
	_sequence = Story.prologue()
	if _sequence == null:
		finished.emit()
		return
	_index = 0
	_show_panel()
	show()


func _gui_input(event: InputEvent) -> void:
	var tapped: bool = (
		event is InputEventMouseButton
		and (event as InputEventMouseButton).pressed
		and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	)
	if not tapped or _sequence == null:
		return
	accept_event()
	var next: int = _sequence.next_index(_index)
	if next != StorySequence.DONE:
		_index = next
		_show_panel()


func _show_panel() -> void:
	var panel: StoryPanel = _sequence.panel(_index)
	color = panel.color
	%Text.text = tr(panel.text_key).replace(NAME_TAG, GameState.player_name)
	var image: TextureRect = %Image
	image.visible = not panel.image.is_empty() and ResourceLoader.exists(panel.image)
	if image.visible:
		image.texture = load(panel.image)
	var last: bool = _sequence.is_last(_index)
	%Hint.visible = not last
	%Next.visible = last


func _finish() -> void:
	hide()
	Story.mark_prologue_seen()
	finished.emit()
