extends GdUnitTestSuite
## Pruebas de DriverJob: manejar, entregar una sola vez, descansar y llegar tarde.


func _job(drive_s: float = 10.0, rest_s: float = 5.0) -> DriverJob:
	var order: Order = Order.new(1, 2, 4, 2)
	order.time_limit_s = 12.0
	return DriverJob.new(order, [0, 1, 2, 3, 4] as Array[int], drive_s, rest_s)


func test_delivers_once_when_drive_time_passes() -> void:
	var job: DriverJob = _job()
	assert_bool(job.advance(9.9)).is_false()
	assert_bool(job.is_driving()).is_true()
	assert_bool(job.advance(0.2)).is_true()
	assert_bool(job.is_driving()).is_false()
	assert_bool(job.advance(1.0)).is_false()


func test_rests_before_finishing() -> void:
	var job: DriverJob = _job()
	job.advance(12.0)
	assert_bool(job.is_finished()).is_false()
	job.advance(3.0)
	assert_bool(job.is_finished()).is_true()


func test_big_step_delivers_and_finishes() -> void:
	var job: DriverJob = _job()
	assert_bool(job.advance(100.0)).is_true()
	assert_bool(job.is_finished()).is_true()


func test_driven_seconds_stop_at_drive_time() -> void:
	var job: DriverJob = _job()
	job.advance(4.0)
	assert_float(job.driven_seconds()).is_equal(4.0)
	job.advance(10.0)
	assert_float(job.driven_seconds()).is_equal(10.0)


func test_end_node_and_late() -> void:
	assert_int(_job().end_node()).is_equal(4)
	assert_bool(_job(10.0).is_late()).is_false()
	assert_bool(_job(13.0).is_late()).is_true()


func test_rest_for_efficiency() -> void:
	# Con 60 % de rendimiento, 30 s de manejo llevan 20 s de descanso (30 / 50 = 0.6).
	assert_float(DriverJob.rest_for(30.0, 0.6)).is_equal_approx(20.0, 0.0001)
	assert_float(DriverJob.rest_for(30.0, 1.0)).is_equal(0.0)
	assert_float(DriverJob.rest_for(30.0, 0.0)).is_equal(0.0)


func test_pickup_is_waited_until_the_taxi_arrives() -> void:
	var job: DriverJob = DriverJob.new(Order.new(1, 0, 3, 3), [0, 1, 2, 3], 10.0, 0.0)
	assert_bool(job.needs_pickup()).is_false()
	job.wait_pickup(4.0)
	job.advance(3.0)
	assert_bool(job.needs_pickup()).is_false()
	job.advance(1.0)
	assert_bool(job.needs_pickup()).is_true()
	job.picked = true
	assert_bool(job.needs_pickup()).is_false()
	job.wait_pickup(50.0)
	assert_float(job.pickup_s).is_equal(10.0)


func test_path_blocks_uses_real_blocks_when_known() -> void:
	var job: DriverJob = DriverJob.new(Order.new(1, 0, 2, 2), [0, 1, 2] as Array[int], 1.0, 0.0)
	assert_int(job.path_blocks()).is_equal(2)
	job.blocks = 7
	assert_int(job.path_blocks()).is_equal(7)
