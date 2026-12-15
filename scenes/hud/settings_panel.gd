class_name SettingsPanel
extends PanelContainer
## Ajustes: por ahora, el idioma. Cada botón envía el comando Settings.set_language().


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


## Abre los ajustes marcando el idioma actual.
func open() -> void:
	var spanish: Button = %SpanishButton
	var english: Button = %EnglishButton
	spanish.disabled = Settings.language() == "es"
	english.disabled = Settings.language() == "en"
	show()
