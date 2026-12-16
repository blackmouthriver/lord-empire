extends GdUnitTestSuite
## Pruebas de CityLandmarks (HU-74): lugares reconocibles y avenidas con nombre.

const DATA: Dictionary = {
	"avenues":
	[
		{"id": "reforma", "name_key": "A_R", "axis": "row", "index": 2},
		{"id": "insurgentes", "name_key": "A_I", "axis": "column", "index": 1},
	],
	"landmarks":
	[
		{"id": "park", "name_key": "L_P", "texture": "castle", "cells": [[0, 0], [1, 0]]},
		{"id": "angel", "name_key": "L_A", "texture": "angel", "cells": [[2, 2]]},
	],
}


func test_reads_landmarks_and_avenues() -> void:
	var city: CityLandmarks = CityLandmarks.from_dict(DATA, 4, 4)
	assert_array(city.errors()).is_empty()
	assert_int(city.landmarks().size()).is_equal(2)
	assert_int(city.avenues().size()).is_equal(2)
	assert_bool(city.avenues()[0].horizontal).is_true()
	assert_bool(city.avenues()[1].horizontal).is_false()


func test_landmark_at_finds_every_cell_of_a_landmark() -> void:
	var city: CityLandmarks = CityLandmarks.from_dict(DATA, 4, 4)
	assert_str(city.landmark_at(Vector2i(0, 0)).id).is_equal("park")
	assert_str(city.landmark_at(Vector2i(1, 0)).id).is_equal("park")
	assert_str(city.landmark_at(Vector2i(2, 2)).id).is_equal("angel")
	assert_object(city.landmark_at(Vector2i(1, 1))).is_null()


func test_cells_outside_the_map_or_repeated_are_errors() -> void:
	var data: Dictionary = {
		"landmarks":
		[
			{"id": "a", "cells": [[3, 0]]},
			{"id": "b", "cells": [[0, 0]]},
			{"id": "c", "cells": [[0, 0]]},
		],
		"avenues": [{"id": "x", "axis": "row", "index": 9}],
	}
	var city: CityLandmarks = CityLandmarks.from_dict(data, 4, 4)
	assert_int(city.landmarks().size()).is_equal(1)
	assert_int(city.avenues().size()).is_equal(0)
	assert_int(city.errors().size()).is_equal(5)


func test_real_map_data_has_no_errors() -> void:
	var data: Dictionary = Config.load_json(World.LANDMARKS_PATH)
	var city: CityLandmarks = CityLandmarks.from_dict(
		data, World.city_layout.columns, World.city_layout.rows
	)
	assert_array(city.errors()).is_empty()
	assert_int(city.landmarks().size()).is_greater_equal(3)
	assert_int(city.glorietas().size()).is_greater_equal(1)
	assert_int(city.river_row).is_not_equal(CityLandmarks.NO_INDEX)


func test_glorietas_river_and_lake() -> void:
	var data: Dictionary = {
		"landmarks": [{"id": "park", "cells": [[0, 0], [1, 0]], "lake": [1, 0]}],
		"glorietas": [{"cell": [1, 1], "name_key": "G", "texture": "angel"}],
		"river": {"row": 2, "name_key": "R"},
	}
	var city: CityLandmarks = CityLandmarks.from_dict(data, 4, 4)
	assert_array(city.errors()).is_empty()
	assert_that(city.landmarks()[0].lake).is_equal(Vector2i(1, 0))
	assert_that(city.glorietas()[0].cell).is_equal(Vector2i(1, 1))
	assert_bool(city.is_river(Vector2i(3, 2))).is_true()
	assert_bool(city.is_river(Vector2i(3, 1))).is_false()


func test_river_cannot_cross_a_landmark() -> void:
	var data: Dictionary = {
		"landmarks": [{"id": "park", "cells": [[0, 1]]}],
		"river": {"row": 1},
	}
	var city: CityLandmarks = CityLandmarks.from_dict(data, 4, 4)
	assert_int(city.errors().size()).is_equal(1)
	assert_int(city.river_row).is_equal(CityLandmarks.NO_INDEX)
