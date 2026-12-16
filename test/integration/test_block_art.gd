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
