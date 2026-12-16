extends GdUnitTestSuite
## Pruebas de CityLandmarks (HU-74): lugares famosos y glorietas con su punto en el mapa.

const DATA: Dictionary = {
	"landmarks":
	[{"id": "zocalo", "name_key": "L_Z", "texture": "zocalo", "at": [100, 50], "size": 180}],
	"glorietas":
	[{"id": "angel", "name_key": "L_A", "texture": "angel", "at": [10, 20], "size": 54}],
}


func test_reads_landmarks_and_glorietas() -> void:
	var city: CityLandmarks = CityLandmarks.from_dict(DATA)
	assert_array(city.errors()).is_empty()
	assert_int(city.landmarks().size()).is_equal(1)
	assert_that(city.landmarks()[0].at).is_equal(Vector2(100, 50))
	assert_float(city.glorietas()[0].size).is_equal(54.0)


func test_bad_entries_are_errors() -> void:
	var data: Dictionary = {
		"landmarks": [{"id": "x", "size": 10}, {"id": "", "at": [0, 0]}], "glorietas": 7
	}
	var city: CityLandmarks = CityLandmarks.from_dict(data)
	assert_int(city.landmarks().size()).is_equal(0)
	assert_int(city.errors().size()).is_equal(3)


func test_real_map_has_its_landmarks() -> void:
	assert_array(World.landmarks.errors()).is_empty()
	assert_int(World.landmarks.landmarks().size()).is_greater_equal(3)
	assert_int(World.landmarks.glorietas().size()).is_greater_equal(1)
