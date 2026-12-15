extends Node
## Candidatos a conductor (HU-52): cada día de juego llegan unos candidatos nuevos, de novato a
## experto, con su salario. Contratar uno lo pasa a la flotilla (Fleet).
##
## Flujo: escena -> hire() -> Fleet.hire_driver() -> EventBus.

var _tiers: DriverTiers = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _day: int = -1
var _candidates: Array[DriverProfile] = []


func _ready() -> void:
	_tiers = DriverTiers.from_list(Config.get_section("driver").get("tiers", []))
	assert(_tiers != null, "[driver.tiers] mal formado en config/balance.json")
	_rng.randomize()


## Niveles de los conductores.
func tiers() -> DriverTiers:
	return _tiers


## Cambia el azar de los candidatos y los vuelve a sacar (las pruebas pasan uno con semilla).
func set_rng(rng: RandomNumberGenerator) -> void:
	_rng = rng
	_day = -1


## Candidatos de hoy; cambian cada día de juego.
func candidates() -> Array[DriverProfile]:
	var today: int = int(GameState.game_time_s / Housing.day_seconds())
	if today != _day:
		_day = today
		_candidates = _generate()
	return _candidates.duplicate()


## Salario por hora que pide un candidato o conductor de ese nivel.
func salary_for(tier: int) -> float:
	return Fleet.salary_per_hour() * _tiers.salary_factor(tier)


## Comando: contratar al candidato index de hoy. false si no hay carro libre o no existe.
func hire(index: int) -> bool:
	var today: Array[DriverProfile] = candidates()
	if index < 0 or index >= today.size() or not Fleet.hire_driver(today[index]):
		return false
	_candidates.remove_at(index)
	return true


func _generate() -> Array[DriverProfile]:
	var section: Dictionary = Config.get_section("driver").get("candidates", {})
	var names: Array[String] = []
	for value: Variant in section.get("names", []):
		names.append(str(value))
	var weights: Array[float] = []
	for value: Variant in section.get("weights", []):
		weights.append(float(value))
	return CandidatePool.generate(_rng, names, weights, int(section.get("count", 0)))
