class_name RefreshGate
extends Node
## Vuelve a armar un panel sin perder toques. Armar de nuevo borra los botones; si eso pasa
## entre tocar y soltar el dedo, el toque se pierde y hay que tocar varias veces. Por eso el
## panel pide el refresco y este nodo lo hace cuando el dedo ya se levantó, a lo más una vez
## cada MIN_INTERVAL_S y solo si el panel se ve.

const MIN_INTERVAL_S: float = 0.5

var _action: Callable
var _pending: bool = false
var _cooldown_s: float = 0.0


## Crea la compuerta como hija de panel; action vuelve a armar el panel.
static func attach(panel: Control, action: Callable) -> RefreshGate:
	var gate: RefreshGate = RefreshGate.new()
	gate.name = "RefreshGate"
	gate._action = action
	panel.add_child(gate)
	return gate


## true mientras hay un dedo (o el botón del ratón) apretado en la pantalla.
static func is_touching() -> bool:
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


## Pide volver a armar el panel en cuanto se pueda sin perder un toque.
func request() -> void:
	_pending = true


func _process(delta: float) -> void:
	_cooldown_s = maxf(_cooldown_s - delta, 0.0)
	if not _pending or _cooldown_s > 0.0 or is_touching():
		return
	_pending = false
	var panel: Control = get_parent() as Control
	if panel == null or not panel.is_visible_in_tree():
		return
	_cooldown_s = MIN_INTERVAL_S
	_action.call()
