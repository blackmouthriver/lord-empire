extends GdUnitTestSuite
## Pruebas de RouteCache: misma ruta que Dijkstra y se calcula una sola vez.


func _graph() -> CityGraph:
	return (
		CityGraph
		. from_dict(
			{
				"nodes":
				[{"id": 0, "x": 0, "y": 0}, {"id": 1, "x": 1, "y": 0}, {"id": 2, "x": 2, "y": 0}],
				"edges": [{"from": 0, "to": 1, "weight": 1.0}, {"from": 1, "to": 2, "weight": 2.0}],
			}
		)
	)


func test_find_matches_dijkstra_and_caches() -> void:
	var cache: RouteCache = RouteCache.new(_graph())
	var route: Route = cache.find(0, 2)
	assert_array(route.nodes).contains_exactly([0, 1, 2])
	assert_float(route.cost).is_equal(3.0)
	assert_int(cache.size()).is_equal(1)
	assert_object(cache.find(0, 2)).is_same(route)
	assert_int(cache.size()).is_equal(1)


func test_clear_forgets_routes() -> void:
	var cache: RouteCache = RouteCache.new(_graph())
	cache.find(0, 2)
	cache.clear()
	assert_int(cache.size()).is_equal(0)
