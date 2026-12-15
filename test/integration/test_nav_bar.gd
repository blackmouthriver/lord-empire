extends GdUnitTestSuite
## Integración: la barra de abajo con 5 pestañas (Mapa, Taxi, Empresa, Vida, Ajustes), su fila
## de secciones o capas y el aviso "(!)".

var _nav: NavBar
var _items: Array[String] = []
var _layers: Array[String] = []


func before_test() -> void:
	_items.clear()
	_layers.clear()
	_nav = auto_free(NavBar.new())
	add_child(_nav)
	_nav.item_pressed.connect(func(item: String) -> void: _items.append(item))
	_nav.layer_toggled.connect(
		func(layer: String, on: bool) -> void: _layers.append("%s=%s" % [layer, on])
	)


func test_starts_on_map_with_five_tabs() -> void:
	assert_str(_nav.current_tab()).is_equal(NavBar.MAP_TAB)
	assert_int(NavBar.TABS.size()).is_equal(5)
	assert_bool(_nav.is_layer_on("shops")).is_true()
	assert_bool(_nav.is_layer_on("routes")).is_false()
	assert_bool(_nav.is_layer_on("districts")).is_false()


func test_layers_toggle_and_report() -> void:
	_nav.set_layer("districts", true)
	_nav.set_layer("shops", false)
	assert_array(_layers).contains_exactly(["districts=true", "shops=false"])


func test_company_groups_fleet_shops_and_rival() -> void:
	var company: Array = NavBar.ITEMS["company"]
	assert_array(company).contains(["fleet", "shops", "rival"])
	assert_array(NavBar.ITEMS["life"]).contains(["home", "profile", "family", "rewards"])


func test_tab_press_selects_and_emits() -> void:
	var tabs: Array[String] = []
	_nav.tab_pressed.connect(func(tab: String) -> void: tabs.append(tab))
	var button: Button = _find_button(tr("NAV_COMPANY"))
	button.pressed.emit()
	assert_str(_nav.current_tab()).is_equal("company")
	assert_array(tabs).contains_exactly(["company"])


func test_alert_marks_item_and_tab() -> void:
	_nav.set_alert("rewards", true)
	assert_str(_nav.button_text("life/rewards")).is_equal(tr("NAV_ALERT") % tr("NAV_REWARDS"))
	assert_str(_nav.button_text("life")).is_equal(tr("NAV_ALERT") % tr("NAV_LIFE"))
	_nav.set_alert("rewards", false)
	assert_str(_nav.button_text("life")).is_equal(tr("NAV_LIFE"))


func test_every_tab_and_item_has_text_and_icon() -> void:
	for tab: String in NavBar.TABS:
		assert_bool(ResourceLoader.exists(NavBar.ICON_PATH % tab)).is_true()
		assert_str(tr(NavBar.TAB_KEYS[tab])).is_not_equal(NavBar.TAB_KEYS[tab])
		for item: String in NavBar.ITEMS[tab]:
			assert_str(tr(NavBar.ITEM_KEYS[item])).is_not_equal(NavBar.ITEM_KEYS[item])


func test_items_open_known_panels() -> void:
	for tab: String in NavBar.TABS:
		if tab == NavBar.MAP_TAB:
			continue
		for item: String in NavBar.ITEMS[tab]:
			assert_bool(NavLinks.ITEM_PANELS.has(item)).is_true()
	for item: String in NavLinks.TAB_DEFAULT.values():
		assert_bool(NavLinks.ITEM_PANELS.has(item)).is_true()


func _find_button(text: String) -> Button:
	for node: Node in _nav.find_children("*", "Button", true, false):
		if (node as Button).text == text:
			return node
	return null
