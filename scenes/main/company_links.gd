class_name CompanyLinks
extends RefCounted
## Conexiones de la pantalla principal con la empresa (HU-49 a HU-57, HU-40): la sede y sus accesos
## (flotilla, mejoras, taller) y los avisos de la empresa. Separado de main.gd para que no
## pase de 400 líneas.

const LONG_TOAST_SECONDS: float = 5.0
const TOAST_SECONDS: float = 2.0


## Conecta los paneles de main con la sede y los avisos de la empresa. close_panels cierra
## todos los paneles; toast(text, seconds) muestra un aviso.
static func wire(main: Node, close_panels: Callable, toast: Callable) -> void:
	var hq: HeadquartersPanel = main.get_node("%HeadquartersPanel")
	var fleet: FleetPanel = main.get_node("%FleetPanel")
	var upgrades: UpgradePanel = main.get_node("%UpgradePanel")
	var maintenance: MaintenancePanel = main.get_node("%MaintenancePanel")
	var rentals: RentalsPanel = main.get_node("%RentalsPanel")
	var housing: HousingPanel = main.get_node("%HousingPanel")
	housing.rentals_requested.connect(_opener(close_panels, rentals.open))
	_wire_family(main, close_panels, toast)
	_wire_prestige(main, close_panels, toast)
	_wire_tricks(toast)
	EventBus.retention_started.connect(
		func(_seconds: float) -> void: toast.call(_tr("RETENTION_START"), LONG_TOAST_SECONDS)
	)
	EventBus.tender_started.connect(
		func(_seconds: float) -> void: toast.call(_tr("TENDER_START"), LONG_TOAST_SECONDS)
	)
	EventBus.hq_frozen_changed.connect(
		func(frozen: bool) -> void:
			toast.call(
				_tr("HQ_FROZEN_TOAST" if frozen else "HQ_UNFROZEN_TOAST"), LONG_TOAST_SECONDS
			)
	)
	EventBus.property_tapped.connect(
		func(id: String) -> void:
			close_panels.call()
			rentals.open(id)
	)
	EventBus.rental_event.connect(
		func(id: String, _event: int) -> void:
			toast.call(
				_tr("RENTAL_EVENT_TOAST") % _tr(Rentals.spec(id).name_key), LONG_TOAST_SECONDS
			)
	)
	EventBus.hq_tapped.connect(_opener(close_panels, hq.open))
	hq.fleet_requested.connect(_opener(close_panels, fleet.open))
	hq.maintenance_requested.connect(_opener(close_panels, maintenance.open))
	hq.stocks_requested.connect(
		func() -> void:
			var needed: int = int(Config.get_float("stocks", "cities_needed"))
			if HomeLife.stocks_locked():
				toast.call(_tr("STOCKS_LOCKED") % needed, LONG_TOAST_SECONDS)
	)
	EventBus.home_reputation.connect(
		func(delta: int) -> void:
			var key: String = "HOME_REPUTATION_UP" if delta > 0 else "HOME_REPUTATION_DOWN"
			toast.call(_tr(key) % delta, TOAST_SECONDS)
	)
	var open_bonuses: Callable = func() -> void:
		upgrades.open_for(InfluenceBonuses, "PRESTIGE_BONUS_TITLE", "PRESTIGE_BONUS_HINT")
	hq.bonuses_requested.connect(_opener(close_panels, open_bonuses))
	hq.company_requested.connect(
		_opener(
			close_panels,
			func() -> void: upgrades.open_for(Company, "COMPANY_TITLE", "COMPANY_HINT")
		)
	)
	EventBus.fleet_taxi_broke.connect(
		func(index: int) -> void:
			var who: String = MaintenancePanel.driver_name(index)
			toast.call(_tr("MAINTENANCE_BROKE_TOAST") % who, LONG_TOAST_SECONDS)
	)
	EventBus.chauffeur_changed.connect(
		func(active: bool) -> void:
			if not active:
				toast.call(_tr("CHAUFFEUR_TOAST_BACK"), TOAST_SECONDS)
				return
			var who: String = MaintenancePanel.driver_name(Chauffeur.driver_index())
			toast.call(_tr("CHAUFFEUR_TOAST_ON") % who, LONG_TOAST_SECONDS)
	)
	EventBus.rival_defeated.connect(
		func(company: int) -> void:
			var who: String = _tr(Rivals.company(company).name_key)
			toast.call(_tr("RIVAL_DEFEATED_TOAST") % who, LONG_TOAST_SECONDS)
	)
	EventBus.rival_bought.connect(
		func(company: int, cars: int) -> void:
			var who: String = _tr(Rivals.company(company).name_key)
			toast.call(_tr("RIVAL_BOUGHT_TOAST") % [who, cars], LONG_TOAST_SECONDS)
	)
	EventBus.city_won.connect(func() -> void: toast.call(_tr("CITY_WON_TOAST"), LONG_TOAST_SECONDS))
	EventBus.hq_upgraded.connect(
		func(level: int) -> void:
			var hq_name: String = _tr(Headquarters.rules().name_key(level))
			toast.call(_tr("HQ_UPGRADED") % hq_name, TOAST_SECONDS)
	)
	EventBus.driver_promoted.connect(
		func(driver_name: String, tier: int) -> void:
			var tier_name: String = _tr(Recruiting.tiers().name_key(tier))
			toast.call(_tr("DRIVER_PROMOTED") % [driver_name, tier_name], LONG_TOAST_SECONDS)
	)


