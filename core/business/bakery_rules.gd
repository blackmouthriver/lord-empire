class_name BakeryRules
extends RefCounted
## La panadería de la hermana (HU-32), el primer negocio: deja dinero por minuto de juego activo
## mientras está abierta. Tras el incendio se reconstruye con el seguro (se paga ya) o con un
## préstamo (no se paga ya, pero una parte de lo que deja va al banco hasta pagarlo).

## Cómo está la panadería.
enum State { NONE, OPEN, BURNED }
## Cómo se reconstruye después del incendio.
enum Choice { INSURANCE, LOAN }

var income_per_minute: float = 0.0
## Cada cuántos segundos de juego se paga lo acumulado.
var pay_every_s: float = 60.0
var insurance_cost: float = 0.0
var loan_repay: float = 0.0
## Parte de lo que deja la panadería que va al banco mientras haya préstamo.
var loan_share: float = 0.5


## Arma las reglas desde config; null si falta un número o no tiene sentido.
static func from_dict(data: Dictionary) -> BakeryRules:
	var numbers: Dictionary[String, float] = SaveFields.numbers(
		data, ["income_per_minute", "pay_every_s", "insurance_cost", "loan_repay", "loan_share"]
	)
	if numbers.is_empty():
		return null
	var rules: BakeryRules = BakeryRules.new()
	rules.income_per_minute = numbers["income_per_minute"]
	rules.pay_every_s = numbers["pay_every_s"]
	rules.insurance_cost = numbers["insurance_cost"]
	rules.loan_repay = numbers["loan_repay"]
	rules.loan_share = numbers["loan_share"]
	return rules if rules.is_valid() else null


## true si los números tienen sentido.
func is_valid() -> bool:
	return (
		income_per_minute > 0.0
		and pay_every_s > 0.0
		and insurance_cost >= 0.0
		and loan_repay >= 0.0
		and loan_share > 0.0
		and loan_share <= 1.0
	)


## Dinero que deja en seconds de juego.
func income(seconds: float) -> float:
	return income_per_minute * maxf(seconds, 0.0) / 60.0


## Reparte amount entre el jugador y el banco: [para el jugador, para el banco]. Al banco va
## loan_share mientras quede deuda, sin pasar de lo que se debe.
static func split(amount: float, loan_left: float, share: float) -> Array[float]:
	var to_bank: float = minf(maxf(amount, 0.0) * clampf(share, 0.0, 1.0), maxf(loan_left, 0.0))
	return [maxf(amount, 0.0) - to_bank, to_bank]
