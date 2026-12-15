extends GdUnitTestSuite
## Integración: el gestor SaveGame guarda y carga la partida, rota respaldos y resiste daños.

const START: float = 9000.0

var _clock: FakeClock
var _storage: MemorySaveStorage


func before_test() -> void:
	Orders.set_process(false)
	Driving.set_process(false)
	_clock = FakeClock.new(START)
	Services.set_clock(_clock)
	_storage = MemorySaveStorage.new()
	SaveGame.set_storage(_storage)
	_reset_game()


func after_test() -> void:
	SaveGame.set_autosave(false)
	SaveGame.set_storage(FileSaveStorage.new())
	Services.set_clock(SystemClock.new())
	_reset_game()
	Orders.set_process(true)
	Driving.set_process(true)


func _reset_game() -> void:
	GameState.player_name = ""
	Orders.start(RandomNumberGenerator.new())
	Driving.place_taxi(World.taxi_start_node)
	Economy.start()
	Trips.start()
	Progress.start()
	Fleet.start()
	Garage.start()
	Housing.start()
	Story.start()
	Rivals.start()


## Deja una partida con datos distintos a los de inicio.
func _play_a_bit() -> void:
	Profile.confirm_name("Ñata Pérez")
	GameState.add_money(BigNumber.from_float(150.0))
	Progress.add_xp(130.0)
	Driving.place_taxi(World.gas_stations[0])


func _save_and_reset() -> void:
	assert_bool(SaveGame.save_game()).is_true()
	_reset_game()


func test_new_game_when_nothing_saved() -> void:
	assert_int(SaveGame.load_game()).is_equal(SaveGame.LoadOutcome.NEW_GAME)


func test_round_trip_restores_state() -> void:
	_play_a_bit()
	_save_and_reset()
	assert_int(SaveGame.load_game()).is_equal(SaveGame.LoadOutcome.LOADED)
	assert_str(GameState.player_name).is_equal("Ñata Pérez")
	assert_float(GameState.money.to_float()).is_equal_approx(200.0, 0.001)
	assert_int(GameState.level).is_equal(2)
	assert_float(GameState.xp).is_equal_approx(30.0, 0.001)
	assert_int(GameState.taxi_node).is_equal(World.gas_stations[0])


func test_active_trip_is_restored_and_resumed() -> void:
	Profile.confirm_name("Mateo Rivas")
	_clock.advance(Config.get_float("orders", "spawn_interval_s"))
	var order: Order = GameState.order_board.try_spawn(_clock.now_unix())
	assert_bool(Trips.accept(order.id)).is_true()
	_clock.advance(5.0)
	_save_and_reset()
	_clock.advance(3600.0)
	SaveGame.load_game()
	assert_object(GameState.active_trip).is_not_null()
	assert_int(GameState.active_trip.order.id).is_equal(order.id)
	assert_float(GameState.active_trip.accepted_at).is_equal(_clock.now_unix() - 5.0)
	assert_bool(Driving.is_driving() or GameState.taxi_node == order.origin).is_true()


func test_taxi_upgrades_are_restored() -> void:
	Profile.confirm_name("Mateo Rivas")
	Garage.restore("own", true, 0.0, 0.0, false)
	GameState.money = BigNumber.from_float(1.0e5)
	assert_bool(Workshop.buy_upgrade("engine")).is_true()
	assert_bool(Workshop.buy_upgrade("engine")).is_true()
	_save_and_reset()
	assert_int(Workshop.upgrade_level("engine")).is_equal(0)
	SaveGame.load_game()
	assert_int(Workshop.upgrade_level("engine")).is_equal(2)


func test_home_is_restored() -> void:
	Profile.confirm_name("Mateo Rivas")
	var target: HomeSpec = Housing.catalog().homes()[1]
	GameState.money = BigNumber.from_float(target.buy_cost + 10000.0)
	assert_bool(Housing.buy(target.id)).is_true()
	assert_bool(Housing.buy_upgrade("bed")).is_true()
	_save_and_reset()
	SaveGame.load_game()
	assert_str(GameState.home_id).is_equal(target.id)
	assert_bool(Housing.is_owned(target.id)).is_true()
	assert_int(Housing.upgrade_level("bed")).is_equal(1)


func test_prologue_mark_is_restored() -> void:
	Profile.confirm_name("Mateo Rivas")
	Story.mark_prologue_seen()
	_save_and_reset()
	assert_bool(Story.should_show_prologue()).is_true()
	SaveGame.load_game()
	assert_bool(Story.should_show_prologue()).is_false()


func test_prologue_mark_is_loaded_before_the_name() -> void:
	Profile.confirm_name("Mateo Rivas")
	Story.mark_prologue_seen()
	_save_and_reset()
	var shown_at_name: Array[bool] = []
	var listener: Callable = func(_name: String) -> void:
		shown_at_name.append(Story.should_show_prologue())
	EventBus.player_named.connect(listener)
	SaveGame.load_game()
	EventBus.player_named.disconnect(listener)
	assert_array(shown_at_name).contains_exactly([false])


