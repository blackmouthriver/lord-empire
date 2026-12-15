class_name PrestigeRules
extends RefCounted
## Reglas del prestigio (HU-62): al ganar la ciudad se vende la empresa o se deja a un CEO.
## Vender da Influencia según el valor de la empresa y reinicia la ciudad; delegar da una parte
## de esa Influencia y un ingreso pasivo pequeño por minuto que sigue en la partida nueva.

## Valor de cada carro de la flotilla.
var car_value: float = 0.0
## Valor de cada nivel de negocio comprado.
var shop_level_value: float = 0.0
## Valor de cada barrio dominado.
var district_value: float = 0.0
## Valor de cada nivel de la sede.
var hq_level_value: float = 0.0
## Unidad de valor para la Influencia: Influencia = sale_factor × raíz(valor / unidad).
var value_unit: float = 1.0
var sale_factor: float = 0.0
## Parte de la Influencia de vender que da delegar (0,4 = 40 %).
var delegate_share: float = 0.0
## Ingreso por minuto de una ciudad delegada, como fracción del valor de la empresa.
var delegate_income_rate: float = 0.0


## Arma las reglas desde la sección [prestige] de config.
static func from_dict(data: Dictionary) -> PrestigeRules:
	var rules: PrestigeRules = PrestigeRules.new()
	rules.car_value = maxf(float(data.get("car_value", 0.0)), 0.0)
	rules.shop_level_value = maxf(float(data.get("shop_level_value", 0.0)), 0.0)
	rules.district_value = maxf(float(data.get("district_value", 0.0)), 0.0)
	rules.hq_level_value = maxf(float(data.get("hq_level_value", 0.0)), 0.0)
	rules.value_unit = maxf(float(data.get("value_unit", 1.0)), 1.0)
	rules.sale_factor = maxf(float(data.get("sale_factor", 0.0)), 0.0)
	rules.delegate_share = clampf(float(data.get("delegate_share", 0.0)), 0.0, 1.0)
	rules.delegate_income_rate = maxf(float(data.get("delegate_income_rate", 0.0)), 0.0)
	return rules


## Valor de la empresa: dinero más carros, niveles de negocios, barrios y sede.
func company_value(
	money: float, fleet_cars: int, shop_levels: int, districts: int, hq_level: int
) -> float:
	return (
		maxf(money, 0.0)
		+ maxi(fleet_cars, 0) * car_value
		+ maxi(shop_levels, 0) * shop_level_value
		+ maxi(districts, 0) * district_value
		+ maxi(hq_level, 0) * hq_level_value
	)


## Influencia que da vender una empresa de ese valor.
func sale_influence(value: float) -> int:
	return floori(sale_factor * sqrt(maxf(value, 0.0) / value_unit))


## Influencia que da delegar una empresa de ese valor (una parte de la de vender).
func delegate_influence(value: float) -> int:
	return floori(sale_influence(value) * delegate_share)


## Ingreso por minuto que deja una ciudad delegada de ese valor.
func delegate_income(value: float) -> float:
	return maxf(value, 0.0) * delegate_income_rate
