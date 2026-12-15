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
