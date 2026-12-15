class_name ChapterBook
extends RefCounted
## Los capítulos de la historia en orden (HU-29) y cómo se avanza: capítulo actual, momento
## dentro de él y viajes desde el último momento.

var _chapters: Array[Chapter] = []


## Arma el libro desde una lista de data/story/; null si algún capítulo está mal.
static func from_list(list: Array, max_panels: int) -> ChapterBook:
	var book: ChapterBook = ChapterBook.new()
	for item: Variant in list:
		var chapter: Chapter = Chapter.from_dict(item, max_panels) if item is Dictionary else null
		if chapter == null:
			return null
		book._chapters.append(chapter)
	return book


## Cuántos capítulos hay.
func size() -> int:
	return _chapters.size()


## Capítulo index; null si no existe (por ejemplo, la historia ya terminó).
func chapter(index: int) -> Chapter:
	return _chapters[index] if index >= 0 and index < _chapters.size() else null


## true si el avance guardado tiene sentido: capítulo hasta el final y momento dentro de él.
func is_valid_progress(chapter_index: int, beat_index: int, trips: int) -> bool:
	if chapter_index < 0 or chapter_index > _chapters.size() or trips < 0:
		return false
	if chapter_index == _chapters.size():
		return beat_index == 0
	var current: Chapter = _chapters[chapter_index]
	if current.is_duel_pending(beat_index):
		return true
	return beat_index >= 0 and beat_index < current.size()


## Avance después de terminar el momento beat_index: [capítulo, momento]. Si el capítulo tiene
## duelo, después del último momento queda esperándolo (momento = cantidad de momentos).
func advance(chapter_index: int, beat_index: int) -> Array[int]:
	var current: Chapter = chapter(chapter_index)
	if current == null:
		return [chapter_index, beat_index]
	if beat_index + 1 < current.size() or current.is_duel_pending(beat_index + 1):
		return [chapter_index, beat_index + 1]
	return [chapter_index + 1, 0]


## Avance después de ganar el duelo del capítulo: el siguiente capítulo.
func after_duel(chapter_index: int) -> Array[int]:
	var next: Array[int] = [chapter_index, 0]
	if chapter(chapter_index) != null:
		next[0] = chapter_index + 1
	return next
