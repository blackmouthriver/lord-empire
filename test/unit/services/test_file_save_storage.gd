extends GdUnitTestSuite
## Pruebas de FileSaveStorage en una carpeta temporal de user://.

const FOLDER: String = "user://test_file_save_storage/"


func after_test() -> void:
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER + file)
	DirAccess.remove_absolute(FOLDER)


func test_write_read_and_rename() -> void:
	var storage: FileSaveStorage = FileSaveStorage.new(FOLDER)
	assert_bool(storage.has_slot("a.json")).is_false()
	assert_str(storage.read_text("a.json")).is_empty()
	assert_bool(storage.write_text("a.json", "hola ñ")).is_true()
	assert_str(storage.read_text("a.json")).is_equal("hola ñ")
	assert_bool(storage.write_text("b.json", "viejo")).is_true()
	assert_bool(storage.rename_slot("a.json", "b.json")).is_true()
	assert_bool(storage.has_slot("a.json")).is_false()
	assert_str(storage.read_text("b.json")).is_equal("hola ñ")
