extends GdUnitTestSuite
## Pruebas de FamilyRules (HU-41).


func test_day_of_game_time() -> void:
	assert_int(FamilyRules.day_of(0.0, 600.0)).is_equal(0)
	assert_int(FamilyRules.day_of(1250.0, 600.0)).is_equal(2)
	assert_int(FamilyRules.day_of(-5.0, 600.0)).is_equal(0)


func test_one_visit_per_day() -> void:
	assert_bool(FamilyRules.can_visit(-1, 0)).is_true()
	assert_bool(FamilyRules.can_visit(3, 3)).is_false()
	assert_bool(FamilyRules.can_visit(3, 4)).is_true()


func test_rosa_bonus_lasts_a_while() -> void:
	assert_float(FamilyRules.rosa_xp_bonus(10.0, 0.25)).is_equal(0.25)
	assert_float(FamilyRules.rosa_xp_bonus(0.0, 0.25)).is_equal(0.0)


func test_tono_helps_until_the_own_mechanic() -> void:
	assert_float(FamilyRules.tono_discount(false, 0.2)).is_equal(0.2)
	assert_float(FamilyRules.tono_discount(true, 0.2)).is_equal(0.0)
