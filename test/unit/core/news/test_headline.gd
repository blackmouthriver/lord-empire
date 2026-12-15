extends GdUnitTestSuite
## Pruebas de Headline: comparar titulares.


func test_same_as() -> void:
	var a: Headline = Headline.new("NEWS_FLEET_CAR", [2])
	assert_bool(a.same_as(Headline.new("NEWS_FLEET_CAR", [2]))).is_true()
	assert_bool(a.same_as(Headline.new("NEWS_FLEET_CAR", [3]))).is_false()
	assert_bool(a.same_as(Headline.new("NEWS_RUSH"))).is_false()
	assert_bool(a.same_as(null)).is_false()
