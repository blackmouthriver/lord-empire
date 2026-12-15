extends GdUnitTestSuite
## Pruebas de Trip: fases del viaje y momento límite.


func _order() -> Order:
	var order: Order = Order.new(1, 4, 9, 5)
	order.time_limit_s = 30.0
	return order


func test_starts_going_to_pickup() -> void:
	var trip: Trip = Trip.new(_order(), 100.0)
	assert_int(trip.phase).is_equal(Trip.Phase.TO_PICKUP)
	assert_int(trip.current_target()).is_equal(4)
	assert_float(trip.deadline()).is_equal(130.0)


func test_after_pickup_goes_to_destination() -> void:
	var trip: Trip = Trip.new(_order(), 100.0)
	trip.pick_up()
	assert_int(trip.phase).is_equal(Trip.Phase.TO_DESTINATION)
	assert_int(trip.current_target()).is_equal(9)


func test_is_late_after_deadline() -> void:
	var trip: Trip = Trip.new(_order(), 100.0)
	assert_bool(trip.is_late(130.0)).is_false()
	assert_bool(trip.is_late(130.1)).is_true()


func test_pause_moves_the_deadline() -> void:
	var trip: Trip = Trip.new(_order(), 100.0)
	trip.pause_for(600.0)
	assert_float(trip.deadline()).is_equal(730.0)
	assert_bool(trip.is_late(700.0)).is_false()


func test_negative_pause_changes_nothing() -> void:
	var trip: Trip = Trip.new(_order(), 100.0)
	trip.pause_for(-50.0)
	assert_float(trip.deadline()).is_equal(130.0)


func test_waits_at_pickup_without_running_the_clock() -> void:
	var trip: Trip = Trip.new(_order(), 100.0)
	trip.arrive_at_pickup()
	assert_int(trip.phase).is_equal(Trip.Phase.AT_PICKUP)
	assert_int(trip.current_target()).is_equal(4)
	assert_bool(trip.wait_at_pickup(3.0, 8.0)).is_false()
	assert_float(trip.deadline()).is_equal(133.0)
	assert_bool(trip.late_pickup).is_false()


func test_too_long_at_pickup_counts_as_late_pickup() -> void:
	var trip: Trip = Trip.new(_order(), 100.0)
	assert_bool(trip.wait_at_pickup(10.0, 8.0)).is_false()
	trip.arrive_at_pickup()
	assert_bool(trip.wait_at_pickup(8.0, 8.0)).is_true()
	assert_bool(trip.late_pickup).is_true()
