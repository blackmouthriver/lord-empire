extends GdUnitTestSuite
## Pruebas de CityGraph: carga desde datos, sentido de las calles y validación.


func _small_map() -> Dictionary:
	return {
		"nodes":
		[
			{"id": 0, "x": 0, "y": 0},
			{"id": 1, "x": 1, "y": 0},
			{"id": 2, "x": 1, "y": 1},
		],
		"edges":
		[
			{"from": 0, "to": 1, "weight": 1.0, "one_way": false},
			{"from": 1, "to": 2, "weight": 2.5, "one_way": true},
		],
	}


func test_loads_nodes_with_positions() -> void:
	var graph: CityGraph = CityGraph.from_dict(_small_map())
	assert_bool(graph.is_valid()).is_true()
	assert_int(graph.node_count()).is_equal(3)
	assert_bool(graph.has_node(2)).is_true()
	assert_bool(graph.has_node(7)).is_false()
	assert_that(graph.node_position(2)).is_equal(Vector2(1, 1))
	assert_array(graph.node_ids()).contains_exactly([0, 1, 2])


func test_two_way_street_connects_both_directions() -> void:
	var graph: CityGraph = CityGraph.from_dict(_small_map())
	assert_float(graph.edge_weight(0, 1)).is_equal(1.0)
	assert_float(graph.edge_weight(1, 0)).is_equal(1.0)
	assert_array(graph.neighbors(1)).contains_exactly_in_any_order([0, 2])


func test_one_way_street_only_goes_forward() -> void:
	var graph: CityGraph = CityGraph.from_dict(_small_map())
	assert_float(graph.edge_weight(1, 2)).is_equal(2.5)
	assert_bool(is_inf(graph.edge_weight(2, 1))).is_true()
	assert_array(graph.neighbors(2)).is_empty()


func test_lists_each_street_once_with_its_direction() -> void:
	var graph: CityGraph = CityGraph.from_dict(_small_map())
	var streets: Array[Street] = graph.streets()
	assert_int(streets.size()).is_equal(2)
	assert_int(graph.street_count()).is_equal(2)
	assert_bool(streets[0].one_way).is_false()
	assert_bool(streets[1].one_way).is_true()
	assert_int(streets[1].from_id).is_equal(1)
	assert_int(streets[1].to_id).is_equal(2)


func test_edge_to_unknown_node_is_invalid() -> void:
	var data: Dictionary = _small_map()
	var edges: Array = data["edges"]
	edges.append({"from": 0, "to": 99, "weight": 1.0, "one_way": false})
	var graph: CityGraph = CityGraph.from_dict(data)
	assert_bool(graph.is_valid()).is_false()
	assert_array(graph.errors()).is_not_empty()


func test_duplicate_node_id_is_invalid() -> void:
	var data: Dictionary = _small_map()
	var nodes: Array = data["nodes"]
	nodes.append({"id": 1, "x": 5, "y": 5})
	assert_bool(CityGraph.from_dict(data).is_valid()).is_false()


func test_non_positive_weight_is_invalid() -> void:
	var data: Dictionary = _small_map()
	var edges: Array = data["edges"]
	edges.append({"from": 0, "to": 2, "weight": 0.0, "one_way": false})
	assert_bool(CityGraph.from_dict(data).is_valid()).is_false()


func test_missing_sections_are_invalid() -> void:
	assert_bool(CityGraph.from_dict({}).is_valid()).is_false()


func test_unknown_node_has_no_neighbors() -> void:
	var graph: CityGraph = CityGraph.from_dict(_small_map())
	assert_array(graph.neighbors(42)).is_empty()
	assert_that(graph.node_position(42)).is_equal(Vector2.ZERO)


func test_nearest_node_finds_the_closest_crossing() -> void:
	var graph: CityGraph = CityGraph.from_dict(_small_map())
	assert_int(graph.nearest_node(Vector2(0.9, 1.2))).is_equal(2)
	assert_int(graph.nearest_node(Vector2(-5, 0))).is_equal(0)
	assert_int(CityGraph.from_dict({"nodes": [], "edges": []}).nearest_node(Vector2.ZERO)).is_equal(
		CityGraph.NO_NODE
	)


func test_streets_keep_shape_kind_and_name() -> void:
	var data: Dictionary = _small_map()
	data["edges"][0]["points"] = [[0, 0], [0.5, -1], [1, 0]]
	data["edges"][0]["kind"] = "primary"
	data["edges"][0]["name"] = "Reforma"
	data["edges"][1]["name"] = "Florencia"
	var graph: CityGraph = CityGraph.from_dict(data)
	var street: Street = graph.street_between(1, 0)
	assert_int(street.points.size()).is_equal(3)
	assert_that(street.points_from(1)[0]).is_equal(Vector2(1, 0))
	assert_bool(street.is_avenue()).is_true()
	assert_float(graph.street_between(1, 2).length()).is_equal(1.0)
	assert_object(graph.street_between(2, 1)).is_null()
	assert_array(graph.street_names_at(1)).contains_exactly(["Reforma", "Florencia"])


func test_set_edge_weight_changes_both_directions_of_two_way_street() -> void:
	var graph: CityGraph = CityGraph.from_dict(_small_map())
	graph.set_edge_weight(0, 1, 4.0)
	assert_float(graph.edge_weight(0, 1)).is_equal(4.0)
	assert_float(graph.edge_weight(1, 0)).is_equal(4.0)
	graph.set_edge_weight(1, 2, 3.0)
	assert_float(graph.edge_weight(1, 2)).is_equal(3.0)
	assert_bool(is_inf(graph.edge_weight(2, 1))).is_true()
	# No crea calles que no existen.
	graph.set_edge_weight(0, 2, 1.0)
	assert_bool(is_inf(graph.edge_weight(0, 2))).is_true()


func test_street_factors_scale_from_the_original_weight() -> void:
	var graph: CityGraph = CityGraph.from_dict(_small_map())
	graph.apply_street_factors(func(_street: Street) -> float: return 2.0)
	assert_float(graph.edge_weight(0, 1)).is_equal(2.0)
	assert_float(graph.edge_weight(1, 0)).is_equal(2.0)
	assert_float(graph.edge_weight(1, 2)).is_equal(5.0)
	# Aplicar otra vez no acumula: siempre parte del peso original.
	graph.apply_street_factors(func(street: Street) -> float: return 3.0 if street.one_way else 1.0)
	assert_float(graph.edge_weight(0, 1)).is_equal(1.0)
	assert_float(graph.edge_weight(1, 2)).is_equal(7.5)
	assert_float(graph.base_weight(1, 2)).is_equal(2.5)
	assert_bool(is_inf(graph.base_weight(0, 2))).is_true()


func test_path_blocks_follows_street_shapes() -> void:
	var data: Dictionary = _small_map()
	data["block_px"] = 0.5
	data["edges"][1]["points"] = [[1, 0], [3, 0], [1, 1]]
	var graph: CityGraph = CityGraph.from_dict(data)
	# 0→1 mide 1 (2 cuadras); 1→2 sigue la forma: 2 + √5 ≈ 4.24 (8.47 cuadras).
	assert_int(graph.path_blocks([0, 1] as Array[int])).is_equal(2)
	assert_int(graph.path_blocks([0, 1, 2] as Array[int])).is_equal(10)
	assert_int(graph.path_blocks([0] as Array[int])).is_equal(0)
