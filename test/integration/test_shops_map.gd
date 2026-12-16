extends GdUnitTestSuite
## Integración (HU-48): cada negocio tiene un edificio en una manzana de su barrio y tocarlo
## dice cuál es.


func test_every_shop_and_the_bakery_have_their_own_corner() -> void:
	var corners: Dictionary[String, int] = ShopsLayer.corners()
	assert_int(corners.size()).is_equal(Shops.catalog.shops().size() + 1)
	var homes: Array[int] = []
	for home: HomeSpec in Housing.catalog().homes():
		homes.append(home.node)
	var used: Array[int] = []
	for shop_id: String in corners:
		var node_id: int = corners[shop_id]
		assert_bool(World.city_graph.has_node(node_id)).is_true()
		assert_bool(homes.has(node_id)).override_failure_message(shop_id).is_false()
		assert_bool(used.has(node_id)).override_failure_message(shop_id).is_false()
		used.append(node_id)


func test_bakery_is_in_its_district() -> void:
	var node_id: int = ShopsLayer.corners()[ShopsLayer.BAKERY_ID]
	var district: District = World.district_of_node(node_id)
	assert_str(district.id).is_equal(Config.get_section("zones")["bakery_district"])


func test_tapping_a_building_finds_its_shop() -> void:
	var corners: Dictionary[String, int] = ShopsLayer.corners()
	for shop_id: String in corners:
		var center: Vector2 = ShopsLayer.building_rect(shop_id, corners[shop_id]).get_center()
		assert_str(ShopsLayer.shop_at(center)).is_equal(shop_id)
	assert_str(ShopsLayer.shop_at(Vector2(-1000.0, -1000.0))).is_empty()
