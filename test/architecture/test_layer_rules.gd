extends GdUnitTestSuite
## Reglas de arquitectura: core/ y sim/ son lógica pura y el balance vive en config/.

const CORE_DIR: String = "res://core"
const SIM_DIR: String = "res://sim"
const FORBIDDEN_IN_CORE: Array[String] = [
	"extends Node",
	"extends Control",
	"extends Sprite",
	"get_tree()",
	"Time.get_",
	"randi()",
	"randf()",
	"FileAccess.",
]


func test_core_scripts_are_pure_logic() -> void:
	var violations: Array[String] = []
	for path: String in _list_scripts(CORE_DIR) + _list_scripts(SIM_DIR):
		var source: String = FileAccess.get_file_as_string(path)
		for forbidden: String in FORBIDDEN_IN_CORE:
			if source.contains(forbidden):
				violations.append("%s usa '%s'" % [path, forbidden])
	assert_array(violations).is_empty()


func test_balance_config_is_valid_json() -> void:
	var text: String = FileAccess.get_file_as_string("res://config/balance.json")
	var parsed: Variant = JSON.parse_string(text)
	assert_bool(parsed is Dictionary).is_true()
	var config: Dictionary = parsed
	var schema_version: int = config.get("schema_version", 0)
	assert_int(schema_version).is_greater(0)


func _list_scripts(dir_path: String) -> Array[String]:
	var result: Array[String] = []
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return result
	for file_name: String in dir.get_files():
		if file_name.ends_with(".gd"):
			result.append(dir_path.path_join(file_name))
	for sub_dir: String in dir.get_directories():
		result.append_array(_list_scripts(dir_path.path_join(sub_dir)))
	return result
