extends Node
## Gestor de ajustes del jugador. Por ahora: el idioma.
##
## Se guarda aparte de la partida, en user://settings.json, como JSON simple; solo se acepta
## un código de idioma conocido.

const SETTINGS_SLOT: String = "settings.json"
const LANGUAGE_KEY: String = "language"

var storage: SaveStorage = FileSaveStorage.new()
var _language: String = ""


func _ready() -> void:
	load_settings()


## Cambia dónde se guardan los ajustes (las pruebas usan MemorySaveStorage).
func set_storage(new_storage: SaveStorage) -> void:
	storage = new_storage


## Lee los ajustes guardados y aplica el idioma (el del celular si nunca eligió uno).
func load_settings() -> void:
	_apply(LanguageRules.pick(_saved_language(), OS.get_locale()))


## Idioma actual ("es" o "en").
func language() -> String:
	return _language


## Comando: elegir idioma. false si no está traducido. Avisa con language_changed.
func set_language(code: String) -> bool:
	if not LanguageRules.is_supported(code):
		return false
	_apply(code)
	storage.write_text(SETTINGS_SLOT, JSON.stringify({LANGUAGE_KEY: code}))
	EventBus.language_changed.emit(code)
	return true


func _apply(code: String) -> void:
	_language = code
	TranslationServer.set_locale(code)


func _saved_language() -> String:
	var text: String = storage.read_text(SETTINGS_SLOT)
	if text.is_empty():
		return ""
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		return ""
	var fields: Dictionary = parsed
	var saved: Variant = fields.get(LANGUAGE_KEY)
	if not saved is String:
		return ""
	var code: String = saved
	return code
