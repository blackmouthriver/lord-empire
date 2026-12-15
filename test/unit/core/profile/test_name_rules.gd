extends GdUnitTestSuite
## Pruebas de NameRules: nombres válidos e inválidos del personaje.

const MIN_LENGTH: int = 2
const MAX_LENGTH: int = 20


func _check(player_name: String) -> NameRules.NameCheck:
	return NameRules.check(player_name, MIN_LENGTH, MAX_LENGTH)


func test_default_name_is_valid() -> void:
	assert_int(_check("Mateo Rivas")).is_equal(NameRules.NameCheck.OK)


func test_empty_and_only_spaces_are_empty() -> void:
	assert_int(_check("")).is_equal(NameRules.NameCheck.EMPTY)
	assert_int(_check("     ")).is_equal(NameRules.NameCheck.EMPTY)


func test_one_character_is_too_short() -> void:
	assert_int(_check("A")).is_equal(NameRules.NameCheck.TOO_SHORT)
	assert_int(_check("  A  ")).is_equal(NameRules.NameCheck.TOO_SHORT)


func test_twenty_characters_is_ok_and_twenty_one_is_too_long() -> void:
	assert_int(_check("Abcdefghij Klmnopqrs")).is_equal(NameRules.NameCheck.OK)
	assert_int(_check("Abcdefghij Klmnopqrst")).is_equal(NameRules.NameCheck.TOO_LONG)


func test_spaces_at_the_ends_do_not_count() -> void:
	assert_int(_check("   Abcdefghij Klmnopqrs   ")).is_equal(NameRules.NameCheck.OK)
	assert_str(NameRules.clean("  Ana María  ")).is_equal("Ana María")


func test_accents_and_enye_are_letters() -> void:
	assert_int(_check("José Ñúñez")).is_equal(NameRules.NameCheck.OK)
	assert_int(_check("Zoë Müller")).is_equal(NameRules.NameCheck.OK)


func test_hyphen_and_apostrophe_are_allowed() -> void:
	assert_int(_check("Ana-Lucía O'Brien")).is_equal(NameRules.NameCheck.OK)


func test_numbers_are_not_allowed() -> void:
	assert_int(_check("Mateo 2")).is_equal(NameRules.NameCheck.INVALID_CHARS)


func test_emojis_and_symbols_are_not_allowed() -> void:
	assert_int(_check("Mateo 🚕")).is_equal(NameRules.NameCheck.INVALID_CHARS)
	assert_int(_check("Mateo!")).is_equal(NameRules.NameCheck.INVALID_CHARS)
	assert_int(_check("<b>Mateo</b>")).is_equal(NameRules.NameCheck.INVALID_CHARS)


func test_must_start_with_a_letter() -> void:
	assert_int(_check("-Mateo")).is_equal(NameRules.NameCheck.INVALID_CHARS)
	assert_int(_check("''")).is_equal(NameRules.NameCheck.INVALID_CHARS)
