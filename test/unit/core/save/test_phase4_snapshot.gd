extends GdUnitTestSuite
## Pruebas del guardado de la fase 4: prestigio (HU-62).


func _through_json(data: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(data))


func _snapshot() -> GameSnapshot:
	var shot: GameSnapshot = GameSnapshot.new()
	shot.money = BigNumber.from_float(500.0)
	shot.player_name = "Mateo"
	shot.level = 30
	return shot


func test_prestige_round_trip() -> void:
	var shot: GameSnapshot = _snapshot()
	shot.extra.late.influence = 120
	shot.extra.late.cities_sold = 1
	shot.extra.late.cities_delegated = 2
	shot.extra.late.delegated_income = 75.5
	var loaded: GameSnapshot = GameSnapshot.from_dict(_through_json(shot.to_dict(1000.0)), 0.0)
	assert_int(loaded.extra.late.influence).is_equal(120)
	assert_int(loaded.extra.late.cities_sold).is_equal(1)
	assert_int(loaded.extra.late.cities_delegated).is_equal(2)
	assert_float(loaded.extra.late.delegated_income).is_equal(75.5)


func test_old_saves_start_without_influence() -> void:
	var data: Dictionary = _through_json(_snapshot().to_dict(1000.0))
	data.erase("prestige")
	assert_int(GameSnapshot.from_dict(data, 0.0).extra.late.influence).is_equal(0)


func test_bad_prestige_is_rejected_or_clamped() -> void:
	var data: Dictionary = _through_json(_snapshot().to_dict(1000.0))
	data["prestige"] = {"influence": -5, "sold": 0, "delegated": 0, "income": -1}
	assert_int(GameSnapshot.from_dict(data, 0.0).extra.late.influence).is_equal(0)
	data["prestige"] = {"influence": "mucha", "sold": 0, "delegated": 0, "income": 0}
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()


func test_influence_bonuses_round_trip_and_reject_bad_levels() -> void:
	var shot: GameSnapshot = _snapshot()
	shot.extra.late.prestige_bonuses = {"fare": 2, "start": 1}
	var data: Dictionary = _through_json(shot.to_dict(1000.0))
	var loaded: GameSnapshot = GameSnapshot.from_dict(data, 0.0)
	assert_dict(loaded.extra.late.prestige_bonuses).is_equal({"fare": 2, "start": 1})
	data["prestige"].erase("bonuses")
	assert_dict(GameSnapshot.from_dict(data, 0.0).extra.late.prestige_bonuses).is_empty()
	var bad: LateSections = LateSections.new()
	(
		assert_bool(
			bad.read(
				{
					"prestige":
					{
						"influence": 1,
						"sold": 0,
						"delegated": 0,
						"income": 0,
						"bonuses": {"fare": "x"}
					}
				}
			)
		)
		. is_false()
	)


func test_gold_uses_round_trip() -> void:
	var shot: GameSnapshot = _snapshot()
	shot.extra.late.gold_offline_hours = 2
	shot.extra.late.owned_paints = ["classic", "cdmx"]
	shot.extra.late.taxi_paint = "cdmx"
	var data: Dictionary = _through_json(shot.to_dict(1000.0))
	var loaded: LateSections = GameSnapshot.from_dict(data, 0.0).extra.late
	assert_int(loaded.gold_offline_hours).is_equal(2)
	assert_array(loaded.owned_paints).contains_exactly(["classic", "cdmx"])
	assert_str(loaded.taxi_paint).is_equal("cdmx")
	data["gold"] = {"offline_hours": "x", "paints": [], "paint": ""}
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()
