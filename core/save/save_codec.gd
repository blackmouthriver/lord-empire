class_name SaveCodec
extends RefCounted
## Arma y revisa el texto de un guardado: un JSON con el contenido y su firma HMAC-SHA256.
##
## El contenido (payload) va como texto dentro del JSON y la firma se calcula sobre ese texto
## exacto; así, leer y volver a escribir los números no cambia la firma. La firma solo frena
## ediciones casuales (ADR 0003): lo que valga dinero real se validará en el servidor.

## Marca del formato, para reconocer un archivo de guardado de este juego.
const FORMAT: String = "lord-empire-save"
## Tamaño máximo aceptado en caracteres; un texto más grande se trata como dañado.
const MAX_LENGTH: int = 1_048_576


## Texto listo para escribir en disco con payload firmado con key.
static func encode(payload: Dictionary, key: PackedByteArray) -> String:
	var body: String = JSON.stringify(payload, "", true, true)
	var envelope: Dictionary = {
		"format": FORMAT, "payload": body, "signature": signature_of(body, key)
	}
	return JSON.stringify(envelope, "\t", true, true)


## Lee un texto de guardado. Nunca ejecuta nada: solo interpreta JSON.
static func decode(text: String, key: PackedByteArray) -> SaveReadResult:
	if text.is_empty() or text.length() > MAX_LENGTH:
		return SaveReadResult.new(SaveReadResult.Status.CORRUPT)
	var envelope: Variant = JSON.parse_string(text)
	if not envelope is Dictionary:
		return SaveReadResult.new(SaveReadResult.Status.CORRUPT)
	var fields: Dictionary = envelope
	var body: Variant = fields.get("payload")
	var signature: Variant = fields.get("signature")
	if fields.get("format") != FORMAT or not body is String or not signature is String:
		return SaveReadResult.new(SaveReadResult.Status.CORRUPT)
	var body_text: String = body
	var signature_text: String = signature
	if not is_signature_valid(body_text, signature_text, key):
		return SaveReadResult.new(SaveReadResult.Status.BAD_SIGNATURE)
	var payload: Variant = JSON.parse_string(body_text)
	if not payload is Dictionary:
		return SaveReadResult.new(SaveReadResult.Status.CORRUPT)
	var payload_data: Dictionary = payload
	return SaveReadResult.new(SaveReadResult.Status.OK, payload_data)


## Firma HMAC-SHA256 de text, en hexadecimal.
static func signature_of(text: String, key: PackedByteArray) -> String:
	var crypto: Crypto = Crypto.new()
	return crypto.hmac_digest(HashingContext.HASH_SHA256, key, text.to_utf8_buffer()).hex_encode()


## true si signature es la firma de text. Compara en tiempo constante.
static func is_signature_valid(text: String, signature: String, key: PackedByteArray) -> bool:
	var expected: PackedByteArray = signature_of(text, key).to_utf8_buffer()
	var given: PackedByteArray = signature.to_lower().to_utf8_buffer()
	if expected.size() != given.size():
		return false
	var crypto: Crypto = Crypto.new()
	return crypto.constant_time_compare(expected, given)
