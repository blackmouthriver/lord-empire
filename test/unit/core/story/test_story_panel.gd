extends GdUnitTestSuite
## Pruebas de StoryPanel: leer una viñeta de data/.


func test_from_dict_reads_a_panel() -> void:
	var panel: StoryPanel = StoryPanel.from_dict({"text_key": "P1", "color": "#1f3b57"})
	assert_object(panel).is_not_null()
	assert_str(panel.text_key).is_equal("P1")
	assert_bool(panel.color.is_equal_approx(Color.html("#1f3b57"))).is_true()
	assert_str(panel.image).is_empty()


func test_from_dict_keeps_the_image_path() -> void:
	var data: Dictionary = {"text_key": "P1", "color": "#000000", "image": "res://art/p1.png"}
	assert_str(StoryPanel.from_dict(data).image).is_equal("res://art/p1.png")


func test_from_dict_rejects_bad_data() -> void:
	assert_object(StoryPanel.from_dict({"color": "#000000"})).is_null()
	assert_object(StoryPanel.from_dict({"text_key": "", "color": "#000000"})).is_null()
	assert_object(StoryPanel.from_dict({"text_key": "P1", "color": "azulito"})).is_null()
