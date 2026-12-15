extends GdUnitTestSuite
## Pruebas de LanguageRules: idioma elegido, idioma del celular y respaldo en inglés.


func test_spanish_phone_opens_in_spanish() -> void:
	assert_str(LanguageRules.pick("", "es_CO")).is_equal("es")
	assert_str(LanguageRules.pick("", "es-MX")).is_equal("es")
	assert_str(LanguageRules.pick("", "es")).is_equal("es")


func test_english_phone_opens_in_english() -> void:
	assert_str(LanguageRules.pick("", "en_US")).is_equal("en")


func test_other_language_falls_back_to_english() -> void:
	assert_str(LanguageRules.pick("", "pt_BR")).is_equal("en")
	assert_str(LanguageRules.pick("", "")).is_equal("en")


func test_saved_choice_wins_over_phone() -> void:
	assert_str(LanguageRules.pick("en", "es_CO")).is_equal("en")
	assert_str(LanguageRules.pick("es", "fr_FR")).is_equal("es")
	# Un valor guardado que no existe se ignora.
	assert_str(LanguageRules.pick("xx", "es_CO")).is_equal("es")


func test_language_of() -> void:
	assert_str(LanguageRules.language_of("es_CO")).is_equal("es")
	assert_str(LanguageRules.language_of("EN-us")).is_equal("en")
	assert_str(LanguageRules.language_of("fr")).is_equal("fr")
	assert_str(LanguageRules.language_of("zh_Hans_CN")).is_equal("zh")


func test_is_supported() -> void:
	assert_bool(LanguageRules.is_supported("es")).is_true()
	assert_bool(LanguageRules.is_supported("en")).is_true()
	assert_bool(LanguageRules.is_supported("fr")).is_false()
	assert_bool(LanguageRules.is_supported("")).is_false()
