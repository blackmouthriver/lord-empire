extends GdUnitTestSuite
## Integración (HU-41): doña Rosa da experiencia extra una vez por día, Valeria baja los
## salarios y el primo Toño abarata las reparaciones hasta tener taller propio.


func before_test() -> void:
	Economy.start()
	Weather.start()
	Shops.start()
	Family.start()


func after_test() -> void:
	GameState.wear = 0.0
	Family.start()
	Shops.start()
	Weather.start()
	Economy.start()


func test_rosa_gives_xp_bonus_once_per_day() -> void:
	assert_float(Family.xp_bonus()).is_equal(0.0)
	assert_bool(Family.visit_rosa()).is_true()
	assert_float(Family.xp_bonus()).is_equal(Config.get_float("family", "rosa_xp_bonus"))
	assert_bool(Family.can_visit_rosa()).is_false()
	assert_bool(Family.visit_rosa()).is_false()
	Weather.restore(GameState.game_time_s + Housing.day_seconds())
	assert_bool(Family.can_visit_rosa()).is_true()


func test_rosa_bonus_runs_out() -> void:
	Family.visit_rosa()
	Family.advance(Family.rosa_bonus_left() + 1.0)
	assert_float(Family.rosa_bonus_left()).is_equal(0.0)
	assert_float(Family.xp_bonus()).is_equal(0.0)


func test_valeria_lowers_salaries() -> void:
	var base: float = Config.get_float("driver", "salary_per_hour") * Company.salary_factor()
	var expected: float = base * (1.0 - Config.get_float("family", "valeria_salary_discount"))
	assert_float(Fleet.salary_per_hour()).is_equal_approx(expected, 0.001)


func test_tono_discount_ends_with_own_mechanic_shop() -> void:
	GameState.wear = 50.0
	var with_tono: float = Garage.repair_cost().to_float()
	assert_float(Family.repair_discount()).is_greater(0.0)
	# Se pone el taller directo: comprarlo pide nivel y eso no es lo que se prueba aquí.
	GameState.shops["mechanic"] = {"level": 1, "price": ShopRules.Price.NORMAL, "manager": ""}
	assert_float(Family.repair_discount()).is_equal(0.0)
	assert_float(Garage.repair_cost().to_float()).is_not_equal(with_tono)


func test_family_is_saved() -> void:
	SaveGame.set_storage(MemorySaveStorage.new())
	Family.visit_rosa()
	var left: float = Family.rosa_bonus_left()
	assert_bool(SaveGame.save_game()).is_true()
	Family.start()
	SaveGame.load_game()
	assert_bool(Family.can_visit_rosa()).is_false()
	assert_float(Family.rosa_bonus_left()).is_equal_approx(left, 0.01)
