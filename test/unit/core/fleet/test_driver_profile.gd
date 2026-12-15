extends GdUnitTestSuite
## Pruebas de DriverProfile y CandidatePool (HU-52).


func test_profile_round_trips_and_rejects_bad_data() -> void:
	var profile: DriverProfile = DriverProfile.new("Rosa", 2, 7)
	var back: DriverProfile = DriverProfile.from_dict(profile.to_dict())
	assert_str(back.name).is_equal("Rosa")
	assert_int(back.tier).is_equal(2)
	assert_int(back.trips).is_equal(7)
	var other: DriverProfile = profile.copy()
	other.trips = 0
	assert_int(profile.trips).is_equal(7)
	assert_object(DriverProfile.from_dict({"name": 3, "tier": 0, "trips": 0})).is_null()
	assert_object(DriverProfile.from_dict({"name": "x", "tier": -1, "trips": 0})).is_null()


func test_candidates_have_unique_names_and_weighted_tiers() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 52
	var names: Array[String] = ["A", "B", "C", "D", "E"]
	var weights: Array[float] = [1.0, 0.0, 0.0]
	var pool: Array[DriverProfile] = CandidatePool.generate(rng, names, weights, 4)
	assert_int(pool.size()).is_equal(4)
	var seen: Dictionary = {}
	for candidate: DriverProfile in pool:
		assert_bool(seen.has(candidate.name)).is_false()
		seen[candidate.name] = true
		assert_int(candidate.tier).is_equal(0)
	assert_int(CandidatePool.generate(rng, names, weights, 9).size()).is_equal(5)


func test_pick_tier_follows_weights() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var only_top: Array[float] = [0.0, 0.0, 2.0]
	assert_int(CandidatePool.pick_tier(rng, only_top)).is_equal(2)
	var none: Array[float] = []
	assert_int(CandidatePool.pick_tier(rng, none)).is_equal(0)
	var counts: Array[int] = [0, 0]
	var half: Array[float] = [1.0, 1.0]
	for i: int in 200:
		counts[CandidatePool.pick_tier(rng, half)] += 1
	assert_int(counts[0]).is_between(60, 140)
