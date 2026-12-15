extends GdUnitTestSuite
## Integración (HU-40): comprar propiedades para arrendar, cobrar el arriendo cada día,
## servicios, decisiones de inquilinos y venta con plusvalía.

const LOFT: String = "loft_juarez"


func before_test() -> void:
	Economy.start()
	Zones.start()
	Rentals.start()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 40
	Rentals.set_rng(rng)
	GameState.add_money(BigNumber.from_float(1e6))


func after_test() -> void:
	Rentals.start()
	Zones.start()
	Economy.start()


func test_buy_and_collect_rent_each_day() -> void:
	assert_bool(Rentals.can_buy(LOFT)).is_true()
	assert_bool(Rentals.buy(LOFT)).is_true()
	assert_bool(Rentals.buy(LOFT)).is_false()
	Rentals.owned(LOFT).admin = true
	var money: float = GameState.money.to_float()
	Rentals.advance(Housing.day_seconds())
	var info: RentalSpec = Rentals.spec(LOFT)
	var expected: float = (
		info.rent_per_day
		- RentalProperty.admin_cost(
			info.rent_per_day, info.services_per_day, Config.get_section("properties")
		)
	)
	if Rentals.owned(LOFT).event == RentalProperty.Event.NONE:
		assert_float(GameState.money.to_float() - money).is_equal_approx(expected, 0.01)


func test_without_admin_services_are_paid_by_hand() -> void:
	Rentals.buy(LOFT)
	Rentals.advance(Housing.day_seconds())
	var due: float = Rentals.owned(LOFT).unpaid_services
	assert_float(due).is_greater(0.0)
	var money: float = GameState.money.to_float()
	assert_bool(Rentals.pay_services(LOFT)).is_true()
	assert_float(money - GameState.money.to_float()).is_equal_approx(due, 0.01)
	assert_bool(Rentals.pay_services(LOFT)).is_false()


func test_tenant_event_needs_a_choice() -> void:
	Rentals.buy(LOFT)
	Rentals.owned(LOFT).event = RentalProperty.Event.DAMAGE
	assert_bool(Rentals.decide(LOFT, RentalProperty.Choice.WAIT)).is_false()
	var money: float = GameState.money.to_float()
	assert_bool(Rentals.decide(LOFT, RentalProperty.Choice.REPAIR)).is_true()
	assert_float(GameState.money.to_float()).is_less(money)
	assert_int(Rentals.owned(LOFT).event).is_equal(RentalProperty.Event.NONE)


func test_sells_for_more_in_a_dominated_district() -> void:
	Rentals.buy(LOFT)
	var plain: float = Rentals.sale_price(LOFT)
	var cell: Vector2i = World.city_graph.node_grid_position(Rentals.spec(LOFT).node)
	Zones.board().add_player(World.district_map.index_at(cell))
	assert_float(Rentals.sale_price(LOFT)).is_greater(plain)
	var money: float = GameState.money.to_float()
	assert_bool(Rentals.sell(LOFT)).is_true()
	assert_float(GameState.money.to_float()).is_greater(money)
	assert_object(Rentals.owned(LOFT)).is_null()


func test_rentals_are_saved() -> void:
	SaveGame.set_storage(MemorySaveStorage.new())
	Rentals.buy(LOFT)
	Rentals.owned(LOFT).admin = true
	assert_bool(SaveGame.save_game()).is_true()
	Rentals.start()
	SaveGame.load_game()
	assert_object(Rentals.owned(LOFT)).is_not_null()
	assert_bool(Rentals.owned(LOFT).admin).is_true()
