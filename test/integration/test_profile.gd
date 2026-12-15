extends GdUnitTestSuite
## Integración: el gestor Profile guarda el nombre válido y avisa por el EventBus.

var _named: Array[String] = []


func before_test() -> void:
	_named.clear()
	GameState.player_name = ""
	EventBus.player_named.connect(_on_named)


func after_test() -> void:
	EventBus.player_named.disconnect(_on_named)
	GameState.player_name = ""


func test_default_name_from_texts_is_valid() -> void:
	assert_int(Profile.check_name(tr("DEFAULT_PLAYER_NAME"))).is_equal(NameRules.NameCheck.OK)


func test_valid_name_is_saved_without_edge_spaces() -> void:
	assert_bool(Profile.has_name()).is_false()
	assert_bool(Profile.confirm_name("  Ana María  ")).is_true()
	assert_str(GameState.player_name).is_equal("Ana María")
	assert_bool(Profile.has_name()).is_true()
	assert_array(_named).contains_exactly(["Ana María"])


func test_invalid_name_is_rejected() -> void:
	assert_bool(Profile.confirm_name("R2D2")).is_false()
	assert_str(GameState.player_name).is_empty()
	assert_array(_named).is_empty()


func test_lengths_come_from_config() -> void:
	assert_int(Profile.min_length()).is_equal(2)
	assert_int(Profile.max_length()).is_equal(20)


func _on_named(player_name: String) -> void:
	_named.append(player_name)
