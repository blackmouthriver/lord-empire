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
