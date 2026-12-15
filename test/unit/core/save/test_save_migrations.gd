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


func test_v4_to_v5_moves_the_single_driver_into_the_list() -> void:
	var driver: Dictionary = {"node": 4, "debt": 0.0, "unpaid_s": 0.0, "warned": false}
	var original: Dictionary = {
		"version": 4, "fleet": {"second_car": true, "hired_before": true, "driver": driver}
	}
	var migrated: Dictionary = SaveMigrations.v4_to_v5(original)
	assert_int(migrated["fleet"]["cars"]).is_equal(1)
	assert_bool(migrated["fleet"]["hired_before"]).is_true()
	assert_array(migrated["fleet"]["drivers"]).contains_exactly([driver])
	assert_bool(original["fleet"].has("cars")).is_false()


func test_v4_to_v5_without_second_car_has_no_cars() -> void:
	var original: Dictionary = {
		"version": 4, "fleet": {"second_car": false, "hired_before": false, "driver": null}
	}
	var migrated: Dictionary = SaveMigrations.v4_to_v5(original)
	assert_int(migrated["fleet"]["cars"]).is_equal(0)
	assert_array(migrated["fleet"]["drivers"]).is_empty()


func test_v5_to_v6_gives_old_taxis_no_upgrades() -> void:
	var original: Dictionary = {"version": 5, "car": {"model": "own", "owned": true}}
	var migrated: Dictionary = SaveMigrations.v5_to_v6(original)
	assert_dict(migrated["car"]["upgrades"]).is_empty()
	assert_bool(original["car"].has("upgrades")).is_false()


func test_v6_to_v7_starts_old_games_in_the_first_home() -> void:
	var original: Dictionary = {"version": 6, "level": 4}
	var migrated: Dictionary = SaveMigrations.v6_to_v7(original)
	assert_str(migrated["home"]["id"]).is_equal(SaveMigrations.FIRST_HOME)
	assert_array(migrated["home"]["owned"]).is_empty()
	assert_bool(original.has("home")).is_false()


func test_v7_to_v8_marks_the_prologue_as_seen() -> void:
	var original: Dictionary = {"version": 7, "level": 4}
	var migrated: Dictionary = SaveMigrations.v7_to_v8(original)
	assert_bool(migrated["story"]["prologue_seen"]).is_true()
	assert_bool(original.has("story")).is_false()


func test_v8_to_v9_starts_the_rival_score_at_zero() -> void:
	var original: Dictionary = {"version": 8, "level": 4}
	var migrated: Dictionary = SaveMigrations.v8_to_v9(original)
	assert_int(migrated["rival"]["player_trips"]).is_equal(0)
	assert_int(migrated["rival"]["rival_trips"]).is_equal(0)
	assert_bool(original.has("rival")).is_false()


func test_v9_to_v10_starts_game_time_at_zero() -> void:
	var original: Dictionary = {"version": 9}
	var migrated: Dictionary = SaveMigrations.v9_to_v10(original)
	assert_float(migrated["world"]["game_time_s"]).is_equal(0.0)
	assert_bool(original.has("world")).is_false()


func test_v10_to_v11_starts_without_rewards() -> void:
	var original: Dictionary = {"version": 10}
	var migrated: Dictionary = SaveMigrations.v10_to_v11(original)
	assert_int(migrated["rewards"]["daily_last_day"]).is_equal(-1)
	assert_int(migrated["rewards"]["gold"]).is_equal(0)
	assert_bool(original.has("rewards")).is_false()


func test_v11_to_v12_adds_empty_challenges() -> void:
	var original: Dictionary = {"version": 11, "rewards": {"gold": 3}}
	var migrated: Dictionary = SaveMigrations.v11_to_v12(original)
	assert_int(migrated["rewards"]["challenges_day"]).is_equal(-1)
	assert_array(migrated["rewards"]["challenges"]).is_empty()
	assert_bool(original["rewards"].has("challenges")).is_false()


func test_v12_to_v13_adds_passengers() -> void:
	var original: Dictionary = {"version": 12}
	var migrated: Dictionary = SaveMigrations.v12_to_v13(original)
	assert_dict(migrated["passengers"]["progress"]).is_empty()
	assert_bool(original.has("passengers")).is_false()


func test_v13_to_v14_starts_chapter_one() -> void:
	var original: Dictionary = {"version": 13}
	var migrated: Dictionary = SaveMigrations.v13_to_v14(original)
	assert_int(migrated["chapters"]["chapter"]).is_equal(0)
	assert_int(migrated["chapters"]["beat"]).is_equal(0)
	assert_bool(original.has("chapters")).is_false()


func test_v14_to_v15_starts_company_without_upgrades() -> void:
	var original: Dictionary = {"version": 14}
	var migrated: Dictionary = SaveMigrations.v14_to_v15(original)
	assert_dict(migrated["company"]["upgrades"]).is_empty()
	assert_bool(original.has("company")).is_false()


func test_v15_to_v16_starts_without_bakery() -> void:
	var original: Dictionary = {"version": 15}
	var migrated: Dictionary = SaveMigrations.v15_to_v16(original)
	assert_int(migrated["business"]["bakery"]).is_equal(0)
	assert_bool(original.has("business")).is_false()


func test_v16_to_v17_starts_without_zones() -> void:
	var original: Dictionary = {"version": 16}
	var migrated: Dictionary = SaveMigrations.v16_to_v17(original)
	assert_dict(migrated["zones"]["board"]).is_empty()
	assert_bool(original.has("zones")).is_false()


func test_v17_to_v18_starts_without_shops() -> void:
	var original: Dictionary = {"version": 17}
	var migrated: Dictionary = SaveMigrations.v17_to_v18(original)
	assert_dict(migrated["shops"]["owned"]).is_empty()
	assert_bool(original.has("shops")).is_false()


func test_v18_to_v19_starts_headquarters_as_garage() -> void:
	var original: Dictionary = {"version": 18, "company": {"upgrades": {"dispatch": 1}}}
	var migrated: Dictionary = SaveMigrations.v18_to_v19(original)
	assert_int(migrated["company"]["hq"]).is_equal(0)
	assert_int(migrated["company"]["upgrades"]["dispatch"]).is_equal(1)
	assert_bool(original["company"].has("hq")).is_false()
