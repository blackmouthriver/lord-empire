extends GdUnitTestSuite
## Pruebas de RentalProperty (HU-40): arriendo, servicios, eventos de inquilinos y venta.

const SETTINGS: Dictionary = {
	"admin_fee_ratio": 0.1,
	"max_unpaid_days": 2,
	"value_loss_per_unpaid_day": 0.1,
	"event_chance": 0.0,
	"keep_not_paying_chance": 0.0,
	"evict_days": 1,
	"repair_ratio": 0.05,
	"damage_value_loss": 0.08,
	"renew_raise": 0.1,
	"leave_on_raise_chance": 0.0,
	"sell_ratio": 0.8,
	"dominated_bonus": 0.25,
}


func _rng() -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 40
	return rng


func test_rent_comes_in_and_services_pile_up() -> void:
	var home: RentalProperty = RentalProperty.new(1000.0)
	assert_float(home.end_day(100.0, 20.0, SETTINGS, _rng())).is_equal(100.0)
	assert_float(home.unpaid_services).is_equal(20.0)
	home.end_day(100.0, 20.0, SETTINGS, _rng())
	assert_float(home.value).is_equal(1000.0)
	# Pasados 2 días sin pagar servicios pierde valor.
	home.end_day(100.0, 20.0, SETTINGS, _rng())
	assert_float(home.value).is_equal_approx(900.0, 0.01)
	assert_float(home.pay_services()).is_equal(60.0)
	assert_int(home.unpaid_days).is_equal(0)


func test_admin_keeps_services_paid() -> void:
	var home: RentalProperty = RentalProperty.new(1000.0)
	home.admin = true
	home.end_day(100.0, 20.0, SETTINGS, _rng())
	assert_float(home.unpaid_services).is_equal(0.0)
	assert_float(RentalProperty.admin_cost(100.0, 20.0, SETTINGS)).is_equal_approx(30.0, 0.001)


func test_events_appear_and_need_a_fitting_choice() -> void:
	var settings: Dictionary = SETTINGS.duplicate()
	settings["event_chance"] = 1.0
	var home: RentalProperty = RentalProperty.new(1000.0)
	home.end_day(100.0, 0.0, settings, _rng())
	assert_int(home.event).is_not_equal(RentalProperty.Event.NONE)
	home.event = RentalProperty.Event.NO_PAY
	assert_float(home.end_day(100.0, 0.0, SETTINGS, _rng())).is_equal(0.0)
	assert_bool(home.decide(RentalProperty.Choice.REPAIR, SETTINGS, _rng())).is_false()
	assert_bool(home.decide(RentalProperty.Choice.EVICT, SETTINGS, _rng())).is_true()
	assert_int(home.vacant_days).is_equal(1)
	assert_float(home.end_day(100.0, 0.0, SETTINGS, _rng())).is_equal(0.0)
	assert_float(home.end_day(100.0, 0.0, SETTINGS, _rng())).is_equal(100.0)


func test_damage_and_renewal_choices() -> void:
	var home: RentalProperty = RentalProperty.new(1000.0)
	home.event = RentalProperty.Event.DAMAGE
	assert_float(home.choice_cost(RentalProperty.Choice.REPAIR, SETTINGS)).is_equal(50.0)
	assert_bool(home.decide(RentalProperty.Choice.IGNORE, SETTINGS, _rng())).is_true()
	assert_float(home.value).is_equal_approx(920.0, 0.01)
	home.event = RentalProperty.Event.RENEW
	assert_bool(home.fits(RentalProperty.Choice.RAISE)).is_true()
	assert_bool(home.decide(RentalProperty.Choice.RAISE, SETTINGS, _rng())).is_true()
	assert_float(home.rent_factor).is_equal_approx(1.1, 0.001)
	home.event = RentalProperty.Event.NO_PAY
	assert_bool(home.decide(RentalProperty.Choice.WAIT, SETTINGS, _rng())).is_true()
	assert_int(home.event).is_equal(RentalProperty.Event.NONE)


func test_sale_price_is_higher_in_a_dominated_district() -> void:
	var home: RentalProperty = RentalProperty.new(1000.0)
	assert_float(home.sale_price(false, SETTINGS)).is_equal(800.0)
	assert_float(home.sale_price(true, SETTINGS)).is_equal(1000.0)


func test_save_round_trip() -> void:
	var home: RentalProperty = RentalProperty.new(1000.0)
	home.admin = true
	home.event = RentalProperty.Event.RENEW
	home.vacant_days = 2
	var back: RentalProperty = RentalProperty.from_dict(home.to_dict())
	assert_bool(back.admin).is_true()
	assert_int(back.event).is_equal(RentalProperty.Event.RENEW)
	assert_int(back.vacant_days).is_equal(2)
	var bad: Dictionary = home.to_dict()
	bad["event"] = 9
	assert_object(RentalProperty.from_dict(bad)).is_null()
	bad["event"] = 0
	bad["admin"] = 1
	assert_object(RentalProperty.from_dict(bad)).is_null()
