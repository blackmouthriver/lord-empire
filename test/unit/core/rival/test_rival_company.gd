extends GdUnitTestSuite
## Pruebas de RivalCompany (HU-55): empresas rivales desde config.

const STYLES: Dictionary = {
	"aggressive": {"decision_s": 3, "efficiency": 0.5, "min_distance": 0},
}


func _data() -> Dictionary:
	return {
		"id": "halcon",
		"name_key": "RIVAL_HALCON",
		"color": "#e08a1e",
		"base_node": 12,
		"personality": "aggressive",
		"taxis_by_stage": [0, 1, 2],
	}


func test_reads_a_company() -> void:
	var company: RivalCompany = RivalCompany.from_dict(_data(), STYLES)
	assert_str(company.id).is_equal("halcon")
	assert_int(company.base_node).is_equal(12)
	assert_str(company.personality.id).is_equal("aggressive")
	assert_float(company.color.r).is_greater(0.8)
	assert_int(company.taxis_for_stage(0)).is_equal(0)
	assert_int(company.taxis_for_stage(9)).is_equal(2)
	assert_bool(company.buyable).is_true()


func test_rejects_bad_companies() -> void:
	for key: String in ["id", "color", "personality", "taxis_by_stage", "base_node"]:
		var data: Dictionary = _data()
		data.erase(key)
		assert_object(RivalCompany.from_dict(data, STYLES)).is_null()
	var bad_color: Dictionary = _data()
	bad_color["color"] = "nada"
	assert_object(RivalCompany.from_dict(bad_color, STYLES)).is_null()
	var bad_sale: Dictionary = _data()
	bad_sale["buyable"] = "si"
	assert_object(RivalCompany.from_dict(bad_sale, STYLES)).is_null()
	var bad_taxis: Dictionary = _data()
	bad_taxis["taxis_by_stage"] = [1, -1]
	assert_object(RivalCompany.from_dict(bad_taxis, STYLES)).is_null()


func test_list_from_config() -> void:
	var other: Dictionary = _data()
	other["id"] = "valle"
	var section: Dictionary = {"companies": [_data(), other], "personalities": STYLES}
	assert_int(RivalCompany.list_from(section).size()).is_equal(2)
	section["companies"] = [_data(), _data()]
	assert_array(RivalCompany.list_from(section)).is_empty()
	assert_array(RivalCompany.list_from({})).is_empty()


func test_real_config_is_valid() -> void:
	var section: Dictionary = Config.get_section("rival")
	var companies: Array[RivalCompany] = RivalCompany.list_from(section)
	assert_int(companies.size()).is_equal(3)
	for company: RivalCompany in companies:
		assert_bool(World.city_graph.has_node(company.base_node)).is_true()


func test_reads_the_founding_year() -> void:
	assert_int(RivalCompany.from_dict(_data(), STYLES).founded_year).is_equal(0)
	var data: Dictionary = _data()
	data["founded"] = 1987
	assert_int(RivalCompany.from_dict(data, STYLES).founded_year).is_equal(1987)
	data["founded"] = -3
	assert_object(RivalCompany.from_dict(data, STYLES)).is_null()
