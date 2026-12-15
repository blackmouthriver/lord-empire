extends GdUnitTestSuite
## Integración (HU-56): un rival sin barrios por varios días queda vencido y deja la calle; a
## uno vencido se le compra la empresa; dominar todos los barrios gana la ciudad.

const HALCON: int = 1


func before_test() -> void:
	Simulation.set_process(false)
	Progress.start()
	Garage.restore("own", true, 0.0, 0.0, false)
	Profile.restore_name("Mateo Rivas")
	Story.restore(true)
	var levels: Array[int] = Config.get_int_array("career", "stage_levels")
	Progress.restore(levels[levels.size() - 1], 0.0)
	Economy.start()
	Fleet.start()
	Zones.start()
	Rivals.start()
	Hegemony.start()
	GameState.add_money(BigNumber.from_float(1e7))


func after_test() -> void:
	GameState.player_name = ""
	Story.start()
	Garage.start()
	Progress.start()
	Fleet.start()
	Economy.start()
	Zones.start()
	Rivals.start()
	Hegemony.start()
	# Comprar un rival trae sus negocios (HU-61): que no queden para otras suites.
	RivalShops.start()
	Shops.start()
	Simulation.set_process(true)


func _end_days(days: int) -> void:
	for i: int in days:
		Hegemony.advance(Housing.day_seconds())


func test_rival_without_districts_is_defeated_and_leaves() -> void:
	var events: Array[int] = []
	var listen: Callable = func(company: int) -> void: events.append(company)
	EventBus.rival_defeated.connect(listen)
	Zones.board().add_rival(0, 0)
	_end_days(int(Config.get_float("rival", "defeat_days")))
	EventBus.rival_defeated.disconnect(listen)
	# Salgado tiene un barrio; las otras dos no.
	assert_bool(Hegemony.is_out(0)).is_false()
	assert_bool(Hegemony.is_out(HALCON)).is_true()
	assert_array(events).contains_exactly_in_any_order([1, 2])
	Rivals.advance(0.1)
	assert_int(Rivals.taxi_count(HALCON)).is_equal(0)
	assert_int(Rivals.taxi_count(0)).is_greater(0)


func test_no_days_counted_before_the_rivals_are_out() -> void:
	Story.start()
	_end_days(10)
	assert_bool(Hegemony.is_out(HALCON)).is_false()


func test_buying_a_defeated_rival_brings_its_taxis_and_districts() -> void:
	assert_bool(Hegemony.can_buy(HALCON)).is_false()
	Zones.board().add_rival(3, HALCON)
	Hegemony.standing(HALCON).defeated = true
	var cost: BigNumber = Hegemony.buy_cost(HALCON)
	var money: float = GameState.money.to_float()
	var cars: int = GameState.fleet_cars
	assert_bool(Hegemony.buy(HALCON)).is_true()
	assert_float(money - GameState.money.to_float()).is_equal_approx(cost.to_float(), 0.01)
	assert_int(GameState.fleet_cars).is_greater(cars)
	assert_int(Zones.board().owner(3)).is_equal(ZoneBoard.Owner.PLAYER)
	assert_bool(Hegemony.standing(HALCON).bought).is_true()
	assert_bool(Hegemony.buy(HALCON)).is_false()


func test_salgado_does_not_sell() -> void:
	Hegemony.standing(0).defeated = true
	assert_bool(Hegemony.can_buy(0)).is_false()


func test_ruling_every_district_wins_the_city() -> void:
	var won: Array[bool] = []
	var listen: Callable = func() -> void: won.append(true)
	EventBus.city_won.connect(listen)
	for district: int in Zones.board().district_count:
		var previous: int = Zones.board().owner(district)
		Zones.board().add_player(district)
		EventBus.zone_owner_changed.emit(district, Zones.board().owner(district), previous)
	EventBus.city_won.disconnect(listen)
	assert_bool(GameState.city_won).is_true()
	assert_array(won).has_size(1)


func test_standing_is_saved() -> void:
	SaveGame.set_storage(MemorySaveStorage.new())
	Hegemony.standing(HALCON).defeated = true
	Hegemony.standing(HALCON).days_without = 4
	GameState.city_won = true
	assert_bool(SaveGame.save_game()).is_true()
	Hegemony.start()
	SaveGame.load_game()
	assert_bool(Hegemony.is_out(HALCON)).is_true()
	assert_int(Hegemony.standing(HALCON).days_without).is_equal(4)
	assert_bool(GameState.city_won).is_true()
