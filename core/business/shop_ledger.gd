class_name ShopLedger
extends RefCounted
## Cuentas de un negocio en un tiempo dado (HU-50): ingreso, insumos, salarios de los empleados
## y del gerente, y la ganancia que queda.

var income: float = 0.0
var supplies: float = 0.0
var staff: float = 0.0
var manager: float = 0.0


## Ganancia: ingreso menos insumos, empleados y gerente. Puede ser negativa.
func net() -> float:
	return income - supplies - staff - manager


## Todos los costos juntos.
func costs() -> float:
	return supplies + staff + manager
