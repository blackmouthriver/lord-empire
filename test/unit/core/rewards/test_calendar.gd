extends GdUnitTestSuite
## Pruebas de Calendar: el día cambia a la medianoche del jugador.


func test_local_day_uses_the_time_zone() -> void:
	# 2026-12-15 04:00 UTC = 2026-12-14 23:00 en Bogotá (UTC-5).
	var unix: float = 20437.0 * Calendar.DAY_S + 4.0 * 3600.0
	assert_int(Calendar.local_day(unix, 0.0)).is_equal(20437)
	assert_int(Calendar.local_day(unix, -5.0 * 3600.0)).is_equal(20436)
	assert_int(Calendar.local_day(unix + 3600.0, -5.0 * 3600.0)).is_equal(20437)
