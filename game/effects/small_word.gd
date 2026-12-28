class_name SmallWord
extends FxText
## A short word said where something happens in a fight ("TICK", "CLICK"). An ability's look or a
## class's strike puts one up with [method say], for every class the same: in the hot colour its
## hero is drawn in, at the smallest size of the numbers' font, it rises a little and is gone in
## [constant LIFE] seconds. A hero has one at a time: its next takes the place of the one showing.
##
## It is never over a number, an ability's name or another's word. It starts where none is or will
## be soon, and steps aside from one that comes over it; with no room near its place it goes. The
## pool holds it among the names of abilities, so a number looks for room beside it.

## Seconds it shows, and pixels it rises in each.
const LIFE: float = 0.7
const RISE: float = 11.0
## The budget of the [FxPool] it is held under: that of the abilities' names. It is never over
## what is held under this or as a number.
const BUDGET: StringName = &"ability_name"
const NUMBERS: StringName = &"combat_text"
## Where it may stand, in pixels from the place it is said at, the nearest first.
const SPOTS: Array[Vector2] = [
	Vector2(0, 0),
	Vector2(0, -7),
	Vector2(0, 7),
	Vector2(10, 0),
	Vector2(-10, 0),
	Vector2(10, -7),
	Vector2(-10, -7),
	Vector2(0, -14),
	Vector2(18, 0),
	Vector2(-18, 0),
	Vector2(18, -12),
	Vector2(-18, -12),
	Vector2(0, -21),
	Vector2(26, 0),
	Vector2(-26, 0),
]
## The moments ahead, in seconds, at which what is written is looked at for a spot clear of it.
const LOOKS: Array[float] = [0.0, 0.1, 0.2, 0.3, 0.45, 0.6]
## A frame longer than this, in seconds, catches up on a stall: no word lasts through one.
const STALL: float = World.STALL_TICKS / GamePace.TICKS_A_SECOND

## The hero who says it.
var hero_id: int = -1

var _world: World
## The place it is said at: the middle of its foot, before it rises.
var _said_at: Vector2
## The band the words of a fight keep to, its own box and the seconds of the advance under way, as
## [method _is_on_me] reads them.
var _band: Rect2
var _mine: Rect2
var _step: float = 0.0
## Asked of every text written in every frame, so made once.
var _on_me: Callable = _is_on_me


## Hero [param id] says [param said] in [param world] at [param at], the middle of the word's foot
## in the world's pixels, or as near to it as there is room. Nothing is said while the world catches
## up on a stall.
static func say(world: World, said: String, at: Vector2, id: int) -> void:
	var hero: Hero = world.simulation.party.hero(id)
	var now := SimEvent.new(SimEvent.Kind.ABILITY_USED, world.simulation.tick, id)
	if hero == null or not world.may_animate(now):
		return
	for shown: Node2D in world.fx.nodes(BUDGET):
		if shown is SmallWord and (shown as SmallWord).hero_id == id:
			world.fx.remove(shown)
	var word := SmallWord.new()
	word.name = "SmallWord"
	word.kind = &"name"
	word.text = said
	word.color = world.looks.tone_of(hero.class_id).hot
	word.pops = false
	word.outline = true
	word.life = LIFE
	word.velocity = Vector2(0, -RISE)
	word.z_index = 2
	word.hero_id = id
	word._world = world
	word._said_at = at
	word._band = WordBand.of(world.camera)
	if word._find_room():
		world.fx.add(word, BUDGET)
	else:
		word.free()


## Moves it on by [param delta] seconds. False once its life is over, in a stall, and when something
## written has come over it and there is no room beside.
func advance(delta: float) -> bool:
	if delta > STALL or not super(delta):
		return false
	_step = delta
	_band = WordBand.of(_world.camera)
	_keep_in_band()
	if _world.fx.any(NUMBERS, _on_me) or _world.fx.any(BUDGET, _on_me):
		return _find_room()
	return true


## Moves it into the band, where its box is then [member _mine].
func _keep_in_band() -> void:
	_mine = rect()
	var shift: Vector2 = WordBand.shift(_mine, _band)
	_mine.position += shift
	position += shift


## Moves it to the first of [constant SPOTS] where it lies on nothing written, now or at any of
## [constant LOOKS]; false when each has something.
func _find_room() -> bool:
	var taken: Array[Rect2] = []
	for later: float in LOOKS:
		if age + later >= life:
			break
		for budget: StringName in [NUMBERS, BUDGET]:
			for node: Node2D in _world.fx.nodes(budget):
				var there: Rect2 = _written(node as FxText, later)
				if there.has_area():
					there.position.y += RISE * later  # as far as the word will have risen by then
					taken.append(there)
	for spot: Vector2 in SPOTS:
		screen_offset = spot
		set_anchor(_said_at + spot)
		_keep_in_band()
		if not _lies_on(taken):
			return true
	return false


func _lies_on(taken: Array[Rect2]) -> bool:
	for there: Rect2 in taken:
		if there.intersects(_mine):
			return true
	return false


## Whether [param node], a number or a word, is written over this now. Most are further to a side
## than so many characters reach, popped, which costs less to tell than where their box is.
func _is_on_me(node: Node2D) -> bool:
	var other := node as FxText
	var reaches: float = other.text.length() * PixelText.SIZE * (other.scale_factor + 1) / 2.0
	if absf(other.position.x - position.x) > reaches + _mine.size.x:
		return false
	var there: Rect2 = _written(other, 0.0)
	return there.has_area() and there.intersects(_mine)


## The box of [param other] in [param later] seconds, an empty one for a text that is over by then
## and for this word. In the pool's advance the texts made after this one have still to move on.
func _written(other: FxText, later: float) -> Rect2:
	var at_age: float = other.age + later + (_step if other.order > order else 0.0)
	if other == self or at_age >= other.life:
		return Rect2()
	var there: Rect2 = other.rect_at(at_age)
	there.position += WordBand.shift(there, _band)
	return there
