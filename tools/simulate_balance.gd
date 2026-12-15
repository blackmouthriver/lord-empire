extends SceneTree
## Corre la simulación de balance (HU-15) y escribe el resumen en Markdown.
## Uso: godot --headless --path . -s res://tools/simulate_balance.gd [-- salida.md]
## Sin salida, escribe user://balance_resumen.md. Siempre lo muestra en la consola.
## Termina con código 1 si la primera contratación queda fuera de [balance_targets].

const DEFAULT_OUTPUT: String = "user://balance_resumen.md"


func _initialize() -> void:
	# Espera un cuadro para que los autoloads (Config, World) terminen de cargar.
	await process_frame
	var config: Node = root.get_node("Config")
	var world: Node = root.get_node("World")
	var sections: Dictionary = config.call("load_json", "res://config/balance.json")
	var stations: Array[int] = world.get("gas_stations")
	var sim: BalanceSim = BalanceSim.new(
		sections, world.get("city_graph"), world.get("taxi_start_node"), stations
	)
	var started: int = Time.get_ticks_msec()
	var report: BalanceReport = sim.run(int(sections["balance_sim"]["days"]))
	var text: String = report.to_markdown()
	text += "\nSimulado en %.1f s.\n" % ((Time.get_ticks_msec() - started) / 1000.0)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var output: String = args[0] if args.size() > 0 else DEFAULT_OUTPUT
	var file: FileAccess = FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(text)
	print(text)
	# Falla (código 1) si la primera contratación se sale de la meta.
	var target: Array = sections["balance_targets"]["first_hire_minutes"]
	quit(0 if report.is_first_hire_within(target[0], target[1]) else 1)
