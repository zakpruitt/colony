class_name ClockmakerTouch
extends FxNode
## What a look of the Clockmaker's does for a while to the way a fighter looks and to its colour.
## The world and the marks of its statuses set both in every frame, so this does it again after
## them, and goes with the act it waits on: in the first frame without it the figure is as they have
## it. Its place and its size a figure lends itself ([SpriteLoans]).

enum Does {
	LOOKS,  ## it looks to one side ([member side])
	PALES,  ## its lit pixels lose their colour
}

## The pool's budget it is held under.
const BUDGET: StringName = &"clockmaker_touch"
## What a figure without its colour is washed in, and how far.
const PALE: StringName = &"bone"
const PALED: float = 0.72

## Whose figure, what is done to it, and the side it looks to: 1 right, -1 left.
var of: int = -1
var does: Does = Does.LOOKS
var side: int = 1
## The act it waits on, and the game seconds it lasts at most. Its age is below 0 until it begins.
var act: ClassDrawer.Act = null
var life: float = INF
var age: float = 0.0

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
	var made := ClockmakerTouch.new()
	made.name = "ClockmakerTouch"
	made.of = id
	made.does = what
	made.act = with
	made.life = seconds
	made.age = -after
	made._drawer = by
	made._world = by.world()
	made._world.fx.add(made, BUDGET)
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
		Does.LOOKS:
			sprite.set_facing(side)
		Does.PALES:
			sprite.look.set_status(Deepglow.colour(PALE), PALED, sprite.look._fade)
	return true
