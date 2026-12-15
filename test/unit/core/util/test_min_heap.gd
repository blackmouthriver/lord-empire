extends GdUnitTestSuite
## Pruebas de MinHeap: insertar, sacar en orden de prioridad y vacío.


func test_new_heap_is_empty() -> void:
	var heap: MinHeap = MinHeap.new()
	assert_bool(heap.is_empty()).is_true()
	assert_int(heap.size()).is_equal(0)


func test_pops_lowest_priority_first() -> void:
	var heap: MinHeap = MinHeap.new()
	heap.push(5.0, "cinco")
	heap.push(1.0, "uno")
	heap.push(3.0, "tres")
	assert_int(heap.size()).is_equal(3)
	assert_float(heap.peek_priority()).is_equal(1.0)
	assert_str(heap.pop()).is_equal("uno")
	assert_str(heap.pop()).is_equal("tres")
	assert_str(heap.pop()).is_equal("cinco")
	assert_bool(heap.is_empty()).is_true()


func test_pop_on_empty_heap_returns_null() -> void:
	var heap: MinHeap = MinHeap.new()
	assert_that(heap.pop()).is_null()
	assert_bool(is_inf(heap.peek_priority())).is_true()


func test_random_values_come_out_sorted() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42
	var heap: MinHeap = MinHeap.new()
	for i: int in 300:
		var value: float = rng.randf_range(-100.0, 100.0)
		heap.push(value, value)
	var previous: float = -INF
	while not heap.is_empty():
		var value: float = heap.pop()
		assert_float(value).is_greater_equal(previous)
		previous = value
