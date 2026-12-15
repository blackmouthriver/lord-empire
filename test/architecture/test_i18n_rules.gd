extends GdUnitTestSuite
## Reglas de idiomas: ningún texto visible escrito en scenes/ ni core/, todas las llaves con
## es y en, y el formato corto de números igual en los dos idiomas.

const SCAN_DIRS: Array[String] = ["res://scenes", "res://core"]
## Propiedades de texto visible en escenas y scripts.
const TEXT_PROPERTIES: Array[String] = [
	"text", "placeholder_text", "tooltip_text", "title", "dialog_text"
]


func test_no_hardcoded_visible_text() -> void:
	var regex: RegEx = RegEx.new()
	var names: String = "|".join(TEXT_PROPERTIES)
	# Asignación de un texto literal con al menos una letra: text = "Hola".
	regex.compile('(?:^|[\\s.])(?:%s)\\s*=\\s*"[^"]*\\p{L}[^"]*"' % names)
	var draw_regex: RegEx = RegEx.new()
	draw_regex.compile('draw_string\\([^\\n]*"[^"]*\\p{L}[^"]*"')
	var violations: Array[String] = []
	for path: String in _list_files(SCAN_DIRS, ["gd", "tscn"]):
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for i: int in lines.size():
			var line: String = lines[i]
			if line.strip_edges().begins_with("#"):
				continue
			if regex.search(line) != null or draw_regex.search(line) != null:
				violations.append("%s:%d %s" % [path, i + 1, line.strip_edges()])
	assert_array(violations).is_empty()


func test_every_key_has_spanish_and_english() -> void:
	var file: FileAccess = FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	var header: PackedStringArray = file.get_csv_line()
	assert_array(Array(header)).contains_exactly(["keys", "es", "en"])
	var missing: Array[String] = []
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() == 1 and row[0].is_empty():
			continue
		if row.size() < 3 or row[1].strip_edges().is_empty() or row[2].strip_edges().is_empty():
			missing.append(row[0])
	assert_array(missing).is_empty()


func test_short_numbers_are_the_same_in_both_languages() -> void:
	var previous: String = TranslationServer.get_locale()
	var values: Array[float] = [0.0, 7.0, 150.0, 1234.0, 2500.0, 1.5e6, 3.2e9, 4.4e15]
	var by_language: Dictionary = {}
	for code: String in LanguageRules.SUPPORTED:
		TranslationServer.set_locale(code)
		var texts: Array[String] = []
		for value: float in values:
			texts.append(BigNumber.from_float(value).to_short_string())
		by_language[code] = texts
	TranslationServer.set_locale(previous)
	assert_array(by_language["es"]).is_equal(by_language["en"])
	assert_str(BigNumber.from_float(2500.0).to_short_string()).is_equal("2.5K")


func _list_files(dirs: Array[String], extensions: Array[String]) -> Array[String]:
	var result: Array[String] = []
	var pending: Array[String] = dirs.duplicate()
	while not pending.is_empty():
		var dir_path: String = pending.pop_back()
		for sub: String in DirAccess.get_directories_at(dir_path):
			pending.append(dir_path.path_join(sub))
		for file_name: String in DirAccess.get_files_at(dir_path):
			if file_name.get_extension() in extensions:
				result.append(dir_path.path_join(file_name))
	return result
