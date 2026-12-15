class_name MemorySaveStorage
extends SaveStorage
## Guardado falso en memoria, para pruebas: permite dañar archivos o hacer fallar la escritura.

## Ranura -> texto.
var slots: Dictionary = {}
## Si es true, write_text falla (disco lleno, por ejemplo).
var fail_writes: bool = false


func read_text(slot: String) -> String:
	return slots.get(slot, "")


func write_text(slot: String, text: String) -> bool:
	if fail_writes:
		return false
	slots[slot] = text
	return true


func has_slot(slot: String) -> bool:
	return slots.has(slot)


func rename_slot(from: String, to: String) -> bool:
	if not slots.has(from):
		return false
	slots[to] = slots[from]
	slots.erase(from)
	return true


func remove_slot(slot: String) -> bool:
	slots.erase(slot)
	return true
