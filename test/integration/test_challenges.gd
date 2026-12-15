extends GdUnitTestSuite
## Integración: retos diarios (HU-26) con el gestor Challenges, los eventos del juego, el
## cobro con Rewards y el guardado.

const DAY_S: float = 86400.0
const START: float = 20437.0 * DAY_S + 12.0 * 3600.0

var _clock: FakeClock


func before_test() -> void:
	_clock = FakeClock.new(START)
	Services.set_clock(_clock)
	Economy.start()
	Progress.start()
	Fleet.start()
	Rewards.start()
	Challenges.start()


func after_test() -> void:
	Services.set_clock(SystemClock.new())
	Economy.start()
	Rewards.start()
	Challenges.start()


func _find(kind: ChallengeSpec.Kind) -> int:
	var list: Array[Challenge] = Challenges.today_list()
	for i: int in list.size():
		if list[i].spec.kind == kind:
			return i
	return -1


## Pone un reto del tipo kind entre los de hoy (los del día salen al azar con semilla).
func _force(kind: ChallengeSpec.Kind) -> int:
	var index: int = _find(kind)
	if index >= 0:
		return index
	var catalog: ChallengeCatalog = ChallengeCatalog.from_list(
		Config.get_section("challenges")["list"]
	)
	for spec_data: Dictionary in Config.get_section("challenges")["list"]:
		var spec: ChallengeSpec = ChallengeSpec.from_dict(spec_data)
		if spec.kind == kind:
			GameState.challenges[0] = catalog.restore(
				{"id": spec.id, "target": spec.target_min, "progress": 0, "claimed": false}
			)
			return 0
	return -1


func test_three_challenges_a_day_without_driver_ones() -> void:
	var list: Array[Challenge] = Challenges.today_list()
	assert_int(list.size()).is_equal(int(Config.get_float("challenges", "per_day")))
	assert_int(_find(ChallengeSpec.Kind.DRIVER_TRIPS)).is_equal(-1)
	var first_id: String = list[0].spec.id
	assert_str(Challenges.today_list()[0].spec.id).is_equal(first_id)


func test_trips_count_and_claim_pays() -> void:
	var index: int = _force(ChallengeSpec.Kind.TRIPS)
	var challenge: Challenge = Challenges.today_list()[index]
	for i: int in challenge.target:
		EventBus.trip_completed.emit(Trip.new(Order.new(1, 0, 1, 1), 0.0), true)
	assert_bool(challenge.is_done()).is_true()
	assert_bool(Challenges.has_unclaimed()).is_true()
	var before: float = GameState.money.to_float()
	var reward: Reward = Challenges.claim(index)
	assert_float(GameState.money.to_float()).is_equal_approx(before + reward.money, 0.001)
	assert_object(Challenges.claim(index)).is_null()


func test_cannot_claim_unfinished() -> void:
	var index: int = _force(ChallengeSpec.Kind.EARN)
	assert_object(Challenges.claim(index)).is_null()
	assert_object(Challenges.claim(99)).is_null()


func test_beating_the_rival_counts_the_lead() -> void:
	var index: int = _force(ChallengeSpec.Kind.BEAT_RIVAL)
	EventBus.rival_score_changed.emit(5, 3)
	EventBus.rival_score_changed.emit(5, 5)
	assert_int(Challenges.today_list()[index].progress).is_equal(2)


func test_new_day_new_challenges() -> void:
	Challenges.today_list()
	var day: int = GameState.challenges_day
	_clock.advance(DAY_S)
	Challenges.today_list()
	assert_int(GameState.challenges_day).is_equal(day + 1)


func test_saved_and_loaded() -> void:
	SaveGame.set_storage(MemorySaveStorage.new())
	var index: int = _force(ChallengeSpec.Kind.TRIPS)
	EventBus.trip_completed.emit(Trip.new(Order.new(1, 0, 1, 1), 0.0), false)
	var id: String = Challenges.today_list()[index].spec.id
	assert_bool(SaveGame.save_game()).is_true()
	Challenges.start()
	SaveGame.load_game()
	SaveGame.set_storage(FileSaveStorage.new())
	assert_str(Challenges.today_list()[index].spec.id).is_equal(id)
	assert_int(Challenges.today_list()[index].progress).is_equal(1)
