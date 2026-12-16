extends GdUnitTestSuite
## Pruebas de CityShare (HU-77 a HU-79): parte de la ciudad, rival más grande, valor y peligro.

const P: int = ZoneBoard.Owner.PLAYER
const N: int = ZoneBoard.Owner.NONE


func test_districts_and_shops_make_the_share() -> void:
	var r0: int = ZoneBoard.rival_owner(0)
	var r1: int = ZoneBoard.rival_owner(1)
	var owners: PackedInt32Array = PackedInt32Array([P, r0, r0, N])
	# 4 barrios + 4 negocios × 0,5 = 6 de total.
	var shares: PackedFloat32Array = CityShare.shares(owners, PackedInt32Array([r1, P]), 4, 2, 0.5)
	assert_int(shares.size()).is_equal(3)
	assert_float(shares[0]).is_equal_approx(1.5 / 6.0, 0.0001)
	assert_float(shares[1]).is_equal_approx(2.0 / 6.0, 0.0001)
	assert_float(shares[2]).is_equal_approx(0.5 / 6.0, 0.0001)


func test_empty_city_has_no_share() -> void:
	var shares: PackedFloat32Array = CityShare.shares(
		PackedInt32Array(), PackedInt32Array(), 0, 3, 0.5
	)
	assert_array(Array(shares)).is_equal([0.0, 0.0, 0.0, 0.0])
	assert_int(CityShare.top_rival(shares)).is_equal(-1)


func test_unknown_owners_are_ignored() -> void:
	var owners: PackedInt32Array = PackedInt32Array([ZoneBoard.rival_owner(5), P])
	var shares: PackedFloat32Array = CityShare.shares(owners, PackedInt32Array(), 0, 1, 0.5)
	assert_float(shares[0]).is_equal_approx(0.5, 0.0001)
	assert_float(shares[1]).is_equal(0.0)


func test_top_rival_skips_the_player() -> void:
	var shares: PackedFloat32Array = PackedFloat32Array([0.9, 0.05, 0.05])
	assert_int(CityShare.top_rival(shares)).is_equal(0)
	shares = PackedFloat32Array([0.1, 0.2, 0.3])
	assert_int(CityShare.top_rival(shares)).is_equal(1)


func test_company_value_adds_cars_districts_and_shops() -> void:
	assert_float(CityShare.company_value(2, 3, 1000.0, 500.0, 100.0)).is_equal(2300.0)
	assert_float(CityShare.company_value(-1, -1, -5.0, 500.0, 100.0)).is_equal(0.0)


func test_danger_is_a_fraction_of_the_limit() -> void:
	assert_float(CityShare.danger(1, 4)).is_equal(0.25)
	assert_float(CityShare.danger(9, 3)).is_equal(1.0)
	assert_float(CityShare.danger(-2, 0)).is_equal(0.0)
