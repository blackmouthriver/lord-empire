extends GdUnitTestSuite
## Pruebas de ShopDemand (HU-80): barrio, competencia, hora y noticias.


func _data() -> Dictionary:
	return {
		"turf_factors": [1.0, 1.2, 0.8],
		"competitor_penalty": 0.15,
		"price_sensitivity": [0.5, 1.0, 2.0],
		"min_competition": 0.5,
		"peak_factor": 1.4,
		"off_peak_factor": 0.8,
		"protest_factor": 0.6,
		"peaks": {"morning": [6, 12], "night": [22, 2]},
	}


func _demand() -> ShopDemand:
	return ShopDemand.from_dict(_data())


func test_turf_helps_at_home_and_hurts_on_rival_ground() -> void:
	var demand: ShopDemand = _demand()
	assert_float(demand.turf_factor(ShopDemand.Turf.PLAYER)).is_equal(1.2)
	assert_float(demand.turf_factor(ShopDemand.Turf.RIVAL)).is_equal(0.8)
	assert_float(demand.turf_factor(ShopDemand.Turf.FREE)).is_equal(1.0)


func test_competition_hurts_more_with_high_prices() -> void:
	var demand: ShopDemand = _demand()
	assert_float(demand.competition_factor(0, 2)).is_equal(1.0)
	assert_float(demand.competition_factor(1, 0)).is_equal_approx(0.925, 0.0001)
	assert_float(demand.competition_factor(1, 1)).is_equal_approx(0.85, 0.0001)
	assert_float(demand.competition_factor(1, 2)).is_equal_approx(0.7, 0.0001)
	assert_float(demand.competition_factor(9, 2)).is_equal(0.5)


func test_peak_hours_including_past_midnight() -> void:
	var demand: ShopDemand = _demand()
	assert_float(demand.hour_factor("morning", 8.0)).is_equal(1.4)
	assert_float(demand.hour_factor("morning", 15.0)).is_equal(0.8)
	assert_float(demand.hour_factor("night", 23.5)).is_equal(1.4)
	assert_float(demand.hour_factor("night", 1.0)).is_equal(1.4)
	assert_float(demand.hour_factor("night", 3.0)).is_equal(0.8)
	assert_float(demand.hour_factor("", 3.0)).is_equal(1.0)


func test_day_factor_is_the_average() -> void:
	var demand: ShopDemand = _demand()
	assert_float(demand.day_factor("morning")).is_equal_approx(
		(1.4 * 6.0 + 0.8 * 18.0) / 24.0, 0.0001
	)
	assert_float(demand.day_factor("night")).is_equal_approx(
		(1.4 * 4.0 + 0.8 * 20.0) / 24.0, 0.0001
	)
	assert_float(demand.day_factor("unknown")).is_equal(1.0)


func test_protest_and_total() -> void:
	var demand: ShopDemand = _demand()
	assert_float(demand.news_factor(true)).is_equal(0.6)
	assert_float(demand.news_factor(false)).is_equal(1.0)
	var total: float = demand.factor(ShopDemand.Turf.PLAYER, 1, 1, 1.4, true)
	assert_float(total).is_equal_approx(1.2 * 0.85 * 1.4 * 0.6, 0.0001)


func test_bad_config_is_rejected() -> void:
	assert_object(ShopDemand.from_dict({})).is_null()
	var data: Dictionary = _data()
	data["turf_factors"] = [1.0, 1.2]
	assert_object(ShopDemand.from_dict(data)).is_null()
	data = _data()
	data["peaks"] = {"bad": [5, 5]}
	assert_object(ShopDemand.from_dict(data)).is_null()
	data = _data()
	data["min_competition"] = 0
	assert_object(ShopDemand.from_dict(data)).is_null()
	assert_bool(_demand().is_valid()).is_true()


func test_real_config_is_valid() -> void:
	var section: Dictionary = Config.get_section("businesses")
	assert_object(ShopDemand.from_dict(section["demand"])).is_not_null()
