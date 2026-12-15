class_name NewsFeed
extends RefCounted
## Cola de titulares del noticiero (HU-27). Las noticias del juego (lluvia, hora pico, logros,
## el rival) salen primero y en orden; cuando no hay, sale un titular de relleno al azar (con el
## RandomNumberGenerator que se recibe), sin repetir el último.

var _queue: Array[Headline] = []
var _fillers: Array[String] = []
var _max_queued: int
var _last: Headline = null


func _init(fillers: Array[String], max_queued: int) -> void:
	_fillers = fillers.duplicate()
	_max_queued = maxi(max_queued, 1)


## Agrega una noticia. No repite la que ya está al final; si la cola está llena, se pierde la
## más vieja.
func push(headline: Headline) -> void:
	if headline == null or (not _queue.is_empty() and _queue.back().same_as(headline)):
		return
	_queue.append(headline)
	while _queue.size() > _max_queued:
		_queue.pop_front()


## Cuántas noticias esperan.
func pending() -> int:
	return _queue.size()


## Siguiente titular: la noticia más vieja o, si no hay, uno de relleno. null si no hay nada.
func next(rng: RandomNumberGenerator) -> Headline:
	if not _queue.is_empty():
		_last = _queue.pop_front()
		return _last
	if _fillers.is_empty():
		return null
	var choices: Array[String] = []
	for key: String in _fillers:
		if _last == null or key != _last.key or _fillers.size() == 1:
			choices.append(key)
	_last = Headline.new(choices[rng.randi_range(0, choices.size() - 1)])
	return _last
