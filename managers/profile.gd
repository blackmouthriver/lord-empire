extends Node
## Gestor del perfil del personaje: el nombre y el avatar (HU-81).

var _avatars: AvatarCatalog = null


func _ready() -> void:
	_avatars = AvatarCatalog.from_dict(Config.get_section("avatars"))
	if _avatars == null:
		push_error("La sección avatars de config/balance.json no es válida.")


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


## Avatares para elegir.
func avatars() -> AvatarCatalog:
	return _avatars


## Cómo se ve el jugador: su avatar o el de siempre.
func avatar() -> AvatarCatalog.Look:
	return null if _avatars == null else _avatars.look_or_default(GameState.avatar_id)


## Comando: elegir el avatar id. false si no existe.
func set_avatar(id: String) -> bool:
	if _avatars == null or _avatars.find(id) == null:
		return false
	GameState.avatar_id = id
	EventBus.avatar_changed.emit(id)
	return true


## Carga el avatar de una partida guardada; uno que no existe queda como el de siempre.
func restore_avatar(id: String) -> void:
	GameState.avatar_id = id if _avatars != null and _avatars.find(id) != null else ""
	EventBus.avatar_changed.emit(GameState.avatar_id)
