extends GdUnitTestSuite
## Pruebas de CarCollection (HU-45).


func _section() -> Dictionary:
	return {
		"sets": [{"id": "work", "money": 100, "gold": 2}, {"id": "classics", "gold": 5}],
		"cars":
		[
			{"id": "compact", "set": "work", "unlock": "rent:compact", "year": 2015},
			{"id": "own", "set": "work", "unlock": "own_taxi"},
			{"id": "golden", "set": "classics", "unlock": "city_won", "year": 1970},
		],
	}


func test_reads_cars_and_sets() -> void:
	var collection: CarCollection = CarCollection.from_config(_section())
	assert_int(collection.entries().size()).is_equal(3)
	assert_array(collection.set_ids()).contains_exactly(["work", "classics"])
	assert_array(collection.ids_in("work")).contains_exactly(["compact", "own"])
	assert_bool(collection.has("golden")).is_true()
	assert_bool(collection.has("nope")).is_false()
	assert_float(collection.set_reward("work")["money"]).is_equal(100.0)
	assert_int(collection.set_reward("classics")["gold"]).is_equal(5)
	assert_dict(collection.set_reward("nope")).is_empty()


func test_bad_config_is_rejected() -> void:
	var section: Dictionary = _section()
	section["cars"].append({"id": "x", "set": "missing", "unlock": "a"})
	assert_object(CarCollection.from_config(section)).is_null()
	section = _section()
	section["cars"].append({"id": "", "set": "work", "unlock": "a"})
	assert_object(CarCollection.from_config(section)).is_null()
	assert_object(CarCollection.from_config({})).is_null()


func test_events_unlock_only_new_cars() -> void:
	var collection: CarCollection = CarCollection.from_config(_section())
	var none: Array[String] = []
	assert_array(collection.unlocked_by("own_taxi", none)).contains_exactly(["own"])
	var owned: Array[String] = ["own"]
	assert_array(collection.unlocked_by("own_taxi", owned)).is_empty()
	assert_array(collection.unlocked_by("rent:sedan", none)).is_empty()


func test_completed_sets_once() -> void:
	var collection: CarCollection = CarCollection.from_config(_section())
	var owned: Array[String] = ["compact", "own"]
	var none: Array[String] = []
	assert_array(collection.completed_sets(owned, none)).contains_exactly(["work"])
	var done: Array[String] = ["work"]
	assert_array(collection.completed_sets(owned, done)).is_empty()
