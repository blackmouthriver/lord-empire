extends GdUnitTestSuite
## Pruebas de ChallengeCatalog: elegir los retos del día con semilla y restaurar guardados.


func _list() -> Array:
	var kinds: Array[String] = ["trips", "rain_trips", "earn", "driver_trips"]
	var result: Array = []
	for kind: String in kinds:
		(
			result
			. append(
				{
					"id": kind,
					"kind": kind,
					"text_key": "X",
					"target_min": 10,
					"target_max": 20,
					"money": 100,
				}
			)
		)
	return result


func _catalog() -> ChallengeCatalog:
	return ChallengeCatalog.from_list(_list())


func test_loads_and_finds() -> void:
	var catalog: ChallengeCatalog = _catalog()
	assert_int(catalog.size()).is_equal(4)
	assert_str(catalog.find("earn").id).is_equal("earn")
	assert_object(catalog.find("nada")).is_null()
	assert_object(ChallengeCatalog.from_list([])).is_null()
	assert_object(ChallengeCatalog.from_list([3])).is_null()


func test_same_day_same_challenges_and_all_different() -> void:
	var none: Array[ChallengeSpec.Kind] = []
	var first: Array[Challenge] = _catalog().pick(100, 9, 3, none, 1.0)
	var again: Array[Challenge] = _catalog().pick(100, 9, 3, none, 1.0)
	assert_int(first.size()).is_equal(3)
	var ids: Dictionary = {}
	for i: int in 3:
		assert_str(first[i].spec.id).is_equal(again[i].spec.id)
		assert_int(first[i].target).is_equal(again[i].target)
		assert_int(first[i].target).is_between(10, 20)
		ids[first[i].spec.id] = true
	assert_int(ids.size()).is_equal(3)


func test_excluded_kinds_and_earn_target_grows() -> void:
	var excluded: Array[ChallengeSpec.Kind] = [
		ChallengeSpec.Kind.TRIPS, ChallengeSpec.Kind.RAIN_TRIPS, ChallengeSpec.Kind.DRIVER_TRIPS
	]
	var picked: Array[Challenge] = _catalog().pick(5, 9, 3, excluded, 3.0)
	assert_int(picked.size()).is_equal(1)
	assert_str(picked[0].spec.id).is_equal("earn")
	assert_int(picked[0].target).is_between(30, 60)


func test_restore() -> void:
	var catalog: ChallengeCatalog = _catalog()
	var data: Dictionary = {"id": "earn", "target": 5, "progress": 9, "claimed": true}
	var challenge: Challenge = catalog.restore(data)
	assert_int(challenge.progress).is_equal(5)
	assert_bool(challenge.claimed).is_true()
	# No se puede marcar cobrado uno sin cumplir.
	data = {"id": "earn", "target": 5, "progress": 1, "claimed": true}
	assert_bool(catalog.restore(data).claimed).is_false()
	(
		assert_object(catalog.restore({"id": "nada", "target": 1, "progress": 0, "claimed": false}))
		. is_null()
	)
	assert_object(catalog.restore({"id": "earn"})).is_null()
