extends GdUnitTestSuite
## Pruebas de AchievementRules (HU-67): logros por contador y cofres fijos por etapa.


func _rules() -> AchievementRules:
	return (
		AchievementRules
		. from_dict(
			{
				"list":
				[
					{
						"id": "first_trip",
						"name_key": "ACH_FIRST_TRIP",
						"stat": "trips",
						"goal": 1,
						"reward": {"money": 50},
						"pass_points": 20,
					},
					{"id": "million", "stat": "max_money", "goal": 1000000, "reward": {"gold": 10}},
				],
				"stage_chests": [{}, {"money": 500}, {"money": 2000, "gold": 3}],
			}
		)
	)


func test_reads_specs_and_finds_by_id() -> void:
	var rules: AchievementRules = _rules()
	assert_int(rules.specs().size()).is_equal(2)
	assert_int(rules.find("first_trip").pass_points).is_equal(20)
	assert_int(rules.find("million").reward.gold).is_equal(10)
	assert_object(rules.find("nope")).is_null()


func test_bad_data_is_rejected() -> void:
	(
		assert_object(AchievementRules.from_dict({"list": [{"id": "x", "stat": "", "goal": 1}]}))
		. is_null()
	)
	(
		assert_object(AchievementRules.from_dict({"list": [{"id": "x", "stat": "s", "goal": 0}]}))
		. is_null()
	)
	assert_object(AchievementRules.from_dict({"list": [], "stage_chests": [3]})).is_null()


func test_newly_done_only_counts_reached_and_new() -> void:
	var rules: AchievementRules = _rules()
	assert_array(rules.newly_done({"trips": 0}, [] as Array[String])).is_empty()
	var done: Array[AchievementRules.Spec] = rules.newly_done({"trips": 3}, [] as Array[String])
	assert_int(done.size()).is_equal(1)
	assert_str(done[0].id).is_equal("first_trip")
	assert_array(rules.newly_done({"trips": 3}, ["first_trip"] as Array[String])).is_empty()


func test_stage_chests_are_fixed() -> void:
	var rules: AchievementRules = _rules()
	assert_float(rules.stage_chest(1).money).is_equal(500.0)
	assert_int(rules.stage_chest(2).gold).is_equal(3)
	assert_bool(rules.stage_chest(0).is_empty()).is_true()
	assert_object(rules.stage_chest(9)).is_null()
