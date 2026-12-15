class_name PauseScreen
extends ColorRect
## Pantalla de pausa (Ajustes > Pausa): oscurece todo y muestra "Continuar". Sigue recibiendo
## toques con el juego en pausa. Al continuar manda Lifecycle.resume_game() y se borra.

const DIM: Color = Color(0.0, 0.0, 0.0, 0.7)
const TITLE_SIZE: int = 56
const BUTTON_SIZE: Vector2 = Vector2(360.0, 110.0)
const BUTTON_FONT_SIZE: int = 36


## Crea la pantalla de pausa encima de todo lo que hay en parent.
static func show_over(parent: Node) -> PauseScreen:
	var screen: PauseScreen = PauseScreen.new()
	parent.add_child(screen)
	return screen


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = DIM
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 40)
	center.add_child(column)
	var title: Label = Label.new()
	title.text = tr("PAUSE_TITLE")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", TITLE_SIZE)
	column.add_child(title)
	var resume: Button = Button.new()
	resume.text = tr("PAUSE_RESUME")
	resume.custom_minimum_size = BUTTON_SIZE
	resume.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
	resume.pressed.connect(_on_resume_pressed)
	column.add_child(resume)


func _on_resume_pressed() -> void:
	Lifecycle.resume_game()
	queue_free()
