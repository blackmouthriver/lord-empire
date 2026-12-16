extends Node
## Fundación de la empresa del jugador (HU-79): al comprar el primer taxi propio el jugador le
## pone nombre y logo; queda la fecha y sale en las noticias, la sede y la ficha de empresas.
##
## Flujo: own_taxi_bought -> founding_ready -> escena FoundingPanel -> found() ->
## CompanyFounding (core) -> EventBus.company_founded.


func _ready() -> void:
	EventBus.own_taxi_bought.connect(
		func() -> void:
			if is_due():
				EventBus.founding_ready.emit()
	)
	start()


## Partida nueva: la empresa todavía no existe.
func start() -> void:
	GameState.founding = CompanyFounding.new()


## Carga lo guardado (lo usa SaveGame); un logo que ya no existe vuelve al primero.
func restore(founding: CompanyFounding) -> void:
	start()
	if founding == null:
		return
	founding.logo = clampi(founding.logo, 0, maxi(logo_count() - 1, 0))
	GameState.founding = founding


## true si la empresa ya se fundó.
func is_founded() -> bool:
	return GameState.founding.is_founded()


## true si toca fundarla: el jugador tiene taxi propio y todavía no le puso nombre (también
## sirve para partidas de antes de HU-79).
func is_due() -> bool:
	return GameState.car_owned and not is_founded()


## Nombre de la empresa; antes de fundarla, el del letrero de siempre ("Taxis <nombre>").
func company_name() -> String:
	if is_founded():
		return GameState.founding.company_name
	var owner_name: String = GameState.player_name if not GameState.player_name.is_empty() else "?"
	return tr("HQ_SIGN") % owner_name


## Logo elegido.
func logo() -> int:
	return GameState.founding.logo


## Logos posibles: {"shape", "color"} de [founding.logos].
func logos() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var raw: Variant = Config.get_section("founding").get("logos", [])
	if raw is Array:
		for entry: Variant in raw:
			if (
				entry is Dictionary
				and entry.get("shape") is String
				and entry.get("color") is String
			):
				result.append(entry)
	return result


## Cuántos logos hay.
func logo_count() -> int:
	return logos().size()


## Nombre que se propone: "Taxis" con el apellido (o el nombre) del jugador.
func suggested_name() -> String:
	var parts: PackedStringArray = GameState.player_name.strip_edges().split(" ", false)
	var last: String = parts[parts.size() - 1] if not parts.is_empty() else "?"
	return tr("FOUNDING_SUGGESTED") % last


## true si raw_name sirve como nombre de la empresa.
func is_valid_name(raw_name: String) -> bool:
	return not CompanyFounding.clean_name(raw_name, _min_length(), _max_length()).is_empty()


## Largo máximo del nombre (para el campo de texto).
func max_length() -> int:
	return _max_length()


## Comando: fundar la empresa con nombre y logo. false si ya existe o algo no sirve.
func found(raw_name: String, p_logo: int) -> bool:
	if not GameState.car_owned:
		return false
	var ok: bool = GameState.founding.found(
		raw_name, p_logo, logo_count(), Rewards.today(), _min_length(), _max_length()
	)
	if ok:
		EventBus.company_founded.emit(GameState.founding.company_name)
	return ok


## Fecha de la fundación (día/mes/año); vacía si no se ha fundado.
func founded_text() -> String:
	if not is_founded():
		return ""
	var date: Dictionary = Time.get_date_dict_from_unix_time(
		int(GameState.founding.founded_day * Calendar.DAY_S)
	)
	return "%02d/%02d/%d" % [date["day"], date["month"], date["year"]]


func _min_length() -> int:
	return int(Config.get_float("founding", "name_min"))


func _max_length() -> int:
	return int(Config.get_float("founding", "name_max"))
