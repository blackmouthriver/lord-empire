extends GdUnitTestSuite
## Pruebas de TripPreview.


func test_can_accept_only_when_check_is_ok() -> void:
	var order: Order = Order.new(1, 0, 1, 1)
	assert_bool(TripPreview.new(order, 2, TripRules.AcceptCheck.OK, false).can_accept()).is_true()
	assert_bool(TripPreview.new(order, 2, TripRules.AcceptCheck.BUSY, true).can_accept()).is_false()