## La familia (HU-41) se abre desde el perfil.
static func _wire_family(main: Node, close_panels: Callable, toast: Callable) -> void:
	var family: FamilyPanel = main.get_node("%FamilyPanel")
	var profile: ProfilePanel = main.get_node("%ProfilePanel")
	profile.family_requested.connect(_opener(close_panels, family.open))
	var collection: CollectionPanel = main.get_node("%CollectionPanel")
	profile.collection_requested.connect(_opener(close_panels, collection.open))
	EventBus.collection_car_added.connect(
		func(id: String) -> void:
			var car: String = _tr("COLLECTION_NAME_" + id.to_upper())
			toast.call(_tr("COLLECTION_TOAST_CAR") % car, TOAST_SECONDS)
	)
	EventBus.collection_set_completed.connect(
		func(set_id: String) -> void:
			var set_name: String = _tr("COLLECTION_SET_" + set_id.to_upper())
			toast.call(_tr("COLLECTION_TOAST_SET") % set_name, LONG_TOAST_SECONDS)
	)
	EventBus.rosa_visited.connect(
		func() -> void: toast.call(_tr("FAMILY_ROSA_TOAST"), TOAST_SECONDS)
	)


## Trampas de Salgado (HU-42): avisos del rumor y de cómo terminó.
static func _wire_tricks(toast: Callable) -> void:
	EventBus.trick_rumor.connect(
		func(_kind: int) -> void: toast.call(_tr("TRICK_TOAST_RUMOR"), LONG_TOAST_SECONDS)
	)
	EventBus.trick_landed.connect(
		func(kind: int, defended: bool) -> void:
			var key: String = (
				"TRICK_TOAST_BLOCKED" if defended else "TRICK_TOAST_" + RivalTrick.Kind.keys()[kind]
			)
			toast.call(_tr(key), LONG_TOAST_SECONDS)
	)


## Prestigio (HU-62): al vender o delegar la ciudad, aviso y la agencia para el taxi nuevo.
static func _wire_prestige(main: Node, close_panels: Callable, toast: Callable) -> void:
	var rental: RentalPanel = main.get_node("%RentalPanel")
	EventBus.city_left.connect(
		func(sold: bool, gained: int) -> void:
			close_panels.call()
			var key: String = "PRESTIGE_SOLD" if sold else "PRESTIGE_DELEGATED"
			toast.call(_tr(key) % gained, LONG_TOAST_SECONDS)
			rental.open()
	)


static func _opener(close_panels: Callable, open: Callable) -> Callable:
	return func() -> void:
		close_panels.call()
		open.call()


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
