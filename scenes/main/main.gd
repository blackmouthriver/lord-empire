extends Node
## Pantalla principal: el barrio, la barra superior (dinero, reputación y gasolina), el detalle
## de pedidos y los avisos cortos.

const DEBUG_BUTTON_MIN_SIZE: Vector2 = Vector2(0.0, 72.0)
## Segundos que se ve un aviso corto.
const TOAST_SECONDS: float = 2.0
## Los avisos importantes (respaldo, salario) duran más: son más largos de leer.
const LONG_TOAST_SECONDS: float = 5.0

## Cuenta los avisos para que el temporizador de uno viejo no oculte uno nuevo.
var _toast_serial: int = 0
## true mientras los barrios están pintados en el mapa (HU-34).
var _districts_shown: bool = false

@onready var _money_label: Label = %MoneyLabel
@onready var _top_row: HBoxContainer = %Row
@onready var _toast: Label = %Toast
@onready var _reputation_label: Label = %ReputationLabel
@onready var _fuel_label: Label = %FuelLabel
@onready var _today_button: Button = %TodayButton


func _ready() -> void:
	EventBus.money_changed.connect(_on_money_changed)
	_on_money_changed(GameState.money)
	EventBus.route_not_found.connect(_on_route_not_found)
	EventBus.reputation_changed.connect(_on_reputation_changed)
	_on_reputation_changed(GameState.reputation)
	EventBus.fuel_changed.connect(_on_fuel_changed)
	EventBus.player_named.connect(_on_player_named)
	var level_bar: LevelBar = %LevelBar
	var profile: ProfilePanel = %ProfilePanel
	level_bar.profile_requested.connect(
		func() -> void:
			_close_panels()
			profile.open()
	)
	var car: CarPanel = %CarPanel
	level_bar.taxi_requested.connect(
		func() -> void:
			_close_panels()
			car.open()
	)
	var rental: RentalPanel = %RentalPanel
	car.agency_requested.connect(
		func() -> void:
			_close_panels()
			rental.open()
	)
	var upgrades: UpgradePanel = %UpgradePanel
	car.upgrades_requested.connect(
		func() -> void:
			_close_panels()
			upgrades.open()
	)
	EventBus.taxi_broke_down.connect(
		func() -> void:
			_close_panels()
			car.open()
	)
	var fleet: FleetPanel = %FleetPanel
	fleet.company_requested.connect(
		func() -> void:
			_close_panels()
			upgrades.open_for(Company, "COMPANY_TITLE", "COMPANY_HINT")
	)
	var hq: HeadquartersPanel = %HeadquartersPanel
	EventBus.hq_tapped.connect(
		func() -> void:
			_close_panels()
			hq.open()
	)
	hq.fleet_requested.connect(
		func() -> void:
			_close_panels()
			fleet.open()
	)
	hq.company_requested.connect(
		func() -> void:
			_close_panels()
			upgrades.open_for(Company, "COMPANY_TITLE", "COMPANY_HINT")
	)
	EventBus.hq_upgraded.connect(
		func(level: int) -> void:
			_show_toast(tr("HQ_UPGRADED") % tr(Headquarters.rules().name_key(level)))
	)
	level_bar.fleet_requested.connect(
		func() -> void:
			_close_panels()
			fleet.open()
	)
	var prologue: PrologueScreen = %PrologueScreen
	prologue.finished.connect(_open_agency_if_no_car)
	profile.story_requested.connect(
		func() -> void:
			_close_panels()
			prologue.open()
	)
	var housing: HousingPanel = %HousingPanel
	level_bar.home_requested.connect(
		func() -> void:
			_close_panels()
			housing.open()
	)
	var rival: RivalPanel = %RivalPanel
	level_bar.rival_requested.connect(
		func() -> void:
			_close_panels()
			rival.open()
	)
	EventBus.rival_took_order.connect(
		func(_order: Order) -> void: _show_toast(tr("RIVAL_TOOK_ORDER"))
	)
	EventBus.driver_promoted.connect(
		func(driver_name: String, tier: int) -> void:
			var tier_name: String = tr(Recruiting.tiers().name_key(tier))
			_show_toast(tr("DRIVER_PROMOTED") % [driver_name, tier_name], LONG_TOAST_SECONDS)
	)
	EventBus.race_lost.connect(
		func(_order: Order) -> void: _show_toast(tr("RACE_LOST"), LONG_TOAST_SECONDS)
	)
	EventBus.rain_warning.connect(
		func() -> void: _show_toast(tr("RAIN_WARNING"), LONG_TOAST_SECONDS)
	)
	_connect_today()
	_connect_districts()
	EventBus.chapter_beat_reached.connect(_on_chapter_beat)
	EventBus.duel_started.connect(
		func(_order: Order, _seconds: float) -> void:
			_show_toast(tr("DUEL_START"), LONG_TOAST_SECONDS)
	)
	EventBus.duel_finished.connect(_on_duel_finished)
	EventBus.price_war_started.connect(
		func(_seconds: float) -> void: _show_toast(tr("PRICE_WAR_START"), LONG_TOAST_SECONDS)
	)
	EventBus.bakery_paid.connect(_on_bakery_paid)
	EventBus.passenger_waiting.connect(
		func(order: Order) -> void:
			_show_toast(
				tr("PASSENGER_WAITING") % Passengers.passenger_name(order), LONG_TOAST_SECONDS
			)
	)
	var settings: SettingsPanel = %SettingsPanel
	level_bar.settings_requested.connect(
		func() -> void:
			_close_panels()
			settings.open()
	)
	EventBus.language_changed.connect(_on_language_changed)
	EventBus.driver_unpaid.connect(
		func() -> void: _show_toast(tr("DRIVER_UNPAID"), LONG_TOAST_SECONDS)
	)
	EventBus.driver_left.connect(_on_driver_left)
	_on_fuel_changed(GameState.fuel)
	if OS.is_debug_build():
		_add_benchmark_button()
	if not SaveGame.has_loaded():
		_load_saved_game()
	elif not SaveGame.is_autosave_enabled():
		# Se volvió a armar la pantalla mientras se esperaba la respuesta del panel.
		var damaged: SaveDamagedPanel = %SaveDamagedPanel
		damaged.open()
	_after_name()


