extends GdUnitTestSuite
## Integración (HU-76, HU-74): lotes de relleno, negocios con letrero y gasolineras con texturas reemplazables.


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


func test_every_lot_of_the_map_has_a_known_kind() -> void:
	var known: Array[String] = ["houses", "midrise", "tower", "park", "tree"]
	var seen: Dictionary[String, bool] = {}
	for kind: String in World.lot_kinds:
		assert_bool(known.has(kind)).override_failure_message(kind).is_true()
		seen[kind] = true
	assert_int(seen.size()).is_greater_equal(4)


func test_every_shop_has_a_sign_name() -> void:
	for spec: ShopSpec in Shops.catalog.shops():
		assert_str(tr(spec.name_key)).is_not_equal(spec.name_key)
	assert_str(tr(ShopsLayer.BAKERY_SIGN_KEY)).is_not_equal(ShopsLayer.BAKERY_SIGN_KEY)


func test_every_landmark_has_its_texture_and_name() -> void:
	for landmark: CityLandmarks.Landmark in World.landmarks.landmarks():
		assert_object(StreetArt.texture("landmarks/" + landmark.texture)).is_not_null()
		assert_str(tr(landmark.name_key)).is_not_equal(landmark.name_key)
	for glorieta: CityLandmarks.Landmark in World.landmarks.glorietas():
		assert_object(StreetArt.texture("landmarks/" + glorieta.texture)).is_not_null()


func test_landmarks_do_not_cover_game_buildings() -> void:
	for spot: Vector2 in _building_spots():
		for landmark: CityLandmarks.Landmark in World.landmarks.landmarks():
			assert_float(spot.distance_to(landmark.at)).is_greater(landmark.size / 2.0)


func test_water_does_not_flood_game_buildings() -> void:
	for spot: Vector2 in _building_spots():
		for shape: PackedVector2Array in World.water:
			assert_bool(Geometry2D.is_point_in_polygon(spot, shape)).is_false()


func test_game_buildings_do_not_share_a_lot() -> void:
	var spots: Array[Vector2] = _building_spots()
	for i: int in spots.size():
		for j: int in range(i + 1, spots.size()):
			assert_bool(spots[i].is_equal_approx(spots[j])).is_false()


func _building_spots() -> Array[Vector2]:
	BuildingSpots.reset()
	BuildingSpots.reserve_all()
	var spots: Array[Vector2] = []
	for station: int in World.gas_stations:
		spots.append(BuildingSpots.center("gas:%d" % station, station))
	spots.append(BuildingSpots.center("hq", Headquarters.node()))
	var shops: Dictionary[String, int] = ShopsLayer.corners()
	for shop_id: String in shops:
		spots.append(BuildingSpots.center("shop:" + shop_id, shops[shop_id]))
	for home: HomeSpec in Housing.catalog().homes():
		spots.append(BuildingSpots.center("home:" + home.id, home.node))
	for info: RentalSpec in Rentals.specs():
		spots.append(BuildingSpots.center("rental:" + info.id, info.node))
	return spots
