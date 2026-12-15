extends GdUnitTestSuite
## Integración (HU-52): candidatos a conductor del día, contratar uno y que suba de nivel.


func before_test() -> void:
	Economy.start()
	Fleet.start()
	Company.start()
	Weather.start()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 52
	Recruiting.set_rng(rng)
	Garage.restore("own", true, 0.0, 0.0, false)
	GameState.add_money(BigNumber.from_float(1e6))
	assert_bool(Fleet.buy_car()).is_true()


func after_test() -> void:
	Garage.start()
	Fleet.start()
	Weather.start()
	Economy.start()
	GameState.has_hired_before = false


func test_candidates_change_each_game_day() -> void:
	var today: Array[DriverProfile] = Recruiting.candidates()
	var count: int = int(Config.get_section("driver")["candidates"]["count"])
	assert_int(today.size()).is_equal(count)
	assert_str(Recruiting.candidates()[0].name).is_equal(today[0].name)
	Weather.restore(GameState.game_time_s + Housing.day_seconds())
	var names_before: Array[String] = []
	for candidate: DriverProfile in today:
		names_before.append(candidate.name)
	var tomorrow: Array[DriverProfile] = Recruiting.candidates()
	var same: bool = true
	for index: int in tomorrow.size():
		same = same and tomorrow[index].name == names_before[index]
	assert_bool(same).is_false()


func test_hiring_a_candidate_uses_their_tier() -> void:
	var tiers: DriverTiers = Recruiting.tiers()
	var candidate: DriverProfile = Recruiting.candidates()[0]
	assert_bool(Recruiting.hire(0)).is_true()
	assert_int(Recruiting.candidates().size()).is_equal(
		int(Config.get_section("driver")["candidates"]["count"]) - 1
	)
	var driver: FleetDriver = GameState.drivers[0]
	assert_str(driver.profile.name).is_equal(candidate.name)
	assert_float(driver.contract.salary_per_hour).is_equal_approx(
		Fleet.salary_per_hour() * tiers.salary_factor(candidate.tier), 0.01
	)
	assert_bool(Recruiting.hire(0)).is_false()


func test_driver_climbs_a_tier_with_trips_and_asks_more() -> void:
	var rookie: DriverProfile = DriverProfile.new("Rosa", 0)
	assert_bool(Fleet.hire_driver(rookie)).is_true()
	var driver: FleetDriver = GameState.drivers[0]
	var salary: float = driver.contract.salary_per_hour
	var efficiency: float = driver.agent.efficiency
	for i: int in Recruiting.tiers().trips_to_next(0):
		driver.agent.delivered.emit(10.0)
	assert_int(driver.profile.tier).is_equal(1)
	assert_int(driver.profile.trips).is_equal(0)
	assert_float(driver.contract.salary_per_hour).is_greater(salary)
	assert_float(driver.agent.efficiency).is_greater(efficiency)


func test_saved_drivers_keep_name_and_tier() -> void:
	assert_bool(Fleet.hire_driver(DriverProfile.new("Chuy", 2, 1))).is_true()
	var saved: Array[DriverRecord] = Fleet.records()
	Fleet.restore(GameState.fleet_cars, true, saved)
	assert_str(GameState.drivers[0].profile.name).is_equal("Chuy")
	assert_int(GameState.drivers[0].profile.tier).is_equal(2)
