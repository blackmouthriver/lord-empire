extends GdUnitTestSuite
## Pruebas de RivalStanding (HU-56): cuándo queda vencido un rival y su precio.


func test_defeated_after_days_without_districts() -> void:
	var standing: RivalStanding = RivalStanding.new()
	assert_bool(standing.end_day(true, false, 3)).is_false()
	assert_bool(standing.end_day(true, false, 3)).is_false()
	assert_bool(standing.end_day(true, false, 3)).is_true()
	assert_bool(standing.is_out()).is_true()
	# Ya vencido no vuelve a avisar.
	assert_bool(standing.end_day(true, false, 3)).is_false()


func test_owning_a_district_resets_the_count() -> void:
	var standing: RivalStanding = RivalStanding.new()
	standing.end_day(true, false, 2)
	standing.end_day(true, true, 2)
	assert_int(standing.days_without).is_equal(0)
	assert_bool(standing.end_day(true, false, 2)).is_false()


func test_not_counted_before_arriving() -> void:
	var standing: RivalStanding = RivalStanding.new()
	for i: int in 5:
		assert_bool(standing.end_day(false, false, 1)).is_false()
	assert_int(standing.days_without).is_equal(0)


func test_save_round_trip() -> void:
	var standing: RivalStanding = RivalStanding.new()
	standing.days_without = 2
	standing.bought = true
	var back: RivalStanding = RivalStanding.from_dict(standing.to_dict())
	assert_int(back.days_without).is_equal(2)
	assert_bool(back.bought).is_true()
	assert_bool(back.defeated).is_true()
	assert_object(RivalStanding.from_dict({"days_without": -1})).is_null()
	(
		assert_object(
			RivalStanding.from_dict({"days_without": 1, "defeated": "no", "bought": false})
		)
		. is_null()
	)


func test_buy_cost() -> void:
	assert_float(RivalStanding.buy_cost(50000.0, 15000.0, 2).to_float()).is_equal(80000.0)
	assert_float(RivalStanding.buy_cost(-1.0, 10.0, -3).to_float()).is_equal(0.0)
