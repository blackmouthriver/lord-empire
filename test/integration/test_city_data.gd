extends GdUnitTestSuite
## Integración: el barrio de data/ es válido y cada intersección del grafo se dibuja en el mapa.


func test_world_loads_a_valid_city() -> void:
	assert_bool(World.city_graph.is_valid()).is_true()
	assert_array(World.city_graph.errors()).is_empty()
	assert_int(World.city_graph.node_count()).is_greater(0)


func test_every_graph_node_matches_a_drawn_intersection() -> void:
	var layout: CityLayout = World.city_layout
	var seen: Dictionary = {}
	for node_id: int in World.city_graph.node_ids():
		var cell: Vector2i = World.city_graph.node_grid_position(node_id)
		assert_bool(layout.contains(cell)).is_true()
		assert_bool(seen.has(cell)).is_false()
		seen[cell] = node_id
		assert_bool(layout.map_rect().has_point(layout.grid_to_world(cell))).is_true()
	# La cuadrícula dibujada tiene exactamente una intersección por nodo.
	assert_int(seen.size()).is_equal(layout.columns * layout.rows)


func test_every_intersection_has_a_street() -> void:
	var touched: Dictionary = {}
	for street: Street in World.city_graph.streets():
		touched[street.from_id] = true
		touched[street.to_id] = true
	assert_int(touched.size()).is_equal(World.city_graph.node_count())


func test_city_has_one_way_streets() -> void:
	var one_way: int = 0
	for street: Street in World.city_graph.streets():
		if street.one_way:
			one_way += 1
	assert_int(one_way).is_greater(0)


func test_taxi_starts_on_an_intersection() -> void:
	assert_bool(World.city_graph.has_node(World.taxi_start_node)).is_true()


func test_camera_config_is_consistent() -> void:
	var zoom_min: float = Config.get_float("camera", "zoom_min")
	var zoom_max: float = Config.get_float("camera", "zoom_max")
	assert_float(zoom_min).is_equal(0.5)
	assert_float(zoom_max).is_equal(2.0)
	assert_float(zoom_min).is_less(zoom_max)


func test_every_corner_has_a_district_with_text() -> void:
	assert_array(World.district_map.errors()).is_empty()
	assert_int(World.district_map.size()).is_greater_equal(6)
	for node_id: int in World.city_graph.node_ids():
		assert_object(World.district_of_node(node_id)).is_not_null()
	for i: int in World.district_map.size():
		var key: String = World.district_map.district(i).name_key
		assert_str(TranslationServer.translate(key)).is_not_equal(key)
	assert_object(World.district_of_node(-1)).is_null()
