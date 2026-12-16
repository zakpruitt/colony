class_name RogueDrawer
extends ClassDrawer
## The looks of the Rogue's abilities: straight cuts and drops, quick, close and red. Each
## ability's look is a [RogueLook] of its own ([RogueFangs], [RogueKnives], [RogueStep],
## [RogueThread]), which this hands the ability's events and acts to; here is what the four share:
## where a fighter's hand and middle are, each act's shape, drops that fall and lie on the floor a
## moment, and puffs of smoke.
##
## A later landing is drawn only if it reached someone: its [LandingBook] keeps the landings
## heard in a sync, whom each reached and the Rogue's own blows due (so a blow landing just after
## a landing is not taken for its reach), and hands each on as the sync settles ([method
## advance]) or the fight ends ([method fight_over]), whichever is first. A landing with a radius
## reaches only fighters whose picture stands within it and [constant REACH_SLACK]. A fight's end
## ends what waits on it, but what is under way plays out (a knife in the air, a stab, a thread
## whipping back).

## Where the hand is held, from the feet, toward the Rogue's facing.
const HAND: Vector2 = Vector2(6, -14)
## A drop: its seconds (its fall and a moment lying on the floor), and its fall.
const DROP_LIFE: float = 1.1
const DROP_GRAVITY: float = 360.0
## Tiles a fighter reached by a landing may stand past its reach: it moved while the sync's ticks
## ran, and stands where it is now.
const REACH_SLACK: float = 1.0


func _init() -> void:
	_slack = REACH_SLACK
	_keeps_bare = false
	add_look(RogueFangs.ID, RogueFangs.new(self))
	add_look(RogueKnives.ID, RogueKnives.new(self))
	add_look(RogueStep.ID, RogueStep.new(self))
	add_look(RogueThread.ID, RogueThread.new(self))


func class_id() -> StringName:
	return &"rogue"


## No look of the Rogue's draws a wind-up.
func _started(_event: SimEvent, _ability: AbilityDef) -> void:
	pass


# --- For the looks ------------------------------------------------------------


## True if the landing being handed to a look tells of the [param index]th fighter it reached
## dying.
func reached_felled(index: int) -> bool:
	return _book.reached_felled(index)


## The hand of a fighter standing at [param feet], facing [param facing].
static func hand(feet: Vector2, facing: float) -> Vector2:
	return feet + Vector2(HAND.x * facing, HAND.y)


## A drop from [param at] at [param velocity] (pixels a second), falling to the floor and lying
## there a moment; a third of them dim. In [param worn]'s colours (a look's own), else the class's.
func drop(at: Vector2, velocity: Vector2, worn: DeepglowTone = null) -> void:
	var colours: DeepglowTone = worn if worn != null else tone()
	var colour: Color = colours.dim if _rng.randi() % 3 == 0 else colours.colour
	spark(at, velocity, colour, DROP_LIFE * _rng.randf_range(0.8, 1.0), DROP_GRAVITY, 0.0)


## [param count] drops sprayed from [param at] toward [param away] (1 right, -1 left), up and
## out, in [param worn]'s colours (a look's own), else the class's.
func spray(at: Vector2, count: int, away: float, worn: DeepglowTone = null) -> void:
	for i: int in count:
		var out: float = _rng.randf_range(20.0, 110.0) * away
		drop(at, Vector2(out, -_rng.randf_range(20.0, 90.0)), worn)


## A puff of smoke at [param at], [param size] pixels out from its middle (0 for one pixel), in
## [param colour].
func puff(at: Vector2, size: int, colour: Color) -> void:
	var x: int = roundi(at.x)
	var y: int = roundi(at.y)
	if size <= 0:
		_put(x, y, colour)
		return
	px_rect(Rect2i(x - size + 1, y - size, size * 2 - 1, size * 2 + 1), colour)
	px_rect(Rect2i(x - size, y - size + 1, 1, size * 2 - 1), colour)
	px_rect(Rect2i(x + size, y - size + 1, 1, size * 2 - 1), colour)

# --- Inside -------------------------------------------------------------------
