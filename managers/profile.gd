extends Node
## Gestor del perfil del personaje. Por ahora: el nombre.


## Revisa un nombre con los largos de config/balance.json.
func check_name(player_name: String) -> NameRules.NameCheck:
	return NameRules.check(player_name, min_length(), max_length())


## Largo mínimo del nombre.
func min_length() -> int:
	return int(Config.get_float("profile", "name_min_length"))


## Largo máximo del nombre.
func max_length() -> int:
	return int(Config.get_float("profile", "name_max_length"))


## Comando: guardar el nombre del personaje. false si no es válido.
func confirm_name(player_name: String) -> bool:
	if check_name(player_name) != NameRules.NameCheck.OK:
		return false
	GameState.player_name = NameRules.clean(player_name)
	EventBus.player_named.emit(GameState.player_name)
	return true


## Carga el nombre de una partida guardada (lo usa SaveGame). Vacío = aún no lo eligió.
func restore_name(player_name: String) -> void:
	GameState.player_name = player_name
	if not player_name.is_empty():
		EventBus.player_named.emit(player_name)


## true si ya hay nombre (la partida empezó).
func has_name() -> bool:
	return not GameState.player_name.is_empty()
