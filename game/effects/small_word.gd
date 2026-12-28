class_name SmallWord
extends FxText
## A short word said where something happens in a fight ("TICK", "CLICK"). An ability's look or a
## class's strike puts one up with [method say], for every class the same: in the hot colour its
## hero is drawn in, at the smallest size of the numbers' font, it rises a little and is gone in
## [constant LIFE] seconds. A hero has one at a time: its next takes the place of the one showing.
##
## It is never over a number. It starts where none is or will be soon, and steps aside from one that
## comes over it; with no room near its place it goes. The pool holds it among the names of
## abilities, so a number looks for room beside it, and a name and it part as two names do
## ([AbilityEffects]).

## Seconds it shows, and pixels it rises in each.
const LIFE: float = 0.7
const RISE: float = 11.0
## The budget of the [FxPool] it is held under: that of the abilities' names.
const BUDGET: StringName = &"ability_name"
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
## The moments ahead, in seconds, at which a number is looked at for a spot clear of it.
const LOOKS: Array[float] = [0.0, 0.1, 0.2, 0.3, 0.45, 0.6]
## A frame longer than this, in seconds, catches up on a stall: no word lasts through one.
const STALL: float = World.STALL_TICKS / GamePace.TICKS_A_SECOND

## The hero who says it.
var hero_id: int = -1

var _world: World
## The place it is said at: the middle of its foot, before it rises.
var _said_at: Vector2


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
	if word._find_room(0.0):
		world.fx.add(word, BUDGET)
	else:
		word.free()


## Moves it on by [param delta] seconds. False once its life is over, in a stall, and when a number
## has come over it and there is no room beside.
func advance(delta: float) -> bool:
	if delta > STALL or not super(delta):
		return false
	_stand()
	return not _is_on(_numbers(0.0, delta)) or _find_room(delta)


## Puts it at its place, [member screen_offset] from where it is said and inside the band the words
## of a fight keep to.
func _stand() -> void:
	set_anchor(_said_at + screen_offset)
	position += WordBand.shift(rect(), WordBand.of(_world.camera))


## Moves it to the first of [constant SPOTS] where it lies on no name, and on no number now or at
## any of [constant LOOKS]; false when each has one. [param delta] as [method _numbers] has it.
func _find_room(delta: float) -> bool:
	var taken: Array[Rect2] = []
	for other: Node2D in _world.fx.nodes(BUDGET):
		if other != self:
			taken.append((other as FxText).rect())
	for later: float in LOOKS:
		if age + later >= life:
			break
		for there: Rect2 in _numbers(later, delta):
			there.position.y += RISE * later  # as far down as the word will have risen by then
			taken.append(there)
	for spot: Vector2 in SPOTS:
		screen_offset = spot
		_stand()
		if not _is_on(taken):
			return true
	return false


func _is_on(taken: Array[Rect2]) -> bool:
	var mine: Rect2 = rect()
	for there: Rect2 in taken:
		if there.intersects(mine):
			return true
	return false


## The boxes of the numbers, and of the words shown with them, in [param later] seconds. In the
## pool's advance by [param delta] seconds the texts made after this one have still to move on.
func _numbers(later: float, delta: float) -> Array[Rect2]:
	var found: Array[Rect2] = []
	var within: Rect2 = WordBand.of(_world.camera)
	for node: Node2D in _world.fx.nodes(&"combat_text"):
		var number := node as FxText
		var at_age: float = number.age + later + (delta if number.order > order else 0.0)
		if at_age < number.life:
			var there: Rect2 = number.rect_at(at_age)
			there.position += WordBand.shift(there, within)
			found.append(there)
	return found
