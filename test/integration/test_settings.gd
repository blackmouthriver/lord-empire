extends GdUnitTestSuite
## Integración: elegir idioma en Ajustes, guardarlo y que los textos cambien.

var _storage: MemorySaveStorage
var _previous: String
var _changes: Array[String] = []


func before_test() -> void:
	_previous = Settings.language()
	_storage = MemorySaveStorage.new()
	Settings.set_storage(_storage)
	_changes.clear()
	EventBus.language_changed.connect(_on_changed)


func after_test() -> void:
	EventBus.language_changed.disconnect(_on_changed)
	Settings.set_storage(FileSaveStorage.new())
	Settings.load_settings()
	TranslationServer.set_locale(_previous)


func test_changing_language_changes_texts() -> void:
	assert_bool(Settings.set_language("en")).is_true()
	assert_str(tr("FLEET")).is_equal("Fleet")
	assert_bool(Settings.set_language("es")).is_true()
	assert_str(tr("FLEET")).is_equal("Flotilla")
	assert_str(Settings.language()).is_equal("es")
	assert_array(_changes).contains_exactly(["en", "es"])


func test_unknown_language_is_rejected() -> void:
	assert_bool(Settings.set_language("fr")).is_false()
	assert_array(_changes).is_empty()


func test_choice_is_saved_and_loaded() -> void:
	Settings.set_language("en")
	TranslationServer.set_locale("es")
	Settings.load_settings()
	assert_str(Settings.language()).is_equal("en")
	assert_str(TranslationServer.get_locale()).is_equal("en")


func test_damaged_settings_use_phone_language() -> void:
	_storage.write_text(Settings.SETTINGS_SLOT, '{"language": 7}')
	Settings.load_settings()
	assert_str(Settings.language()).is_equal(LanguageRules.pick("", OS.get_locale()))


func _on_changed(code: String) -> void:
	_changes.append(code)
