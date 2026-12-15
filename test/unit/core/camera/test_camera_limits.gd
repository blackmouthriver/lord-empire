extends GdUnitTestSuite
## Pruebas de CameraLimits: zoom con tope y cámara siempre dentro del mapa.

const MAP: Rect2 = Rect2(0.0, 0.0, 2000.0, 3000.0)
const VIEWPORT: Vector2 = Vector2(720.0, 1280.0)


func test_clamp_zoom_respects_limits() -> void:
	assert_float(CameraLimits.clamp_zoom(3.0, 0.5, 2.0)).is_equal(2.0)
	assert_float(CameraLimits.clamp_zoom(0.1, 0.5, 2.0)).is_equal(0.5)
	assert_float(CameraLimits.clamp_zoom(1.2, 0.5, 2.0)).is_equal(1.2)


func test_min_zoom_to_fit_keeps_view_inside_map() -> void:
	# 720 / 2000 = 0.36 y 1280 / 3000 = 0.4266...: manda el eje más ajustado.
	var fit: float = CameraLimits.min_zoom_to_fit(VIEWPORT, MAP.size)
	assert_float(fit).is_equal_approx(1280.0 / 3000.0, 0.0001)


func test_center_inside_map_does_not_move() -> void:
	var center: Vector2 = Vector2(1000.0, 1500.0)
	assert_that(CameraLimits.clamp_center(center, VIEWPORT, 1.0, MAP)).is_equal(center)


func test_center_is_pushed_back_at_the_edges() -> void:
	var clamped: Vector2 = CameraLimits.clamp_center(Vector2(-500.0, 9000.0), VIEWPORT, 1.0, MAP)
	assert_that(clamped).is_equal(Vector2(360.0, 2360.0))


func test_zoomed_in_camera_can_go_closer_to_the_edge() -> void:
	var clamped: Vector2 = CameraLimits.clamp_center(Vector2(0.0, 0.0), VIEWPORT, 2.0, MAP)
	assert_that(clamped).is_equal(Vector2(180.0, 320.0))


func test_view_larger_than_map_is_centered() -> void:
	var small_map: Rect2 = Rect2(100.0, 100.0, 400.0, 400.0)
	var clamped: Vector2 = CameraLimits.clamp_center(Vector2(0.0, 0.0), VIEWPORT, 1.0, small_map)
	assert_that(clamped).is_equal(Vector2(300.0, 300.0))


func test_visible_rect_never_leaves_the_map() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1234
	for i: int in 200:
		var zoom: float = rng.randf_range(0.5, 2.0)
		var wanted: Vector2 = Vector2(
			rng.randf_range(-3000.0, 5000.0), rng.randf_range(-3000.0, 6000.0)
		)
		var center: Vector2 = CameraLimits.clamp_center(wanted, VIEWPORT, zoom, MAP)
		var visible: Rect2 = CameraLimits.visible_rect(center, VIEWPORT, zoom)
		assert_bool(MAP.grow(0.001).encloses(visible)).is_true()


func test_pinch_zoom_follows_finger_distance() -> void:
	assert_float(CameraLimits.pinch_zoom(1.0, 100.0, 200.0)).is_equal(2.0)
	assert_float(CameraLimits.pinch_zoom(1.0, 200.0, 100.0)).is_equal(0.5)
	assert_float(CameraLimits.pinch_zoom(1.5, 0.0, 100.0)).is_equal(1.5)


func test_follow_step_moves_part_of_the_way() -> void:
	var step: Vector2 = CameraLimits.follow_step(Vector2.ZERO, Vector2(100.0, 0.0), 0.1, 5.0)
	# 1 - e^(-5 × 0.1) ≈ 0.3935 del camino.
	assert_float(step.x).is_equal_approx(39.35, 0.01)
	assert_float(step.y).is_equal(0.0)


func test_follow_step_never_overshoots() -> void:
	var step: Vector2 = CameraLimits.follow_step(Vector2.ZERO, Vector2(100.0, 0.0), 100.0, 5.0)
	assert_float(step.x).is_equal_approx(100.0, 0.001)


func test_follow_step_is_frame_rate_independent() -> void:
	var at_30: Vector2 = Vector2.ZERO
	var at_60: Vector2 = Vector2.ZERO
	var target: Vector2 = Vector2(300.0, 200.0)
	for i: int in 30:
		at_30 = CameraLimits.follow_step(at_30, target, 1.0 / 30.0, 4.0)
	for i: int in 60:
		at_60 = CameraLimits.follow_step(at_60, target, 1.0 / 60.0, 4.0)
	assert_float(at_30.distance_to(at_60)).is_less(0.01)


func test_usable_size_leaves_out_the_bars() -> void:
	var usable: Vector2 = CameraLimits.usable_size(VIEWPORT, 148.0, 206.0)
	assert_that(usable).is_equal(Vector2(720.0, 926.0))


func test_usable_size_never_reaches_zero() -> void:
	assert_float(CameraLimits.usable_size(VIEWPORT, 900.0, 900.0).y).is_equal(1.0)


func test_inset_offset_moves_the_center_toward_the_bigger_bar() -> void:
	# Abajo hay 58 px más que arriba: el centro sube 29 px de pantalla (14,5 de mundo con zoom 2).
	var offset: Vector2 = CameraLimits.inset_offset(148.0, 206.0, 2.0)
	assert_that(offset).is_equal(Vector2(0.0, 14.5))


func test_edge_of_the_map_is_reachable_with_bars() -> void:
	# Con la vista útil, el borde de arriba del mapa queda justo bajo la barra de arriba.
	var usable: Vector2 = CameraLimits.usable_size(VIEWPORT, 148.0, 206.0)
	var center: Vector2 = CameraLimits.clamp_center(Vector2(0.0, 0.0), usable, 1.0, MAP)
	assert_that(center).is_equal(Vector2(360.0, 463.0))
