class_name SeasonPassRules
extends RefCounted
## Reglas del pase de temporada (HU-66): la temporada es el mes de calendario del jugador; los
## puntos (de retos diarios y logros) suben niveles y cada nivel tiene un premio en el camino
## gratis y otro en el premium. Premios de dinero, lingotes y pinturas: nada da ventaja contra
## los rivales. El premium se compra en la tienda (HU-65, al final): mientras tanto se muestra
## bloqueado.

## Días desde 1970-01-01 hasta 0000-03-01 en el calendario civil (algoritmo de Howard Hinnant).
const DAYS_TO_ERA_START: int = 719468
const DAYS_PER_ERA: int = 146097

var points_per_level: int = 1
var points_per_challenge: int = 0
var _free: Array[Reward] = []
var _premium: Array[Reward] = []


## Arma las reglas desde la sección season_pass de config; null si faltan datos.
static func from_dict(data: Dictionary) -> SeasonPassRules:
	var rules: SeasonPassRules = SeasonPassRules.new()
	rules.points_per_level = int(data.get("points_per_level", 0))
	rules.points_per_challenge = maxi(int(data.get("points_per_challenge", 0)), 0)
	var levels: Array = data.get("levels", [])
	for raw: Variant in levels:
		if not raw is Dictionary:
			return null
		var free: Reward = Reward.from_dict((raw as Dictionary).get("free", {}))
		var premium: Reward = Reward.from_dict((raw as Dictionary).get("premium", {}))
		if free == null or premium == null:
			return null
		rules._free.append(free)
		rules._premium.append(premium)
	if rules.points_per_level <= 0 or rules._free.is_empty():
		return null
	return rules


## Cantidad de niveles de la temporada.
func level_count() -> int:
	return _free.size()


## Nivel alcanzado con points puntos (0 = ninguno; tope en level_count()).
func level_for(points: int) -> int:
	return clampi(points / points_per_level, 0, level_count())


## Puntos que faltan para el siguiente nivel; 0 si ya está en el último.
func points_to_next(points: int) -> int:
	if level_for(points) >= level_count():
		return 0
	return (level_for(points) + 1) * points_per_level - maxi(points, 0)


## Premio del camino gratis del nivel level (de 1 a level_count()); null si no existe.
func free_reward(level: int) -> Reward:
	return _free[level - 1] if level >= 1 and level <= level_count() else null


## Premio del camino premium del nivel level; null si no existe.
func premium_reward(level: int) -> Reward:
	return _premium[level - 1] if level >= 1 and level <= level_count() else null


## true si el nivel level del camino gratis se puede cobrar con points puntos.
func can_claim(level: int, points: int, claimed: Array[int]) -> bool:
	return level >= 1 and level <= level_for(points) and not claimed.has(level)


## Temporada (mes de calendario) del día local day (días desde 1970-01-01): año × 12 + mes - 1.
static func season_for_day(day: int) -> int:
	var shifted: int = day + DAYS_TO_ERA_START
	var era: int = floori(float(shifted) / DAYS_PER_ERA)
	var day_of_era: int = shifted - era * DAYS_PER_ERA
	var year_of_era: int = (
		(day_of_era - day_of_era / 1460 + day_of_era / 36524 - day_of_era / 146096) / 365
	)
	var day_of_year: int = day_of_era - (365 * year_of_era + year_of_era / 4 - year_of_era / 100)
	var month_shifted: int = (5 * day_of_year + 2) / 153
	var month: int = month_shifted + 3 if month_shifted < 10 else month_shifted - 9
	var year: int = year_of_era + era * 400 + (1 if month <= 2 else 0)
	return year * 12 + month - 1


## Mes (1 a 12) de la temporada season.
static func month_of(season: int) -> int:
	return posmod(season, 12) + 1
