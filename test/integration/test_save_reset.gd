extends GdUnitTestSuite
## Integración: "Empezar de nuevo" en Ajustes borra la partida y sus respaldos.

var _storage: MemorySaveStorage


func before_test() -> void:
	Orders.set_process(false)
	_storage = MemorySaveStorage.new()
	SaveGame.set_storage(_storage)


func after_test() -> void:
	SaveGame.set_autosave(false)
	SaveGame.set_storage(FileSaveStorage.new())
	Economy.start()
	Orders.set_process(true)


func test_erase_all_starts_from_zero() -> void:
	GameState.add_money(BigNumber.from_float(150.0))
	SaveGame.set_autosave(true)
	assert_bool(SaveGame.save_game()).is_true()
	assert_bool(SaveGame.save_game()).is_true()
	assert_bool(SaveGame.erase_all()).is_true()
	assert_bool(_storage.slots.is_empty()).is_true()
	assert_bool(SaveGame.is_autosave_enabled()).is_false()
	assert_int(SaveGame.load_game()).is_equal(SaveGame.LoadOutcome.NEW_GAME)


func test_erase_all_with_nothing_saved_is_fine() -> void:
	assert_bool(SaveGame.erase_all()).is_true()