## Al cambiar el idioma se vuelve a armar la pantalla con los textos nuevos. El estado vive en
## los gestores, así que no se pierde nada ni hay que reiniciar el juego.
func _on_language_changed(_code: String) -> void:
	get_tree().reload_current_scene.call_deferred()


## Carga la partida guardada y activa el guardado automático. Si ningún guardado sirve, pregunta
## antes de guardar encima.
func _load_saved_game() -> void:
	var outcome: int = SaveGame.load_game()
	if outcome == SaveGame.LoadOutcome.ALL_DAMAGED:
		var damaged: SaveDamagedPanel = %SaveDamagedPanel
		damaged.open()
		return
	SaveGame.set_autosave(true)
	if outcome == SaveGame.LoadOutcome.LOADED_BACKUP:
		_show_toast(tr("SAVE_RESTORED_BACKUP"), LONG_TOAST_SECONDS)


func _on_money_changed(new_total: BigNumber) -> void:
	_money_label.text = tr("MONEY_LABEL") % new_total.to_short_string()


func _on_reputation_changed(new_value: int) -> void:
	_reputation_label.text = tr("REPUTATION_LABEL") % new_value


func _on_fuel_changed(liters: float) -> void:
	_fuel_label.text = tr("FUEL_LABEL") % liters


