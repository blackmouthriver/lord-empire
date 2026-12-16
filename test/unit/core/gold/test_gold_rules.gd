extends GdUnitTestSuite
## Pruebas de GoldRules (HU-64).

const DATA: Dictionary = {
	"repair_cost": 3,
	"refuel_cost": 2,
	"offline_hour_cost": 10,
	"offline_hour_growth": 1.5,
	"offline_max_extra_hours": 3,
	"paints":
	[
		{"id": "classic", "name_key": "PAINT_CLASSIC", "color": "#f5c518", "cost": 0},
		{"id": "pink", "name_key": "PAINT_PINK", "color": "#e5007e", "cost": 5},
		{"bad": true},
	],
}


func test_from_dict_reads_prices() -> void:
	var rules: GoldRules = GoldRules.from_dict(DATA)
	assert_int(rules.repair_cost).is_equal(3)
	assert_int(rules.refuel_cost).is_equal(2)


func test_offline_hours_cost_more_until_the_cap() -> void:
	var rules: GoldRules = GoldRules.from_dict(DATA)
	assert_int(rules.next_offline_hour_cost(0)).is_equal(10)
	assert_int(rules.next_offline_hour_cost(1)).is_equal(15)
	assert_int(rules.next_offline_hour_cost(3)).is_equal(-1)


func test_paints_keep_order_and_skip_bad_entries() -> void:
	var rules: GoldRules = GoldRules.from_dict(DATA)
	assert_array(rules.paint_ids()).contains_exactly(["classic", "pink"])
	assert_str(rules.default_paint()).is_equal("classic")
	assert_bool(rules.has_paint("pink")).is_true()
	assert_bool(rules.has_paint("blue")).is_false()


func test_paint_details() -> void:
	var rules: GoldRules = GoldRules.from_dict(DATA)
	assert_int(rules.paint_cost("pink")).is_equal(5)
	assert_int(rules.paint_cost("blue")).is_equal(0)
	assert_str(rules.paint_name_key("pink")).is_equal("PAINT_PINK")
	assert_bool(rules.paint_color("pink").is_equal_approx(Color("#e5007e"))).is_true()
	assert_bool(rules.paint_color("blue").is_equal_approx(Color.WHITE)).is_true()


func test_empty_config_is_safe() -> void:
	var rules: GoldRules = GoldRules.from_dict({})
	assert_str(rules.default_paint()).is_empty()
	assert_int(rules.next_offline_hour_cost(0)).is_equal(-1)
