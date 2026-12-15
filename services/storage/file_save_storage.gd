class_name FileSaveStorage
extends SaveStorage
## Guardado real: cada ranura es un archivo de texto dentro de una carpeta (user:// por defecto).
## Solo lee y escribe texto; nunca carga recursos ni scripts.

var _folder: String


func _init(folder: String = "user://") -> void:
	_folder = folder if folder.ends_with("/") else folder + "/"
	DirAccess.make_dir_recursive_absolute(_folder)


func read_text(slot: String) -> String:
	if not has_slot(slot):
		return ""
	var file: FileAccess = FileAccess.open(_path(slot), FileAccess.READ)
	if file == null:
		return ""
	var length: int = file.get_length()
	if length > SaveCodec.MAX_LENGTH * 4:
		return ""
	return file.get_as_text()


func write_text(slot: String, text: String) -> bool:
	var file: FileAccess = FileAccess.open(_path(slot), FileAccess.WRITE)
	if file == null:
		return false
	var stored: bool = file.store_string(text)
	file.flush()
	var ok: bool = stored and file.get_error() == OK
	file.close()
	return ok


func has_slot(slot: String) -> bool:
	return FileAccess.file_exists(_path(slot))


func rename_slot(from: String, to: String) -> bool:
	return DirAccess.rename_absolute(_path(from), _path(to)) == OK


func remove_slot(slot: String) -> bool:
	if not has_slot(slot):
		return true
	return DirAccess.remove_absolute(_path(slot)) == OK


func _path(slot: String) -> String:
	return _folder + slot
