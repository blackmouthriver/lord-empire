class_name NameRules
extends RefCounted
## Reglas del nombre del personaje: letras (con tildes y ñ), espacios, guion y apóstrofo.
##
## El largo se cuenta sin los espacios del inicio y del final.

## Resultado de revisar un nombre.
enum NameCheck { OK, EMPTY, TOO_SHORT, TOO_LONG, INVALID_CHARS }

## Empieza con letra; después letras, espacios, guion o apóstrofo.
const ALLOWED_PATTERN: String = "^\\p{L}[\\p{L} '\\-]*$"


## Nombre sin espacios al inicio ni al final.
static func clean(name: String) -> String:
	return name.strip_edges()


## Revisa un nombre con los largos mínimo y máximo dados.
static func check(name: String, min_length: int, max_length: int) -> NameCheck:
	var cleaned: String = clean(name)
	if cleaned.is_empty():
		return NameCheck.EMPTY
	var regex: RegEx = RegEx.create_from_string(ALLOWED_PATTERN)
	if regex.search(cleaned) == null:
		return NameCheck.INVALID_CHARS
	if cleaned.length() < min_length:
		return NameCheck.TOO_SHORT
	if cleaned.length() > max_length:
		return NameCheck.TOO_LONG
	return NameCheck.OK
