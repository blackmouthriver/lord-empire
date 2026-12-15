extends GdUnitTestSuite
## Integración: prólogo (HU-09) desde data/ con el gestor Story, la marca de visto y el guardado.

const CSV_PATH: String = "res://i18n/textos.csv"

var _seen: int = 0


func before_test() -> void:
	Story.start()
	_seen = 0
	EventBus.prologue_seen.connect(_on_seen)


func after_test() -> void:
	EventBus.prologue_seen.disconnect(_on_seen)
	Story.start()


func _on_seen() -> void:
	_seen += 1


func test_prologue_loads_from_data_within_the_limit() -> void:
	var sequence: StorySequence = Story.prologue()
	assert_object(sequence).is_not_null()
	var max_panels: int = int(Config.get_float("story", "prologue_max_panels"))
	assert_int(sequence.size()).is_between(1, max_panels)


func test_every_prologue_text_is_translated() -> void:
	var csv: String = FileAccess.get_file_as_string(CSV_PATH)
	var sequence: StorySequence = Story.prologue()
	for i: int in sequence.size():
		var key: String = sequence.panel(i).text_key
		assert_bool(csv.contains("\n" + key + ",")).override_failure_message(key).is_true()


func test_new_game_shows_the_prologue_once() -> void:
	assert_bool(Story.should_show_prologue()).is_true()
	Story.mark_prologue_seen()
	Story.mark_prologue_seen()
	assert_bool(Story.should_show_prologue()).is_false()
	assert_int(_seen).is_equal(1)


func test_restore_keeps_the_mark() -> void:
	Story.restore(true)
	assert_bool(Story.should_show_prologue()).is_false()
	Story.restore(false)
	assert_bool(Story.should_show_prologue()).is_true()
