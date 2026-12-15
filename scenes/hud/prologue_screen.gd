class_name PrologueScreen
extends ColorRect
## Historia en viñetas: el prólogo (HU-09) y los momentos de los capítulos (HU-29). Tocar la
## pantalla pasa a la siguiente, Saltar termina. En la última viñeta aparece el botón para
## seguir. Avisa con finished al cerrarse.

signal finished

## Marca del nombre del personaje dentro de los textos.
const NAME_TAG: String = "{name}"

var _index: int = 0
var _sequence: StorySequence = null
## true si lo que se muestra es el prólogo (al cerrarse se marca como visto).
var _is_prologue: bool = false
## Título del capítulo que va arriba del texto; vacío en el prólogo.
var _title: String = ""


func _ready() -> void:
	hide()
	%Skip.text = tr("PROLOGUE_SKIP")
	%Skip.pressed.connect(_finish)
	%Hint.text = tr("PROLOGUE_NEXT")
	%Next.text = tr("PROLOGUE_START")
	%Next.pressed.connect(_finish)


## Muestra el prólogo desde la primera viñeta.
func open() -> void:
	_is_prologue = true
	%Next.text = tr("PROLOGUE_START")
	_open(Story.prologue())


## Muestra un momento de un capítulo con su título arriba del texto.
func open_sequence(sequence: StorySequence, title: String) -> void:
	_is_prologue = false
	%Next.text = tr("CHAPTER_CONTINUE")
	_title = title
	_open(sequence)


func _open(sequence: StorySequence) -> void:
	_sequence = sequence
	if _sequence == null:
		_finish()
		return
	if _is_prologue:
		_title = ""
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
	var text: String = tr(panel.text_key).replace(NAME_TAG, GameState.player_name)
	%Text.text = text if _title.is_empty() else _title + "\n\n" + text
	var image: TextureRect = %Image
	image.visible = not panel.image.is_empty() and ResourceLoader.exists(panel.image)
	if image.visible:
		image.texture = load(panel.image)
	var last: bool = _sequence.is_last(_index)
	%Hint.visible = not last
	%Next.visible = last


func _finish() -> void:
	hide()
	if _is_prologue:
		Story.mark_prologue_seen()
	finished.emit()
