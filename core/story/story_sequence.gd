class_name StorySequence
extends RefCounted
## Historia en viñetas (HU-09): el orden de las viñetas y cómo se avanza. Los datos vienen de
## data/story/ y los textos de i18n/.

## Índice que devuelve next_index() cuando ya no hay más viñetas.
const DONE: int = -1

var _panels: Array[StoryPanel] = []


## Arma la historia; null si no tiene viñetas, si pasa de max_panels o si alguna está mal.
static func from_dict(data: Dictionary, max_panels: int) -> StorySequence:
	var stored: Variant = data.get("panels")
	if not stored is Array:
		return null
	var list: Array = stored
	if list.is_empty() or list.size() > max_panels:
		return null
	var sequence: StorySequence = StorySequence.new()
	for item: Variant in list:
		if not item is Dictionary:
			return null
		var item_data: Dictionary = item
		var panel: StoryPanel = StoryPanel.from_dict(item_data)
		if panel == null:
			return null
		sequence._panels.append(panel)
	return sequence


## Cuántas viñetas tiene.
func size() -> int:
	return _panels.size()


## Viñeta index; null si no existe.
func panel(index: int) -> StoryPanel:
	if index < 0 or index >= _panels.size():
		return null
	return _panels[index]


## Viñeta que sigue a index, o DONE si index era la última.
func next_index(index: int) -> int:
	return index + 1 if index + 1 < _panels.size() else DONE


## true si index es la última viñeta.
func is_last(index: int) -> bool:
	return index == _panels.size() - 1
