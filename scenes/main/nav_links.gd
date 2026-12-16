class_name NavLinks
extends RefCounted
## Conexiones de la barra de navegación (NavBar) con los paneles: qué abre cada pestaña y cada
## sección, las capas del mapa y el aviso "(!)" de los premios. Separado de main.gd para que no
## pase de 400 líneas.

## Sección que se abre al tocar cada pestaña. Mapa cierra todo; Ajustes abre sus ajustes.
const TAB_DEFAULT: Dictionary[String, String] = {
	"taxi": "car",
	"company": "fleet",
	"life": "profile",
	"settings": "settings",
}
## Panel de main que abre cada sección.
const ITEM_PANELS: Dictionary[String, String] = {
	"car": "CarPanel",
	"upgrades": "UpgradePanel",
	"agency": "RentalPanel",
	"gold": "GoldPanel",
	"fleet": "FleetPanel",
	"shops": "BusinessPanel",
	"districts": "DistrictsPanel",
	"rival": "RivalPanel",
	"hq": "HeadquartersPanel",
	"home": "HousingPanel",
	"profile": "ProfilePanel",
	"family": "FamilyPanel",
	"rewards": "TodayPanel",
	"settings": "SettingsPanel",
}
const TOAST_SECONDS: float = 2.0


## Conecta la barra de main con sus paneles. close_panels cierra todos los paneles;
## toast(text, seconds) muestra un aviso.
static func wire(main: Node, close_panels: Callable, toast: Callable) -> void:
	var nav: NavBar = main.get_node("%NavBar")
	var open_item: Callable = func(item: String) -> void:
		close_panels.call()
		main.get_node("%" + ITEM_PANELS[item]).call("open")
	nav.item_pressed.connect(open_item)
	nav.tab_pressed.connect(
		func(tab: String) -> void:
			if TAB_DEFAULT.has(tab):
				open_item.call(TAB_DEFAULT[tab])
			else:
				close_panels.call()
	)
	nav.layer_toggled.connect(_on_layer_toggled)
	var profile: ProfilePanel = main.get_node("%ProfilePanel")
	profile.rewards_requested.connect(open_item.bind("rewards"))
	var districts: DistrictsPanel = main.get_node("%DistrictsPanel")
	districts.map_requested.connect(
		func() -> void:
			districts.hide()
			nav.select_tab(NavBar.MAP_TAB)
			nav.set_layer("districts", true)
	)
	_wire_rewards(nav, toast)


## Cada capa del mapa avisa a su dibujo por el EventBus (solo es vista).
static func _on_layer_toggled(layer: String, on: bool) -> void:
	match layer:
		"routes":
			EventBus.routes_view_toggled.emit(on)
		"shops":
			EventBus.shops_view_toggled.emit(on)
		"districts":
			EventBus.districts_view_toggled.emit(on)


## Premios del día y desafíos (HU-25, HU-26): "(!)" en Vida y Premios si hay algo por reclamar.
static func _wire_rewards(nav: NavBar, toast: Callable) -> void:
	var update: Callable = func() -> void:
		nav.set_alert("rewards", Rewards.can_claim_daily() or Challenges.has_unclaimed())
	EventBus.daily_claimed.connect(
		func(day: int) -> void:
			update.call()
			toast.call(_tr("DAILY_CLAIMED") % day, TOAST_SECONDS)
	)
	EventBus.challenges_changed.connect(update)
	EventBus.challenge_completed.connect(
		func(challenge: Challenge) -> void:
			toast.call(
				_tr("CHALLENGE_DONE") % (_tr(challenge.spec.text_key) % challenge.target),
				TOAST_SECONDS
			)
	)
	update.call()


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
