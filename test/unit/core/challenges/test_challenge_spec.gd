extends GdUnitTestSuite
## Pruebas de ChallengeSpec: lectura de config y validación.


func _data() -> Dictionary:
	return {
		"id": "trips",
		"kind": "trips",
		"text_key": "CHALLENGE_TRIPS",
		"target_min": 5,
		"target_max": 8,
		"money": 300,
	}


func test_reads_config() -> void:
	var spec: ChallengeSpec = ChallengeSpec.from_dict(_data())
	assert_str(spec.id).is_equal("trips")
	assert_int(spec.kind).is_equal(ChallengeSpec.Kind.TRIPS)
	assert_int(spec.target_min).is_equal(5)
	assert_float(spec.reward.money).is_equal(300.0)


func test_rejects_bad_config() -> void:
	var bad: Dictionary = _data()
	bad["kind"] = "volar"
	assert_object(ChallengeSpec.from_dict(bad)).is_null()
	bad = _data()
	bad["target_max"] = 2
	assert_object(ChallengeSpec.from_dict(bad)).is_null()
	bad = _data()
	bad.erase("money")
	assert_object(ChallengeSpec.from_dict(bad)).is_null()
	assert_object(ChallengeSpec.from_dict({})).is_null()


func test_is_valid() -> void:
	assert_bool(ChallengeSpec.from_dict(_data()).is_valid()).is_true()
	assert_bool(ChallengeSpec.new().is_valid()).is_false()
