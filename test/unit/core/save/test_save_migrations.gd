extends GdUnitTestSuite
## Pruebas de SaveMigrations: los pasos reales entre versiones.


func test_steps_cover_every_version_below_current() -> void:
	var steps: Dictionary = SaveMigrations.steps()
	for version: int in range(1, GameSnapshot.VERSION):
		assert_bool(steps.has(version)).is_true()


func test_v1_to_v2_adds_empty_fleet() -> void:
	var original: Dictionary = {"save_version": 1, "level": 3}
	var migrated: Dictionary = SaveMigrations.v1_to_v2(original)
	assert_bool(migrated["fleet"]["second_car"]).is_false()
	assert_bool(migrated["fleet"]["hired_before"]).is_false()
	assert_object(migrated["fleet"]["driver"]).is_null()
	assert_int(migrated["level"]).is_equal(3)
	assert_bool(original.has("fleet")).is_false()


func test_v2_to_v3_adds_new_car() -> void:
	var original: Dictionary = {"version": 2, "money": {}}
	var migrated: Dictionary = SaveMigrations.v2_to_v3(original)
	assert_float(migrated["car"]["wear"]).is_equal(0.0)
	assert_bool(migrated["car"]["broken"]).is_false()
	assert_bool(original.has("car")).is_false()


func test_v3_to_v4_gives_old_games_the_cheapest_rental() -> void:
	var original: Dictionary = {"version": 3, "car": {"wear": 0.3, "broken": false}}
	var migrated: Dictionary = SaveMigrations.v3_to_v4(original)
	assert_str(migrated["car"]["model"]).is_equal(SaveMigrations.FIRST_RENTAL)
	assert_bool(migrated["car"]["owned"]).is_false()
	assert_float(migrated["car"]["wear"]).is_equal(0.3)
	assert_bool(original["car"].has("model")).is_false()
