extends Node
## Garaje de colección (HU-45): cada carro que se alquila, se compra o se gana en un duelo, en
## los retos o al ganar la ciudad queda en el garaje con su ficha. Completar una colección da
## dinero y lingotes una sola vez.
##
## Flujo: EventBus (car_rented, own_taxi_bought, duel_finished...) -> Collection ->
## CarCollection (core) -> GameState -> EventBus -> escenas.

var _collection: CarCollection = null


func _ready() -> void:
	_collection = CarCollection.from_config(Config.get_section("collection"))
	assert(_collection != null, "[collection] mal formado en config/balance.json")
	EventBus.car_rented.connect(func(car_id: String) -> void: unlock_event("rent:" + car_id))
	EventBus.own_taxi_bought.connect(func() -> void: unlock_event("own_taxi"))
	EventBus.fleet_car_bought.connect(func(_cars: int) -> void: unlock_event("fleet_car"))
	EventBus.duel_finished.connect(
		func(won: bool, chapter_index: int) -> void:
			if won:
				unlock_event("duel:%d" % chapter_index)
	)
	EventBus.city_won.connect(func() -> void: unlock_event("city_won"))
	EventBus.challenge_completed.connect(func(_challenge: Challenge) -> void: _count_challenge())
	start()


## Partida nueva: garaje vacío.
func start() -> void:
	GameState.collection_cars = []
	GameState.collection_sets = []
	GameState.collection_challenges = 0


## Carga lo guardado (lo usa SaveGame) y suma lo que la partida ya ganó antes de que existiera
## el garaje (taxi propio, flotilla, duelos ganados, ciudad).
func restore(cars: Array[String], sets: Array[String], challenges: int) -> void:
	start()
	for id: String in cars:
		if _collection.has(id) and not GameState.collection_cars.has(id):
			GameState.collection_cars.append(id)
	for set_id: String in sets:
		if _collection.set_reward(set_id).size() > 0:
			GameState.collection_sets.append(set_id)
	GameState.collection_challenges = maxi(challenges, 0)
	_backfill()


## La colección (carros y colecciones).
func catalog() -> CarCollection:
	return _collection


## true si el carro id ya está en el garaje.
func owns(id: String) -> bool:
	return GameState.collection_cars.has(id)


## Cuántos carros de la colección set_id hay (todos si está vacío).
func owned_in(set_id: String) -> int:
	var count: int = 0
	for id: String in _collection.ids_in(set_id):
		count += 1 if owns(id) else 0
	return count


## Pasa el evento event: guarda los carros que da y paga las colecciones completas.
func unlock_event(event: String) -> void:
	for id: String in _collection.unlocked_by(event, GameState.collection_cars):
		GameState.collection_cars.append(id)
		EventBus.collection_car_added.emit(id)
	for set_id: String in _collection.completed_sets(
		GameState.collection_cars, GameState.collection_sets
	):
		GameState.collection_sets.append(set_id)
		var prize: Dictionary = _collection.set_reward(set_id)
		Rewards.grant(Reward.new(prize["money"], prize["gold"]))
		EventBus.collection_set_completed.emit(set_id)


func _count_challenge() -> void:
	GameState.collection_challenges += 1
	if GameState.collection_challenges >= int(Config.get_float("collection", "challenges_needed")):
		unlock_event("challenges")


func _backfill() -> void:
	if GameState.car_id != "" and not GameState.car_owned:
		unlock_event("rent:" + GameState.car_id)
	if GameState.car_owned:
		unlock_event("own_taxi")
	if GameState.fleet_cars > 0:
		unlock_event("fleet_car")
	for chapter_index: int in GameState.chapter_index:
		unlock_event("duel:%d" % chapter_index)
	if GameState.city_won:
		unlock_event("city_won")
	if GameState.collection_challenges >= int(Config.get_float("collection", "challenges_needed")):
		unlock_event("challenges")
