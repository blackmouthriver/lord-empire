class_name AvatarPicker
extends HBoxContainer
## Fila de avatares para elegir (HU-81): un botón con la cara de cada uno; el elegido va
## marcado. Se usa al poner el nombre y en el Perfil. Solo avisa con chosen; no cambia nada.

## Se tocó el avatar id.
signal chosen(id: String)

const BUTTON_SIZE: Vector2 = Vector2(72.0, 96.0)
const SELECTED_COLOR: Color = Color(1.0, 0.8, 0.25)

var _buttons: Dictionary[String, Button] = {}


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 6)
	var catalog: AvatarCatalog = Profile.avatars()
	if catalog == null:
		return
	for person: AvatarCatalog.Look in catalog.looks():
		var button: Button = Button.new()
		button.custom_minimum_size = BUTTON_SIZE
		button.tooltip_text = tr(person.name_key)
		var face: Avatar = Avatar.new()
		face.avatar = person
		face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(face)
		var id: String = person.id
		button.pressed.connect(func() -> void: chosen.emit(id))
		add_child(button)
		_buttons[id] = button
	EventBus.avatar_changed.connect(func(_id: String) -> void: _mark())
	_mark()


func _mark() -> void:
	var current: String = Profile.avatar().id if Profile.avatar() != null else ""
	for id: String in _buttons:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color(0.2, 0.22, 0.3)
		style.set_corner_radius_all(10)
		if id == current:
			style.set_border_width_all(4)
			style.border_color = SELECTED_COLOR
		_buttons[id].add_theme_stylebox_override("normal", style)