## Solo un panel a la vez: al abrir uno se cierran los demás.
func _close_panels() -> void:
	for panel_name: String in [
		"ProfilePanel",
		"CarPanel",
		"UpgradePanel",
		"FleetPanel",
		"HousingPanel",
		"RivalPanel",
		"TodayPanel",
		"SettingsPanel",
		"DistrictsPanel",
		"BusinessPanel",
		"HeadquartersPanel",
	]:
		var panel: Control = get_node("%" + panel_name)
		panel.hide()


func _on_driver_left(fired: bool) -> void:
	if not fired:
		_show_toast(tr("DRIVER_QUIT"), LONG_TOAST_SECONDS)


func _on_route_not_found(_node_id: int) -> void:
	_show_toast(tr("NO_ROUTE"))


func _on_player_named(player_name: String) -> void:
	_show_toast(tr("WELCOME") % player_name)
	_after_name()


## Con nombre: primero el prólogo si no se ha visto (HU-09) y después la agencia si falta taxi.
func _after_name() -> void:
	if Profile.has_name() and Story.should_show_prologue():
		var prologue: PrologueScreen = %PrologueScreen
		prologue.open()
		return
	_open_agency_if_no_car()


## Sin taxi no se puede trabajar: la agencia se abre hasta que se alquile uno (HU-18). Con taxi,
## si hay recompensa diaria sin reclamar se muestra el panel "Hoy" (HU-25). Antes que todo, si
## la panadería se quemó, la elección de seguro o préstamo (HU-32).
func _open_agency_if_no_car() -> void:
	if not Profile.has_name():
		return
	if Business.is_waiting_choice():
		var bakery: BakeryChoicePanel = %BakeryChoicePanel
		bakery.open()
		return
	if not Garage.has_car():
		var rental: RentalPanel = %RentalPanel
		rental.open()
	elif Rewards.can_claim_daily() or Challenges.has_unclaimed():
		var today: TodayPanel = %TodayPanel
		today.open()


## Botón "Hoy" de la barra superior: avisa con (!) si hay algo que reclamar.
func _connect_today() -> void:
	var today: TodayPanel = %TodayPanel
	_today_button.pressed.connect(
		func() -> void:
			_close_panels()
			today.open()
	)
	EventBus.daily_claimed.connect(
		func(day: int) -> void:
			_update_today_button()
			_show_toast(tr("DAILY_CLAIMED") % day)
	)
	EventBus.challenges_changed.connect(_update_today_button)
	EventBus.challenge_completed.connect(
		func(challenge: Challenge) -> void:
			_show_toast(tr("CHALLENGE_DONE") % (tr(challenge.spec.text_key) % challenge.target))
	)
	_update_today_button()


## Botones Barrios (HU-34, HU-35) y Negocios (HU-37). Barrios abre su panel; con los barrios
## pintados, los oculta.
func _connect_districts() -> void:
	var button: Button = %DistrictsButton
	var panel: DistrictsPanel = %DistrictsPanel
	button.text = tr("DISTRICTS")
	button.pressed.connect(
		func() -> void:
			if _districts_shown:
				_show_districts(false)
			else:
				_close_panels()
				panel.open()
	)
	panel.map_requested.connect(
		func() -> void:
			panel.hide()
			_show_districts(true)
	)
	EventBus.zones_paid.connect(
		func(amount: float) -> void: _show_toast(tr("ZONES_PAID") % roundi(amount))
	)
	var routes: Button = %RoutesButton
	routes.text = tr("ROUTES")
	routes.toggled.connect(func(on: bool) -> void: EventBus.routes_view_toggled.emit(on))
	var shops: Button = %ShopsButton
	shops.text = tr("SHOPS")
	shops.pressed.connect(
		func() -> void:
			_close_panels()
			%BusinessPanel.open()
	)
	EventBus.shop_tapped.connect(
		func(shop_id: String) -> void:
			_close_panels()
			%BusinessPanel.open_shop(shop_id)
	)
	EventBus.shops_paid.connect(
		func(amount: float) -> void:
			var key: String = "SHOPS_PAID" if amount >= 0.0 else "SHOPS_LOST"
			_show_toast(tr(key) % absi(roundi(amount)))
	)


