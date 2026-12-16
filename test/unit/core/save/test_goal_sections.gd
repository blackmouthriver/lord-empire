extends GdUnitTestSuite
## Pruebas del guardado del sprint 22: pase (HU-66), logros (HU-67) y avatar (HU-81).


func _through_json(data: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(data))


func test_goals_round_trip() -> void:
	var goals: GoalSections = GoalSections.new()
	goals.pass_season = 24323
	goals.pass_points = 250
	goals.pass_claimed = [1, 2] as Array[int]
	goals.achievements_done = ["first_trip"] as Array[String]
	goals.achievement_stats = {"trips": 12.0}
	goals.avatar_id = "woman_2"
	var data: Dictionary = {}
	goals.write(data)
	var loaded: GoalSections = GoalSections.new()
	assert_bool(loaded.read(_through_json(data))).is_true()
	assert_int(loaded.pass_season).is_equal(24323)
	assert_int(loaded.pass_points).is_equal(250)
	assert_array(loaded.pass_claimed).contains_exactly([1, 2])
	assert_array(loaded.achievements_done).contains_exactly(["first_trip"])
	assert_float(loaded.achievement_stats["trips"]).is_equal(12.0)
	assert_str(loaded.avatar_id).is_equal("woman_2")


func test_old_saves_start_empty() -> void:
	var loaded: GoalSections = GoalSections.new()
	assert_bool(loaded.read({})).is_true()
	assert_int(loaded.pass_season).is_equal(-1)
	assert_array(loaded.achievements_done).is_empty()
	assert_str(loaded.avatar_id).is_empty()


func test_bad_sections_are_rejected_or_cleaned() -> void:
	var loaded: GoalSections = GoalSections.new()
	assert_bool(loaded.read({"season_pass": "x"})).is_false()
	assert_bool(loaded.read({"achievements": {"done": [], "stats": 3}})).is_false()
	assert_bool(loaded.read({"avatar": {"id": 4}})).is_false()
	var raw: Dictionary = {"season": 1, "points": -9, "claimed": [1, 1, "a"]}
	assert_bool(loaded.read({"season_pass": raw})).is_true()
	assert_int(loaded.pass_points).is_equal(0)
	assert_array(loaded.pass_claimed).contains_exactly([1])
	var stats: Dictionary = {"done": ["a", 3], "stats": {"trips": -2, "x": "y"}}
	assert_bool(loaded.read({"achievements": stats})).is_true()
	assert_array(loaded.achievements_done).contains_exactly(["a"])
	assert_float(loaded.achievement_stats["trips"]).is_equal(0.0)
	assert_bool(loaded.achievement_stats.has("x")).is_false()
