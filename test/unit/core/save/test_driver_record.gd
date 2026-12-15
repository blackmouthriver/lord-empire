extends GdUnitTestSuite
## Pruebas de DriverRecord: ida y vuelta y datos mal formados.


func test_round_trip() -> void:
	var record: DriverRecord = DriverRecord.new(12, 4.5, 60.0, true)
	var data: Dictionary = JSON.parse_string(JSON.stringify(record.to_dict()))
	var loaded: DriverRecord = DriverRecord.from_dict(data)
	assert_int(loaded.node).is_equal(12)
	assert_float(loaded.debt).is_equal(4.5)
	assert_float(loaded.unpaid_s).is_equal(60.0)
	assert_bool(loaded.warned).is_true()


func test_bad_data_gives_null() -> void:
	(
		assert_object(
			DriverRecord.from_dict({"node": 1, "debt": "x", "unpaid_s": 0, "warned": false})
		)
		. is_null()
	)
	assert_object(DriverRecord.from_dict({"node": 1, "debt": 0, "unpaid_s": 0})).is_null()


func test_record_keeps_the_driver_profile() -> void:
	var record: DriverRecord = DriverRecord.new(3, 0.0, 0.0, false)
	record.profile = DriverProfile.new("Memo", 0, 4)
	var back: DriverRecord = DriverRecord.from_dict(record.to_dict())
	assert_str(back.profile.name).is_equal("Memo")
	assert_int(back.profile.trips).is_equal(4)
	var old: Dictionary = {"node": 3, "debt": 0.0, "unpaid_s": 0.0, "warned": false}
	assert_int(DriverRecord.from_dict(old).profile.tier).is_equal(DriverRecord.DEFAULT_TIER)
	old["profile"] = "x"
	assert_object(DriverRecord.from_dict(old)).is_null()


func test_record_keeps_the_taxi_parts() -> void:
	var record: DriverRecord = DriverRecord.new(3, 0.0, 0.0, false)
	record.wears = {"engine": 0.4}
	record.broken = true
	var back: DriverRecord = DriverRecord.from_dict(record.to_dict())
	assert_float(back.wears["engine"]).is_equal(0.4)
	assert_bool(back.broken).is_true()
	var data: Dictionary = record.to_dict()
	data["car"] = {"wears": {}, "broken": "si"}
	assert_object(DriverRecord.from_dict(data)).is_null()


func test_record_keeps_where_the_driver_sits() -> void:
	var record: DriverRecord = DriverRecord.new(3, 0.0, 0.0, false)
	record.seat = ChauffeurRules.Seat.OWN_TAXI
	var back: DriverRecord = DriverRecord.from_dict(record.to_dict())
	assert_int(back.seat).is_equal(ChauffeurRules.Seat.OWN_TAXI)
	var old: Dictionary = record.to_dict()
	old.erase("seat")
	assert_int(DriverRecord.from_dict(old).seat).is_equal(ChauffeurRules.Seat.FLEET)
	old["seat"] = 7
	assert_object(DriverRecord.from_dict(old)).is_null()
