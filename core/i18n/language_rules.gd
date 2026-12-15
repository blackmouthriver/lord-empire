class_name LanguageRules
extends RefCounted
## Qué idioma usar: el que eligió el jugador en Ajustes o, si no eligió, el del celular.
## Si el idioma del celular no está traducido, se usa el de respaldo (inglés).

## Idiomas con traducción completa en i18n/textos.csv.
const SUPPORTED: Array[String] = ["es", "en"]
const FALLBACK: String = "en"


## Idioma a usar. saved es el elegido en Ajustes (vacío si nunca eligió); os_locale es el del
## sistema, como "es_CO", "en-US" o "pt_BR".
static func pick(saved: String, os_locale: String) -> String:
	if is_supported(saved):
		return saved
	var language: String = language_of(os_locale)
	return language if is_supported(language) else FALLBACK


## Parte del idioma de un locale: "es_CO" -> "es", "EN-us" -> "en".
static func language_of(locale: String) -> String:
	var cut: int = locale.length()
	for separator: String in ["_", "-"]:
		var index: int = locale.find(separator)
		if index >= 0:
			cut = mini(cut, index)
	return locale.left(cut).to_lower()


## true si code es un idioma con traducción.
static func is_supported(code: String) -> bool:
	return code in SUPPORTED
