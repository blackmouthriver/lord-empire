extends GdUnitTestSuite
## Pruebas de SaveCodec: firma, archivo alterado y archivo cortado.

const KEY: String = "clave-de-prueba"


func _key() -> PackedByteArray:
	return KEY.to_utf8_buffer()


func _payload() -> Dictionary:
	return {"save_version": 1, "money": {"m": 1.5, "e": 3}, "player_name": "Ñandú"}


func test_round_trip_keeps_payload() -> void:
	var text: String = SaveCodec.encode(_payload(), _key())
	var read: SaveReadResult = SaveCodec.decode(text, _key())
	assert_bool(read.is_ok()).is_true()
	assert_str(read.payload["player_name"]).is_equal("Ñandú")
	assert_float(read.payload["money"]["m"]).is_equal(1.5)


func test_edited_payload_has_bad_signature() -> void:
	var text: String = SaveCodec.encode(_payload(), _key())
	var edited: String = text.replace("1.5", "9.5")
	var read: SaveReadResult = SaveCodec.decode(edited, _key())
	assert_int(read.status).is_equal(SaveReadResult.Status.BAD_SIGNATURE)
	assert_bool(read.is_ok()).is_false()
	assert_dict(read.payload).is_empty()


func test_other_key_has_bad_signature() -> void:
	var text: String = SaveCodec.encode(_payload(), _key())
	var read: SaveReadResult = SaveCodec.decode(text, "otra".to_utf8_buffer())
	assert_int(read.status).is_equal(SaveReadResult.Status.BAD_SIGNATURE)


func test_file_cut_in_half_is_corrupt() -> void:
	var text: String = SaveCodec.encode(_payload(), _key())
	var cut: String = text.substr(0, text.length() >> 1)
	assert_int(SaveCodec.decode(cut, _key()).status).is_equal(SaveReadResult.Status.CORRUPT)


func test_empty_or_foreign_text_is_corrupt() -> void:
	assert_int(SaveCodec.decode("", _key()).status).is_equal(SaveReadResult.Status.CORRUPT)
	var foreign: String = JSON.stringify({"format": "otro", "payload": "{}", "signature": ""})
	assert_int(SaveCodec.decode(foreign, _key()).status).is_equal(SaveReadResult.Status.CORRUPT)
	assert_int(SaveCodec.decode("[1, 2]", _key()).status).is_equal(SaveReadResult.Status.CORRUPT)


func test_too_long_text_is_corrupt() -> void:
	var huge: String = " ".repeat(SaveCodec.MAX_LENGTH + 1)
	assert_int(SaveCodec.decode(huge, _key()).status).is_equal(SaveReadResult.Status.CORRUPT)


func test_signature_of_is_stable_hex() -> void:
	var first: String = SaveCodec.signature_of("hola", _key())
	assert_str(first).is_equal(SaveCodec.signature_of("hola", _key()))
	assert_int(first.length()).is_equal(64)
	assert_str(first).is_not_equal(SaveCodec.signature_of("hola!", _key()))


func test_is_signature_valid() -> void:
	var signature: String = SaveCodec.signature_of("hola", _key())
	assert_bool(SaveCodec.is_signature_valid("hola", signature, _key())).is_true()
	assert_bool(SaveCodec.is_signature_valid("hola", signature.to_upper(), _key())).is_true()
	assert_bool(SaveCodec.is_signature_valid("hola", "abc", _key())).is_false()
	assert_bool(SaveCodec.is_signature_valid("chao", signature, _key())).is_false()
