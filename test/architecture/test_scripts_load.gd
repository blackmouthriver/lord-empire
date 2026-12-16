extends GdUnitTestSuite
## Todos los scripts de escenas y gestores cargan sin errores de sintaxis. Las pruebas de
## integración no abren la pantalla principal, así que sin esto un error en un script de
## escena solo se vería en el celular (pantalla negra).

const FOLDERS: Array[String] = ["res://scenes", "res://managers"]


func test_every_scene_and_manager_script_loads() -> void:
	var broken: Array[String] = []
	for folder: String in FOLDERS:
		for path: String in _scripts(folder):
			var script: Script = load(path) as Script
			if script == null or not script.can_instantiate():
				broken.append(path)
	assert_array(broken).is_empty()


func test_main_scene_loads() -> void:
	var scene: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	assert_object(scene).is_not_null()
	assert_bool(scene.can_instantiate()).is_true()


func _scripts(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append(folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		found.append_array(_scripts(folder.path_join(sub)))
	return found
