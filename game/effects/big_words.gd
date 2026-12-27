class_name BigWords
extends RefCounted
## The big words showing: those of [LoopBeats] (a level up, a stable stage, the wipe's, a
## guardian's) and of [QuestEffects] (a quest done, a trap sprung, "QUEST!", a lesson). Numbers
## ([FightNumbers]) and abilities' names ([AbilityEffects]) made while one shows keep off its
## place ([method FxText.cover_at]).
##
## Whoever makes a big word adds it; it is forgotten as it leaves the world. The list is kept, so
## a frame asks it and makes nothing.

## Pixels kept clear round a big word, and round one fixed to the screen, which a shake of the
## camera moves over the world.
const GAP: float = 1.0
const SCREEN_GAP: float = 4.0
## The ways a name may step off a big word.
const WAYS: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]

## The big words showing, oldest first; not the caller's to change.
var showing: Array[FxText] = []
## The band words are kept in as [method settle] last saw it, a shake left out.
var band: Rect2

var _camera: WorldCamera
## Answers the world pixel at an offset from the middle of the screen.
var _screen_middle: Callable


## Call once: words fixed to the screen are where [param screen_middle] says, through
## [param camera].
func setup(camera: WorldCamera, screen_middle: Callable) -> void:
	_camera = camera
	_screen_middle = screen_middle


## [param text], placed, is a big word until it leaves the world; [param banded], one that is moved
## into the band as it is drawn. One that says again what a word showing says over the same fighter
## counts as made when that one was.
func add(text: FxText, banded: bool = false) -> void:
	text.big = true
	if banded:
		text.band = WordBand.of(_camera, true)
	for word: FxText in showing:
		if word.text == text.text and word.follow_id == text.follow_id:
			text.order = mini(text.order, word.order)
	showing.append(text)
	text.tree_exiting.connect(_forget.bind(text))


## Puts each word fixed to the screen, and the band, where the camera has it now, any shake apart:
## the camera may have moved since the frame's effects last did. Call before asking where the words
## are.
func settle() -> void:
	if showing.is_empty():
		return
	band = WordBand.of(_camera, true)
	for word: FxText in showing:
		if word.band.has_area():
			word.band = band
		if word.on_screen and _camera != null:
			var at: Vector2 = _screen_middle.call(word.screen_offset)
			word.set_anchor(at - _camera.offset)


## Adds to [param texts] the big words it does not hold.
func join(texts: Array[FxText]) -> void:
	for word: FxText in showing:
		if not texts.has(word):
			texts.append(word)


## How many pixels of [param box] the big words cover now.
func covered(box: Rect2) -> float:
	var sum: float = 0.0
	for word: FxText in showing:
		sum += box.intersection(_place_of(word)).get_area()
	return sum


## The big word [param box] lies on, of those already showing when the text of [param order] was
## made, or null: a text there before the word stays where it is.
func under(box: Rect2, order: int) -> FxText:
	for word: FxText in showing:
		if order > word.order and _place_of(word).intersects(box):
			return word
	return null


## The shortest move that takes [param box] off [param word], straight up, down or sideways, and
## clear of every big word and of each of [param names] (other names' boxes), inside
## [param inside]; past one of those that is in the way too. None when there is no such move: a name
## may touch a big word, but never another name.
func way_off(word: FxText, box: Rect2, names: Array[Rect2], inside: Rect2) -> Vector2:
	var best := Vector2.ZERO
	var least: float = INF
	for way: Vector2 in WAYS:
		var there: Rect2 = _past(box, _place_of(word), way)
		for _pass: int in showing.size() + names.size():
			var next: Rect2 = _in_the_way(there, names)
			if not next.has_area():
				break
			there = _past(there, next, way)
		var moved: Vector2 = there.position - box.position
		if moved.length() >= least or WordBand.shift(there, inside) != Vector2.ZERO:
			continue
		if not _in_the_way(there, names).has_area():
			least = moved.length()
			best = moved
	return best


## The first big word's place, or box of [param names], that [param box] shares a pixel with; an
## empty box for none.
func _in_the_way(box: Rect2, names: Array[Rect2]) -> Rect2:
	for word: FxText in showing:
		if _place_of(word).intersects(box):
			return _place_of(word)
	for named: Rect2 in names:
		if named.intersects(box):
			return named
	return Rect2()


## [param box] moved [param way] (one of [constant WAYS]) until it is past [param other], in
## whole pixels.
static func _past(box: Rect2, other: Rect2, way: Vector2) -> Rect2:
	var by := Vector2.ZERO
	if way.x < 0.0:
		by.x = floorf(other.position.x - box.end.x)
	elif way.x > 0.0:
		by.x = ceilf(other.end.x - box.position.x)
	elif way.y < 0.0:
		by.y = floorf(other.position.y - box.end.y)
	else:
		by.y = ceilf(other.end.y - box.position.y)
	return Rect2(box.position + by, box.size)


## The place [param word] keeps now.
static func _place_of(word: FxText) -> Rect2:
	return word.still_box() if word.is_still() else word.cover_at(word.age)


func _forget(text: FxText) -> void:
	showing.erase(text)
