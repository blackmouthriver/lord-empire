extends GdUnitTestSuite
## Pruebas de ZoneBoard (HU-35): quién controla cada barrio en la ventana de días.


func _board() -> ZoneBoard:
	return ZoneBoard.new(3, 100.0, 2)


func test_more_trips_takes_the_district() -> void:
	var board: ZoneBoard = _board()
	assert_int(board.owner(0)).is_equal(ZoneBoard.Owner.NONE)
	assert_bool(board.add_rival(0)).is_true()
	assert_int(board.owner(0)).is_equal(ZoneBoard.Owner.RIVAL)
	assert_int(board.trips_to_win(0)).is_equal(2)
	assert_bool(board.add_player(0)).is_false()
	# Empate: se queda el dueño anterior.
	assert_int(board.owner(0)).is_equal(ZoneBoard.Owner.RIVAL)
	assert_bool(board.add_player(0)).is_true()
	assert_int(board.owner(0)).is_equal(ZoneBoard.Owner.PLAYER)
	assert_int(board.trips_to_win(0)).is_equal(0)
	assert_int(board.trips_to_win(1)).is_equal(1)
	assert_int(board.player_count()).is_equal(1)
	assert_bool(board.add_player(7)).is_false()
	assert_int(board.owner(-1)).is_equal(ZoneBoard.Owner.NONE)


func test_old_days_leave_the_window() -> void:
	var board: ZoneBoard = _board()
	board.add_player(1)
	assert_array(board.advance(100.0)).is_empty()
	assert_int(board.player_trips(1)).is_equal(1)
	board.add_rival(2)
	# Al pasar el segundo día se borra el primero: el jugador pierde el barrio 1.
	var changed: Array[int] = board.advance(150.0)
	assert_array(changed).contains_exactly([1])
	assert_int(board.owner(1)).is_equal(ZoneBoard.Owner.NONE)
	assert_int(board.rival_trips(2)).is_equal(1)
	assert_float(board.elapsed_s).is_equal(50.0)


func test_income_per_owned_district() -> void:
	assert_float(ZoneBoard.income(2, 30.0, 60.0)).is_equal(60.0)
	assert_float(ZoneBoard.income(0, 30.0, 60.0)).is_equal(0.0)
	assert_float(ZoneBoard.income(1, 30.0, -5.0)).is_equal(0.0)


func test_save_and_restore() -> void:
	var board: ZoneBoard = _board()
	board.add_player(0)
	board.advance(130.0)
	board.add_rival(2)
	var copy: ZoneBoard = _board()
	assert_bool(copy.restore(board.to_dict())).is_true()
	assert_int(copy.owner(0)).is_equal(ZoneBoard.Owner.PLAYER)
	assert_int(copy.owner(2)).is_equal(ZoneBoard.Owner.RIVAL)
	assert_int(copy.slot).is_equal(1)
	assert_float(copy.elapsed_s).is_equal(30.0)


func test_bad_save_starts_over() -> void:
	var board: ZoneBoard = _board()
	board.add_player(0)
	var data: Dictionary = board.to_dict()
	data["owners"] = [1, 9, 0]
	var copy: ZoneBoard = _board()
	assert_bool(copy.restore(data)).is_false()
	assert_int(copy.player_trips(0)).is_equal(0)
	data = board.to_dict()
	data["player"] = [[1, 0, 0]]
	assert_bool(copy.restore(data)).is_false()
	data = board.to_dict()
	data["slot"] = 5
	assert_bool(copy.restore(data)).is_false()
	assert_bool(copy.restore({})).is_false()


func test_several_rivals_compete() -> void:
	var board: ZoneBoard = ZoneBoard.new(2, 100.0, 2, 3)
	board.add_rival(0, 1)
	assert_int(board.owner(0)).is_equal(ZoneBoard.rival_owner(1))
	board.add_rival(0, 2)
	# Empate entre dos rivales: se queda el primero que lo tenía.
	assert_int(board.owner(0)).is_equal(ZoneBoard.rival_owner(1))
	board.add_rival(0, 2)
	assert_int(board.owner(0)).is_equal(ZoneBoard.rival_owner(2))
	assert_int(board.rival_trips(0)).is_equal(2)
	assert_int(board.rival_trips(0, 1)).is_equal(1)
	assert_int(board.rival_trips(0, 9)).is_equal(0)
	assert_int(board.trips_to_win(0)).is_equal(3)
	assert_int(board.count_of(ZoneBoard.rival_owner(2))).is_equal(1)
	assert_bool(board.add_rival(1, 5)).is_false()


func test_rival_owner_and_back() -> void:
	assert_int(ZoneBoard.rival_owner(0)).is_equal(ZoneBoard.Owner.RIVAL)
	assert_int(ZoneBoard.rival_of(ZoneBoard.rival_owner(2))).is_equal(2)
	assert_int(ZoneBoard.rival_of(ZoneBoard.Owner.PLAYER)).is_equal(-1)
	assert_int(ZoneBoard.rival_of(ZoneBoard.Owner.NONE)).is_equal(-1)


func test_transfer_gives_the_rival_to_the_player() -> void:
	var board: ZoneBoard = ZoneBoard.new(2, 100.0, 2, 2)
	board.add_rival(0, 1)
	board.add_rival(0, 1)
	board.add_rival(1, 0)
	board.transfer_rival(1)
	assert_int(board.owner(0)).is_equal(ZoneBoard.Owner.PLAYER)
	assert_int(board.player_trips(0)).is_equal(2)
	assert_int(board.rival_trips(0, 1)).is_equal(0)
	assert_int(board.owner(1)).is_equal(ZoneBoard.Owner.RIVAL)
	board.transfer_rival(7)
	assert_int(board.player_count()).is_equal(1)


func test_more_rivals_are_saved_and_old_saves_load() -> void:
	var board: ZoneBoard = ZoneBoard.new(3, 100.0, 2, 3)
	board.add_rival(1, 2)
	var data: Dictionary = board.to_dict()
	var copy: ZoneBoard = ZoneBoard.new(3, 100.0, 2, 3)
	assert_bool(copy.restore(data)).is_true()
	assert_int(copy.owner(1)).is_equal(ZoneBoard.rival_owner(2))
	assert_int(copy.rival_trips(1, 2)).is_equal(1)
	data.erase("more_rivals")
	data["owners"] = [0, 2, 0]
	assert_bool(copy.restore(data)).is_true()
	assert_int(copy.rival_trips(1, 2)).is_equal(0)
	data["owners"] = [0, 9, 0]
	assert_bool(copy.restore(data)).is_false()
