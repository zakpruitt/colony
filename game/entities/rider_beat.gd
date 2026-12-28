class_name RiderBeat
extends RefCounted
## When what hangs on a hero moves on: its ribbon ([HeroCloth]), its idle extras ([HeroSparks]) and
## its companion ([HeroCompanion]). It moves every [constant EVERY], and at once as its hero turns
## round. All of it is whole pixels that change a few times a second, and in a frame it lets pass
## it goes along with its hero, whose children they are: no eye misses that frame, and it costs a
## hero half as much. What is loose in the world (a leaf, a drip) must not go along: it would jump
## back in the next, so [HeroSparks] keeps it where it is in every frame.

## Seconds from one move to the next: every other frame at 60 a second.
const EVERY: float = 0.03
## The classes whose ribbon and extras move every frame all the same.
const EVERY_FRAME: Array[StringName] = [
	&"knight", &"mage", &"rogue", &"cleric", &"bard", &"tinker", &"witch_doctor"
]
## What [method due] answers in a frame in which nothing moves.
const WAIT: float = -1.0

## Seconds since it last moved, and which way its hero faced then.
var _waited: float = EVERY
var _faced: float = 0.0


## The beat of class [param class_id]'s ribbon and extras; null for one whose move every frame.
static func of(class_id: StringName) -> RiderBeat:
	return null if EVERY_FRAME.has(class_id) else RiderBeat.new()


## The seconds to move on by after a frame of [param delta], for what hangs on a hero whose figure
## is mirrored by [param mirror]; [constant WAIT] for a frame it lets pass.
func due(mirror: Node2D, delta: float) -> float:
	_waited += delta
	var faces: float = mirror.scale.x
	if _waited < EVERY and faces == _faced:
		return WAIT
	_faced = faces
	var seconds: float = _waited
	_waited = 0.0
	return seconds
