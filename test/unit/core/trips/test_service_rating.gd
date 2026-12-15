extends GdUnitTestSuite
## Pruebas de ServiceRating (HU-58).

const SETTINGS: Dictionary = {
	"min_comfort": 1, "uncomfortable_stars": 1, "late_pickup_stars": 1, "late_stars": 2
}
const REPUTATION: Array = [-2, -1, 0, 1, 2]


func test_perfect_trip_is_five_stars() -> void:
	var rating: ServiceRating = ServiceRating.rate(true, false, false, 2, SETTINGS)
	assert_int(rating.stars).is_equal(5)
	assert_int(rating.issue).is_equal(ServiceRating.Issue.NONE)
	assert_int(rating.reputation_delta(REPUTATION)).is_equal(2)
	assert_str(rating.comment_key()).is_equal("SERVICE_COMMENT_STARS_5")


func test_basic_taxi_gives_less() -> void:
	var rating: ServiceRating = ServiceRating.rate(true, false, false, 0, SETTINGS)
	assert_int(rating.stars).is_equal(4)
	assert_str(rating.comment_key()).is_equal("SERVICE_COMMENT_UNCOMFORTABLE")


func test_late_trip_loses_stars() -> void:
	var rating: ServiceRating = ServiceRating.rate(false, false, false, 0, SETTINGS)
	assert_int(rating.stars).is_equal(2)
	assert_int(rating.reputation_delta(REPUTATION)).is_equal(-1)
	assert_str(rating.comment_key()).is_equal("SERVICE_COMMENT_LATE")


func test_late_pickup_always_lowers_reputation() -> void:
	var rating: ServiceRating = ServiceRating.rate(true, true, false, 2, SETTINGS)
	assert_int(rating.stars).is_equal(4)
	assert_int(rating.reputation_delta(REPUTATION)).is_equal(-1)
	assert_str(rating.comment_key()).is_equal("SERVICE_COMMENT_LATE_PICKUP")


func test_out_of_fuel_is_one_star() -> void:
	var rating: ServiceRating = ServiceRating.rate(true, false, true, 2, SETTINGS)
	assert_int(rating.stars).is_equal(1)
	assert_int(rating.reputation_delta(REPUTATION)).is_equal(-2)
	assert_str(rating.comment_key()).is_equal("SERVICE_COMMENT_OUT_OF_FUEL")


func test_stars_never_below_one() -> void:
	var rating: ServiceRating = ServiceRating.rate(false, true, false, 0, SETTINGS)
	assert_int(rating.stars).is_equal(1)


func test_average() -> void:
	assert_float(ServiceRating.average(9, 2)).is_equal(4.5)
	assert_float(ServiceRating.average(0, 0)).is_equal(0.0)
