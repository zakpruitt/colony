class_name ClockmakerTouch
extends FxNode
## What a look of the Clockmaker's does to a fighter's own figure for a while. It is done again in
## every frame, after the world and the marks of its statuses have had their say, and goes with the
## act it waits on: in the first frame without it the figure is as they have it. Only its size and
## its place on its feet nobody else sets in every frame, so those are given back here.

enum Does {
	TURNS,  ## it looks the other way
	SHRINKS,  ## it is smaller
	PALES,  ## its lit pixels lose their colour
	MOVES,  ## it is drawn beside where it stands ([member way])
}

## The pool's budget it is held under.
const BUDGET: StringName = &"clockmaker_touch"
## A figure's size while it is smaller, and the game seconds it takes to come to it and back.
const SMALLER: float = 0.8
const EASES: float = 0.25
## What a figure without its colour is washed in, and how far.
const PALE: StringName = &"bone"
const PALED: float = 0.72

## Whose figure, and what is done to it.
var of: int = -1
var does: Does = Does.TURNS
## The act it waits on, and the game seconds it lasts at most. Its age is below 0 until it begins.
var act: ClassDrawer.Act = null
var life: float = INF
var age: float = 0.0
## Asked in every frame how many pixels to the right of where it stands one that moves is drawn.
var way: Callable

var _drawer: ClassDrawer
var _world: World


## Has [param by]'s world do [param what] to fighter [param id] for as long as [param with] goes
## on, [param seconds] of game time at most, beginning in [param after] seconds.
static func lay(
	by: ClassDrawer,
	id: int,
	what: Does,
	with: ClassDrawer.Act,
	seconds: float = INF,
	after: float = 0.0
) -> ClockmakerTouch:
	var made: ClockmakerTouch = _made(by, id, what, with, seconds)
	made.age = -after
	made._world.fx.add(made, BUDGET)
	return made


## Has fighter [param id] of [param by]'s world drawn beside where it stands, by [param along]
## ([member way]), for as long as [param with] goes on, [param seconds] of game time at most.
static func move(
	by: ClassDrawer, id: int, with: ClassDrawer.Act, along: Callable, seconds: float = INF
) -> void:
	var made: ClockmakerTouch = _made(by, id, Does.MOVES, with, seconds)
	made.way = along
	made._world.fx.add(made, BUDGET)


## How many pixels to the right of where it stands [param sprite] is drawn by a touch.
static func aside_of(sprite: CharacterSprite) -> float:
	var mirror := sprite.get_node("Mirror") as Node2D
	return mirror.position.x - (0.0 if sprite.seat.facing > 0 else 1.0)


static func _made(
	by: ClassDrawer, id: int, what: Does, with: ClassDrawer.Act, seconds: float
) -> ClockmakerTouch:
	var made := ClockmakerTouch.new()
	made.name = "ClockmakerTouch"
	made.of = id
	made.does = what
	made.act = with
	made.life = seconds
	made._drawer = by
	made._world = by.world()
	return made


## It is over: the next frame goes without it.
func let_go() -> void:
	life = age


func advance(delta: float) -> bool:
	age += delta * GamePace.RATE
	var sprite: CharacterSprite = _world.character(of)
	if sprite == null or sprite.is_dead() or age >= life or not _drawer._acts.has(act):
		return false
	if age < 0.0:
		return true
	match does:
		Does.TURNS:
			sprite.set_facing(-roundi(sprite.seat.facing))
		Does.SHRINKS:
			var eased: float = minf(age, life - age) / EASES
			var size: float = lerpf(1.0, SMALLER, clampf(eased, 0.0, 1.0))
			sprite.scale = Vector2(size, size)
		Does.PALES:
			sprite.look.set_status(Deepglow.colour(PALE), PALED, sprite.look._fade)
		Does.MOVES:
			_shift(sprite, way.call() as float)
	return true


## A figure that was smaller has its size again, but one that has fallen, which is not seen to grow;
## and one that moved is over its feet.
func _exit_tree() -> void:
	var sprite: CharacterSprite = _world.character(of) if _world != null else null
	if sprite == null:
		return
	if does == Does.SHRINKS and not sprite.is_dead():
		sprite.scale = Vector2.ONE
	elif does == Does.MOVES:
		_shift(sprite, 0.0)


## Draws [param sprite] [param pixels] to the right of where it stands. Its mirror is where it turns
## about ([method CharacterSprite.set_facing]).
func _shift(sprite: CharacterSprite, pixels: float) -> void:
	var mirror := sprite.get_node("Mirror") as Node2D
	mirror.position.x = (0.0 if sprite.seat.facing > 0 else 1.0) + roundf(pixels)