func _show_districts(shown: bool) -> void:
	_districts_shown = shown
	%DistrictsButton.text = tr("DISTRICTS_HIDE") if shown else tr("DISTRICTS")
	EventBus.districts_view_toggled.emit(shown)


func _update_today_button() -> void:
	var alert: bool = Rewards.can_claim_daily() or Challenges.has_unclaimed()
	_today_button.text = tr("TODAY_ALERT") if alert else tr("TODAY")


func _show_toast(text: String, seconds: float = TOAST_SECONDS) -> void:
	_toast.text = text
	_toast.show()
	_toast_serial += 1
	var serial: int = _toast_serial
	get_tree().create_timer(seconds).timeout.connect(
		func() -> void:
			if serial == _toast_serial:
				_toast.hide()
	)


## Solo en compilaciones de depuración: abre la prueba de rendimiento del Moto G22.
func _add_benchmark_button() -> void:
	var button: Button = Button.new()
	button.text = tr("DEBUG_BENCHMARK")
	button.custom_minimum_size = DEBUG_BUTTON_MIN_SIZE
	button.pressed.connect(
		func() -> void: get_tree().change_scene_to_file("res://spikes/rendimiento/benchmark.tscn")
	)
	_top_row.add_child(button)


## Un momento del capítulo (HU-29): sus viñetas y, abajo, lo que costó la caída o el premio.
func _on_chapter_beat(chapter_index: int, beat_index: int, lost: float, reward: Reward) -> void:
	var chapter: Chapter = Chapters.book().chapter(chapter_index)
	_close_panels()
	var prologue: PrologueScreen = %PrologueScreen
	prologue.open_sequence(chapter.beats[beat_index].sequence, tr(chapter.title_key))
	if lost > 0.0:
		var amount: String = BigNumber.from_float(lost).to_short_string()
		_show_toast(tr("CHAPTER_LOSS") % (tr("MONEY_SHORT") % amount), LONG_TOAST_SECONDS)
	elif not reward.is_empty():
		_show_toast(tr("CHAPTER_REWARD") % _prize_text(reward), LONG_TOAST_SECONDS)


## Fin del duelo (HU-30, HU-33): si ganó, las viñetas de la victoria y el premio; si no, la revancha.
func _on_duel_finished(won: bool, chapter_index: int) -> void:
	var chapter: Chapter = Chapters.book().chapter(chapter_index)
	if chapter == null or chapter.duel == null:
		return
	if not won:
		var war: bool = chapter.duel.kind == DuelSpec.Kind.PRICE_WAR
		_show_toast(tr("PRICE_WAR_LOST" if war else "DUEL_LOST"), LONG_TOAST_SECONDS)
		return
	_close_panels()
	var prologue: PrologueScreen = %PrologueScreen
	prologue.open_sequence(chapter.duel.win_sequence, tr(chapter.title_key))
	_show_toast(tr("CHAPTER_REWARD") % _prize_text(chapter.duel.reward), LONG_TOAST_SECONDS)


func _prize_text(reward: Reward) -> String:
	var prize: String = tr("MONEY_SHORT") % BigNumber.from_float(reward.money).to_short_string()
	if reward.gold > 0:
		prize += " + " + tr("GOLD_SHORT") % reward.gold
	return prize


## La panadería pagó (HU-32): aviso corto; si terminó el préstamo, aviso largo.
func _on_bakery_paid(amount: float, loan_done: bool) -> void:
	if loan_done:
		_show_toast(tr("BAKERY_LOAN_PAID"), LONG_TOAST_SECONDS)
	elif amount > 0.0:
		var money: String = tr("MONEY_SHORT") % BigNumber.from_float(amount).to_short_string()
		_show_toast(tr("BAKERY_PAID") % money)
