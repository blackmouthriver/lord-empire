class_name SettingsPanel
extends PanelContainer
## Ajustes: el idioma y la partida (pausar, salir y empezar de nuevo). Cada botón envía un
## comando a Settings, Lifecycle o SaveGame; borrar la partida pide confirmación. En las
## compilaciones de depuración hay además una sección "Desarrollador" con la prueba de FPS.

const GAME_FONT_SIZE: int = 28
const GAME_BUTTON_HEIGHT: float = 80.0
const CREDITS_FONT_SIZE: int = 18
const DANGER_COLOR: Color = Color(1.0, 0.55, 0.5)
const BENCHMARK_SCENE: String = "res://spikes/rendimiento/benchmark.tscn"

var _reset: Button
var _cancel_reset: Button
## true después del primer toque en "Empezar de nuevo": el segundo toque borra.
var _confirming: bool = false


func _ready() -> void:
	hide()
	%SettingsTitle.text = tr("SETTINGS")
	%LanguageLabel.text = tr("SETTINGS_LANGUAGE")
	%SpanishButton.text = tr("LANGUAGE_ES")
	%EnglishButton.text = tr("LANGUAGE_EN")
	%SettingsClose.text = tr("CLOSE")
	%SpanishButton.pressed.connect(func() -> void: Settings.set_language("es"))
	%EnglishButton.pressed.connect(func() -> void: Settings.set_language("en"))
	%SettingsClose.pressed.connect(hide)
	_add_game_buttons()
	_add_map_credits()
	if OS.is_debug_build():
		_add_dev_section()


## Abre los ajustes marcando el idioma actual.
func open() -> void:
	var spanish: Button = %SpanishButton
	var english: Button = %EnglishButton
	spanish.disabled = Settings.language() == "es"
	english.disabled = Settings.language() == "en"
	_set_confirming(false)
	show()


## Botones de la partida, arriba de "Cerrar".
func _add_game_buttons() -> void:
	var column: VBoxContainer = %SettingsClose.get_parent()
	var close_index: int = %SettingsClose.get_index()
	var label: Label = Label.new()
	label.text = tr("SETTINGS_GAME")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", GAME_FONT_SIZE)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.add_child(_button(tr("SETTINGS_PAUSE"), _on_pause_pressed))
	row.add_child(_button(tr("SETTINGS_EXIT"), _on_exit_pressed))
	_reset = _button(tr("SETTINGS_RESET"), _on_reset_pressed)
	_reset.add_theme_color_override("font_color", DANGER_COLOR)
	_reset.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cancel_reset = _button(tr("SETTINGS_RESET_CANCEL"), func() -> void: _set_confirming(false))
	var added: Array[Control] = [label, row, _reset, _cancel_reset]
	for index: int in added.size():
		column.add_child(added[index])
		column.move_child(added[index], close_index + index)
	_set_confirming(false)


## Créditos del mapa real (HU-74): la licencia ODbL de OpenStreetMap pide nombrarlos.
func _add_map_credits() -> void:
	var label: Label = Label.new()
	label.text = tr("SETTINGS_MAP_CREDITS")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", CREDITS_FONT_SIZE)
	var column: VBoxContainer = %SettingsClose.get_parent()
	column.add_child(label)
	column.move_child(label, %SettingsClose.get_index())


## Solo en depuración: la prueba de rendimiento del Moto G22, arriba de "Cerrar".
func _add_dev_section() -> void:
	var column: VBoxContainer = %SettingsClose.get_parent()
	var label: Label = Label.new()
	label.text = tr("SETTINGS_DEV")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", GAME_FONT_SIZE)
	var benchmark: Button = _button(
		tr("DEBUG_BENCHMARK"), func() -> void: get_tree().change_scene_to_file(BENCHMARK_SCENE)
	)
	for node: Control in [label, benchmark]:
		column.add_child(node)
		column.move_child(node, %SettingsClose.get_index())


func _button(text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0.0, GAME_BUTTON_HEIGHT)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", GAME_FONT_SIZE)
	button.pressed.connect(action)
	return button


func _set_confirming(confirming: bool) -> void:
	_confirming = confirming
	_reset.text = tr("SETTINGS_RESET_CONFIRM") if confirming else tr("SETTINGS_RESET")
	_cancel_reset.visible = confirming


func _on_pause_pressed() -> void:
	hide()
	PauseScreen.show_over(get_parent())
	Lifecycle.pause_game()


func _on_exit_pressed() -> void:
	SaveGame.save_game()
	get_tree().quit()


## Primer toque: pide confirmar. Segundo toque: borra la partida y cierra el juego; al
## abrirlo de nuevo empieza desde cero.
func _on_reset_pressed() -> void:
	if not _confirming:
		_set_confirming(true)
		return
	SaveGame.erase_all()
	get_tree().quit()
