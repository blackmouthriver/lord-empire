extends Node
## Estado único de la partida. Solo los gestores lo cambian, mediante comandos.
##
## En la Fase 0 solo guarda el dinero; cada historia de usuario del MVP le agrega lo suyo.

var money: BigNumber = BigNumber.zero()


func add_money(amount: BigNumber) -> void:
	money = money.add(amount)
	EventBus.money_changed.emit(money)


## Gasta dinero solo si alcanza. Devuelve true si se hizo el gasto.
func try_spend(amount: BigNumber) -> bool:
	if not money.is_greater_or_equal(amount):
		return false
	money = money.subtract(amount)
	EventBus.money_changed.emit(money)
	return true
