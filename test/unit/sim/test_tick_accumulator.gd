extends GdUnitTestSuite
## Pruebas de TickAccumulator: siempre 10 ticks por segundo, sin importar los cuadros por segundo.

const TICKS_PER_SECOND: int = 10
const MAX_TICKS_PER_FRAME: int = 10


func _ticks_in_one_second(fps: int) -> int:
	var accumulator: TickAccumulator = TickAccumulator.new(TICKS_PER_SECOND, MAX_TICKS_PER_FRAME)
	var total: int = 0
	for i: int in fps:
		total += accumulator.add(1.0 / fps)
	return total


func test_ten_ticks_per_second_at_any_frame_rate() -> void:
	for fps: int in [20, 30, 45, 60, 90, 120]:
		assert_int(_ticks_in_one_second(fps)).is_equal(TICKS_PER_SECOND)


func test_slow_frame_runs_several_ticks_and_keeps_the_rest() -> void:
	var accumulator: TickAccumulator = TickAccumulator.new(TICKS_PER_SECOND, MAX_TICKS_PER_FRAME)
	assert_int(accumulator.add(0.35)).is_equal(3)
	assert_int(accumulator.add(0.05)).is_equal(1)


func test_tick_length_is_fixed() -> void:
	var accumulator: TickAccumulator = TickAccumulator.new(TICKS_PER_SECOND, MAX_TICKS_PER_FRAME)
	assert_float(accumulator.tick_seconds()).is_equal_approx(0.1, 0.000001)


func test_huge_pause_is_capped_to_avoid_freezing() -> void:
	var accumulator: TickAccumulator = TickAccumulator.new(TICKS_PER_SECOND, MAX_TICKS_PER_FRAME)
	assert_int(accumulator.add(30.0)).is_equal(MAX_TICKS_PER_FRAME)
	# Lo que sobra del tope se descarta: la siguiente vuelta empieza limpia.
	assert_int(accumulator.add(0.0)).is_equal(0)
