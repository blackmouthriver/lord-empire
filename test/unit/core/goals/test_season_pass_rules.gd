extends GdUnitTestSuite
## Pruebas de SeasonPassRules (HU-66): niveles por puntos, premios y temporada por mes.


func _rules() -> SeasonPassRules:
	return (
		SeasonPassRules
		. from_dict(
			{
				"points_per_level": 100,
				"points_per_challenge": 40,
				"levels":
				[
					{"free": {"money": 100}, "premium": {"gold": 2}},
					{"free": {"gold": 1}, "premium": {"money": 500}},
					{"free": {"money": 300, "paint": "green"}, "premium": {"gold": 5}},
				],
			}
		)
	)


func test_reads_levels_and_rejects_bad_data() -> void:
	var rules: SeasonPassRules = _rules()
	assert_int(rules.level_count()).is_equal(3)
	assert_int(rules.points_per_challenge).is_equal(40)
	assert_float(rules.free_reward(1).money).is_equal(100.0)
	assert_str(rules.free_reward(3).paint).is_equal("green")
	assert_int(rules.premium_reward(1).gold).is_equal(2)
	assert_object(rules.free_reward(0)).is_null()
	assert_object(rules.premium_reward(4)).is_null()
	assert_object(SeasonPassRules.from_dict({"points_per_level": 0, "levels": [{}]})).is_null()
	assert_object(SeasonPassRules.from_dict({"points_per_level": 10, "levels": [3]})).is_null()
	assert_object(SeasonPassRules.from_dict({"points_per_level": 10, "levels": []})).is_null()


func test_levels_follow_points_with_a_cap() -> void:
	var rules: SeasonPassRules = _rules()
	assert_int(rules.level_for(0)).is_equal(0)
	assert_int(rules.level_for(199)).is_equal(1)
	assert_int(rules.level_for(5000)).is_equal(3)
	assert_int(rules.points_to_next(130)).is_equal(70)
	assert_int(rules.points_to_next(300)).is_equal(0)


func test_claim_needs_the_level_and_only_once() -> void:
	var rules: SeasonPassRules = _rules()
	assert_bool(rules.can_claim(1, 100, [] as Array[int])).is_true()
	assert_bool(rules.can_claim(2, 100, [] as Array[int])).is_false()
	assert_bool(rules.can_claim(1, 100, [1] as Array[int])).is_false()
	assert_bool(rules.can_claim(0, 900, [] as Array[int])).is_false()


func test_season_is_the_calendar_month() -> void:
	# 1970-01-01 es el día 0; 2026-12-16 es el día 20803; 2027-01-01 es el 20819.
	assert_int(SeasonPassRules.season_for_day(0)).is_equal(1970 * 12)
	assert_int(SeasonPassRules.season_for_day(20803)).is_equal(2026 * 12 + 11)
	assert_int(SeasonPassRules.season_for_day(20818)).is_equal(2026 * 12 + 11)
	assert_int(SeasonPassRules.season_for_day(20819)).is_equal(2027 * 12)
	assert_int(SeasonPassRules.month_of(2026 * 12 + 11)).is_equal(12)
	assert_int(SeasonPassRules.season_for_day(-1)).is_equal(1969 * 12 + 11)
