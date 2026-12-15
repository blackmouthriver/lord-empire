extends GdUnitTestSuite
## Pruebas de DuelSpec: los datos del duelo de fin de capítulo.


func _data() -> Dictionary:
	return {
		"after_trips": 3,
		"pay_factor": 3.0,
		"money": 2500,
		"gold": 15,
		"panels": [{"text_key": "W", "color": "#000000"}],
	}


func test_reads_duel() -> void:
	var spec: DuelSpec = DuelSpec.from_dict(_data(), 4)
	assert_int(spec.after_trips).is_equal(3)
	assert_float(spec.pay_factor).is_equal(3.0)
	assert_float(spec.reward.money).is_equal(2500.0)
	assert_int(spec.reward.gold).is_equal(15)
	assert_int(spec.win_sequence.size()).is_equal(1)


func test_bad_duel_is_rejected() -> void:
	var data: Dictionary = _data()
	data["pay_factor"] = 0.5
	assert_object(DuelSpec.from_dict(data, 4)).is_null()
	data = _data()
	data.erase("after_trips")
	assert_object(DuelSpec.from_dict(data, 4)).is_null()
	data = _data()
	data["panels"] = []
	assert_object(DuelSpec.from_dict(data, 4)).is_null()


func test_reads_price_war() -> void:
	var data: Dictionary = _data()
	data.erase("pay_factor")
	data["kind"] = "price_war"
	data["duration_days"] = 2
	var spec: DuelSpec = DuelSpec.from_dict(data, 4)
	assert_int(spec.kind).is_equal(DuelSpec.Kind.PRICE_WAR)
	assert_float(spec.duration_days).is_equal(2.0)
	assert_float(spec.pay_factor).is_equal(1.0)
	data.erase("duration_days")
	assert_object(DuelSpec.from_dict(data, 4)).is_null()
	data["kind"] = "tennis"
	assert_object(DuelSpec.from_dict(data, 4)).is_null()
	assert_int(DuelSpec.from_dict(_data(), 4).kind).is_equal(DuelSpec.Kind.VIP_RACE)


func test_reads_retention_duel() -> void:
	var data: Dictionary = _data()
	data["kind"] = "retention"
	data["duration_days"] = 1
	assert_int(DuelSpec.from_dict(data, 4).kind).is_equal(DuelSpec.Kind.RETENTION)
	data["kind"] = "tender"
	assert_int(DuelSpec.from_dict(data, 4).kind).is_equal(DuelSpec.Kind.TENDER)
	data.erase("duration_days")
	assert_object(DuelSpec.from_dict(data, 4)).is_null()