func test_fleet_and_driver_are_restored() -> void:
	Profile.confirm_name("Mateo Rivas")
	Garage.restore("own", true, 0.0, 0.0, false)
	GameState.money = BigNumber.from_float(Config.get_float("fleet", "second_car_cost") + 100.0)
	assert_bool(Fleet.buy_car()).is_true()
	Fleet.hire_driver()
	GameState.drivers[0].contract.debt = 12.5
	_save_and_reset()
	assert_bool(Fleet.has_driver()).is_false()
	SaveGame.load_game()
	assert_int(GameState.fleet_cars).is_equal(1)
	assert_bool(GameState.has_hired_before).is_true()
	assert_bool(Fleet.has_driver()).is_true()
	assert_float(GameState.drivers[0].contract.debt).is_equal(12.5)
	assert_int(GameState.drivers[0].agent.node).is_equal(World.taxi_start_node)


func test_save_rotates_two_backups() -> void:
	for i: int in 4:
		assert_bool(SaveGame.save_game()).is_true()
	assert_bool(_storage.has_slot(SaveGame.MAIN_SLOT)).is_true()
	for slot: String in SaveGame.BACKUP_SLOTS:
		assert_bool(_storage.has_slot(slot)).is_true()
	assert_bool(_storage.has_slot(SaveGame.TEMP_SLOT)).is_false()
	assert_int(_storage.slots.size()).is_equal(3)


func test_failed_write_keeps_previous_save() -> void:
	_play_a_bit()
	SaveGame.save_game()
	var before: String = _storage.read_text(SaveGame.MAIN_SLOT)
	_storage.fail_writes = true
	assert_bool(SaveGame.save_game()).is_false()
	assert_str(_storage.read_text(SaveGame.MAIN_SLOT)).is_equal(before)


func test_tampered_save_uses_backup() -> void:
	_play_a_bit()
	SaveGame.save_game()
	GameState.add_money(BigNumber.from_float(10.0))
	_save_and_reset()
	var text: String = _storage.read_text(SaveGame.MAIN_SLOT)
	_storage.write_text(SaveGame.MAIN_SLOT, text.replace("Ñata", "Ñato"))
	assert_int(SaveGame.load_game()).is_equal(SaveGame.LoadOutcome.LOADED_BACKUP)
	assert_float(GameState.money.to_float()).is_equal_approx(200.0, 0.001)


func test_save_cut_in_half_uses_backup() -> void:
	_play_a_bit()
	SaveGame.save_game()
	_save_and_reset()
	var text: String = _storage.read_text(SaveGame.MAIN_SLOT)
	_storage.write_text(SaveGame.MAIN_SLOT, text.substr(0, text.length() >> 1))
	assert_int(SaveGame.load_game()).is_equal(SaveGame.LoadOutcome.LOADED_BACKUP)
	assert_str(GameState.player_name).is_equal("Ñata Pérez")


func test_money_jump_uses_backup() -> void:
	_play_a_bit()
	SaveGame.save_game()
	GameState.add_money(BigNumber.from_float(5_000_000.0))
	_save_and_reset()
	assert_int(SaveGame.load_game()).is_equal(SaveGame.LoadOutcome.LOADED_BACKUP)
	assert_float(GameState.money.to_float()).is_equal_approx(200.0, 0.001)


func test_all_damaged_changes_nothing() -> void:
	_play_a_bit()
	SaveGame.save_game()
	_save_and_reset()
	for slot: String in _storage.slots.keys():
		_storage.write_text(slot, "basura")
	assert_int(SaveGame.load_game()).is_equal(SaveGame.LoadOutcome.ALL_DAMAGED)
	assert_int(SaveGame.last_outcome).is_equal(SaveGame.LoadOutcome.ALL_DAMAGED)
	assert_str(GameState.player_name).is_empty()


func test_autosave_after_interval() -> void:
	SaveGame.set_autosave(true)
	assert_bool(SaveGame.is_autosave_enabled()).is_true()
	SaveGame._process(Config.get_float("save", "autosave_s") - 1.0)
	assert_bool(_storage.has_slot(SaveGame.MAIN_SLOT)).is_false()
	SaveGame._process(1.0)
	assert_bool(_storage.has_slot(SaveGame.MAIN_SLOT)).is_true()


func test_saves_when_going_to_background() -> void:
	SaveGame.set_autosave(true)
	SaveGame._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_bool(_storage.has_slot(SaveGame.MAIN_SLOT)).is_true()


func test_no_autosave_while_disabled() -> void:
	SaveGame.set_autosave(false)
	SaveGame._process(1000.0)
	SaveGame._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	assert_bool(_storage.has_slot(SaveGame.MAIN_SLOT)).is_false()


func test_own_taxi_is_restored() -> void:
	Profile.confirm_name("Mateo Rivas")
	Garage.restore("own", true, 0.0, 0.3, false)
	_save_and_reset()
	SaveGame.load_game()
	assert_bool(GameState.car_owned).is_true()
	assert_str(GameState.car_id).is_equal("own")
	assert_float(GameState.wear).is_equal(0.3)
