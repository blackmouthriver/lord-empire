extends GdUnitTestSuite
## Integración (HU-76): manzanas, negocios con letrero y gasolineras con texturas reemplazables.


func test_every_building_texture_exists() -> void:
	for name: String in [
		"buildings/house_roof",
		"buildings/house_front",
		"buildings/midrise",
		"buildings/tower",
		"buildings/tree",
		"buildings/shop_roof",
		"buildings/shop_front",
		"buildings/gas_station",
	]:
		assert_object(StreetArt.texture(name)).is_not_null()


func test_block_kind_is_always_the_same_for_a_cell() -> void:
	for x: int in 9:
		for y: int in 16:
			assert_int(BlockArt.kind_for(Vector2i(x, y))).is_equal(
				BlockArt.kind_for(Vector2i(x, y))
			)


func test_map_mixes_every_block_kind() -> void:
	var seen: Dictionary[int, bool] = {}
	for x: int in 9:
		for y: int in 16:
			seen[BlockArt.kind_for(Vector2i(x, y))] = true
	assert_int(seen.size()).is_equal(BlockArt.Kind.size())


func test_every_shop_has_a_sign_name() -> void:
	for spec: ShopSpec in Shops.catalog.shops():
		assert_str(tr(spec.name_key)).is_not_equal(spec.name_key)
	assert_str(tr(ShopsLayer.BAKERY_SIGN_KEY)).is_not_equal(ShopsLayer.BAKERY_SIGN_KEY)


func test_every_landmark_has_its_texture_and_name() -> void:
	for landmark: CityLandmarks.Landmark in World.landmarks.landmarks():
		assert_object(StreetArt.texture("landmarks/" + landmark.texture)).is_not_null()
		assert_str(tr(landmark.name_key)).is_not_equal(landmark.name_key)
	for avenue: CityLandmarks.Avenue in World.landmarks.avenues():
		assert_str(tr(avenue.name_key)).is_not_equal(avenue.name_key)


func test_landmarks_do_not_cover_game_buildings() -> void:
	var nodes: Array[int] = []
	nodes.append_array(ShopsLayer.corners().values())
	nodes.append_array(World.gas_stations)
	nodes.append(Headquarters.node())
	for node_id: int in nodes:
		var cell: Vector2i = World.city_graph.node_grid_position(node_id)
		assert_object(World.landmarks.landmark_at(cell)).is_null()


func test_river_does_not_flood_game_buildings() -> void:
	var nodes: Array[int] = []
	nodes.append_array(ShopsLayer.corners().values())
	nodes.append_array(World.gas_stations)
	nodes.append(Headquarters.node())
	for home: HomeSpec in Housing.catalog().homes():
		nodes.append(home.node)
	for info: RentalSpec in Rentals.specs():
		nodes.append(info.node)
	for node_id: int in nodes:
		(
			assert_bool(World.landmarks.is_river(World.city_graph.node_grid_position(node_id)))
			. is_false()
		)
