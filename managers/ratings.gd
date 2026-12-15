extends Node
## Calificación del servicio (HU-58): cada viaje del jugador y de la flotilla recibe de 1 a 5
## estrellas según si se recogió tarde, si llegó tarde, si el taxi se quedó sin gasolina con el
## pasajero a bordo y el confort del carro. La calificación mueve la reputación y deja un
## comentario; el perfil muestra el promedio.
##
## Flujo: Trips / Fleet -> rate_*() -> ServiceRating (core) -> GameState -> EventBus -> escenas.


func _ready() -> void:
	start()


## Partida nueva: sin calificaciones.
func start() -> void:
	GameState.service_stars = 0
	GameState.service_count = 0


## Carga lo guardado (lo usa SaveGame).
func restore(stars: int, count: int) -> void:
	GameState.service_count = maxi(count, 0)
	GameState.service_stars = clampi(stars, 0, GameState.service_count * ServiceRating.MAX_STARS)


## Promedio de estrellas (0 si todavía no hay viajes calificados).
func average() -> float:
	return ServiceRating.average(GameState.service_stars, GameState.service_count)


## Confort del taxi del jugador: el del modelo y, en el taxi propio, uno más por cada
## own_upgrades_per_comfort niveles de mejoras.
func comfort() -> int:
	var by_car: Dictionary = Config.get_section("service").get("comfort_by_car", {})
	var value: int = int(by_car.get(GameState.car_id, 0))
	if GameState.car_owned:
		var levels: int = 0
		for key: Variant in GameState.taxi_upgrades:
			levels += int(GameState.taxi_upgrades[key])
		value += floori(levels / maxf(_setting("own_upgrades_per_comfort"), 1.0))
	return value


## Califica el viaje del jugador, mueve la reputación y avisa con el comentario.
func rate_player(trip: Trip, on_time: bool, out_of_fuel: bool) -> ServiceRating:
	var rating: ServiceRating = ServiceRating.rate(
		on_time, trip.late_pickup, out_of_fuel, comfort(), Config.get_section("service")
	)
	_record(rating)
	Trips.change_reputation(rating.reputation_delta(_reputation_by_stars()))
	EventBus.trip_rated.emit(rating.stars, rating.comment_key())
	return rating


## Califica un viaje de un conductor de la flotilla (siempre a tiempo, en carro de la
## flotilla). Los novatos dan una estrella menos. Solo las malas notas mueven la reputación.
func rate_fleet_trip(tier: int) -> ServiceRating:
	var rating: ServiceRating = ServiceRating.rate(
		true, false, false, int(_setting("fleet_comfort")), Config.get_section("service")
	)
	if tier <= 0:
		rating.stars = maxi(rating.stars - int(_setting("novice_stars")), ServiceRating.MIN_STARS)
	_record(rating)
	var delta: int = rating.reputation_delta(_reputation_by_stars())
	if delta < 0:
		Trips.change_reputation(delta)
	return rating


func _record(rating: ServiceRating) -> void:
	GameState.service_stars += rating.stars
	GameState.service_count += 1


func _reputation_by_stars() -> Array:
	var list: Variant = Config.get_section("service").get("reputation_by_stars", [])
	return list if list is Array else []


func _setting(key: String) -> float:
	return Config.get_float("service", key)
