extends GdUnitTestSuite
## Pruebas de NewsFeed: noticias en orden, sin repetir, tope y relleno al azar con semilla.


func _rng() -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	return rng


func _fillers() -> Array[String]:
	return ["F1", "F2", "F3"]


func test_news_first_in_order() -> void:
	var feed: NewsFeed = NewsFeed.new(_fillers(), 5)
	feed.push(Headline.new("A"))
	feed.push(Headline.new("B"))
	assert_int(feed.pending()).is_equal(2)
	var rng: RandomNumberGenerator = _rng()
	assert_str(feed.next(rng).key).is_equal("A")
	assert_str(feed.next(rng).key).is_equal("B")
	assert_array(_fillers()).contains([feed.next(rng).key])


func test_no_repeat_and_cap() -> void:
	var feed: NewsFeed = NewsFeed.new(_fillers(), 2)
	feed.push(Headline.new("A"))
	feed.push(Headline.new("A"))
	assert_int(feed.pending()).is_equal(1)
	feed.push(Headline.new("B"))
	feed.push(Headline.new("C"))
	assert_int(feed.pending()).is_equal(2)
	assert_str(feed.next(_rng()).key).is_equal("B")
	feed.push(null)
	assert_int(feed.pending()).is_equal(1)


func test_fillers_do_not_repeat_the_last_one() -> void:
	var feed: NewsFeed = NewsFeed.new(_fillers(), 2)
	var rng: RandomNumberGenerator = _rng()
	var last: String = feed.next(rng).key
	for i: int in 20:
		var current: String = feed.next(rng).key
		assert_str(current).is_not_equal(last)
		last = current


func test_empty_feed() -> void:
	var none: Array[String] = []
	assert_object(NewsFeed.new(none, 1).next(_rng())).is_null()
	var one: Array[String] = ["F1"]
	var feed: NewsFeed = NewsFeed.new(one, 1)
	feed.next(_rng())
	assert_str(feed.next(_rng()).key).is_equal("F1")
