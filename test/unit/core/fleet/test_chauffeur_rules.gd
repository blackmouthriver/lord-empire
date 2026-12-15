extends GdUnitTestSuite


func test_reads_config() -> void:
	var rules: ChauffeurRules = ChauffeurRules.from_dict({"min_stage": 2, "min_drivers": 3})
	assert_int(rules.min_stage).is_equal(2)
	assert_int(rules.min_drivers).is_equal(3)


func test_rejects_bad_config() -> void:
	assert_object(ChauffeurRules.from_dict({"min_stage": "2", "min_drivers": 3})).is_null()
	assert_object(ChauffeurRules.from_dict({"min_stage": 2})).is_null()
	assert_object(ChauffeurRules.from_dict({"min_stage": -1, "min_drivers": 3})).is_null()


func test_unlocks_with_stage_and_drivers() -> void:
	var rules: ChauffeurRules = ChauffeurRules.new(2, 3)
	assert_bool(rules.is_unlocked(2, 3)).is_true()
	assert_bool(rules.is_unlocked(1, 5)).is_false()
	assert_bool(rules.is_unlocked(4, 2)).is_false()


func test_valid_seats() -> void:
	assert_bool(ChauffeurRules.is_valid_seat(ChauffeurRules.Seat.FLEET)).is_true()
	assert_bool(ChauffeurRules.is_valid_seat(ChauffeurRules.Seat.RESTING)).is_true()
	assert_bool(ChauffeurRules.is_valid_seat(3)).is_false()
	assert_bool(ChauffeurRules.is_valid_seat(-1)).is_false()


func test_returning_driver_takes_a_free_car_or_rests() -> void:
	assert_int(ChauffeurRules.seat_after_return(3, 2)).is_equal(ChauffeurRules.Seat.FLEET)
	assert_int(ChauffeurRules.seat_after_return(3, 3)).is_equal(ChauffeurRules.Seat.RESTING)
