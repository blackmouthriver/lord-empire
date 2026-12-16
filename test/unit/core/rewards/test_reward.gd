extends GdUnitTestSuite
## Pruebas de Reward: lectura de config, escala del dinero y premio vacío.


func test_from_dict_and_scaled() -> void:
	var reward: Reward = Reward.from_dict({"money": 100, "gold": 5})
	assert_float(reward.money).is_equal(100.0)
	assert_int(reward.gold).is_equal(5)
	var bigger: Reward = reward.scaled(2.5)
	assert_float(bigger.money).is_equal(250.0)
	assert_int(bigger.gold).is_equal(5)


func test_bad_data_and_negatives() -> void:
	assert_object(Reward.from_dict({"money": "mucho"})).is_null()
	assert_object(Reward.from_dict({"gold": []})).is_null()
	var reward: Reward = Reward.new(-5.0, -2)
	assert_bool(reward.is_empty()).is_true()
	assert_bool(Reward.from_dict({"gold": 1}).is_empty()).is_false()


func test_paint_is_a_reward_that_survives_scaling() -> void:
	var reward: Reward = Reward.from_dict({"paint": "cdmx"})
	assert_str(reward.paint).is_equal("cdmx")
	assert_bool(reward.is_empty()).is_false()
	assert_str(reward.scaled(2.0).paint).is_equal("cdmx")
