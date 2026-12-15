extends Node
## Estado único de la partida. Solo los gestores lo cambian, mediante comandos.
##
## Guarda el dinero, la intersección del taxi y los pedidos visibles.
## Cada historia de usuario del MVP le agrega lo suyo.

var money: BigNumber = BigNumber.zero()
## Última intersección donde quedó el taxi. Solo la cambia el gestor Driving.
var taxi_node: int = 0
## Pedidos visibles en el mapa. Solo lo cambia el gestor Orders.
var order_board: OrderBoard = null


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
