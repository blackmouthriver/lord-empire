extends GdUnitTestSuite
## Pruebas de DailyRewardTable: premios por día y crecimiento con la etapa.


func _data() -> Dictionary:
	return {"stage_bonus": 0.5, "days": [{"money": 100}, {"money": 200}, {"money": 300, "gold": 5}]}


func test_rewards_by_day_and_stage() -> void:
	var table: DailyRewardTable = DailyRewardTable.from_dict(_data())
	assert_int(table.cycle_days()).is_equal(3)
	assert_float(table.reward_for(1, 0).money).is_equal(100.0)
	assert_int(table.reward_for(3, 0).gold).is_equal(5)
	assert_float(table.reward_for(2, 2).money).is_equal(400.0)
	assert_float(table.reward_for(9, 0).money).is_equal(300.0)
	assert_float(table.reward_for(0, -1).money).is_equal(100.0)


func test_bad_config() -> void:
	assert_object(DailyRewardTable.from_dict({})).is_null()
	assert_object(DailyRewardTable.from_dict({"days": []})).is_null()
	assert_object(DailyRewardTable.from_dict({"days": [5]})).is_null()
	assert_object(DailyRewardTable.from_dict({"days": [{"money": "x"}]})).is_null()
