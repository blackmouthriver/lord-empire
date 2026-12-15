extends GdUnitTestSuite
## Integración (HU-45): el garaje de colección guarda cada carro ganado y paga las colecciones
## completas una sola vez.


func before_test() -> void:
	Economy.start()
	Collection.start()


func after_test() -> void:
	Collection.start()
	Economy.start()
	Chapters.start()


func test_renting_and_buying_fill_the_garage() -> void:
	EventBus.car_rented.emit("compact")
	EventBus.own_taxi_bought.emit()
	assert_bool(Collection.owns("compact")).is_true()
	assert_bool(Collection.owns("own_taxi")).is_true()
	assert_int(Collection.owned_in("work")).is_equal(2)


func test_duel_wins_give_classics() -> void:
	EventBus.duel_finished.emit(false, 0)
	assert_bool(Collection.owns("bubble")).is_false()
	EventBus.duel_finished.emit(true, 0)
	assert_bool(Collection.owns("bubble")).is_true()


func test_challenges_give_a_classic() -> void:
	var needed: int = int(Config.get_float("collection", "challenges_needed"))
	for i: int in needed:
		assert_bool(Collection.owns("comet")).is_false()
		EventBus.challenge_completed.emit(null)
	assert_bool(Collection.owns("comet")).is_true()


func test_complete_set_pays_once() -> void:
	var gold: int = GameState.gold_bars
	for id: String in ["compact", "sedan", "wagon", "executive"]:
		Collection.unlock_event("rent:" + id)
	Collection.unlock_event("own_taxi")
	Collection.unlock_event("fleet_car")
	var prize: Dictionary = Collection.catalog().set_reward("work")
	assert_int(GameState.gold_bars - gold).is_equal(prize["gold"])
	Collection.unlock_event("fleet_car")
	assert_int(GameState.gold_bars - gold).is_equal(prize["gold"])


func test_old_saves_get_what_they_already_won() -> void:
	GameState.car_owned = true
	GameState.chapter_index = 2
	var none: Array[String] = []
	Collection.restore(none, none, 0)
	assert_bool(Collection.owns("own_taxi")).is_true()
	assert_bool(Collection.owns("bubble")).is_true()
	assert_bool(Collection.owns("bolt")).is_true()
	assert_bool(Collection.owns("cruiser")).is_false()
	GameState.car_owned = false


func test_collection_is_saved() -> void:
	SaveGame.set_storage(MemorySaveStorage.new())
	EventBus.car_rented.emit("sedan")
	assert_bool(SaveGame.save_game()).is_true()
	Collection.start()
	SaveGame.load_game()
	assert_bool(Collection.owns("sedan")).is_true()
