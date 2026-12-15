extends GdUnitTestSuite
## Pruebas de ManagerSpec y los gerentes del catálogo (HU-38).


func _data() -> Dictionary:
	return {"id": "chela", "name_key": "M", "hire_cost": 100, "salary_per_hour": 36, "skill": 0.5}


func test_manager_reads_and_validates() -> void:
	var manager: ManagerSpec = ManagerSpec.from_dict(_data())
	assert_float(manager.skill).is_equal(0.5)
	var better: Dictionary = _data()
	better["skill"] = 1.2
	assert_object(ManagerSpec.from_dict(better)).is_null()
	assert_object(ManagerSpec.from_dict({"id": "x"})).is_null()


func test_offline_net_is_less_than_active() -> void:
	var manager: ManagerSpec = ManagerSpec.from_dict(_data())
	# 1 hora: 200 × 0,5 − 36 de salario.
	assert_float(manager.offline_net(200.0, 3600.0)).is_equal(64.0)
	assert_float(manager.offline_net(10.0, 3600.0)).is_equal(-31.0)


func test_catalog_keeps_managers_and_checks_assignment() -> void:
	var shop: Dictionary = {
		"id": "fruit", "name_key": "F", "cost": 1, "income_per_minute": 1, "level_cost": 1
	}
	var other: Dictionary = shop.duplicate()
	other["id"] = "flowers"
	var catalog: ShopCatalog = ShopCatalog.from_list([shop, other], [_data(), _data(), 3])
	assert_int(catalog.managers().size()).is_equal(1)
	assert_object(catalog.find_manager("chela")).is_not_null()
	var one: Dictionary = {"fruit": {"level": 1, "price": 1, "manager": "chela"}}
	assert_bool(catalog.is_valid_state(one, 10)).is_true()
	var twice: Dictionary = one.duplicate(true)
	twice["flowers"] = {"level": 1, "price": 1, "manager": "chela"}
	assert_bool(catalog.is_valid_state(twice, 10)).is_false()
	var unknown: Dictionary = {"fruit": {"level": 1, "price": 1, "manager": "nadie"}}
	assert_bool(catalog.is_valid_state(unknown, 10)).is_false()
