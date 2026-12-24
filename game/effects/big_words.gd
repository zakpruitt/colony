class_name BigWords
extends RefCounted
## The big words showing: those of [LoopBeats] (a level up, a stable stage, the wipe's, a
## guardian's) and of [QuestEffects] (a quest done, a trap sprung, "QUEST!"). Numbers
## ([FightNumbers]) and abilities' names ([AbilityEffects]) made while one shows keep off its
## place ([method FxText.cover_at]).
##
## Whoever makes a big word adds it; it is forgotten as it leaves the world. The list is kept, so
## a frame asks it and makes nothing.

## Pixels kept clear round a big word, and round one fixed to the screen, which a shake of the
## camera moves over the world.
const GAP: float = 1.0
const SCREEN_GAP: float = 4.0
## The ways a name may step off a big word: up, down, left, right.
const WAYS: int = 4

## The big words showing, oldest first; not the caller's to change.
var showing: Array[FxText] = []

var _camera: WorldCamera
## Answers the world pixel at an offset from the middle of the screen.
var _screen_middle: Callable


## Call once: words fixed to the screen are where [param screen_middle] says, through
## [param camera].
func setup(camera: WorldCamera, screen_middle: Callable) -> void:
	_camera = camera
	_screen_middle = screen_middle


## [param text], placed, is a big word until it leaves the world.
func add(text: FxText) -> void:
	text.big = true
	showing.append(text)
	text.tree_exiting.connect(_forget.bind(text))


## Puts each word fixed to the screen where the camera has it now, any shake apart: the camera may
## have moved since the frame's effects last did. Call before asking where the words are.
func settle() -> void:
	for word: FxText in showing:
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
		sum += box.intersection(word.cover_at(word.age)).get_area()
	return sum


## The big word [param text] has come to lie on, of those already showing when it was made, or
## null: a text there before the word stays where it is.
func under(text: FxText) -> FxText:
	var box: Rect2 = text.rect()
	for word: FxText in showing:
		if text.age <= word.age and word.cover_at(word.age).intersects(box):
			return word
	return null


## The shortest move that takes [param box] off [param word], straight up, down or sideways: one
## that leaves it clear of every big word and where [param fits] (a box to a bool) has it, if
## there is one.
func way_off(word: FxText, box: Rect2, fits: Callable) -> Vector2:
	var cover: Rect2 = word.cover_at(word.age)
	var best := Vector2.ZERO
	var least: float = INF
	for index: int in WAYS:
		var way := Vector2.ZERO
		match index:
			0:
				way.y = floorf(cover.position.y - box.end.y)
			1:
				way.y = ceilf(cover.end.y - box.position.y)
			2:
				way.x = floorf(cover.position.x - box.end.x)
			3:
				way.x = ceilf(cover.end.x - box.position.x)
		var there := Rect2(box.position + way, box.size)
		var cost: float = way.length()
		if covered(there) > 0.0 or not fits.call(there):
			cost += WorldCamera.BAND_WIDTH  # after every way that is clear
		if cost < least:
			least = cost
			best = way
	return best


func _forget(text: FxText) -> void:
	showing.erase(text)
