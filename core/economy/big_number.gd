class_name BigNumber
extends RefCounted
## Número muy grande inmutable: mantisa en [1, 10) por 10^exponente.
##
## Sirve para el dinero de un juego idle, que supera el límite de los enteros de 64 bits.
## Cada operación devuelve un BigNumber nuevo; nunca modifica el original.

const _SUFFIXES: Array[String] = ["", "K", "M", "B", "T"]
const _LETTERS: String = "abcdefghijklmnopqrstuvwxyz"
## Diferencia de exponentes a partir de la cual el número menor no cambia la suma.
const _PRECISION_DIGITS: int = 17
## Margen para mostrar enteros que quedaron apenas por debajo por redondeo.
const _DISPLAY_EPSILON: float = 0.000001

var mantissa: float
var exponent: int


func _init(p_mantissa: float = 0.0, p_exponent: int = 0) -> void:
	mantissa = p_mantissa
	exponent = p_exponent
	_normalize()


## Crea un BigNumber a partir de un float normal.
static func from_float(value: float) -> BigNumber:
	return BigNumber.new(value, 0)


static func zero() -> BigNumber:
	return BigNumber.new(0.0, 0)


func is_zero() -> bool:
	return mantissa == 0.0


func is_negative() -> bool:
	return mantissa < 0.0


func add(other: BigNumber) -> BigNumber:
	if is_zero():
		return other
	if other.is_zero():
		return self
	var diff: int = exponent - other.exponent
	if diff > _PRECISION_DIGITS:
		return self
	if diff < -_PRECISION_DIGITS:
		return other
	if diff >= 0:
		return BigNumber.new(mantissa + other.mantissa * pow(10.0, -diff), exponent)
	return BigNumber.new(mantissa * pow(10.0, diff) + other.mantissa, other.exponent)


func negated() -> BigNumber:
	return BigNumber.new(-mantissa, exponent)


func subtract(other: BigNumber) -> BigNumber:
	return add(other.negated())


func multiply(other: BigNumber) -> BigNumber:
	return BigNumber.new(mantissa * other.mantissa, exponent + other.exponent)


func multiply_float(factor: float) -> BigNumber:
	return BigNumber.new(mantissa * factor, exponent)


## Devuelve -1 si self < other, 0 si son iguales y 1 si self > other.
func compare(other: BigNumber) -> int:
	var difference: BigNumber = subtract(other)
	if difference.is_zero():
		return 0
	return -1 if difference.is_negative() else 1


func is_greater_or_equal(other: BigNumber) -> bool:
	return compare(other) >= 0


## Valor como float; pierde precisión o da INF con exponentes muy grandes.
func to_float() -> float:
	return mantissa * pow(10.0, exponent)


## Formato corto para la interfaz: 950, 1.5K, 23.4M, 1.2aa.
func to_short_string() -> String:
	if is_zero():
		return "0"
	var sign_text: String = "-" if is_negative() else ""
	var abs_mantissa: float = absf(mantissa)
	if exponent < 3:
		# El margen evita que 149.99999 (error de redondeo de una resta) se muestre como 149.
		return sign_text + str(floori(abs_mantissa * pow(10.0, exponent) + _DISPLAY_EPSILON))
	var tier: int = floori(exponent / 3.0)
	var scaled: float = abs_mantissa * pow(10.0, exponent % 3)
	var decimals: int = 1 if scaled < 100.0 else 0
	var rounded: float = snappedf(scaled, pow(10.0, -decimals))
	if rounded >= 1000.0:
		tier += 1
		rounded = snappedf(rounded / 1000.0, 0.1)
		decimals = 1
	var number_text: String = String.num(rounded, decimals)
	if number_text.ends_with(".0"):
		number_text = number_text.left(-2)
	return sign_text + number_text + suffix_for_tier(tier)


## Sufijo de cada grupo de mil: K, M, B, T y luego aa, ab ... zz.
static func suffix_for_tier(tier: int) -> String:
	if tier < _SUFFIXES.size():
		return _SUFFIXES[tier]
	var index: int = tier - _SUFFIXES.size()
	var first: String = _LETTERS[floori(float(index) / _LETTERS.length()) % _LETTERS.length()]
	var second: String = _LETTERS[index % _LETTERS.length()]
	return first + second


func to_dict() -> Dictionary:
	return {"m": mantissa, "e": exponent}


static func from_dict(data: Dictionary) -> BigNumber:
	var stored_mantissa: float = data.get("m", 0.0)
	var stored_exponent: int = data.get("e", 0)
	return BigNumber.new(stored_mantissa, stored_exponent)


func _normalize() -> void:
	if is_nan(mantissa) or is_inf(mantissa):
		push_error("BigNumber recibió un valor no finito; se usa 0.")
		mantissa = 0.0
	if mantissa == 0.0:
		exponent = 0
		return
	var shift: int = floori(log(absf(mantissa)) / log(10.0))
	mantissa = mantissa / pow(10.0, shift)
	exponent += shift
	# Corrige errores de redondeo del logaritmo (por ejemplo 9.9999999 o 10.0).
	if absf(mantissa) >= 10.0:
		mantissa /= 10.0
		exponent += 1
	elif absf(mantissa) < 1.0:
		mantissa *= 10.0
		exponent -= 1
