extends GdUnitTestSuite
## Integración: el gestor News (HU-27) convierte eventos del juego en titulares traducidos.


func before_test() -> void:
	News.start()
	GameState.player_name = "Mateo Rivas"
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	News.set_rng(rng)


func after_test() -> void:
	GameState.player_name = ""
	News.start()


func test_game_events_become_headlines() -> void:
	EventBus.rain_warning.emit()
	EventBus.fleet_car_bought.emit(3)
	assert_int(News.pending()).is_equal(2)
	assert_str(News.next_text()).is_equal(tr("NEWS_RAIN_SOON"))
	assert_str(News.next_text()).is_equal(tr("NEWS_FLEET_CAR").replace("{name}", "Mateo Rivas") % 3)


func test_rival_leader_changes_only_once() -> void:
	EventBus.rival_score_changed.emit(1, 0)
	EventBus.rival_score_changed.emit(2, 0)
	EventBus.rival_score_changed.emit(2, 3)
	assert_int(News.pending()).is_equal(2)


func test_rush_hour_start() -> void:
	EventBus.weather_changed.emit(false, true)
	EventBus.weather_changed.emit(true, true)
	assert_int(News.pending()).is_equal(1)
	EventBus.weather_changed.emit(false, false)


func test_filler_when_nothing_happens() -> void:
	var text: String = News.next_text()
	assert_str(text).is_not_empty()
	assert_bool(text.begins_with("NEWS_")).is_false()


func test_every_news_text_is_translated() -> void:
	for key: String in [
		"NEWS_RAIN_SOON", "NEWS_RUSH", "NEWS_PLAYER_AHEAD", "NEWS_RIVAL_AHEAD", "NEWS_OWN_TAXI"
	]:
		assert_str(tr(key)).is_not_equal(key)
