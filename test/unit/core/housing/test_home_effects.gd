extends GdUnitTestSuite
## Pruebas de HomeEffects (HU-57).

const SETTINGS: Dictionary = {
	"near_hq_blocks": 4,
	"near_hq_fleet_bonus": 0.05,
	"own_district_reputation": 1,
	"rival_district_reputation": -1,
	"neglect_reputation": -1,
	"neglect_xp_penalty": 0.1,
}


func _at(cell: Vector2i, area: HomeEffects.Area, debt: float = 0.0) -> HomeEffects:
	return HomeEffects.evaluate(SETTINGS, cell, Vector2i(0, 0), area, debt)


func test_living_near_the_hq_helps_the_fleet() -> void:
	assert_float(_at(Vector2i(2, 2), HomeEffects.Area.FREE).fleet_bonus()).is_equal(0.05)
	assert_float(_at(Vector2i(3, 2), HomeEffects.Area.FREE).fleet_bonus()).is_equal(0.0)


func test_district_owner_changes_reputation() -> void:
	assert_int(_at(Vector2i(9, 9), HomeEffects.Area.MINE).reputation_per_day()).is_equal(1)
	assert_int(_at(Vector2i(9, 9), HomeEffects.Area.RIVAL).reputation_per_day()).is_equal(-1)
	assert_int(_at(Vector2i(9, 9), HomeEffects.Area.FREE).reputation_per_day()).is_equal(0)


func test_neglected_home_hurts() -> void:
	var home: HomeEffects = _at(Vector2i(9, 9), HomeEffects.Area.RIVAL, 50.0)
	assert_bool(home.neglected).is_true()
	assert_int(home.reputation_per_day()).is_equal(-2)
	assert_float(home.xp_penalty()).is_equal(0.1)
	assert_float(_at(Vector2i(9, 9), HomeEffects.Area.FREE).xp_penalty()).is_equal(0.0)


func test_settings_need_every_number() -> void:
	assert_bool(HomeEffects.is_valid_settings(SETTINGS)).is_true()
	assert_bool(HomeEffects.is_valid_settings({"near_hq_blocks": 4})).is_false()
