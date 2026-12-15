class_name SaveStorage
extends RefCounted
## Interfaz del lugar donde se guardan los archivos de la partida (ranuras con nombre).
##
## La versión real escribe en user://; la falsa guarda en memoria para las pruebas.


## Texto de la ranura; vacío si no existe o no se pudo leer.
func read_text(_slot: String) -> String:
	push_error("SaveStorage.read_text() debe implementarse en una subclase.")
	return ""


## Escribe el texto completo en la ranura. false si falló.
func write_text(_slot: String, _text: String) -> bool:
	push_error("SaveStorage.write_text() debe implementarse en una subclase.")
	return false


## true si la ranura existe.
func has_slot(_slot: String) -> bool:
	push_error("SaveStorage.has_slot() debe implementarse en una subclase.")
	return false


## Cambia el nombre de una ranura, reemplazando la de destino. false si falló.
func rename_slot(_from: String, _to: String) -> bool:
	push_error("SaveStorage.rename_slot() debe implementarse en una subclase.")
	return false


## Borra la ranura. true si ya no existe.
func remove_slot(_slot: String) -> bool:
	push_error("SaveStorage.remove_slot() debe implementarse en una subclase.")
	return false
