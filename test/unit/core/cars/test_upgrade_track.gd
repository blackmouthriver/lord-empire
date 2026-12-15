extends GdUnitTestSuite
## Pruebas de UpgradeTrack: leer una rama de config y aplicar sus niveles.


func _data(stat: String, step: float = 0.1) -> Dictionary:
	return {
		"id": "x", "name_key": "X", "stat": stat, "step": step, "max_level": 3, "base_cost": 100
	}


func _spec() -> CarSpec:
	var spec: CarSpec = CarSpec.new()
	spec.id = "own"
	spec.seconds_per_unit = 1.5
	spec.tank_liters = 6.0
	spec.fuel_per_unit = 0.2
	spec.wear_per_trip = 0.02
	return spec


func test_from_dict_reads_a_track() -> void:
	var data: Dictionary = _data("tank", 1.5)
	data["requires"] = "engine"
	var track: UpgradeTrack = UpgradeTrack.from_dict(data)
	assert_object(track).is_not_null()
	assert_int(track.stat).is_equal(UpgradeTrack.Stat.TANK)
	assert_int(track.max_level).is_equal(3)
	assert_str(track.requires).is_equal("engine")


func test_from_dict_rejects_bad_data() -> void:
	assert_object(UpgradeTrack.from_dict(_data("flying"))).is_null()
	var no_cost: Dictionary = _data("speed")
	no_cost.erase("base_cost")
	assert_object(UpgradeTrack.from_dict(no_cost)).is_null()
	# Tres niveles de 40 % de ahorro dejarían el consumo negativo.
	assert_object(UpgradeTrack.from_dict(_data("fuel", 0.4))).is_null()


func test_is_valid_needs_positive_step() -> void:
	var track: UpgradeTrack = UpgradeTrack.from_dict(_data("speed"))
	assert_bool(track.is_valid()).is_true()
	track.step = 0.0
	assert_bool(track.is_valid()).is_false()


func test_apply_changes_each_stat() -> void:
	var spec: CarSpec = _spec()
	UpgradeTrack.from_dict(_data("speed")).apply(spec, 2)
	UpgradeTrack.from_dict(_data("tank", 1.5)).apply(spec, 2)
	UpgradeTrack.from_dict(_data("fuel")).apply(spec, 1)
	UpgradeTrack.from_dict(_data("wear", 0.15)).apply(spec, 2)
	assert_float(spec.seconds_per_unit).is_equal_approx(1.25, 0.0001)
	assert_float(spec.tank_liters).is_equal_approx(9.0, 0.0001)
	assert_float(spec.fuel_per_unit).is_equal_approx(0.18, 0.0001)
	assert_float(spec.wear_per_trip).is_equal_approx(0.014, 0.0001)


func test_home_bonuses_do_not_change_the_taxi() -> void:
	var spec: CarSpec = _spec()
	UpgradeTrack.from_dict(_data("xp")).apply(spec, 3)
	UpgradeTrack.from_dict(_data("repair")).apply(spec, 3)
	assert_float(spec.seconds_per_unit).is_equal(1.5)
	assert_float(spec.tank_liters).is_equal(6.0)
