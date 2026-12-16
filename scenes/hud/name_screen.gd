class_name NameScreen
extends Control
## Pantalla de nombre de una partida nueva: "Mateo Rivas" sugerido y editable, y quién eres
## (avatar de hombre o mujer, HU-81).
##
## Muestra por qué un nombre no sirve y solo envía el comando Profile.confirm_name().

const AVATAR_LABEL_SIZE: int = 26

@onready var _input: LineEdit = %NameInput
@onready var _reason: Label = %NameReason
@onready var _continue: Button = %ContinueButton


func _ready() -> void:
	EventBus.player_named.connect(func(_player_name: String) -> void: hide())
	if Profile.has_name():
		hide()
		return
	%NameTitle.text = tr("NAME_TITLE")
	%NameHint.text = tr("NAME_HINT")
	_continue.text = tr("NAME_CONTINUE")
	_input.text = tr("DEFAULT_PLAYER_NAME")
	_input.text_changed.connect(_on_text_changed)
	_input.text_submitted.connect(func(_text: String) -> void: _on_continue_pressed())
	_continue.pressed.connect(_on_continue_pressed)
	_on_text_changed(_input.text)
	_add_avatar_picker()


## Elegir avatar entre el campo del nombre y el aviso (HU-81).
func _add_avatar_picker() -> void:
	var label: Label = Label.new()
	label.text = tr("NAME_AVATAR")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", AVATAR_LABEL_SIZE)
	var picker: AvatarPicker = AvatarPicker.new()
	picker.chosen.connect(func(id: String) -> void: Profile.set_avatar(id))
	var column: Node = _input.get_parent()
	column.add_child(label)
	column.move_child(label, _input.get_index() + 1)
	column.add_child(picker)
	column.move_child(picker, label.get_index() + 1)


func _on_text_changed(text: String) -> void:
	var check: NameRules.NameCheck = Profile.check_name(text)
	_continue.disabled = check != NameRules.NameCheck.OK
	_reason.text = _reason_text(check)


func _reason_text(check: NameRules.NameCheck) -> String:
	match check:
		NameRules.NameCheck.EMPTY:
			return tr("NAME_EMPTY")
		NameRules.NameCheck.TOO_SHORT:
			return tr("NAME_TOO_SHORT") % Profile.min_length()
		NameRules.NameCheck.TOO_LONG:
			return tr("NAME_TOO_LONG") % Profile.max_length()
		NameRules.NameCheck.INVALID_CHARS:
			return tr("NAME_INVALID")
		_:
			return ""


func _on_continue_pressed() -> void:
	if Profile.confirm_name(_input.text):
		hide()
