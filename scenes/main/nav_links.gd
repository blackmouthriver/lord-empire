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
	"goals": "GoalsPanel",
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
	_wire_goals(nav, toast)
	_wire_city_race(nav, toast)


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


## Pase y logros (HU-66, HU-67): "(!)" en Metas si hay premios del pase; avisos de logros y
## cofres de etapa.
static func _wire_goals(nav: NavBar, toast: Callable) -> void:
	var update: Callable = func() -> void: nav.set_alert("goals", SeasonPass.has_unclaimed())
	EventBus.season_pass_changed.connect(update)
	EventBus.achievement_unlocked.connect(
		func(id: String) -> void:
			var spec: AchievementRules.Spec = Achievements.rules().find(id)
			var text: String = _tr(spec.name_key) + " · " + GoalsPanel.reward_text(spec.reward)
			toast.call(_tr("ACH_UNLOCKED") % text, TOAST_SECONDS * 2.0)
	)
	EventBus.stage_chest_opened.connect(
		func(stage: int, reward: Reward) -> void:
			var title: String = _tr("STAGE_TITLE_%d" % (stage + 1))
			toast.call(
				_tr("CHEST_OPENED") % [title, GoalsPanel.reward_text(reward)], TOAST_SECONDS * 2.0
			)
	)
	update.call()


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)


## Lucha por la ciudad (HU-78): "(!)" en Rivales mientras el jugador está en peligro y aviso
## cada día que un rival domina.
static func _wire_city_race(nav: NavBar, toast: Callable) -> void:
	var update: Callable = func() -> void:
		nav.set_alert("rival", GameState.player_standing.in_danger())
	EventBus.city_shares_changed.connect(update)
	EventBus.player_in_danger.connect(
		func(days_left: int) -> void:
			toast.call(_tr("PLAYER_DANGER_TOAST") % days_left, TOAST_SECONDS * 2.0)
	)
	update.call()
