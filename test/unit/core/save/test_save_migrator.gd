extends GdUnitTestSuite
## Pruebas de SaveMigrator, con un guardado de referencia de la versión 1.

const FIXTURE_V1: String = "res://test/fixtures/saves/save_v1.json"
## Misma sal que SaveGame: el archivo de referencia se firmó con ella.
const SALT: String = "lord-empire-taxi-tycoon-save-format"


## Paso de ejemplo de la versión 1 a la 2: separa el nombre en "profile".
static func _v1_to_v2(payload: Dictionary) -> Dictionary:
	var result: Dictionary = payload.duplicate(true)
	result["profile"] = {"name": result["player_name"]}
	result.erase("player_name")
	return result


func _fixture_payload() -> Dictionary:
	var text: String = FileAccess.get_file_as_string(FIXTURE_V1)
	var read: SaveReadResult = SaveCodec.decode(text, SALT.to_utf8_buffer())
	assert_bool(read.is_ok()).is_true()
	return read.payload


func test_version_of() -> void:
	assert_int(SaveMigrator.version_of({"save_version": 1})).is_equal(1)
	assert_int(SaveMigrator.version_of({"save_version": 2.0})).is_equal(2)
	assert_int(SaveMigrator.version_of({})).is_equal(0)
	assert_int(SaveMigrator.version_of({"save_version": "1"})).is_equal(0)
	assert_int(SaveMigrator.version_of({"save_version": 1.5})).is_equal(0)
	assert_int(SaveMigrator.version_of({"save_version": -3})).is_equal(0)


func test_migrates_reference_v1_to_v2() -> void:
	var migrator: SaveMigrator = SaveMigrator.new({1: _v1_to_v2})
	var original: Dictionary = _fixture_payload()
	var migrated: Dictionary = migrator.migrate(original, 2)
	assert_int(SaveMigrator.version_of(migrated)).is_equal(2)
	assert_str(migrated["profile"]["name"]).is_equal("Mateo Rivas")
	assert_bool(migrated.has("player_name")).is_false()
	# El original no cambia.
	assert_bool(original.has("player_name")).is_true()


func test_current_version_passes_unchanged() -> void:
	var payload: Dictionary = _fixture_payload()
	assert_dict(SaveMigrator.new().migrate(payload, 1)).is_equal(payload)


func test_v1_without_fleet_is_not_a_current_snapshot() -> void:
	# Sin migrar, a un guardado v1 le falta la flotilla y no se acepta.
	assert_object(GameSnapshot.from_dict(_fixture_payload(), 1000.0)).is_null()


func test_reference_v1_loads_as_current_snapshot() -> void:
	var migrator: SaveMigrator = SaveMigrator.new(SaveMigrations.steps())
	var payload: Dictionary = migrator.migrate(_fixture_payload(), GameSnapshot.VERSION)
	var snapshot: GameSnapshot = GameSnapshot.from_dict(payload, 1000.0)
	assert_object(snapshot).is_not_null()
	assert_int(snapshot.level).is_equal(3)
	assert_object(snapshot.trip).is_not_null()
	assert_bool(snapshot.has_second_car).is_false()
	assert_bool(snapshot.driver_hired).is_false()


func test_newer_or_unknown_versions_fail() -> void:
	var migrator: SaveMigrator = SaveMigrator.new()
	assert_dict(migrator.migrate({"save_version": 5}, 2)).is_empty()
	assert_dict(migrator.migrate({}, 2)).is_empty()
	# Falta el paso de 1 a 2.
	assert_dict(migrator.migrate({"save_version": 1}, 2)).is_empty()
