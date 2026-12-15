class_name SaveReadResult
extends RefCounted
## Resultado de leer el texto de un guardado: si sirve y, en ese caso, su contenido.

## OK: firma válida. CORRUPT: no es un guardado legible. BAD_SIGNATURE: alguien lo cambió.
enum Status { OK, CORRUPT, BAD_SIGNATURE }

var status: Status
## Contenido del guardado; vacío si status no es OK.
var payload: Dictionary


func _init(p_status: Status, p_payload: Dictionary = {}) -> void:
	status = p_status
	payload = p_payload


## true si el guardado se puede usar.
func is_ok() -> bool:
	return status == Status.OK
