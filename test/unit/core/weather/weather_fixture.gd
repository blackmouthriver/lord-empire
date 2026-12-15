extends RefCounted
## Datos fijos del clima para las pruebas (no dependen de config/balance.json).


static func data() -> Dictionary:
	return {
		"seed": 7,
		"rush_hours": [[7, 9], [17, 19]],
		"rush_factor": 2.5,
		"avenue_columns": [4],
		"avenue_rows": [8],
		"rain_chance": 0.6,
		"rain_min_hours": 2,
		"rain_max_hours": 4,
		"rain_warning_hours": 1,
		"rain_factor": 1.3,
		"rain_spawn_factor": 0.7,
		"rain_pay_factor": 1.3,
		"rain_time_factor": 1.3,
	}
