class_name SaveLimits
extends RefCounted
## Límites de cordura para aceptar un guardado. Vienen de config/balance.json y del mapa.

var graph: CityGraph
var tank_liters: float
var reputation_min: int
var reputation_max: int
var name_min_length: int
var name_max_length: int
## Cuántas veces puede crecer el dinero entre un guardado y el anterior.
var max_money_growth: float
## Máximo de carros para conductores (HU-22).
var max_cars: int = 0
## Árbol de mejoras del taxi (HU-20); null = no se revisan.
var upgrades: UpgradeTree = null
## Viviendas y mejoras de la vivienda (HU-21); null = no se revisan.
var homes: HomeCatalog = null
var home_upgrades: UpgradeTree = null
## Por debajo de este dinero no se revisa el crecimiento (de $0 a $500 es normal).
var money_growth_floor: float


func _init(p_graph: CityGraph, p_tank_liters: float) -> void:
	graph = p_graph
	tank_liters = p_tank_liters
